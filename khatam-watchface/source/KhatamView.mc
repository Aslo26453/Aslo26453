using Toybox.Activity;
using Toybox.ActivityMonitor;
using Toybox.Application;
using Toybox.Application.Properties;
using Toybox.Application.Storage;
using Toybox.Complications;
using Toybox.Graphics as Gfx;
using Toybox.Lang;
using Toybox.Math;
using Toybox.Position;
using Toybox.SensorHistory;
using Toybox.System as Sys;
using Toybox.Time;
using Toybox.Timer;
using Toybox.Time.Gregorian;
using Toybox.WatchUi;
using Toybox.Weather;

// Khatam: prayer-first watch face built around an eight-pointed star.
// All coordinates are designed on a 454 px round screen and scaled by `k`.
class KhatamView extends WatchUi.WatchFace {

    const NAMES = ["FAJR", "DHUHR", "ASR", "MAGHRIB", "ISHA"];
    const DAYS = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
    const MONTHS = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"];
    const HMONTHS = ["MUHARRAM", "SAFAR", "RABI I", "RABI II", "JUMADA I", "JUMADA II",
                     "RAJAB", "SHABAN", "RAMADAN", "SHAWWAL", "DHUL QADAH", "DHUL HIJJAH"];
    const LABELS = ["ZIKR", "AYAH", "DUA", "HADITH"];
    // accent, countdown colour
    const THEMES = [[0xE9C46A, 0x5CE1E6], [0x3DDC97, 0xFFC857], [0x7AA5FF, 0xFFB86B],
                    [0xFF9A62, 0x7FE0D0], [0x2EC4D6, 0xFFD166], [0xE8E6E1, 0xFF8A65]];
    const SKY = [0xF6B26B, 0xFFD966, 0xF4845F, 0xC9589B, 0x5B70D6];
    const SLOT_X = [227.0, 347.2, 397.0, 347.2, 227.0, 106.8, 57.0, 106.8];
    const SLOT_Y = [57.0, 106.8, 227.0, 347.2, 397.0, 347.2, 227.0, 106.8];
    const ALERT_MINS = [5, 10, 15, 20, 30];
    const NOTIF_SECS = [5, 10, 15, 20];
    const AZKAR_MINS = [30, 60, 120, 180];
    const GREY = 0xA7ADB4;
    const GOLD = 0xE3C16F;
    const IVORY = 0xF6EBCB;
    const RED = 0xFF3B30;
    const RED_DIM = 0xB3261E;

    // ---- settings
    var sStyle = 0;
    var sColor = 0; var sOrnament = true; var sSlots = [4, 7, 2, 3, 1, 5, 9, 8];
    var sMethod = 7; var sHanafi = false; var sAdj = [0, 0, 0, 0, 0]; var sHijriAdj = 0;
    var sLat = 0.0; var sLng = 0.0;
    var sAlertBefore = true; var sAlertMin = 10; var sAlertAtTime = true; var sAlertFor = [true, true, true, true, true];
    var sNotifSecs = 10;
    var sAzkar = true; var sAzkarFreq = 1; var sAzTypes = [true, true, true, false];
    var sAzkarBand = true; var sAzkarSeq = false; var sAzkarEnglish = true; var sAzkarNightPause = true;
    var sNightMode = 1; var sNightStart = 22; var sNightEnd = 6;

    // ---- state
    var k = 1.0;            // scale from the 454 px design
    var cx = 227; var cy = 227;
    var sleeping = false;
    var wokeAt = 0;
    var notif = 0;          // 0 none, 1 alert before, 2 alert at time, 3 azkar
    var notifUntil = 0;
    var notifPrayer = 0;
    var lastEvalMin = -1;
    var doneBefore = -1; var doneNow = -1; var doneAzkar = -1;
    var azIndex = -1; var azBitmap = null; var azText = null;
    var timesKey = -1; var times = null; var fajrNext = null; var ishaPrev = null;
    var lat = null; var lng = null; var lastLocate = -100;
    var slotCache = null; var slotCacheAt = -100;
    var nightNow = false;
    var notifTimer = null;

    // ---- fonts
    var fTimeM;
    var fCountQ; var fDate; var fHijri; var fDateQ; var fMidQ; var hits = [];
    var fTimeQ; var fAr52 = null;
    var fTime; var fTimeThin; var fCount; var fMid; var fSlot; var fSlotM; var fSlotL; var fSmall; var fBig; var fTitle; var fItalic; var fItalicS;
    var fAr30; var fAr40; var fAr76 = null; var fPhr = null; var fLab = null; var fIcons;

    function initialize() {
        WatchFace.initialize();
        reload();
        doneBefore = stored("db"); doneNow = stored("dn"); doneAzkar = stored("da");
        wokeAt = Time.now().value();
    }

    // ------------------------------------------------------------------ settings

    function prop(key, def) {
        var v = null;
        try { v = Properties.getValue(key); } catch (e) { v = null; }
        return (v == null) ? def : v;
    }

    function pnum(key, def) {
        var v = prop(key, def);
        if (v instanceof Lang.Boolean) { return v ? 1 : 0; }
        if (v instanceof Lang.String) { v = v.toNumber(); return (v == null) ? def : v; }
        if (v instanceof Lang.Number) { return v; }
        if (v has :toNumber) { return v.toNumber(); }
        return def;
    }

    function pbool(key, def) {
        var v = prop(key, def);
        if (v instanceof Lang.Boolean) { return v; }
        if (v instanceof Lang.Number) { return v != 0; }
        return def;
    }

    function pfloat(key) {
        var v = prop(key, 0.0);
        if (v instanceof Lang.String) { v = v.toFloat(); }
        if (v == null || !(v has :toFloat)) { return 0.0; }
        return v.toFloat();
    }

    function clampi(v, lo, hi) { return (v < lo) ? lo : ((v > hi) ? hi : v); }

    function reload() {
        sStyle = clampi(pnum("Style", 0), 0, 3);
        sColor = clampi(pnum("Color", 0), 0, 5);
        sOrnament = pbool("Ornament", true);
        var defs = [4, 7, 2, 3, 1, 5, 9, 8];
        for (var i = 0; i < 8; i++) { sSlots[i] = clampi(pnum("Slot" + i, defs[i]), 0, 9); }
        sMethod = clampi(pnum("Method", 7), 0, 13);
        sHanafi = pnum("Asr", 0) == 1;
        var pn = ["Fajr", "Dhuhr", "Asr", "Maghrib", "Isha"];
        for (var i = 0; i < 5; i++) {
            sAdj[i] = clampi(pnum("Adj" + pn[i], 0), -60, 60);
            sAlertFor[i] = pbool("Alert" + pn[i], true);
        }
        sHijriAdj = clampi(pnum("HijriAdj", 2), 0, 4) - 2;
        sLat = pfloat("Lat"); sLng = pfloat("Lng");
        sAlertBefore = pbool("AlertBefore", true);
        sAlertMin = ALERT_MINS[clampi(pnum("AlertMin", 1), 0, 4)];
        sAlertAtTime = pbool("AlertAtTime", true);
        sNotifSecs = NOTIF_SECS[clampi(pnum("NotifSecs", 1), 0, 3)];
        sAzkar = pbool("Azkar", true);
        sAzkarFreq = clampi(pnum("AzkarFreq", 1), 0, 5);
        sAzTypes = [pbool("AzZikr", true), pbool("AzAyah", true), pbool("AzDua", true), pbool("AzHadith", false)];
        sAzkarSeq = pnum("AzkarOrder", 0) == 1;
        sAzkarEnglish = pbool("AzkarEnglish", true);
        sAzkarBand = pnum("AzkarDisplay", 0) == 0;
        sAzkarNightPause = pbool("AzkarNightPause", true);
        sNightMode = clampi(pnum("NightMode", 1), 0, 3);
        sNightStart = clampi(pnum("NightStart", 22), 0, 23);
        sNightEnd = clampi(pnum("NightEnd", 6), 0, 23);
        timesKey = -1;
        slotCacheAt = -100;
    }

