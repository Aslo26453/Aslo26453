import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;

// Calcul astronomique des horaires de prière (algorithme standard type PrayTimes).
// Précision ~1-2 min : se caler sur le calendrier de la mosquée locale en cas de doute.
(:glance)
module Prayer {
    const NAMES = ["Fajr", "Shourouq", "Dhohr", "Asr", "Maghrib", "Isha"];
    const NAMES_AR = ["الفجر", "الشروق", "الظهر", "العصر", "المغرب", "العشاء"];

    // Interface en arabe (réglage Langue) : noms et durées en arabe.
    function ar() as Boolean {
        return Cfg.get("adviceLang", 0) != 1;
    }

    function name(i) as String {
        return ar() ? NAMES_AR[i] : NAMES[i];
    }
    const DEG = 0.017453292519943295d;

    // [angle Fajr, angle Isha, minutes Isha après Maghrib (0 = utiliser l'angle)]
    function params(method) as Array {
        switch (method) {
            case 1: return [18.5d, 0.0d, 90];   // Umm al-Qura
            case 2: return [12.0d, 12.0d, 0];   // UOIF
            case 3: return [19.0d, 17.0d, 0];   // Maroc
            case 4: return [19.5d, 17.5d, 0];   // Égypte
            case 5: return [15.0d, 15.0d, 0];   // ISNA
            default: return [18.0d, 17.0d, 0];  // Ligue Islamique Mondiale
        }
    }

    function dsin(d) { return Math.sin(d * DEG); }
    function dcos(d) { return Math.cos(d * DEG); }
    function dtan(d) { return Math.tan(d * DEG); }
    function darcsin(x) { return Math.asin(clamp1(x)) / DEG; }
    function darccos(x) { return Math.acos(clamp1(x)) / DEG; }
    function darctan2(y, x) { return Math.atan2(y, x) / DEG; }
    function darccot(x) { return Math.atan(1.0d / x) / DEG; }

    function clamp1(x) {
        if (x > 1.0d) { return 1.0d; }
        if (x < -1.0d) { return -1.0d; }
        return x;
    }

    function floorD(x) {
        var f = x.toLong();
        if (f > x) { f -= 1; }
        return f.toDouble();
    }

    function fix(a, b) {
        return a - b * floorD(a / b);
    }

    // Jour julien (minuit UT) d'une date grégorienne.
    function julian(y, m, d) {
        if (m <= 2) {
            y -= 1;
            m += 12;
        }
        var a = y / 100;
        var b = 2 - a + a / 4;
        return (365.25d * (y + 4716)).toLong().toDouble()
             + (30.6001d * (m + 1)).toLong().toDouble()
             + d + b - 1524.5d;
    }

    // [déclinaison (°), équation du temps (h)]
    function sun(jd) as Array {
        var dd = jd - 2451545.0d;
        var g = fix(357.529d + 0.98560028d * dd, 360.0d);
        var q = fix(280.459d + 0.98564736d * dd, 360.0d);
        var l = fix(q + 1.915d * dsin(g) + 0.020d * dsin(2 * g), 360.0d);
        var e = 23.439d - 0.00000036d * dd;
        var ra = fix(darctan2(dcos(e) * dsin(l), dcos(l)) / 15.0d, 24.0d);
        var eqt = q / 15.0d - ra;
        if (eqt > 12) { eqt -= 24; }
        if (eqt < -12) { eqt += 24; }
        return [darcsin(dsin(e) * dsin(l)), eqt];
    }

    // Durée (h) entre midi solaire et le moment où le soleil est à -angle°.
    // Retourne null si le soleil n'atteint jamais cet angle ce jour-là (hautes latitudes en été).
    function angleTime(angle, lat, decl) {
        var num = -dsin(angle) - dsin(decl) * dsin(lat);
        var x = num / (dcos(decl) * dcos(lat));
        if (x > 1.0d || x < -1.0d) {
            return null;
        }
        return darccos(x) / 15.0d;
    }

