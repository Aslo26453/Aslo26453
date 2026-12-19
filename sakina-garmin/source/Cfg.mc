import Toybox.Application;
import Toybox.Lang;

// Lecture sûre des réglages (Garmin Connect > Connect IQ > Sakina > Réglages).
(:glance)
module Cfg {
    function get(key as String, def) {
        try {
            var v = Application.Properties.getValue(key);
            if (v != null) {
                return v;
            }
        } catch (e) {
        }
        return def;
    }

    function storageGet(key as String) {
        try {
            return Application.Storage.getValue(key);
        } catch (e) {
        }
        return null;
    }

    function storageSet(key as String, value) as Void {
        try {
            Application.Storage.setValue(key, value);
        } catch (e) {
        }
    }
}