    function stored(key) {
        var v = null;
        try { v = Storage.getValue(key); } catch (e) { v = null; }
        return (v instanceof Lang.Number) ? v : -1;
    }

    function store(key, v) {
        try { Storage.setValue(key, v); } catch (e) { }
    }

    // ------------------------------------------------------------------ lifecycle

    function vfont(size, faces) {
        var f = null;
        if (Gfx has :getVectorFont) {
            f = Gfx.getVectorFont({ :face => faces, :size => (size * k).toNumber() });
        }
        return f;
    }

    function onLayout(dc) {
        k = dc.getWidth() / 454.0;
        cx = dc.getWidth() / 2; cy = dc.getHeight() / 2;
        var bold = ["RobotoCondensedBold", "RobotoRegular"];
        var reg = ["RobotoCondensedRegular", "RobotoRegular"];
        var ital = ["RobotoItalic", "RobotoRegular"];
        fTimeM = vfont(88, bold);      if (fTimeM == null) { fTimeM = Gfx.FONT_NUMBER_HOT; }
        fTime = vfont(108, bold);      if (fTime == null) { fTime = Gfx.FONT_NUMBER_THAI_HOT; }
        fTimeQ = vfont(124, reg);      if (fTimeQ == null) { fTimeQ = Gfx.FONT_NUMBER_THAI_HOT; }
        fTimeThin = vfont(108, reg);   if (fTimeThin == null) { fTimeThin = Gfx.FONT_NUMBER_THAI_HOT; }
        fBig = vfont(66, bold);        if (fBig == null) { fBig = Gfx.FONT_NUMBER_MEDIUM; }
        fTitle = vfont(44, bold);      if (fTitle == null) { fTitle = Gfx.FONT_LARGE; }
        fCount = vfont(46, bold);      if (fCount == null) { fCount = Gfx.FONT_LARGE; }
        fCountQ = vfont(62, reg);     if (fCountQ == null) { fCountQ = Gfx.FONT_LARGE; }
        fMid = vfont(25, bold);        if (fMid == null) { fMid = Gfx.FONT_SMALL; }
        fSlot = vfont(27, bold);       if (fSlot == null) { fSlot = Gfx.FONT_TINY; }
        fSlotM = vfont(32, bold);      if (fSlotM == null) { fSlotM = Gfx.FONT_TINY; }
        fSlotL = vfont(38, bold);      if (fSlotL == null) { fSlotL = Gfx.FONT_SMALL; }
        fSmall = vfont(19, reg);       if (fSmall == null) { fSmall = Gfx.FONT_XTINY; }
        fDate = vfont(23, bold);       if (fDate == null) { fDate = Gfx.FONT_TINY; }
        fHijri = vfont(22, bold);      if (fHijri == null) { fHijri = Gfx.FONT_TINY; }
        fDateQ = vfont(31, reg);       if (fDateQ == null) { fDateQ = Gfx.FONT_SMALL; }
        fMidQ = vfont(38, reg);        if (fMidQ == null) { fMidQ = Gfx.FONT_MEDIUM; }
        fItalic = vfont(22, ital);     if (fItalic == null) { fItalic = Gfx.FONT_TINY; }
        fItalicS = vfont(18, ital);    if (fItalicS == null) { fItalicS = Gfx.FONT_XTINY; }
        fAr30 = WatchUi.loadResource(Rez.Fonts.ArNames30);
        fAr40 = WatchUi.loadResource(Rez.Fonts.ArNames40);
        fIcons = WatchUi.loadResource(Rez.Fonts.Icons);
    }

    function onEnterSleep() {
        sleeping = true;
        endNotif();
        WatchUi.requestUpdate();
    }

    function onExitSleep() {
        sleeping = false;
        wokeAt = Time.now().value();
        lastEvalMin = -1;
        WatchUi.requestUpdate();
    }

    function endNotif() {
        notif = 0;
        azBitmap = null;
        azText = null;
        if (notifTimer != null) { notifTimer.stop(); }
    }

    // Closes the alert or zikr when its display time is up, even if the watch does not redraw
    // the face by itself before the next minute.
    function onNotifTimeout() {
        endNotif();
        WatchUi.requestUpdate();
    }

    function startNotifTimer() {
        try {
            if (notifTimer == null) { notifTimer = new Timer.Timer(); }
            notifTimer.stop();
            notifTimer.start(method(:onNotifTimeout), sNotifSecs * 1000, false);
        } catch (e) {
            notifTimer = null;
        }
    }

    // ------------------------------------------------------------------ helpers

    function p(v) { return (v * k).toNumber(); }

    function dim(c, f) {
        var r = (((c >> 16) & 0xFF) * f).toNumber();
        var g = (((c >> 8) & 0xFF) * f).toNumber();
        var b = ((c & 0xFF) * f).toNumber();
        return (r << 16) | (g << 8) | b;
    }

    function mix(a, b, t) {
        var r = ((a >> 16) & 0xFF) + ((((b >> 16) & 0xFF) - ((a >> 16) & 0xFF)) * t).toNumber();
        var g = ((a >> 8) & 0xFF) + ((((b >> 8) & 0xFF) - ((a >> 8) & 0xFF)) * t).toNumber();
        var bl = (a & 0xFF) + (((b & 0xFF) - (a & 0xFF)) * t).toNumber();
        return (r << 16) | (g << 8) | bl;
    }

    function hhmm(m) {
        m = ((m % 1440) + 1440) % 1440;
        return (m / 60).format("%02d") + ":" + (m % 60).format("%02d");
    }

    function left(m) {
        if (m < 0) { m = 0; }
        return (m >= 60) ? (m / 60) + "h " + (m % 60).format("%02d") + "m" : m + "m";
    }

    function text(dc, x, y, font, s, color, just) {
        dc.setColor(color, Gfx.COLOR_TRANSPARENT);
        dc.drawText(p(x), p(y), font, s, just | Gfx.TEXT_JUSTIFY_VCENTER);
    }

    // Draws [string, font, colour] parts side by side, centred on x.
    function row(dc, x, y, parts, gap) {
        var w = 0;
        var ws = new [parts.size()];
        for (var i = 0; i < parts.size(); i++) {
            ws[i] = dc.getTextWidthInPixels(parts[i][0], parts[i][1]);
            w += ws[i];
        }
        w += p(gap) * (parts.size() - 1);
        var px = p(x) - w / 2;
        for (var i = 0; i < parts.size(); i++) {
            dc.setColor(parts[i][2], Gfx.COLOR_TRANSPARENT);
            dc.drawText(px, p(y), parts[i][1], parts[i][0], Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER);
            px += ws[i] + p(gap);
        }
    }

    // Arc given in degrees clockwise from 12 o'clock.
    function arc(dc, r, a1, a2, width, color) {
        if (a2 - a1 < 0.5) { return; }
        dc.setColor(color, Gfx.COLOR_TRANSPARENT);
        dc.setPenWidth(p(width));
        if (a2 - a1 >= 359.5) {
            dc.drawCircle(cx, cy, p(r));
        } else {
            dc.drawArc(cx, cy, p(r), Gfx.ARC_CLOCKWISE, norm(90 - a1), norm(90 - a2));
        }
    }

    function norm(a) {
        a = a - 360 * Math.floor(a / 360.0);
        return (a < 0) ? a + 360 : a;
    }

