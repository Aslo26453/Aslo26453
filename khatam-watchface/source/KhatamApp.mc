using Toybox.Application;
using Toybox.WatchUi;

class KhatamApp extends Application.AppBase {
    var mView = null;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        mView = new KhatamView();
        return [mView];
    }

    // Opened from the watch: hold the watch face, then Customize.
    function getSettingsView() {
        return [new KGroupsMenu(), new KGroupsDelegate()];
    }

    function onSettingsChanged() {
        if (mView != null) {
            mView.reload();
        }
        WatchUi.requestUpdate();
    }
}
