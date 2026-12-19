import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Lecture des conseils : chaque conseil a 2 écrans (santé puis Sunnah).
// BAS / START = suivant, HAUT = précédent, RETOUR = tableau de bord.
class AdviceView extends WatchUi.View {
    private var _list;
    private var _idx = 0;
    private var _sub = 0;

    function initialize(list as Array) {
        View.initialize();
        _list = list;
    }

    function next() as Void {
        if (_sub == 0) {
            _sub = 1;
        } else {
            _sub = 0;
            _idx = (_idx + 1) % _list.size();
        }
        WatchUi.requestUpdate();
    }

    function prev() as Void {
        if (_sub == 1) {
            _sub = 0;
        } else {
            _sub = 1;
            _idx = (_idx + _list.size() - 1) % _list.size();
        }
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        UI.prep(dc);
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var a = _list[_idx];
        var catCol = Advice.CAT_COLORS[a[0]];

        UI.text(dc, cx, h * 0.09, Graphics.FONT_XTINY, catCol,
            Advice.catName(a[0]) + "  " + (_idx + 1) + "/" + _list.size(), UI.CENTER);
        UI.para(dc, a[1], [Graphics.FONT_SMALL, Graphics.FONT_TINY], h * 0.13, h * 0.27, 10, UI.GOLD, true);

        if (_sub == 0) {
            UI.text(dc, cx, h * 0.305, Graphics.FONT_XTINY, UI.GRAY, Advice.label(:advice), UI.CENTER);
            UI.para(dc, a[2], [Graphics.FONT_TINY, Graphics.FONT_XTINY], h * 0.35, h * 0.83, 12, UI.WHITE, true);
            UI.text(dc, cx, h * 0.89, Graphics.FONT_XTINY, UI.DKGRAY, Advice.label(:next), UI.CENTER);
        } else {
            UI.text(dc, cx, h * 0.305, Graphics.FONT_XTINY, UI.TEAL, Advice.label(:sunnah), UI.CENTER);
            UI.para(dc, a[3], [Graphics.FONT_TINY, Graphics.FONT_XTINY], h * 0.35, h * 0.77, 12, UI.SUNNAH, true);
            UI.para(dc, a[4], [Graphics.FONT_XTINY], h * 0.78, h * 0.94, 6, UI.GRAY, true);
        }
        UI.dots(dc, 2, _sub);
    }
}

class AdviceDelegate extends WatchUi.BehaviorDelegate {
    private var _view;

    function initialize(view as AdviceView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onNextPage() as Boolean {
        _view.next();
        return true;
    }

    function onPreviousPage() as Boolean {
        _view.prev();
        return true;
    }

    function onSelect() as Boolean {
        _view.next();
        return true;
    }

    function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}