    function arName(i) { return (65 + i).toChar().toString(); }

    // ------------------------------------------------------------------ data

    function validPos(a) {
        return a != null && a[0] <= 90 && a[0] >= -90 && a[1] <= 180 && a[1] >= -180 && !(a[0] == 0 && a[1] == 0);
    }

    // Finds where the watch is, from the freshest of: the watch's last GPS fix, the location the
    // phone gave with the weather, and the running activity. When it has moved by more than about
    // 2 km, or the time zone changed, the prayer times are computed again on the next update.
    function locate(nowSec) {
        if (sLat != 0.0 || sLng != 0.0) {
            if (lat == null || lat != sLat.toDouble() || lng != sLng.toDouble()) {
                lat = sLat.toDouble(); lng = sLng.toDouble(); timesKey = -1;
            }
            return;
        }
        if (lat != null && nowSec - lastLocate < 60) { return; }
        lastLocate = nowSec;

        var best = null; var bestAt = -1;
        if (Toybox has :Position) {
            var pi = Position.getInfo();
            if (pi != null && pi.position != null && pi.accuracy != Position.QUALITY_NOT_AVAILABLE) {
                var p = pi.position.toDegrees();
                if (validPos(p)) { best = p; bestAt = (pi.when != null) ? pi.when.value() : 0; }
            }
        }
        if (Toybox has :Weather) {
            var cc = Weather.getCurrentConditions();
            if (cc != null && cc.observationLocationPosition != null) {
                var p = cc.observationLocationPosition.toDegrees();
                var at = (cc.observationTime != null) ? cc.observationTime.value() : 0;
                if (validPos(p) && (best == null || at > bestAt)) { best = p; bestAt = at; }
            }
        }
        if (best == null) {
            var info = Activity.getActivityInfo();
            if (info != null && info.currentLocation != null) {
                var p = info.currentLocation.toDegrees();
                if (validPos(p)) { best = p; }
            }
        }

        if (best != null) {
            if (lat == null || (best[0] - lat).abs() > 0.02 || (best[1] - lng).abs() > 0.02) {
                lat = best[0].toDouble(); lng = best[1].toDouble();
                store("la", lat.toFloat()); store("lo", lng.toFloat());
                timesKey = -1;
                slotCacheAt = -100;
            }
        } else if (lat == null) {
            var a = null; var b = null;
            try { a = Storage.getValue("la"); b = Storage.getValue("lo"); } catch (e) { }
            if (a != null && b != null) { lat = a.toDouble(); lng = b.toDouble(); timesKey = -1; }
        }
    }

    function computeTimes(day, tz) {
        var key = (day.year * 10000 + day.month * 100 + day.day) * 100 + (tz * 4).toNumber() + 48;
        if (key == timesKey) { return; }
        timesKey = key;
        times = null; fajrNext = null; ishaPrev = null;
        if (lat == null) { return; }
        var t = PrayerCalc.times(day.year, day.month, day.day, lat, lng, tz, sMethod, sHanafi, sAdj);
        if (t == null) { return; }
        times = [t[0], t[2], t[3], t[4], t[5]];
        var next = Gregorian.info(Time.now().add(new Time.Duration(86400)), Time.FORMAT_SHORT);
        var tn = PrayerCalc.times(next.year, next.month, next.day, lat, lng, tz, sMethod, sHanafi, sAdj);
        fajrNext = (tn == null) ? t[0] + 1440 : tn[0] + 1440;
        ishaPrev = t[5] - 1440;
    }

    function isNight(nowMin) {
        if (sNightMode == 0) { return false; }
        if (sNightMode == 1) {
            var ds = Sys.getDeviceSettings();
            if (ds has :isNightModeEnabled) { if (ds.isNightModeEnabled) { return true; } }
            return (ds has :doNotDisturb) && ds.doNotDisturb;
        }
        var s; var e;
        if (sNightMode == 2) {
            if (times == null) { return false; }
            s = times[4]; e = times[0];
        } else {
            s = sNightStart * 60; e = sNightEnd * 60;
        }
        return (s <= e) ? (nowMin >= s && nowMin < e) : (nowMin >= s || nowMin < e);
    }

    // [text, percent, icon index] for a slot type, or null when empty.
    function slotData(type) {
        var v = null; var pct = 0;
        if (type == 1) {
            var am = ActivityMonitor.getInfo();
            if (am.steps != null) {
                v = (am.steps >= 10000) ? (am.steps / 1000.0).format("%.1f") + "k" : am.steps.toString();
                if (am.stepGoal != null && am.stepGoal > 0) { pct = am.steps * 100 / am.stepGoal; }
            }
        } else if (type == 2) {
            var hr = null;
            var info = Activity.getActivityInfo();
            if (info != null) { hr = info.currentHeartRate; }
            if (hr == null && (ActivityMonitor has :getHeartRateHistory)) {
                var hit = ActivityMonitor.getHeartRateHistory(5, true);
                var s = hit.next();
                while (s != null && s.heartRate == ActivityMonitor.INVALID_HR_SAMPLE) { s = hit.next(); }
                if (s != null) { hr = s.heartRate; }
            }
            if (hr != null) { v = hr.toString(); pct = (hr - 40) * 100 / 140; }
        } else if (type == 3 || type == 5) {
            var it = null;
            if ((Toybox has :SensorHistory)) {
                if (type == 3 && (SensorHistory has :getBodyBatteryHistory)) { it = SensorHistory.getBodyBatteryHistory({ :period => 6 }); }
                if (type == 5 && (SensorHistory has :getStressHistory)) { it = SensorHistory.getStressHistory({ :period => 6 }); }
            }
            if (it != null) {
                var s = it.next();
                while (s != null && s.data == null) { s = it.next(); }
                if (s != null) { v = s.data.toNumber().toString(); pct = s.data.toNumber(); }
            }
        } else if (type == 4) {
            if ((Toybox has :Weather)) {
                var cc = Weather.getCurrentConditions();
                if (cc != null && cc.temperature != null) {
                    var t = cc.temperature;
                    if (Sys.getDeviceSettings().temperatureUnits == Sys.UNIT_STATUTE) { t = t * 9 / 5 + 32; }
                    v = t.toNumber() + "°";
                }
            }
        } else if (type == 6) {
            var am = ActivityMonitor.getInfo();
            if (am.calories != null) { v = am.calories.toString(); }
        } else if (type == 7) {
            var b = Sys.getSystemStats().battery;
            v = b.toNumber() + "%"; pct = b.toNumber();
        } else if (type == 8) {
            if (times != null) { v = hhmm(times[3]); }
        } else if (type == 9) {
            v = Sys.getDeviceSettings().notificationCount.toString();
        }
        if (type == 0) { return null; }
        if (v == null) { v = "--"; }
        return [v, clampi(pct, 0, 100), type - 1];
    }

    // ------------------------------------------------------------------ notifications

    // Picks which azkar text to show next; -1 when no content type is enabled.
    function pickAzkar() {
        var pool = [];
        for (var i = 0; i < AzkarData.TYPES.size(); i++) {
            if (sAzTypes[AzkarData.TYPES[i]]) { pool.add(i); }
        }
        if (pool.size() == 0) { return -1; }
        var pos;
        if (sAzkarSeq) {
            pos = (stored("as") + 1) % pool.size();
            store("as", pos);
        } else {
            pos = (Math.rand() & 0x7FFFFFFF) % pool.size();
            if (pool.size() > 1 && pool[pos] == azIndex) { pos = (pos + 1) % pool.size(); }
        }
        return pool[pos];
    }

