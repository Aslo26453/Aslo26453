import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Liste complète : toutes les mesures que Garmin donne à une application.
// HAUT/BAS pour défiler.
class AllDataView extends WatchUi.View {
    private var _rows;
    private var _top = 0;
    private var _visible = 7;

    function initialize(model) {
        View.initialize();
        _rows = collect(model);
    }

    static function add(rows as Array, label as String, v, unit as String) as Void {
        if (v != null) {
            var s = (v instanceof Float || v instanceof Double) ? v.format("%.1f") : v.toString();
            rows.add([label, (unit.length() > 0) ? s + " " + unit : s]);
        }
    }

    static function collect(m) as Array {
        var r = [];
        add(r, L.t("FC actuelle"), m.hrNow, L.t("bpm"));
        add(r, L.t("FC repos"), m.restHr, L.t("bpm"));
        add(r, L.t("FC repos moy. 7 j"), m.restHrAvg, L.t("bpm"));
        add(r, L.t("FC nuit moy."), m.hrNight, L.t("bpm"));
        add(r, L.t("FC nuit min"), m.hrNightMin, L.t("bpm"));
        add(r, L.t("Body Battery"), m.bbNow, "");
        add(r, L.t("BB min nuit"), m.bbNightMin, "");
        add(r, L.t("BB au réveil"), m.bbWake, "");
        add(r, L.t("Recharge BB"), m.bbGain, "");
        add(r, L.t("Stress"), m.stressNow, "");
        add(r, L.t("Stress nuit"), m.stressNight, "");
        add(r, L.t("Score sommeil"), m.sleepScore, m.sleepFromGarmin ? L.t("(Garmin)") : L.t("(estimé)"));
        add(r, L.t("Fenêtre sommeil"), (m.nightMin > 0) ? m.nightMin / 60.0 : null, L.t("h"));
        add(r, "SpO2", m.spo2, "%");
        add(r, L.t("Respiration"), m.resp, L.t("rpm"));
        add(r, L.t("Pas"), m.steps, "");
        add(r, L.t("Objectif pas"), m.stepGoal, "");
        add(r, L.t("Pas moy. 7 j"), m.steps7, "");
        add(r, L.t("Distance"), m.distKm, L.t("km"));
        add(r, L.t("Calories"), m.calories, L.t("kcal"));
        add(r, L.t("Étages montés"), m.floors, "");
        add(r, L.t("Étages descendus"), m.floorsDown, "");
        add(r, L.t("Dénivelé +"), m.metersUp, L.t("m"));
        add(r, L.t("Intensité jour"), m.imDay, L.t("min"));
        add(r, L.t("Intensité semaine"), m.imWeek, L.t("min"));
        add(r, L.t("Objectif intensité"), m.imWeekGoal, L.t("min"));
        add(r, L.t("Barre d'inactivité"), m.moveBar, "/5");
        add(r, L.t("Récupération"), m.recoveryH, L.t("h"));
        add(r, L.t("VO2max course"), m.vo2Run, "");
        add(r, L.t("VO2max vélo"), m.vo2Bike, "");
        add(r, L.t("Poids"), m.weightKg, L.t("kg"));
        add(r, L.t("Taille"), m.heightCm, L.t("cm"));
        add(r, L.t("Âge"), m.age, L.t("ans"));
        add(r, L.t("Température"), m.tempC, "°C");
        add(r, L.t("Pression"), m.pressureHpa, "hPa");
        add(r, L.t("Altitude"), m.elevM, L.t("m"));
        add(r, L.t("État du jour"), m.dayScore, "/100");
        for (var i = 0; i < m.complications.size(); i++) {
            r.add(["» " + m.complications[i][0], m.complications[i][1]]);
        }
        return r;
    }

    function scroll(dir) as Void {
        var max = _rows.size() - _visible;
        if (max < 0) { max = 0; }
        var jump = (_visible > 1) ? _visible - 1 : 1;
        if (dir > 0) {
            _top = (_top >= max) ? 0 : _top + jump;
            if (_top > max) { _top = max; }
        } else {
            _top = (_top <= 0) ? max : _top - jump;
            if (_top < 0) { _top = 0; }
        }
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        UI.prep(dc);
        var h = dc.getHeight();
        var step = UI.lh(dc) + 2;
        _visible = ((h * 0.60) / step).toNumber();
        var n = _rows.size();
        var last = (_top + _visible < n) ? _top + _visible : n;
        UI.title(dc, h * 0.12, L.t("TOUT"));
        UI.fit(dc, h * 0.185, Graphics.FONT_XTINY, UI.GRAY,
            (n == 0) ? L.t("aucune") : (_top + 1) + "-" + last + " / " + n);
        var y = h * 0.265;
        for (var i = _top; i < last; i++) {
            UI.row(dc, y, _rows[i][0], _rows[i][1], UI.WHITE);
            y += step;
        }
    }
}

class AllDataDelegate extends WatchUi.BehaviorDelegate {
    private var _view;

    function initialize(view) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onNextPage() as Boolean {
        _view.scroll(1);
        return true;
    }

    function onPreviousPage() as Boolean {
        _view.scroll(-1);
        return true;
    }

    function onSelect() as Boolean {
        _view.scroll(1);
        return true;
    }

    function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}
