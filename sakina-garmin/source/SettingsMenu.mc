import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

// Réglages directement sur la montre (maintenir HAUT = MENU).
// Garmin Connect n'affiche les réglages que pour une appli installée depuis le
// Connect IQ Store : avec un fichier .prg copié à la main, ce menu est le seul accès.
// Les menus Garmin utilisent la police système (sans lettres arabes) : libellés en français.
module SettingsMenu {
    function langLabel() as String {
        return (Cfg.get("adviceLang", 0) == 1) ? "Français" : "Arabe";
    }

    function goalLabel() as String {
        return Cfg.get("sleepGoal", 8) + " h";
    }

    function methodLabel() as String {
        var ids = [Rez.Strings.M0, Rez.Strings.M1, Rez.Strings.M2, Rez.Strings.M3, Rez.Strings.M4, Rez.Strings.M5];
        var i = Cfg.get("calcMethod", 0);
        if (i < 0 || i >= ids.size()) { i = 0; }
        return WatchUi.loadResource(ids[i]) as String;
    }

    function asrLabel() as String {
        return WatchUi.loadResource((Cfg.get("asrMethod", 0) == 1) ? Rez.Strings.Asr1 : Rez.Strings.Asr0) as String;
    }

    function build() as WatchUi.Menu2 {
        var menu = new WatchUi.Menu2({ :title => "Réglages" });
        menu.addItem(new WatchUi.MenuItem("Langue", langLabel(), :lang, null));
        menu.addItem(new WatchUi.MenuItem("Objectif sommeil", goalLabel(), :goal, null));
        menu.addItem(new WatchUi.MenuItem("Calcul des prières", methodLabel(), :method, null));
        menu.addItem(new WatchUi.MenuItem("Asr", asrLabel(), :asr, null));
        return menu;
    }

    function set(key as String, value) as Void {
        try {
            Application.Properties.setValue(key, value);
        } catch (e) {
        }
        L.reset();
        UI._vReady = false;
    }
}

class SettingsMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _view;

    function initialize(view) {
        Menu2InputDelegate.initialize();
        _view = view;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :lang) {
            SettingsMenu.set("adviceLang", (Cfg.get("adviceLang", 0) == 1) ? 0 : 1);
            item.setSubLabel(SettingsMenu.langLabel());
        } else if (id == :goal) {
            var g = Cfg.get("sleepGoal", 8) + 1;
            if (g > 9) { g = 6; }
            SettingsMenu.set("sleepGoal", g);
            item.setSubLabel(SettingsMenu.goalLabel());
        } else if (id == :method) {
            SettingsMenu.set("calcMethod", (Cfg.get("calcMethod", 0) + 1) % 6);
            item.setSubLabel(SettingsMenu.methodLabel());
        } else if (id == :asr) {
            SettingsMenu.set("asrMethod", (Cfg.get("asrMethod", 0) == 1) ? 0 : 1);
            item.setSubLabel(SettingsMenu.asrLabel());
        }
        WatchUi.requestUpdate();
    }

    function onBack() as Void {
        if (_view != null) {
            _view.refresh();
        }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
