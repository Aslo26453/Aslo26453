import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Position;
import Toybox.Timer;
import Toybox.WatchUi;

// Tableau de bord : 7 pages (HAUT/BAS ou balayage), START = conseils de la page.
class MainView extends WatchUi.View {
    const PAGES = 7;

    var model;
    var pt = null;      // horaires de prière du jour
    var page = 0;
    private var _timer = null;
    private var _ticks = 0;
    private var _gpsAsked = false;

    function initialize() {
        View.initialize();
        model = new HealthModel();
    }

    function onShow() as Void {
        refresh();
        _timer = new Timer.Timer();
        _timer.start(method(:onTick), 60000, true);
    }

    function onHide() as Void {
        if (_timer != null) {
            _timer.stop();
            _timer = null;
        }
    }

    function refresh() as Void {
        model.refresh();
        var loc = Loc.get();
        pt = Prayer.compute(loc);
        if (loc == null && !_gpsAsked) {
            _gpsAsked = true;
            try {
                Position.enableLocationEvents(Position.LOCATION_ONE_SHOT, method(:onPosition));
            } catch (e) {
            }
        }
    }

    function onPosition(info as Position.Info) as Void {
        var deg = Loc.fromLocation(info.position);
        if (deg != null) {
            Loc.remember(deg);
            pt = Prayer.compute(deg);
            WatchUi.requestUpdate();
        }
    }

    function onTick() as Void {
        _ticks += 1;
        if (_ticks % 5 == 0) {
            refresh();
        }
        WatchUi.requestUpdate();
    }

    function next() as Void {
        page = (page + 1) % PAGES;
        WatchUi.requestUpdate();
    }

    function prev() as Void {
        page = (page + PAGES - 1) % PAGES;
        WatchUi.requestUpdate();
    }

    // Catégories de conseils à mettre en avant selon la page affichée.
    function focus() {
        switch (page) {
            case 1: return [Advice.CAT_SLEEP];
            case 2: return [Advice.CAT_HEART, Advice.CAT_STRESS];
            case 3: return [Advice.CAT_ACT];
            case 4: return [Advice.CAT_NIGHT, Advice.CAT_SLEEP];
            default: return null;
        }
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        UI.prep(dc);
        switch (page) {
            case 0: drawSummary(dc); break;
            case 1: drawSleep(dc); break;
            case 2: drawHeart(dc); break;
            case 3: drawActivity(dc); break;
            case 4: drawPrayers(dc); break;
            case 5: drawMore(dc); break;
            default: drawAdviceList(dc); break;
        }
        UI.dots(dc, PAGES, page);
    }

    // ------------------------------------------------------------- Résumé

    private function drawSummary(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var m = model;

        UI.text(dc, cx, h * 0.08, Graphics.FONT_XTINY, UI.GRAY, UI.clock(), UI.CENTER);
        UI.title(dc, h * 0.145, L.t("ÉTAT DU JOUR"));

        var cy = (h * 0.385).toNumber();
        var r = (w * 0.17).toNumber();
        var col = UI.scoreColor(m.dayScore);
        UI.ring(dc, cx, cy, r, (w * 0.03).toNumber(), (m.dayScore != null) ? m.dayScore / 100.0 : 0, col);
        UI.text(dc, cx, cy, Graphics.FONT_NUMBER_MEDIUM, UI.WHITE, UI.str(m.dayScore), UI.CENTER);
        UI.text(dc, cx, cy + r + h * 0.04, Graphics.FONT_XTINY, col, HealthModel.verdict(m.dayScore), UI.CENTER);

        // 4 tuiles
        var vy = h * 0.70;
        var ly = h * 0.775;
        var colW = w * 0.20;
        var vals = [UI.str(m.sleepScore), UI.str(m.bbNow), UI.str(m.stressNow), UI.kfmt(m.steps)];
        var labels = [L.t("Nuit"), L.t("BB"), L.t("Stress"), L.t("Pas")];
        var colors = [UI.scoreColor(m.sleepScore), UI.scoreColor(m.bbNow), UI.stressColor(m.stressNow),
                      UI.scoreColor((m.steps != null && m.stepGoal != null && m.stepGoal > 0) ? 100 * m.steps / m.stepGoal : null)];
        for (var i = 0; i < 4; i++) {
            var x = cx + (i - 1.5) * colW;
            UI.text(dc, x, vy, Graphics.FONT_TINY, colors[i], vals[i], UI.CENTER);
            UI.text(dc, x, ly, Graphics.FONT_XTINY, UI.GRAY, labels[i], UI.CENTER);
        }

        // Prochaine prière
        var ni = Prayer.nextIndex(pt);
        if (ni >= 0) {
            var t = pt[ni];
            // Le compte à rebours est sur la page Prières : ici l'heure seule tient dans le cercle.
            UI.fit(dc, h * 0.865, Graphics.FONT_XTINY, UI.TEAL, Prayer.name(ni) + " " + Prayer.fmt(t));
        } else {
            UI.fit(dc, h * 0.865, Graphics.FONT_XTINY, UI.DKGRAY, L.t("START : conseils"));
        }
    }

