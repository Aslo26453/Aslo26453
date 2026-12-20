using Toybox.Application;
using Toybox.Application.Properties;
using Toybox.Lang;
using Toybox.WatchUi;

// On-watch settings: a sideloaded watch face gets no settings page in the phone app,
// so every option is also reachable from the watch (hold the watch face, then Customize).
module KSettings {
    const GROUPS = ["Appearance", "Data slots", "Prayer times", "Alerts", "Azkar", "Night mode"];

    function slot() { return ["Empty", "Steps", "Heart rate", "Body Battery", "Temperature", "Stress", "Calories", "Watch battery", "Sunset", "Notifications"]; }
    function adj() { return [-30, -20, -15, -10, -8, -6, -5, -4, -3, -2, -1, 0, 1, 2, 3, 4, 5, 6, 8, 10, 15, 20, 30]; }
    function hours() { return [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23]; }

    // Each entry: [property key, title, kind, options]. kind 0 = stores the option index,
    // 1 = on/off, 2 = stores the option value itself.
    function group(g) {
        if (g == 0) {
            return [
                ["Style", "Style", 0, ["Khatam (star)", "Mihrab (arch)", "Ufuq (horizon)", "Kufi (list)"]],
                ["Color", "Colour", 0, ["Gold", "Emerald", "Sapphire", "Dusk", "Turquoise", "Pearl"]],
                ["Ornament", "Star ornament", 1, null]
            ];
        }
        if (g == 1) {
            return [
                ["Slot0", "Top", 0, slot()],
                ["Slot1", "Top right", 0, slot()],
                ["Slot2", "Right", 0, slot()],
                ["Slot3", "Bottom right", 0, slot()],
                ["Slot4", "Bottom", 0, slot()],
                ["Slot5", "Bottom left", 0, slot()],
                ["Slot6", "Left", 0, slot()],
                ["Slot7", "Top left", 0, slot()]
            ];
        }
        if (g == 2) {
            return [
                ["Method", "Method", 0, ["Muslim World League", "ISNA (North America)", "Egypt", "Umm al-Qura (Makkah)", "Karachi", "UOIF (France, 12°)", "Morocco", "Algeria", "Tunisia", "Turkey (Diyanet)", "Dubai", "Kuwait", "Qatar", "Singapore / Malaysia"]],
                ["Asr", "Asr", 0, ["Standard", "Hanafi"]],
                ["AdjFajr", "Adjust Fajr (min)", 2, adj()],
                ["AdjDhuhr", "Adjust Dhuhr (min)", 2, adj()],
                ["AdjAsr", "Adjust Asr (min)", 2, adj()],
                ["AdjMaghrib", "Adjust Maghrib (min)", 2, adj()],
                ["AdjIsha", "Adjust Isha (min)", 2, adj()],
                ["HijriAdj", "Hijri date", 0, ["-2 days", "-1 day", "No change", "+1 day", "+2 days"]]
            ];
        }
        if (g == 3) {
            return [
                ["AlertBefore", "Before prayer", 1, null],
                ["AlertMin", "How long before", 0, ["5 min", "10 min", "15 min", "20 min", "30 min"]],
                ["AlertAtTime", "At prayer time", 1, null],
                ["AlertFajr", "Fajr", 1, null],
                ["AlertDhuhr", "Dhuhr", 1, null],
                ["AlertAsr", "Asr", 1, null],
                ["AlertMaghrib", "Maghrib", 1, null],
                ["AlertIsha", "Isha", 1, null],
                ["NotifSecs", "Stay on screen", 0, ["5 s", "10 s", "15 s", "20 s"]]
            ];
        }
        if (g == 4) {
            return [
                ["Azkar", "Show azkar", 1, null],
                ["AzkarFreq", "How often", 0, ["Every 30 min", "Every hour", "Every 2 hours", "Every 3 hours", "After each prayer", "Morning and evening"]],
                ["AzZikr", "Zikr", 1, null],
                ["AzAyah", "Ayah", 1, null],
                ["AzDua", "Dua", 1, null],
                ["AzHadith", "Hadith", 1, null],
                ["AzkarDisplay", "Display", 0, ["Band at the bottom", "Full screen"]],
                ["AzkarOrder", "Order", 0, ["Random", "In sequence"]],
                ["AzkarEnglish", "English translation", 1, null],
                ["AzkarNightPause", "Pause in night mode", 1, null]
            ];
        }
        if (g == 5) {
            return [
                ["NightMode", "Red night mode", 0, ["Off", "Follow watch sleep mode", "Isha to Fajr", "Custom hours"]],
                ["NightStart", "Custom start hour", 2, hours()],
                ["NightEnd", "Custom end hour", 2, hours()]
            ];
        }
        return [];
    }