    // Retourne [Fajr, Shourouq, Dhohr, Asr, Maghrib, Isha] en heures locales décimales, ou null.
    function compute(loc) {
        if (loc == null) {
            return null;
        }
        var lat = loc[0].toDouble();
        var lon = loc[1].toDouble();
        var p = params(Cfg.get("calcMethod", 0));
        var asrFactor = (Cfg.get("asrMethod", 0) == 1) ? 2.0d : 1.0d;

        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var tz = System.getClockTime().timeZoneOffset / 3600.0d;
        var jd = julian(info.year, info.month, info.day) + 0.5d - lon / 360.0d;
        var s = sun(jd);
        var decl = s[0];
        var eqt = s[1];

        var dhuhr = 12.0d + tz - lon / 15.0d - eqt;
        var half = angleTime(0.833d, lat, decl);
        if (half == null) {
            return null;   // jour ou nuit polaire : pas d'horaire fiable
        }
        var rise = dhuhr - half;
        var sunset = dhuhr + half;
        // Règle des hautes latitudes (« angle-based ») : Fajr et Isha restent dans une
        // part de la nuit égale à angle/60, même si le crépuscule ne finit jamais.
        var nightLen = 24.0d - 2 * half;
        var fa = angleTime(p[0], lat, decl);
        var fMax = nightLen * p[0] / 60.0d;
        var fajr = (fa == null || (dhuhr - fa) < rise - fMax) ? rise - fMax : dhuhr - fa;
        var isha = sunset + p[2] / 60.0d;
        if (p[2] == 0) {
            var ia = angleTime(p[1], lat, decl);
            var iMax = nightLen * p[1] / 60.0d;
            isha = (ia == null || (dhuhr + ia) > sunset + iMax) ? sunset + iMax : dhuhr + ia;
        }

        var a = darccot(asrFactor + dtan((lat - decl).abs()));
        var asr = dhuhr + darccos((dsin(a) - dsin(decl) * dsin(lat)) / (dcos(decl) * dcos(lat))) / 15.0d;

        // +1 min de précaution pour Dhohr et Maghrib (usage courant des calendriers)
        return [fajr, rise, dhuhr + 1 / 60.0d, asr, sunset + 1 / 60.0d, isha];
    }

    function nowHours() {
        var ct = System.getClockTime();
        return ct.hour + ct.min / 60.0d;
    }

    // Index de la prochaine prière (Shourouq exclu) ; 0 = Fajr de demain si après Isha.
    function nextIndex(t) {
        if (t == null) { return -1; }
        var now = nowHours();
        var order = [0, 2, 3, 4, 5];
        for (var i = 0; i < order.size(); i++) {
            if (t[order[i]] > now) {
                return order[i];
            }
        }
        return 0;
    }

    // "HH:MM" à partir d'heures décimales.
    function fmt(h) as String {
        if (h == null) { return "--:--"; }
        var mins = (h * 60.0d + 0.5d).toNumber();
        mins = ((mins % 1440) + 1440) % 1440;
        return (mins / 60).format("%02d") + ":" + (mins % 60).format("%02d");
    }

    // "1h05" à partir d'heures décimales positives.
    function fmtDur(h) as String {
        if (h == null) { return "--"; }
        if (h < 0) { h += 24; }
        var mins = (h * 60.0d + 0.5d).toNumber();
        if (mins < 60) { return mins + (ar() ? " د" : " min"); }
        return (mins / 60) + (ar() ? ":" : "h") + (mins % 60).format("%02d");
    }

    // Nuit islamique : de Maghrib au Fajr suivant. Retourne [milieu, début du dernier tiers].
    function night(t) {
        if (t == null) { return null; }
        var len = (t[0] + 24.0d) - t[4];
        return [t[4] + len / 2.0d, t[4] + len * 2.0d / 3.0d];
    }
}