    function evaluateNotif(nowSec, nowMin, dayKey, night, nextIdx, toNext, curIdx, sinceCur) {
        if (times != null) {
            if (sAlertAtTime && curIdx >= 0 && sAlertFor[curIdx] && sinceCur < 15 && doneNow != dayKey * 10 + curIdx) {
                doneNow = dayKey * 10 + curIdx; store("dn", doneNow);
                notif = 2; notifPrayer = curIdx; notifUntil = nowSec + sNotifSecs;
                return;
            }
            if (sAlertBefore && sAlertFor[nextIdx] && toNext <= sAlertMin && toNext > 0 && doneBefore != dayKey * 10 + nextIdx) {
                doneBefore = dayKey * 10 + nextIdx; store("db", doneBefore);
                notif = 1; notifPrayer = nextIdx; notifUntil = nowSec + sNotifSecs;
                return;
            }
        }
        if (!sAzkar || (night && sAzkarNightPause)) { return; }
        var slot = -1;
        if (sAzkarFreq < 4) {
            slot = (nowSec / 60) / AZKAR_MINS[sAzkarFreq];
        } else if (times != null && sAzkarFreq == 4) {
            if (curIdx >= 0 && sinceCur < 45) { slot = dayKey * 10 + curIdx; }
        } else if (times != null) {
            if (nowMin >= times[0] && nowMin < times[1]) { slot = dayKey * 10; }
            if (nowMin >= times[2] && nowMin < times[3]) { slot = dayKey * 10 + 1; }
        }
        if (slot < 0 || slot == doneAzkar) { return; }
        var i = pickAzkar();
        if (i < 0) { return; }
        doneAzkar = slot; store("da", slot);
        azIndex = i;
        azBitmap = WatchUi.loadResource(sAzkarBand ? AzkarData.bandId(i) : AzkarData.bitmapId(i));
        azText = sAzkarEnglish ? WatchUi.loadResource(AzkarData.textId(i)) : null;
        notif = 3; notifUntil = nowSec + sNotifSecs;
    }

    // ------------------------------------------------------------------ drawing

    function onUpdate(dc) {
        var clock = Sys.getClockTime();
        hits = [];
        var now = Time.now();
        var nowSec = now.value();
        var nowMin = clock.hour * 60 + clock.min;
        var day = Gregorian.info(now, Time.FORMAT_SHORT);
        var dayKey = day.year * 372 + day.month * 31 + day.day;

        locate(nowSec);
        computeTimes(day, clock.timeZoneOffset / 3600.0d);

        // next and current prayer
        var nextIdx = 0; var nextAt = 0; var prevAt = 0; var curIdx = -1;
        if (times != null) {
            nextIdx = -1;
            for (var i = 0; i < 5; i++) {
                if (times[i] > nowMin) { nextIdx = i; break; }
                curIdx = i;
            }
            if (nextIdx < 0) { nextIdx = 0; nextAt = fajrNext; prevAt = times[4]; }
            else { nextAt = times[nextIdx]; prevAt = (nextIdx == 0) ? ishaPrev : times[nextIdx - 1]; }
        }
        var toNext = nextAt - nowMin;
        var sinceCur = (curIdx >= 0) ? nowMin - times[curIdx] : 9999;
        var night = isNight(nowMin);
        var aod = sleeping && Sys.getDeviceSettings().requiresBurnInProtection;

        if (!sleeping) {
            if (notif != 0 && nowSec >= notifUntil) { endNotif(); }
            if (notif == 0 && lastEvalMin != nowMin) {
                lastEvalMin = nowMin;
                evaluateNotif(nowSec, nowMin, dayKey, night, nextIdx, toNext, curIdx, sinceCur);
                if (notif != 0) { startNotifTimer(); }
            }
        }

        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        dc.setColor(Gfx.COLOR_BLACK, Gfx.COLOR_BLACK);
        dc.clear();

        var dateStr = DAYS[day.day_of_week - 1] + " " + day.day + " " + MONTHS[day.month - 1];
        var timeStr = clock.hour.format("%02d") + ":" + clock.min.format("%02d");

        nightNow = night;
        if (aod || (night && notif != 1 && notif != 2)) {
            drawQuiet(dc, aod, night, nowMin, dateStr, timeStr, nextIdx, nextAt, toNext, clock.min);
        } else if (notif == 1) {
            drawAlertBefore(dc, timeStr, toNext);
        } else if (notif == 2) {
            drawAlertNow(dc, dateStr);
        } else if (notif == 3 && azBitmap != null && !sAzkarBand) {
            drawAzkar(dc, timeStr, nextIdx, toNext);
        } else {
            drawMain(dc, day, dateStr, timeStr, nowMin, nextIdx, nextAt, prevAt, toNext, nowSec);
            if (notif == 3 && azBitmap != null) { drawAzkarBand(dc, nextIdx, toNext); }
        }
    }

    function drawMain(dc, day, dateStr, timeStr, nowMin, nextIdx, nextAt, prevAt, toNext, nowSec) {
        hits = [];
        var accent = THEMES[sColor][0];
        var count = THEMES[sColor][1];
        if (slotCache == null || nowSec - slotCacheAt >= 20) {
            slotCache = new [8];
            for (var i = 0; i < 8; i++) { slotCache[i] = slotData(sSlots[i]); }
            slotCacheAt = nowSec;
        }
        if (sStyle != 0 && times != null) {
            var h = PrayerCalc.hijri(day.year, day.month, day.day, sHijriAdj);
            var hs = h[2] + " " + HMONTHS[h[1] - 1];
            if (sStyle == 1) { drawMihrab(dc, accent, count, dateStr, hs, timeStr, nowMin, nextIdx, nextAt, prevAt, toNext); }
            else if (sStyle == 2) { drawUfuq(dc, accent, count, dateStr, hs, timeStr, nowMin, nextIdx, nextAt, toNext); }
            else { drawKufi(dc, accent, count, dateStr, hs, timeStr, nowMin, nextIdx, nextAt, prevAt, toNext); }
            return;
        }

        // soft glow behind the time
        var glow = [[150, 0.04], [112, 0.07], [74, 0.10]];
        for (var i = 0; i < 3; i++) {
            dc.setColor(dim(accent, glow[i][1]), Gfx.COLOR_TRANSPARENT);
            dc.fillCircle(cx, cy, p(glow[i][0]));
        }

        // day arc: five prayer segments starting at Fajr, clockwise from the top
        if (times != null) {
            var f = times[0];
            var b = [0.0, (times[1] - f) / 4.0, (times[2] - f) / 4.0, (times[3] - f) / 4.0, (times[4] - f) / 4.0, 360.0];
            for (var i = 0; i < 5; i++) { arc(dc, 217, b[i] + 1, b[i + 1] - 1, 6, dim(SKY[i], 0.75)); }
            var a = (((nowMin - f) % 1440 + 1440) % 1440) / 4.0;
            arc(dc, 217, 0, a, 6, accent);
            var ar = Math.toRadians(a);
            dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_TRANSPARENT);
            dc.fillCircle(cx + (p(217) * Math.sin(ar)).toNumber(), cy - (p(217) * Math.cos(ar)).toNumber(), p(7));
        } else {
            arc(dc, 217, 0, 360, 6, dim(accent, 0.3));
        }

        // khatam: two overlapping squares
        if (sOrnament) {
            var h = p(138.6); var r = p(196);
            var sq = [[cx - h, cy - h], [cx + h, cy - h], [cx + h, cy + h], [cx - h, cy + h]];
            var di = [[cx, cy - r], [cx + r, cy], [cx, cy + r], [cx - r, cy]];
            dc.setColor(dim(accent, 0.07), Gfx.COLOR_TRANSPARENT);
            dc.fillPolygon(sq);
            dc.fillPolygon(di);
            dc.setColor(dim(accent, 0.55), Gfx.COLOR_TRANSPARENT);
            dc.setPenWidth(1);
            for (var i = 0; i < 4; i++) {
                var j = (i + 1) % 4;
                dc.drawLine(sq[i][0], sq[i][1], sq[j][0], sq[j][1]);
                dc.drawLine(di[i][0], di[i][1], di[j][0], di[j][1]);
            }
        }