    function value(key, def) {
        var v = null;
        try { v = Properties.getValue(key); } catch (e) { v = null; }
        return (v == null) ? def : v;
    }

    // Position of the stored value in the entry's option list.
    function index(spec) {
        var v = value(spec[0], (spec[0].equals("Method")) ? 7 : 0);
        var opts = spec[3];
        if (spec[2] == 0) {
            return (v instanceof Lang.Number && v >= 0 && v < opts.size()) ? v : 0;
        }
        for (var i = 0; i < opts.size(); i++) {
            if (opts[i] == v) { return i; }
        }
        return 0;
    }

    function changed() {
        var app = Application.getApp();
        if (app has :onSettingsChanged) { app.onSettingsChanged(); }
    }
}

class KGroupsMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({ :title => "Khatam" });
        for (var i = 0; i < KSettings.GROUPS.size(); i++) {
            addItem(new WatchUi.MenuItem(KSettings.GROUPS[i], null, i, null));
        }
    }
}

class KGroupsDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item) {
        var g = item.getId() as Lang.Number;
        var specs = KSettings.group(g);
        var menu = new WatchUi.Menu2({ :title => KSettings.GROUPS[g] });
        for (var i = 0; i < specs.size(); i++) {
            var s = specs[i];
            if (s[2] == 1) {
                menu.addItem(new WatchUi.ToggleMenuItem(s[1], null, i, KSettings.value(s[0], false) == true, null));
            } else {
                menu.addItem(new WatchUi.MenuItem(s[1], s[3][KSettings.index(s)].toString(), i, null));
            }
        }
        WatchUi.pushView(menu, new KGroupDelegate(specs), WatchUi.SLIDE_LEFT);
    }
}

class KGroupDelegate extends WatchUi.Menu2InputDelegate {
    var mSpecs;

    function initialize(specs) {
        Menu2InputDelegate.initialize();
        mSpecs = specs;
    }

    function onSelect(item) {
        var s = mSpecs[item.getId() as Lang.Number];
        if (s[2] == 1) {
            Properties.setValue(s[0], (item as WatchUi.ToggleMenuItem).isEnabled());
            KSettings.changed();
            return;
        }
        var opts = s[3];
        var menu = new WatchUi.Menu2({ :title => s[1] });
        for (var i = 0; i < opts.size(); i++) {
            menu.addItem(new WatchUi.MenuItem(opts[i].toString(), null, i, null));
        }
        menu.setFocus(KSettings.index(s));
        WatchUi.pushView(menu, new KChoiceDelegate(s, item), WatchUi.SLIDE_LEFT);
    }
}

class KChoiceDelegate extends WatchUi.Menu2InputDelegate {
    var mSpec;
    var mParent;

    function initialize(spec, parent) {
        Menu2InputDelegate.initialize();
        mSpec = spec;
        mParent = parent;
    }

    function onSelect(item) {
        var i = item.getId() as Lang.Number;
        var opts = mSpec[3];
        Properties.setValue(mSpec[0], (mSpec[2] == 0) ? i : opts[i]);
        mParent.setSubLabel(opts[i].toString());
        KSettings.changed();
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
