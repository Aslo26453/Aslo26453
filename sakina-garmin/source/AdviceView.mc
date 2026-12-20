import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Lecture des conseils : chaque conseil a 2 écrans (santé puis Sunnah).
// BAS / START = suivant, HAUT = précédent, RETOUR = tableau de bord.
class AdviceView extends WatchUi.View {
    private var _list;
    private var _idx = 0;
    private var _sub = 0;
    // Images Amiri du conseil affiché (arabe seulement) : [titre, liste, Sunnah, référence].
    private var _art = null;
    private var _artIdx = -1;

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
        var art = images(a);
        var counter = (_idx + 1) + "/" + _list.size();

        if (art != null) {
            // Arabe : textes fixes en police Amiri, le chiffre du compteur à gauche.
            var cat = ArabicArt.load(ArabicArt.cat(a[0]));
            var cw = dc.getTextWidthInPixels(counter, Graphics.FONT_XTINY);
            var iw = (cat != null) ? cat.getWidth() : 0;
            var x0 = cx - (cw + 8 + iw) / 2;
            UI.text(dc, x0, h * 0.09, Graphics.FONT_XTINY, catCol, counter, UI.LEFT);
            if (cat != null) { center(dc, cat, x0 + cw + 8 + iw / 2, h * 0.09); }
            center(dc, art[0], cx, h * 0.20);
        } else {
            UI.fit(dc, h * 0.11, Graphics.FONT_XTINY, catCol, Advice.catName(a[0]) + "  " + counter);
            UI.para(dc, a[1], [Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY], h * 0.145, h * 0.28, 10, UI.GOLD, true);
        }

        if (_sub == 0) {
            if (!label(dc, :advice, cx, h * 0.305)) {
                UI.text(dc, cx, h * 0.305, Graphics.FONT_XTINY, UI.GRAY, Advice.label(:advice), UI.CENTER);
            }
            // Le conseil santé contient tes valeurs du jour : il reste en police de la montre.
            var hf = Advice.isArabic() ? UI.arabicFonts() : null;
            if (hf == null) { hf = [Graphics.FONT_TINY, Graphics.FONT_XTINY]; }
            UI.para(dc, a[2], hf, h * 0.35, h * 0.83, 12, UI.WHITE, true);
            if (!label(dc, :next, cx, h * 0.89)) {
                UI.fit(dc, h * 0.875, Graphics.FONT_XTINY, UI.DKGRAY, Advice.label(:next));
            }
        } else {
            if (!label(dc, :sunnah, cx, h * 0.305)) {
                UI.text(dc, cx, h * 0.305, Graphics.FONT_XTINY, UI.TEAL, Advice.label(:sunnah), UI.CENTER);
            }
            if (art != null) {
                center(dc, art[2], cx, h * 0.56);
                center(dc, art[3], cx, h * 0.865);
            } else {
                UI.para(dc, a[3], [Graphics.FONT_TINY, Graphics.FONT_XTINY], h * 0.35, h * 0.77, 12, UI.SUNNAH, true);
                UI.para(dc, a[4], [Graphics.FONT_XTINY], h * 0.78, h * 0.94, 6, UI.GRAY, true);
            }
        }
        UI.dots(dc, 2, _sub);
    }

    // Charge les images du conseil affiché, une seule fois par conseil.
    // Renvoie null en français ou si une image manque (retour aux polices de la montre).
    private function images(a as Array) {
        if (_artIdx != _idx) {
            _artIdx = _idx;
            _art = null;
            var ids = Advice.isArabic() ? ArabicArt.ids(a[5]) : null;
            if (ids != null) {
                var imgs = [ArabicArt.load(ids[0]), null, ArabicArt.load(ids[2]), ArabicArt.load(ids[3])];
                if (imgs[0] != null && imgs[2] != null && imgs[3] != null) {
                    _art = imgs;
                }
            }
        }
        return _art;
    }

    private function label(dc as Graphics.Dc, key as Symbol, x, y) as Boolean {
        if (!Advice.isArabic()) { return false; }
        var img = ArabicArt.load(ArabicArt.label(key));
        if (img == null) { return false; }
        center(dc, img, x, y);
        return true;
    }

    private function center(dc as Graphics.Dc, img, x, y) as Void {
        dc.drawBitmap(x - img.getWidth() / 2, y - img.getHeight() / 2, img);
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