    // ------------------------------------------------------------- Sommeil

    private function drawSleep(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var m = model;

        UI.title(dc, h * 0.12, L.t("SOMMEIL"));
        var col = UI.scoreColor(m.sleepScore);
        // Verdict + contexte sur une ligne : libère la place des 5 lignes du bas.
        UI.fit(dc, h * 0.19, Graphics.FONT_XTINY, col,
            HealthModel.verdict(m.sleepScore) + " · " + (m.nightOngoing ? L.t("nuit en cours") : L.t("nuit estimée")));

        var cy = (h * 0.325).toNumber();
        var r = (w * 0.095).toNumber();
        UI.ring(dc, cx, cy, r, (w * 0.02).toNumber(), (m.sleepScore != null) ? m.sleepScore / 100.0 : 0, col);
        UI.text(dc, cx, cy, Graphics.FONT_SMALL, UI.WHITE, UI.str(m.sleepScore), UI.CENTER);

        var step = UI.lh(dc) + 1;
        var y = h * 0.48;
        var gain = (m.bbGain != null) ? (L.ar() ? "+" + m.bbGain + " · " + m.bbWake : "+" + m.bbGain + " (" + m.bbWake + ")") : "--";
        UI.row(dc, y, L.t("Recharge BB"), gain, UI.scoreColor((m.bbGain != null) ? m.bbGain * 100 / 60 : null));
        y += step;
        var hr = (m.hrNight != null) ? (L.ar() ? m.hrNight + " · " + L.t("min ") + m.hrNightMin : m.hrNight + " (min " + m.hrNightMin + ")") : "--";
        UI.row(dc, y, L.t("FC nuit"), hr, UI.WHITE);
        y += step;
        UI.row(dc, y, L.t("Stress nuit"), UI.str(m.stressNight), UI.stressColor(m.stressNight));
        y += step;
        UI.row(dc, y, L.t("Fenêtre"), UI.hhmmFromSec(m.bedSec) + "-" + UI.hhmmFromSec(m.wakeSec), UI.WHITE);
        y += step;
        var bed = m.idealBedtime(pt);
        UI.row(dc, y, L.t("Coucher idéal"), (bed != null) ? Prayer.fmt(bed) : "--", UI.GOLD);
    }

    // ------------------------------------------------------------- Coeur & stress

    private function drawHeart(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var m = model;

        UI.title(dc, h * 0.12, L.t("COEUR & STRESS"));
        UI.text(dc, cx, h * 0.25, Graphics.FONT_NUMBER_MILD, 0xFF5555, UI.str(m.hrNow), UI.CENTER);
        UI.text(dc, cx, h * 0.355, Graphics.FONT_XTINY, UI.GRAY, L.t("bpm maintenant"), UI.CENTER);

        var step = UI.lh(dc) + 2;
        var y = h * 0.46;
        var rest = UI.str(m.restHr);
        if (m.restHrAvg != null) { rest += L.ar() ? " · " + L.t("moy ") + m.restHrAvg : " (moy " + m.restHrAvg + ")"; }
        var restCol = (m.restHr != null && m.restHrAvg != null && m.restHr >= m.restHrAvg + 5) ? 0xFFAA00 : UI.WHITE;
        UI.row(dc, y, L.t("FC repos"), rest, restCol);
        y += step;
        UI.row(dc, y, L.t("Body Battery"), UI.str(m.bbNow), UI.scoreColor(m.bbNow));
        y += step;
        UI.row(dc, y, L.t("Stress"), (m.stressNow != null) ? m.stressNow + " " + UI.stressLabel(m.stressNow) : "--", UI.stressColor(m.stressNow));
        y += step;
        UI.row(dc, y, "SpO2", (m.spo2 != null) ? m.spo2 + " %" : "--", (m.spo2 != null && m.spo2 < 92) ? 0xFF5555 : UI.WHITE);
        y += step;
        UI.row(dc, y, L.t("Respiration"), (m.resp != null) ? m.resp + " " + L.t("rpm") : "--", UI.WHITE);
    }

