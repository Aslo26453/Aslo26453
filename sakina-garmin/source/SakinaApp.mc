import Toybox.Application;
import Toybox.Lang;
import Toybox.Position;
import Toybox.WatchUi;

// Sakina : tableau de bord santé (sommeil en priorité) + conseils de la Sunnah.
class SakinaApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
    }

    function onStop(state as Dictionary?) as Void {
        try {
            Position.enableLocationEvents(Position.LOCATION_DISABLE, null);
        } catch (e) {
        }
    }

    function getInitialView() {
        var view = new MainView();
        return [view, new MainDelegate(view)];
    }

    (:glance)
    function getGlanceView() {
        return [new SakinaGlanceView()];
    }

    function onSettingsChanged() as Void {
        L.reset();
        UI._vReady = false;
        WatchUi.requestUpdate();
    }
}