        // eight data slots in the star points
        for (var i = 0; i < 8; i++) {
            var s = slotCache[i];
            if (s == null) { continue; }
            var x = p(SLOT_X[i]); var y = p(SLOT_Y[i]);
            dc.setColor(Gfx.COLOR_BLACK, Gfx.COLOR_TRANSPARENT);
            hits.add([x, y, p(44), sSlots[i]]);
            dc.fillCircle(x, y, p(42));
            dc.setPenWidth(p(4));
            dc.setColor(dim(accent, 0.4), Gfx.COLOR_TRANSPARENT);
            dc.drawArc(x, y, p(39), Gfx.ARC_CLOCKWISE, 225, 315);
            if (s[1] > 0) {
                dc.setColor(accent, Gfx.COLOR_TRANSPARENT);
                dc.drawArc(x, y, p(39), Gfx.ARC_CLOCKWISE, 225, norm(225 - 270 * s[1] / 100.0));
            }
            var n = s[0].length();
            var vf = (n <= 3) ? fSlotL : ((n == 4) ? fSlotM : fSlot);
            dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_TRANSPARENT);
            dc.drawText(x, y - p(8), vf, s[0], Gfx.TEXT_JUSTIFY_CENTER | Gfx.TEXT_JUSTIFY_VCENTER);
            dc.setColor(accent, Gfx.COLOR_TRANSPARENT);
            dc.drawText(x, y + p(23), fIcons, (65 + s[2]).toChar().toString(), Gfx.TEXT_JUSTIFY_CENTER | Gfx.TEXT_JUSTIFY_VCENTER);
        }

        // centre
        var hj = PrayerCalc.hijri(day.year, day.month, day.day, sHijriAdj);
        text(dc, 227, 113, fDate, dateStr, 0xBEC3C8, Gfx.TEXT_JUSTIFY_CENTER);
        text(dc, 227, 137, fHijri, hj[2] + " " + HMONTHS[hj[1] - 1] + " " + hj[0], accent, Gfx.TEXT_JUSTIFY_CENTER);
        text(dc, 227, 195, fTime, timeStr, Gfx.COLOR_WHITE, Gfx.TEXT_JUSTIFY_CENTER);
        if (times == null) {
            text(dc, 227, 262, fMid, "WAITING FOR GPS", accent, Gfx.TEXT_JUSTIFY_CENTER);
            text(dc, 227, 300, fSmall, "start an activity outdoors once", GREY, Gfx.TEXT_JUSTIFY_CENTER);
            return;
        }
        row(dc, 227, 262, [[NAMES[nextIdx], fMid, accent], [hhmm(nextAt), fMid, Gfx.COLOR_WHITE], [arName(nextIdx), fAr30, accent]], 10);
        row(dc, 227, 302, [["in", fSmall, GREY], [left(toNext), fCount, count]], 7);
        dc.setColor(0x2A2E33, Gfx.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(p(157), p(338), p(140), p(4), p(2));
        var span = nextAt - prevAt;
        if (span > 0) {
            var w = p(140) * clampi(nowMin - prevAt, 0, span) / span;
            dc.setColor(count, Gfx.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(p(157), p(338), w, p(4), p(2));
        }
    }

    // Always-on and night screens: little light, no filled areas.
    function drawQuiet(dc, aod, night, nowMin, dateStr, timeStr, nextIdx, nextAt, toNext, minute) {
        var main; var soft; var name; var count; var ox = 0; var oy = 0;
        if (night) {
            main = aod ? RED_DIM : RED; soft = aod ? 0x7A1A14 : RED_DIM; name = main; count = main;
        } else {
            main = 0xC8CCD0; soft = 0x8E949B; name = 0xC9A94F; count = 0x4FC3C8;
        }
        if (aod) {
            // burn-in protection: move everything a few pixels each minute
            ox = (minute % 5 - 2) * 2;
            oy = ((minute / 5) % 5 - 2) * 2;
        }
        if (times != null) {
            var f = times[0];
            var a = (((nowMin - f) % 1440 + 1440) % 1440) / 4.0;
            var b = a + toNext / 4.0;
            arc(dc, 217, a, b, aod ? 2 : 3, soft);
        }
        var x = 227 + ox / k; var y = oy / k;
        var top = dateStr;
        if (!night && (Toybox has :Weather)) {
            var cc = Weather.getCurrentConditions();
            if (cc != null && cc.temperature != null) {
                var t = cc.temperature;
                if (Sys.getDeviceSettings().temperatureUnits == Sys.UNIT_STATUTE) { t = t * 9 / 5 + 32; }
                top = dateStr + "   " + t.toNumber() + "°";
            }
        }
        var g = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var hj = PrayerCalc.hijri(g.year, g.month, g.day, sHijriAdj);
        text(dc, x, 66 + y, fDateQ, top, soft, Gfx.TEXT_JUSTIFY_CENTER);
        text(dc, x, 100 + y, fDateQ, hj[2] + " " + HMONTHS[hj[1] - 1] + " " + hj[0], night ? soft : 0x8C7A45, Gfx.TEXT_JUSTIFY_CENTER);
        text(dc, x, 178 + y, aod ? fTimeQ : fTime, timeStr, main, Gfx.TEXT_JUSTIFY_CENTER);
        if (times == null) { return; }
        if (fAr52 == null) { fAr52 = WatchUi.loadResource(Rez.Fonts.ArNames52); }
        row(dc, x, 276 + y, [[NAMES[nextIdx], fMidQ, name], [hhmm(nextAt), fMidQ, soft], [arName(nextIdx), fAr52, name]], 12);
        row(dc, x, 344 + y, [["in", fDateQ, soft], [left(toNext), fCountQ, count]], 10);
    }

    function backdrop(dc, c0, c1, c2) {
        dc.setColor(c2, c2);
        dc.clear();
        var yc = p(190);
        for (var i = 0; i < 40; i++) {
            var t = i / 39.0;                      // 0 = outer, 1 = centre
            var c = (t < 0.45) ? mix(c2, c1, t / 0.45) : mix(c1, c0, (t - 0.45) / 0.55);
            dc.setColor(c, Gfx.COLOR_TRANSPARENT);
            dc.fillCircle(cx, yc, p(250 - 235 * t));
        }
    }

    function diamond(dc, x, y, r) {
        dc.fillPolygon([[x, y - r], [x + r, y], [x, y + r], [x - r, y]]);
    }

    function frame(dc, color, bright) {
        dc.setColor(color, Gfx.COLOR_TRANSPARENT);
        dc.setPenWidth(p(bright ? 5 : 2));
        dc.drawCircle(cx, cy, p(214));
        dc.setPenWidth(1);
        dc.setColor(dim(color, 0.5), Gfx.COLOR_TRANSPARENT);
        dc.drawCircle(cx, cy, p(205));
        dc.setColor(color, Gfx.COLOR_TRANSPARENT);
        var r = p(214);
        diamond(dc, cx, cy - r, p(7)); diamond(dc, cx, cy + r, p(7));
        diamond(dc, cx - r, cy, p(7)); diamond(dc, cx + r, cy, p(7));
    }

    function divider(dc, y, color) {
        dc.setColor(dim(color, 0.6), Gfx.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawLine(p(147), p(y), p(215), p(y));
        dc.drawLine(p(239), p(y), p(307), p(y));
        dc.setColor(color, Gfx.COLOR_TRANSPARENT);
        diamond(dc, cx, p(y), p(5));
    }

    function phrases() {
        if (fPhr == null) { fPhr = WatchUi.loadResource(Rez.Fonts.ArPhrases); }
        if (fAr76 == null) { fAr76 = WatchUi.loadResource(Rez.Fonts.ArNames76); }
    }

    function drawAlertBefore(dc, timeStr, toNext) {
        phrases();
        var GOLD = nightNow ? RED : self.GOLD;
        var IVORY = nightNow ? RED : self.IVORY;
        var soft = nightNow ? RED_DIM : 0xB8C0DA;
        var cyan = nightNow ? RED : 0x7FE7EC;
        if (!nightNow) { backdrop(dc, 0x1B2C66, 0x0C1536, 0x04081A); }
        frame(dc, nightNow ? RED_DIM : GOLD, false);
        text(dc, 227, 59, fCount, timeStr, IVORY, Gfx.TEXT_JUSTIFY_CENTER);
        text(dc, 227, 128, fAr76, arName(notifPrayer), GOLD, Gfx.TEXT_JUSTIFY_CENTER);
        // Arabic reads right to left: "in" + number + minute word
        var unit = (toNext == 1) ? "E" : ((toNext == 2) ? "F" : ((toNext <= 10) ? "C" : "D"));
        if (toNext <= 2) {
            row(dc, 227, 202, [[unit, fPhr, IVORY], ["B", fPhr, IVORY]], 9);
        } else {
            row(dc, 227, 202, [[unit, fPhr, IVORY], [toNext.toString(), fMid, IVORY], ["B", fPhr, IVORY]], 9);
        }
        divider(dc, 234, GOLD);
        row(dc, 227, 262, [[NAMES[notifPrayer], fMid, GOLD], [hhmm(times[notifPrayer]), fMid, IVORY]], 10);
        row(dc, 227, 316, [["in", fSmall, soft], [toNext.toString(), fBig, cyan], ["min", fMid, cyan]], 9);
    }

    function drawAlertNow(dc, dateStr) {
        phrases();
        var GOLD = nightNow ? RED : self.GOLD;
        var IVORY = nightNow ? RED : self.IVORY;
        var soft = nightNow ? RED_DIM : 0xB8C0DA;
        if (!nightNow) { backdrop(dc, 0x1B2C66, 0x0C1536, 0x04081A); }
        frame(dc, nightNow ? RED_DIM : GOLD, !nightNow);
        text(dc, 227, 53, fSmall, dateStr, soft, Gfx.TEXT_JUSTIFY_CENTER);
        text(dc, 227, 88, fPhr, "A", IVORY, Gfx.TEXT_JUSTIFY_CENTER);
        text(dc, 227, 158, fAr76, arName(notifPrayer), GOLD, Gfx.TEXT_JUSTIFY_CENTER);
        divider(dc, 226, GOLD);
        text(dc, 227, 252, fSmall, "IT'S TIME FOR", soft, Gfx.TEXT_JUSTIFY_CENTER);
        text(dc, 227, 290, fTitle, NAMES[notifPrayer], GOLD, Gfx.TEXT_JUSTIFY_CENTER);
        text(dc, 227, 344, fTitle, hhmm(times[notifPrayer]), IVORY, Gfx.TEXT_JUSTIFY_CENTER);
    }

    // Zikr shown as a band over the bottom of the face: the time stays visible above it.
    function drawAzkarBand(dc, nextIdx, toNext) {
        var top = p(281);
        dc.setClip(0, top, dc.getWidth(), dc.getHeight() - top);
        dc.setColor(0x072A20, Gfx.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, p(226));
        dc.clearClip();
        dc.setColor(GOLD, Gfx.COLOR_TRANSPARENT);
        dc.setPenWidth(p(2));
        dc.drawLine(p(30), top, p(424), top);
        diamond(dc, cx, top, p(6));
        if (times != null) {
            row(dc, 227, 308, [[NAMES[nextIdx], fSlot, GOLD], ["in", fSmall, 0xB9C4B4], [left(toNext), fSlot, 0x7FE7EC]], 7);
        }
        var bmp = azBitmap;
        if (bmp has :get) { bmp = bmp.get(); }
        if (bmp != null) { dc.drawBitmap(cx - bmp.getWidth() / 2, p(372) - bmp.getHeight() / 2, bmp); }
    }

    function drawAzkar(dc, timeStr, nextIdx, toNext) {
        if (fLab == null) { fLab = WatchUi.loadResource(Rez.Fonts.ArLabels); }
        backdrop(dc, 0x0F4A39, 0x072A20, 0x03130E);
        frame(dc, GOLD, false);
        text(dc, 227, 56, fMid, timeStr, IVORY, Gfx.TEXT_JUSTIFY_CENTER);
        var type = AzkarData.TYPES[azIndex];
        dc.setColor(GOLD, Gfx.COLOR_TRANSPARENT);
        dc.setPenWidth(p(1.5));
        dc.drawRoundedRectangle(p(162), p(80), p(130), p(28), p(14));
        row(dc, 227, 94, [[LABELS[type], fSmall, GOLD], [(65 + type).toChar().toString(), fLab, GOLD]], 8);
        var showText = azText != null;
        var by = showText ? 182 : 205;
        var bmp = azBitmap;
        if (bmp has :get) { bmp = bmp.get(); }   // graphics-pool reference on CIQ 4+
        if (bmp != null) { dc.drawBitmap(cx - bmp.getWidth() / 2, p(by) - bmp.getHeight() / 2, bmp); }
        if (showText) {
            divider(dc, 258, GOLD);
            var font = fItalic;
            var fit = Gfx.fitTextToArea(azText, font, p(290), p(58), false);
            if (fit == null) { font = fItalicS; fit = Gfx.fitTextToArea(azText, font, p(300), p(62), true); }
            if (fit != null) {
                dc.setColor(0xD9CFAE, Gfx.COLOR_TRANSPARENT);
                dc.drawText(cx, p(298), font, fit, Gfx.TEXT_JUSTIFY_CENTER | Gfx.TEXT_JUSTIFY_VCENTER);
            }
        }
        if (times != null) {
            row(dc, 227, 350, [[NAMES[nextIdx], fSmall, GOLD], ["in " + left(toNext), fSmall, 0xB9C4B4]], 7);
        }
    }

    // ------------------------------------------------------------------ other styles

    // Called by the touch delegate: closes the alert or zikr on screen.
    function dismiss() {
        if (notif == 0) { return false; }
        endNotif();
        WatchUi.requestUpdate();
        return true;
    }

    function iconOf(s) { return (65 + s[2]).toChar().toString(); }

    // Icon above its value, centred on x.
    function stack(dc, x, y, s, accent) {
        if (s == null) { return; }
        hits.add([p(x), p(y + 15), p(40), s[2] + 1]);
        text(dc, x, y, fIcons, iconOf(s), accent, Gfx.TEXT_JUSTIFY_CENTER);
        text(dc, x, y + 29, (s[0].length() > 4) ? fSlot : fSlotM, s[0], Gfx.COLOR_WHITE, Gfx.TEXT_JUSTIFY_CENTER);
    }

    // Icon beside its value, centred on x.
    function inline(dc, x, y, s, accent) {
        if (s == null) { return; }
        hits.add([p(x), p(y), p(48), s[2] + 1]);
        row(dc, x, y, [[iconOf(s), fIcons, accent], [s[0], fSlotM, Gfx.COLOR_WHITE]], 6);
    }

    function dayAngle(nowMin) {
        return (((nowMin - times[0]) % 1440 + 1440) % 1440) / 4.0;
    }

    function bar(dc, x, y, w, nowMin, nextAt, prevAt, color) {
        dc.setColor(0x2A2E33, Gfx.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(p(x), p(y), p(w), p(4), p(2));
        var span = nextAt - prevAt;
        if (span > 0) {
            dc.setColor(color, Gfx.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(p(x), p(y), p(w) * clampi(nowMin - prevAt, 0, span) / span, p(4), p(2));
        }
    }

    // A round data gauge (value, icon and progress), as on the star but smaller.
    function ring(dc, x, y, r, s, accent) {
        if (s == null) { return; }
        var px = p(x); var py = p(y);
        hits.add([px, py, p(r + 2), s[2] + 1]);
        dc.setColor(Gfx.COLOR_BLACK, Gfx.COLOR_TRANSPARENT);
        dc.fillCircle(px, py, p(r));
        dc.setPenWidth(p(3.5));
        dc.setColor(dim(accent, 0.4), Gfx.COLOR_TRANSPARENT);
        dc.drawArc(px, py, p(r - 3), Gfx.ARC_CLOCKWISE, 225, 315);
        if (s[1] > 0) {
            dc.setColor(accent, Gfx.COLOR_TRANSPARENT);
            dc.drawArc(px, py, p(r - 3), Gfx.ARC_CLOCKWISE, 225, norm(225 - 270 * s[1] / 100.0));
        }
        dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_TRANSPARENT);
        dc.drawText(px, py - p(r * 0.2), (s[0].length() <= 3) ? fSlotM : fSlot, s[0], Gfx.TEXT_JUSTIFY_CENTER | Gfx.TEXT_JUSTIFY_VCENTER);
        dc.setColor(accent, Gfx.COLOR_TRANSPARENT);
        dc.drawText(px, py + p(r * 0.55), fIcons, iconOf(s), Gfx.TEXT_JUSTIFY_CENTER | Gfx.TEXT_JUSTIFY_VCENTER);
    }

    // The day around the bezel: five prayer periods from Fajr, the part already lived in the accent colour.
    function dayRing(dc, nowMin, accent) {
        var f = times[0];
        var b = [0.0, (times[1] - f) / 4.0, (times[2] - f) / 4.0, (times[3] - f) / 4.0, (times[4] - f) / 4.0, 360.0];
        for (var i = 0; i < 5; i++) { arc(dc, 218, b[i] + 1, b[i + 1] - 1, 5, dim(SKY[i], 0.6)); }
        var a = dayAngle(nowMin);
        arc(dc, 218, 0, a, 5, accent);
        var ar = Math.toRadians(a);
        dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_TRANSPARENT);
        dc.fillCircle(cx + (p(218) * Math.sin(ar)).toNumber(), cy - (p(218) * Math.cos(ar)).toNumber(), p(6));
    }

    // Pointed (lancet) arch: each side is a circle arc centred inside the opposite half, like a mihrab.
    function archPoints(x0, x1, by, ty, sy) {
        var w = (x1 - x0) / 2.0;
        var R = 1.3 * w;
        var end = Math.acos((w - R) / R);          // angle where the side reaches the middle
        var pts = [[p(x0), p(by)], [p(x0), p(sy)]];
        var left = [];
        for (var i = 1; i <= 10; i++) {
            var t = Math.PI - (Math.PI - end) * i / 10.0;
            left.add([x0 + R + R * Math.cos(t), sy - R * Math.sin(t)]);
        }
        var k2 = (sy - ty) / (R * Math.sin(end));   // stretch so the apex lands on ty
        for (var i = 0; i < 10; i++) { pts.add([p(left[i][0]), p(sy - (sy - left[i][1]) * k2)]); }
        for (var i = 8; i >= 0; i--) { pts.add([p(2 * x0 + 2 * w - left[i][0]), p(sy - (sy - left[i][1]) * k2)]); }
        pts.add([p(x1), p(sy)]);
        pts.add([p(x1), p(by)]);
        return pts;
    }

    function polyline(dc, pts) {
        for (var i = 0; i < pts.size() - 1; i++) { dc.drawLine(pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1]); }
    }

    // Mihrab: the prayer and the time framed by a prayer-niche arch with its hanging lamp.
    function drawMihrab(dc, accent, count, dateStr, hs, timeStr, nowMin, nextIdx, nextAt, prevAt, toNext) {
        dayRing(dc, nowMin, accent);
        var outer = archPoints(122, 332, 342, 50, 186);
        dc.setColor(dim(accent, 0.09), Gfx.COLOR_TRANSPARENT);
        dc.fillPolygon(outer);
        dc.setColor(accent, Gfx.COLOR_TRANSPARENT);
        dc.setPenWidth(p(2.5));
        polyline(dc, outer);
        dc.setColor(dim(accent, 0.45), Gfx.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        polyline(dc, archPoints(132, 322, 342, 64, 190));
        dc.setColor(accent, Gfx.COLOR_TRANSPARENT);
        dc.setPenWidth(p(2.5));
        dc.drawLine(p(96), p(342), p(358), p(342));
        diamond(dc, p(96), p(342), p(5)); diamond(dc, p(358), p(342), p(5));
        // hanging lamp
        dc.setPenWidth(1);
        dc.drawLine(cx, p(64), cx, p(76));
        dc.fillPolygon([[p(219), p(76)], [p(235), p(76)], [p(231), p(86)], [p(223), p(86)]]);
        dc.setColor(dim(accent, 0.35), Gfx.COLOR_TRANSPARENT);
        dc.fillCircle(cx, p(84), p(9));

        text(dc, 227, 118, fAr40, arName(nextIdx), accent, Gfx.TEXT_JUSTIFY_CENTER);
        row(dc, 227, 160, [[NAMES[nextIdx], fMid, accent], [hhmm(nextAt), fMid, Gfx.COLOR_WHITE]], 9);
        text(dc, 227, 218, fTimeM, timeStr, Gfx.COLOR_WHITE, Gfx.TEXT_JUSTIFY_CENTER);
        row(dc, 227, 280, [["in", fSmall, GREY], [left(toNext), fCount, count]], 6);
        bar(dc, 162, 312, 130, nowMin, nextAt, prevAt, count);

        ring(dc, 76, 172, 33, slotCache[7], accent);
        ring(dc, 76, 280, 33, slotCache[5], accent);
        ring(dc, 378, 172, 33, slotCache[1], accent);
        ring(dc, 378, 280, 33, slotCache[3], accent);
        text(dc, 227, 368, fDate, dateStr, 0xBEC3C8, Gfx.TEXT_JUSTIFY_CENTER);
        text(dc, 227, 394, fHijri, hs, accent, Gfx.TEXT_JUSTIFY_CENTER);
    }

    // Ufuq: the sun (or the moon at night) travels its arc over the horizon through the five prayers.
    function drawUfuq(dc, accent, count, dateStr, hs, timeStr, nowMin, nextIdx, nextAt, toNext) {
        var hy = p(250); var r = p(192);
        var span = times[4] - times[0];
        if (span <= 0) { span = 1; }
        // the arc runs from Fajr on the left (180 deg) to Isha on the right (0 deg)
        for (var i = 0; i < 4; i++) {
            var a0 = 180.0 - 180.0 * (times[i] - times[0]) / span;
            var a1 = 180.0 - 180.0 * (times[i + 1] - times[0]) / span;
            dc.setPenWidth(p(6));
            dc.setColor(dim(SKY[i], 0.55), Gfx.COLOR_TRANSPARENT);
            if (a0 - a1 > 3) { dc.drawArc(cx, hy, r, Gfx.ARC_CLOCKWISE, a0 - 1.5, a1 + 1.5); }
        }
        var f = (nowMin - times[0]).toFloat() / span;
        var day = f >= 0.0 && f <= 1.0;
        if (day && f > 0.01) {
            dc.setPenWidth(p(6));
            dc.setColor(accent, Gfx.COLOR_TRANSPARENT);
            dc.drawArc(cx, hy, r, Gfx.ARC_CLOCKWISE, 180, 180 - 180 * f);
        }
        dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_TRANSPARENT);
        for (var i = 0; i < 5; i++) {
            var a = Math.PI * (times[i] - times[0]) / span;
            dc.fillCircle(cx - (r * Math.cos(a)).toNumber(), hy - (r * Math.sin(a)).toNumber(), p(4));
        }
        if (day) {
            var a = Math.PI * f;
            var sx = cx - (r * Math.cos(a)).toNumber(); var sy = hy - (r * Math.sin(a)).toNumber();
            dc.setColor(0x3A2E10, Gfx.COLOR_TRANSPARENT); dc.fillCircle(sx, sy, p(22));
            dc.setColor(0x8A6A20, Gfx.COLOR_TRANSPARENT); dc.fillCircle(sx, sy, p(15));
            dc.setColor(0xFFE9A8, Gfx.COLOR_TRANSPARENT); dc.fillCircle(sx, sy, p(10));
        } else {
            // the moon goes back from the Isha end to the Fajr end during the night
            var ns = nowMin; var isha = times[4]; var fajr = fajrNext;
            if (nowMin < times[0]) { isha = ishaPrev; fajr = times[0]; }
            var g = (fajr - isha > 0) ? (ns - isha).toFloat() / (fajr - isha) : 0.5;
            var a = Math.PI * (1.0 - g);
            var mx = cx - (r * Math.cos(a)).toNumber(); var my = hy - (r * Math.sin(a)).toNumber();
            dc.setColor(0x1A2340, Gfx.COLOR_TRANSPARENT); dc.fillCircle(mx, my, p(18));
            dc.setColor(0xDDE6FF, Gfx.COLOR_TRANSPARENT); dc.fillCircle(mx, my, p(11));
            dc.setColor(0x1A2340, Gfx.COLOR_TRANSPARENT); dc.fillCircle(mx + p(5), my - p(3), p(10));
        }
        // horizon
        dc.setColor(dim(accent, 0.6), Gfx.COLOR_TRANSPARENT);
        dc.setPenWidth(p(2));
        dc.drawLine(p(24), hy, p(430), hy);
        dc.setColor(accent, Gfx.COLOR_TRANSPARENT);
        diamond(dc, cx, hy, p(6));

        text(dc, 227, 96, fDate, dateStr, 0xBEC3C8, Gfx.TEXT_JUSTIFY_CENTER);
        row(dc, 227, 136, [[NAMES[nextIdx], fMid, accent], [hhmm(nextAt), fMid, Gfx.COLOR_WHITE], [arName(nextIdx), fAr30, accent]], 10);
        text(dc, 227, 198, fTimeM, timeStr, Gfx.COLOR_WHITE, Gfx.TEXT_JUSTIFY_CENTER);
        row(dc, 227, 282, [["in", fSmall, GREY], [left(toNext), fCount, count]], 7);
        ring(dc, 145, 346, 32, slotCache[6], accent);
        ring(dc, 227, 352, 32, slotCache[4], accent);
        ring(dc, 309, 346, 32, slotCache[2], accent);
        text(dc, 227, 404, fHijri, hs, accent, Gfx.TEXT_JUSTIFY_CENTER);
    }

    // Kufi: a timetable. Stacked time on the left, the five prayers listed on the right.
    function drawKufi(dc, accent, count, dateStr, hs, timeStr, nowMin, nextIdx, nextAt, prevAt, toNext) {
        arc(dc, 219, 0, 360, 6, 0x1F2327);
        var span = nextAt - prevAt;
        if (span > 0) { arc(dc, 219, 0, 360.0 * clampi(toNext, 0, span) / span, 6, count); }
        text(dc, 227, 62, fDate, dateStr, 0xBEC3C8, Gfx.TEXT_JUSTIFY_CENTER);
        text(dc, 227, 88, fHijri, hs, accent, Gfx.TEXT_JUSTIFY_CENTER);
        text(dc, 200, 158, fTime, timeStr.substring(0, 2), Gfx.COLOR_WHITE, Gfx.TEXT_JUSTIFY_RIGHT);
        text(dc, 200, 248, fTime, timeStr.substring(3, 5), accent, Gfx.TEXT_JUSTIFY_RIGHT);
        dc.setColor(dim(accent, 0.5), Gfx.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawLine(p(216), p(112), p(216), p(296));
        dc.setColor(accent, Gfx.COLOR_TRANSPARENT);
        diamond(dc, p(216), p(204), p(5));
        for (var i = 0; i < 5; i++) {
            var y = 122 + i * 41;
            var c = Gfx.COLOR_WHITE; var ca = accent;
            if (i == nextIdx) {
                dc.setColor(accent, Gfx.COLOR_TRANSPARENT);
                dc.fillRoundedRectangle(p(228), p(y - 18), p(170), p(36), p(10));
                c = Gfx.COLOR_BLACK; ca = Gfx.COLOR_BLACK;
            } else if (times[i] <= nowMin && nextIdx != 0) {
                c = 0x6B7178; ca = 0x6B7178;
            }
            text(dc, 238, y, fSlot, hhmm(times[i]), c, Gfx.TEXT_JUSTIFY_LEFT);
            text(dc, 388, y, fAr30, arName(i), ca, Gfx.TEXT_JUSTIFY_RIGHT);
        }
        row(dc, 227, 330, [[NAMES[nextIdx], fMid, accent], ["in", fSmall, GREY], [left(toNext), fCount, count]], 7);
        ring(dc, 155, 382, 28, slotCache[6], accent);
        ring(dc, 227, 388, 28, slotCache[4], accent);
        ring(dc, 299, 382, 28, slotCache[2], accent);
    }

    // Touch and hold: closes the alert or zikr on screen, otherwise opens the Garmin screen
    // behind the data slot under the finger (steps, heart rate, Body Battery...).
    function press(xy) {
        if (dismiss()) { return true; }
        if (!(Toybox has :Complications) || xy == null) { return false; }
        for (var i = 0; i < hits.size(); i++) {
            var h = hits[i];
            var dx = xy[0] - h[0]; var dy = xy[1] - h[1];
            if (dx * dx + dy * dy <= h[2] * h[2]) {
                var t = complicationType(h[3]);
                if (t == null) { return false; }
                try {
                    Complications.exitTo(new Complications.Id(t));
                    return true;
                } catch (e) {
                    return false;
                }
            }
        }
        return false;
    }

    function complicationType(slot) {
        if (slot == 1) { return Complications.COMPLICATION_TYPE_STEPS; }
        if (slot == 2) { return Complications.COMPLICATION_TYPE_HEART_RATE; }
        if (slot == 3) { return Complications.COMPLICATION_TYPE_BODY_BATTERY; }
        if (slot == 4) { return Complications.COMPLICATION_TYPE_CURRENT_WEATHER; }
        if (slot == 5) { return Complications.COMPLICATION_TYPE_STRESS; }
        if (slot == 6) { return Complications.COMPLICATION_TYPE_CALORIES; }
        if (slot == 7) { return Complications.COMPLICATION_TYPE_BATTERY; }
        if (slot == 8) { return Complications.COMPLICATION_TYPE_SUNSET; }
        if (slot == 9) { return Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT; }
        return null;
    }
}