    // ------------------------------------------------------------- Activité

    private function drawActivity(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var m = model;

        UI.title(dc, h * 0.12, L.t("ACTIVITÉ"));
        UI.text(dc, cx, h * 0.24, Graphics.FONT_NUMBER_MILD, UI.WHITE, UI.str(m.steps), UI.CENTER);
        var pct = (m.steps != null && m.stepGoal != null && m.stepGoal > 0) ? m.steps.toFloat() / m.stepGoal : 0;
        UI.bar(dc, cx, h * 0.335, w * 0.5, (h * 0.025).toNumber() + 2, pct, UI.scoreColor(pct * 100));
        UI.text(dc, cx, h * 0.385, Graphics.FONT_XTINY, UI.GRAY, L.t("pas / ") + UI.str(m.stepGoal), UI.CENTER);

        var step = UI.lh(dc) + 2;
        var y = h * 0.48;
        var goal = (m.imWeekGoal != null) ? m.imWeekGoal : 150;
        var exp = m.imExpected();
        var imCol = (m.imWeek != null && m.imWeek >= exp) ? 0x00FF55 : 0xFFAA00;
        UI.row(dc, y, L.t("Intensité sem."), UI.str(m.imWeek) + "/" + goal + " " + L.t("min"), imCol);
        y += step;
        UI.row(dc, y, L.t("Calories"), UI.str(m.calories) + " " + L.t("kcal"), UI.WHITE);
        y += step;
        UI.row(dc, y, L.t("Étages"), UI.str(m.floors), UI.WHITE);
        y += step;
        UI.row(dc, y, L.t("Distance"), (m.distKm != null) ? m.distKm.format("%.1f") + " " + L.t("km") : "--", UI.WHITE);
        y += step;
        UI.row(dc, y, L.t("Récupération"), (m.recoveryH != null) ? m.recoveryH + " " + L.t("h") : "--",
            (m.recoveryH != null && m.recoveryH > 24) ? 0xFFAA00 : UI.WHITE);
    }

    // ------------------------------------------------------------- Prières

    private function drawPrayers(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;

        UI.title(dc, h * 0.12, L.t("PRIÈRES"));
        if (pt == null) {
            UI.para(dc, L.t("Position inconnue. Fais un relevé GPS (lance une activité en extérieur) ou saisis latitude/longitude dans les réglages Connect IQ."),
                [Graphics.FONT_TINY, Graphics.FONT_XTINY], h * 0.22, h * 0.82, 14, UI.WHITE, true);
            return;
        }

        var ni = Prayer.nextIndex(pt);
        var step = UI.lh(dc) + 1;
        var y = h * 0.20;
        for (var i = 0; i < 6; i++) {
            var col = (i == ni) ? UI.GOLD : ((i == 1) ? UI.DKGRAY : UI.WHITE);
            UI.row(dc, y, ((i == ni && !L.ar()) ? "> " : "") + Prayer.name(i), Prayer.fmt(pt[i]), col);
            y += step;
        }
        var nt = Prayer.night(pt);
        y += 3;
        UI.row(dc, y, L.t("Milieu de la nuit"), Prayer.fmt(nt[0]), UI.TEAL);
        y += step;
        UI.row(dc, y, L.t("Dernier tiers"), Prayer.fmt(nt[1]), 0xAA55FF);
        if (ni >= 0) {
            UI.fit(dc, h * 0.88, Graphics.FONT_XTINY, UI.GOLD, L.t("dans ") + Prayer.fmtDur(pt[ni] - Prayer.nowHours()));
        }
    }

    // ------------------------------------------------------------- Plus de données

