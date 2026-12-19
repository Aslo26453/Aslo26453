using Toybox.Application;
using Toybox.WatchUi;

class KhatamApp extends Application.AppBase {
    var mView = null;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        mView = new KhatamView();
        return [mView, new KhatamTouch(mView)];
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

// A tap on the screen closes the prayer alert or the zikr being shown.
class KhatamTouch extends WatchUi.WatchFaceDelegate {
    var mView;

    function initialize(view) {
        WatchFaceDelegate.initialize();
        mView = view;
    }

    function onPress(clickEvent) {
        return mView.press(clickEvent.getCoordinates());
    }
}
