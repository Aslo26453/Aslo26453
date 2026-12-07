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

    function onSettingsChanged() {
        if (mView != null) {
            mView.reload();
        }
        WatchUi.requestUpdate();
    }
}
