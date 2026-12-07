using Toybox.Math;

// Prayer times (same astronomy as the public-domain PrayTimes.org algorithm) and the Hijri date.
module PrayerCalc {
    // Fajr angle, Isha angle per method. An Isha value of 60 or more is minutes after Maghrib.
    const FAJR = [18.0, 15.0, 19.5, 18.5, 18.0, 12.0, 19.0, 18.0, 18.0, 18.0, 18.2, 18.0, 18.0, 20.0];
    const ISHA = [17.0, 15.0, 17.5, 90.0, 18.0, 12.0, 17.0, 17.0, 18.0, 17.0, 18.2, 17.5, 90.0, 18.0];

    function rad(d) { return d * Math.PI / 180.0d; }
    function deg(r) { return r * 180.0d / Math.PI; }

    function fix(a, m) {
        a = a - m * Math.floor(a / m);
        return (a < 0) ? a + m : a;
    }

    // Days since J2000.0 for a civil date at 0h UT (valid 1901-2099).
    function dayNumber(y, m, d) {
        return (367 * y - (7 * (y + (m + 9) / 12)) / 4 + (275 * m) / 9 + d - 730531).toDouble() - 0.5d;
    }

    // [declination in degrees, equation of time in hours]
    function sun(d) {
        var g = fix(357.529d + 0.98560028d * d, 360.0d);
        var q = fix(280.459d + 0.98564736d * d, 360.0d);
        var l = fix(q + 1.915d * Math.sin(rad(g)) + 0.020d * Math.sin(rad(2 * g)), 360.0d);
        var e = 23.439d - 0.00000036d * d;
        var ra = deg(Math.atan2(Math.cos(rad(e)) * Math.sin(rad(l)), Math.cos(rad(l)))) / 15.0d;
        var decl = deg(Math.asin(Math.sin(rad(e)) * Math.sin(rad(l))));
        return [decl, q / 15.0d - fix(ra, 24.0d)];
    }

    function midDay(jd, t) {
        return fix(12.0d - sun(jd + t / 24.0d)[1], 24.0d);
    }

    // Hours when the sun is at `angle` degrees below the horizon; null when it never is.
    function angleTime(jd, lat, angle, t, before) {
        var decl = sun(jd + t / 24.0d)[0];
        var noon = midDay(jd, t);
        var x = (-Math.sin(rad(angle)) - Math.sin(rad(decl)) * Math.sin(rad(lat))) / (Math.cos(rad(decl)) * Math.cos(rad(lat)));
        if (x > 1.0d || x < -1.0d) {
            return null;
        }
        var h = deg(Math.acos(x)) / 15.0d;
        return before ? noon - h : noon + h;
    }

    function asrTime(jd, lat, factor, t) {
        var decl = sun(jd + t / 24.0d)[0];
        var a = lat - decl;
        if (a < 0) { a = -a; }
        var angle = -deg(Math.atan(1.0d / (factor + Math.tan(rad(a)))));
        return angleTime(jd, lat, angle, t, false);
    }

    // Minutes after local midnight for [Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha]; null if the sun does not rise or set.
    function times(y, m, d, lat, lng, tzHours, method, hanafi, adj) {
        var jd = dayNumber(y, m, d) - lng / 360.0d;
        var fa = FAJR[method];
        var ia = ISHA[method];
        var sunrise = angleTime(jd, lat, 0.833d, 6.0d, true);
        var sunset = angleTime(jd, lat, 0.833d, 18.0d, false);
        if (sunrise == null || sunset == null) {
            return null;
        }
        var dhuhr = midDay(jd, 12.0d);
        var asr = asrTime(jd, lat, hanafi ? 2.0d : 1.0d, 13.0d);
        if (asr == null) {
            asr = (dhuhr + sunset) / 2;
        }
        var night = 24.0d - (sunset - sunrise);
        var fajr = angleTime(jd, lat, fa, 5.0d, true);
        // High latitudes: fall back to a share of the night proportional to the angle.
        if (fajr == null || sunrise - fajr > night * fa / 60.0d) {
            fajr = sunrise - night * fa / 60.0d;
        }
        var isha;
        if (ia >= 60.0) {
            isha = sunset + ia / 60.0d;
        } else {
            isha = angleTime(jd, lat, ia, 18.0d, false);
            if (isha == null || isha - sunset > night * ia / 60.0d) {
                isha = sunset + night * ia / 60.0d;
            }
        }
        var shift = tzHours - lng / 15.0d;
        var h = [fajr, sunrise, dhuhr, asr, sunset, isha];
        var a = [adj[0], 0, adj[1], adj[2], adj[3], adj[4]];
        var out = new [6];
        for (var i = 0; i < 6; i++) {
            out[i] = Math.round((h[i] + shift) * 60.0d).toNumber() + a[i];
        }
        return out;
    }

    // Hijri date [year, month 1-12, day] for a civil date (tabular "Kuwaiti" calendar), shifted by `offset` days.
    function hijri(y, m, d, offset) {
        var a = (14 - m) / 12;
        var y2 = y + 4800 - a;
        var m2 = m + 12 * a - 3;
        var jdn = d + (153 * m2 + 2) / 5 + 365 * y2 + y2 / 4 - y2 / 100 + y2 / 400 - 32045 + offset;
        var l = jdn - 1948440 + 10632;
        var n = (l - 1) / 10631;
        l = l - 10631 * n + 354;
        var j = ((10985 - l) / 5316) * ((50 * l) / 17719) + (l / 5670) * ((43 * l) / 15238);
        l = l - ((30 - j) / 15) * ((17719 * j) / 50) - (j / 16) * ((15238 * j) / 43) + 29;
        var hm = (24 * l) / 709;
        var hd = l - (709 * hm) / 24;
        return [30 * n + j - 30, hm, hd];
    }
}
