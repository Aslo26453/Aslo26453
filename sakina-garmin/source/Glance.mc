import Toybox.Graphics;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.WatchUi;

// Aperçu (glance) dans la liste des widgets : énergie, stress, prochaine prière.
(:glance)
class SakinaGlanceView extends WatchUi.GlanceView {
    function initialize() {
        GlanceView.initialize();
    }

    function latest(kind as Symbol) {
        if (!(Toybox has :SensorHistory)) {
            return null;
        }
        var it = null;
        if (kind == :bb && (SensorHistory has :getBodyBatteryHistory)) {
            it = SensorHistory.getBodyBatteryHistory({ :period => 1 });
        } else if (kind == :stress && (SensorHistory has :getStressHistory)) {
            it = SensorHistory.getStressHistory({ :period => 1 });
        }
        if (it == null) {
            return null;
        }
        var s = it.next();
        return (s != null && s.data != null && s.data >= 0) ? s.data.toNumber() : null;
    }

    // Police arabe du firmware (les polices système n'ont pas les lettres arabes).
    function arFont(size, def) {
        if (Graphics has :getVectorFont) {
            try {
                var v = Graphics.getVectorFont({ :face => ["NotoNaskhArabicBold", "NotoNaskhArabicRegular"], :size => size });
                if (v != null) { return v; }
            } catch (e) {
            }
        }
        return def;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var h = dc.getHeight();
        var just = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        var bb = latest(:bb);
        var st = latest(:stress);
        var ar = Prayer.ar();
        var fx = ar ? arFont(20, Graphics.FONT_XTINY) : Graphics.FONT_XTINY;

        dc.setColor(0xFFAA00, Graphics.COLOR_TRANSPARENT);
        dc.drawText(0, h * 0.18, fx, ar ? "سكينة" : "SAKINA", just);

        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        // Largeur d'un glance ~ 200 px : police réduite et libellés courts, puis contrôle de largeur.
        var b = (bb != null) ? bb.toString() : "--";
        var t = (st != null) ? st.toString() : "--";
        var line = ar ? "طاقة " + b + "  توتر " + t : "BB " + b + "  Stress " + t;
        var font = ar ? arFont(25, Graphics.FONT_TINY) : Graphics.FONT_TINY;
        if (dc.getTextWidthInPixels(line, font) > dc.getWidth()) {
            font = fx;
        }
        dc.drawText(0, h * 0.50, font, line, just);

        var pt = Prayer.compute(Loc.get());
        var ni = Prayer.nextIndex(pt);
        if (ni >= 0) {
            dc.setColor(0x00AAAA, Graphics.COLOR_TRANSPARENT);
            dc.drawText(0, h * 0.82, fx, Prayer.name(ni) + " " + Prayer.fmt(pt[ni]), just);
        }
    }
}
