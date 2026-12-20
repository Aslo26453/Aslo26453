import Toybox.Activity;
import Toybox.Lang;
import Toybox.Position;
import Toybox.Weather;

// Position pour le calcul des horaires de prière.
// Ordre : réglage manuel > position d'activité > GPS > météo > dernière connue.
(:glance)
module Loc {
    function isValid(deg) as Boolean {
        if (deg == null || !(deg instanceof Array) || deg.size() < 2) {
            return false;
        }
        var la = deg[0];
        var lo = deg[1];
        if (la == null || lo == null) {
            return false;
        }
        if (la > 90 || la < -90 || lo > 180 || lo < -180) {
            return false;
        }
        // (0,0) et (180,180) = valeurs "inconnues" renvoyées par certains firmwares
        if (la == 0 && lo == 0) {
            return false;
        }
        return true;
    }

    function fromLocation(loc) {
        if (loc == null) {
            return null;
        }
        var deg = loc.toDegrees();
        return isValid(deg) ? [deg[0].toDouble(), deg[1].toDouble()] : null;
    }

    function get() {
        if (Cfg.get("manualLocation", false) == true) {
            var m = [Cfg.get("latitude", 0.0).toDouble(), Cfg.get("longitude", 0.0).toDouble()];
            if (isValid(m)) {
                return m;
            }
        }

        var deg = null;
        try {
            var ai = Activity.getActivityInfo();
            if (ai != null && ai.currentLocation != null) {
                deg = fromLocation(ai.currentLocation);
            }
            if (deg == null) {
                var pi = Position.getInfo();
                if (pi != null && pi.position != null) {
                    deg = fromLocation(pi.position);
                }
            }
            if (deg == null && (Toybox has :Weather) && (Weather has :getCurrentConditions)) {
                var cc = Weather.getCurrentConditions();
                if (cc != null && cc.observationLocationPosition != null) {
                    deg = fromLocation(cc.observationLocationPosition);
                }
            }
        } catch (e) {
            deg = null;
        }

        if (deg != null) {
            remember(deg);
            return deg;
        }
        var stored = Cfg.storageGet("loc");
        return isValid(stored) ? stored : null;
    }

    function remember(deg) as Void {
        Cfg.storageSet("loc", deg);
    }
}
