import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Liste complète : toutes les mesures lues par Sakina, puis toutes les valeurs
// que la montre publie (complications Garmin). HAUT/BAS pour défiler.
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
        add(r, "FC actuelle", m.hrNow, "bpm");
        add(r, "FC repos", m.restHr, "bpm");
        add(r, "FC repos moy. 7 j", m.restHrAvg, "bpm");
        add(r, "FC nuit moy.", m.hrNight, "bpm");
        add(r, "FC nuit min", m.hrNightMin, "bpm");
        add(r, "VFC (HRV)", m.garminHrv, "ms");
        add(r, "Body Battery", m.bbNow, "");
        add(r, "BB min nuit", m.bbNightMin, "");
        add(r, "BB au réveil", m.bbWake, "");
        add(r, "Recharge BB", m.bbGain, "");
        add(r, "Stress", m.stressNow, "");
        add(r, "Stress nuit", m.stressNight, "");
        add(r, "Score sommeil", m.sleepScore, m.sleepFromGarmin ? "(Garmin)" : "(estimé)");
        add(r, "Fenêtre sommeil", (m.nightMin > 0) ? m.nightMin / 60.0 : null, "h");
        add(r, "SpO2", m.spo2, "%");
        add(r, "Respiration", m.resp, "rpm");
        add(r, "Pas", m.steps, "");
        add(r, "Objectif pas", m.stepGoal, "");
        add(r, "Pas moy. 7 j", m.steps7, "");
        add(r, "Distance", m.distKm, "km");
        add(r, "Calories", m.calories, "kcal");
        add(r, "Étages montés", m.floors, "");
        add(r, "Étages descendus", m.floorsDown, "");
        add(r, "Dénivelé +", m.metersUp, "m");
        add(r, "Intensité jour", m.imDay, "min");
        add(r, "Intensité semaine", m.imWeek, "min");
        add(r, "Objectif intensité", m.imWeekGoal, "min");
        add(r, "Barre d'inactivité", m.moveBar, "/5");
        add(r, "Récupération", m.recoveryH, "h");
        add(r, "VO2max course", m.vo2Run, "");
        add(r, "VO2max vélo", m.vo2Bike, "");
        add(r, "Poids", m.weightKg, "kg");
        add(r, "Taille", m.heightCm, "cm");
        add(r, "Âge", m.age, "ans");
        add(r, "Température", m.tempC, "°C");
        add(r, "Pression", m.pressureHpa, "hPa");
        add(r, "Altitude", m.elevM, "m");
        add(r, "État du jour", m.dayScore, "/100");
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
        var step = dc.getFontHeight(Graphics.FONT_XTINY) + 2;
        _visible = ((h * 0.66) / step).toNumber();
        var n = _rows.size();
        var last = (_top + _visible < n) ? _top + _visible : n;
        UI.title(dc, h * 0.10, "TOUTES LES DONNÉES");
        UI.text(dc, dc.getWidth() / 2, h * 0.16, Graphics.FONT_XTINY, UI.GRAY,
            (n == 0) ? "aucune" : (_top + 1) + "-" + last + " / " + n, UI.CENTER);
        var y = h * 0.24;
        for (var i = _top; i < last; i++) {
            UI.row(dc, y, _rows[i][0], _rows[i][1], UI.WHITE);
            y += step;
        }
        UI.text(dc, dc.getWidth() / 2, h * 0.92, Graphics.FONT_XTINY, UI.DKGRAY, "» = publié par la montre", UI.CENTER);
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