    private function drawMore(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var m = model;

        UI.title(dc, h * 0.12, L.t("AUTRES DONNÉES"));
        var step = UI.lh(dc) + 2;
        var y = h * 0.21;
        var vo2 = UI.str(m.vo2Run);
        if (m.vo2Bike != null) { vo2 += " / " + m.vo2Bike; }
        UI.row(dc, y, "VO2max", vo2, 0x55FF55);
        y += step;
        UI.row(dc, y, L.t("Dénivelé +"), (m.metersUp != null) ? m.metersUp.toNumber() + " " + L.t("m") : "--", UI.WHITE);
        y += step;
        UI.row(dc, y, L.t("Intensité jour"), (m.imDay != null) ? m.imDay + " " + L.t("min") : "--", UI.WHITE);
        y += step;
        UI.row(dc, y, L.t("Pas moy. 7 j"), UI.kfmt(m.steps7), UI.WHITE);
        y += step;
        UI.row(dc, y, L.t("Température"), (m.tempC != null) ? m.tempC.format("%.1f") + " °C" : "--", UI.WHITE);
        y += step;
        UI.row(dc, y, L.t("Pression"), (m.pressureHpa != null) ? m.pressureHpa + " hPa" : "--", UI.WHITE);
        y += step;
        UI.row(dc, y, L.t("Altitude"), (m.elevM != null) ? m.elevM + " " + L.t("m") : "--", UI.WHITE);

        var n = AllDataView.collect(m).size();
        UI.fit(dc, h * 0.845, Graphics.FONT_XTINY, UI.GOLD, "START : " + n + " " + L.t("valeurs"));
    }

    // ------------------------------------------------------------- Conseils

    private function drawAdviceList(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        UI.title(dc, h * 0.12, L.t("CONSEILS"));

        var list = Advice.build(model, pt, null);
        var rtl = Advice.isArabic();
        // Arabe (police Amiri, plus haute) : 3 conseils plus espacés au lieu de 4.
        var maxN = 3;
        var n = (list.size() < maxN) ? list.size() : maxN;
        var step = h * 0.18;
        var y = h * 0.30;
        for (var i = 0; i < n; i++) {
            var a = list[i];
            var hc = UI.halfChord(dc, y, dc.getFontHeight(Graphics.FONT_TINY)) - 18;
            var max = w * 0.38;
            if (hc > max) { hc = max; }
            var tf = (dc.getTextWidthInPixels(a[1], Graphics.FONT_TINY) > 2 * hc - 14) ? Graphics.FONT_XTINY : Graphics.FONT_TINY;
            // Arabe : lecture de droite à gauche, la puce passe à droite.
            var dotX = rtl ? cx + hc - 4 : cx - hc + 4;
            var tx = rtl ? cx + hc - 14 : cx - hc + 14;
            var just = rtl ? UI.RIGHT : UI.LEFT;
            dc.setColor(Advice.CAT_COLORS[a[0]], Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(dotX, y, 4);
            // Arabe : titre et catégorie en police Amiri, alignés à droite.
            var ids = rtl ? ArabicArt.ids(a[5]) : null;
            var tImg = (ids != null) ? ArabicArt.load(ids[1]) : null;
            var cImg = rtl ? ArabicArt.load(ArabicArt.cat(a[0])) : null;
            if (tImg != null) {
                dc.drawBitmap(tx - tImg.getWidth(), y - h * 0.035 - tImg.getHeight() / 2, tImg);
            } else {
                UI.text(dc, tx, y - h * 0.035, tf, UI.WHITE, UI.clip(dc, a[1], tf, 2 * hc - 14), just);
            }
            if (cImg != null) {
                dc.drawBitmap(tx - cImg.getWidth(), y + h * 0.05 - cImg.getHeight() / 2, cImg);
            } else {
                UI.text(dc, tx, y + h * 0.05, Graphics.FONT_XTINY, Advice.CAT_COLORS[a[0]], Advice.catName(a[0]), just);
            }
            y += step;
        }
        UI.fit(dc, h * 0.845, Graphics.FONT_XTINY, UI.GRAY, L.t("START : lire"));
    }
}

class MainDelegate extends WatchUi.BehaviorDelegate {
    private var _view;

    function initialize(view as MainView) {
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
        if (_view.page == 5) {
            var dv = new AllDataView(_view.model);
            WatchUi.pushView(dv, new AllDataDelegate(dv), WatchUi.SLIDE_LEFT);
            return true;
        }
        var list = Advice.build(_view.model, _view.pt, _view.focus());
        var v = new AdviceView(list);
        WatchUi.pushView(v, new AdviceDelegate(v), WatchUi.SLIDE_LEFT);
        return true;
    }
}
