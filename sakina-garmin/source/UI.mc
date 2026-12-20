import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;

// Helpers de dessin pour écran rond (MIP 64 couleurs et AMOLED).
module UI {
    const GOLD = 0xFFAA00;
    const TEAL = 0x00AAAA;
    const GRAY = 0xAAAAAA;
    const DKGRAY = 0x555555;
    const WHITE = 0xFFFFFF;
    const BLACK = 0x000000;
    const SUNNAH = 0xFFFFAA;
    const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    const LEFT = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
    const RIGHT = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;

    const DAYS = ["Dim", "Lun", "Mar", "Mer", "Jeu", "Ven", "Sam"];
    const MONTHS = ["janv", "févr", "mars", "avr", "mai", "juin", "juil", "août", "sept", "oct", "nov", "déc"];

    function scoreColor(v) as Number {
        if (v == null) { return GRAY; }
        if (v >= 80) { return 0x00FF55; }
        if (v >= 65) { return 0xAAFF00; }
        if (v >= 50) { return 0xFFFF00; }
        if (v >= 35) { return 0xFFAA00; }
        return 0xFF5555;
    }

    function stressLabel(v) as String {
        if (v == null) { return "--"; }
        if (v <= 25) { return L.t("Repos"); }
        if (v <= 50) { return L.t("Bas"); }
        if (v <= 75) { return L.t("Moyen"); }
        return L.t("Élevé");
    }

    function stressColor(v) as Number {
        if (v == null) { return GRAY; }
        if (v <= 25) { return 0x55AAFF; }
        if (v <= 50) { return 0xFFFF00; }
        if (v <= 75) { return 0xFFAA00; }
        return 0xFF5555;
    }

    function str(v) as String {
        return (v == null) ? "--" : v.toString();
    }

    function kfmt(v) as String {
        if (v == null) { return "--"; }
        if (v >= 10000) { return (v / 1000) + "k"; }
        if (v >= 1000) { return (v / 1000.0).format("%.1f") + "k"; }
        return v.toString();
    }

    function clock() as String {
        var ct = System.getClockTime();
        return ct.hour.format("%02d") + ":" + ct.min.format("%02d");
    }

    function dateStr() as String {
        var i = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        return DAYS[i.day_of_week - 1] + " " + i.day + " " + MONTHS[i.month - 1];
    }

    function hhmmFromSec(sec) as String {
        var m = ((sec / 60) % 1440 + 1440) % 1440;
        return (m / 60).format("%02d") + ":" + (m % 60).format("%02d");
    }

    // Demi-largeur utile de l'écran rond pour une ligne centrée en y de hauteur lh.
    function halfChord(dc as Graphics.Dc, y, lh) {
        var r = dc.getWidth() / 2.0;
        var dy = (y - dc.getHeight() / 2.0).abs() + lh / 2.0;
        var v = r * r - dy * dy;
        return (v > 0) ? Math.sqrt(v) : 0;
    }

    // Polices pour un texte arabe dynamique (valeurs du jour) : les polices système de la
    // montre n'ont pas toujours les lettres arabes. On prend la police vectorielle Noto
    // Naskh Arabic intégrée au firmware ; null si l'appareil ne la propose pas.
    function arabicFonts() {
        if (!(Graphics has :getVectorFont)) {
            return null;
        }
        var out = [];
        var sizes = [30, 26, 22];
        for (var i = 0; i < sizes.size(); i++) {
            var f = null;
            try {
                f = Graphics.getVectorFont({ :face => ["NotoNaskhArabicBold", "NotoNaskhArabicRegular"], :size => sizes[i] });
            } catch (e) {
                f = null;
            }
            if (f != null) {
                out.add(f);
            }
        }
        return (out.size() > 0) ? out : null;
    }

    function prep(dc as Graphics.Dc) as Void {
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        dc.setColor(WHITE, BLACK);
        dc.clear();
    }

    function title(dc as Graphics.Dc, y, text as String) as Void {
        fit(dc, y, Graphics.FONT_SMALL, GOLD, text);
    }

    // Raccourcit s (avec ".") jusqu'à ce qu'il tienne dans maxW pixels.
    function clip(dc as Graphics.Dc, s as String, font, maxW) as String {
        font = f(font);
        if (dc.getTextWidthInPixels(s, font) <= maxW) {
            return s;
        }
        while (s.length() > 2 && dc.getTextWidthInPixels(s + ".", font) > maxW) {
            s = s.substring(0, s.length() - 1);
        }
        return s + ".";
    }

    // Texte centré sur une ligne qui ne dépasse jamais du cercle :
    // passe en FONT_XTINY si besoin, puis raccourcit.
    function fit(dc as Graphics.Dc, y, font, color, s as String) as Void {
        var avail = 2 * (halfChord(dc, y, dc.getFontHeight(f(font))) - 6);
        if (dc.getTextWidthInPixels(s, f(font)) > avail && font != Graphics.FONT_XTINY) {
            font = Graphics.FONT_XTINY;
            avail = 2 * (halfChord(dc, y, dc.getFontHeight(f(font))) - 6);
        }
        text(dc, dc.getWidth() / 2, y, font, color, clip(dc, s, font, avail), CENTER);
    }

    function text(dc as Graphics.Dc, x, y, font, color, s, just) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, f(font), s, just);
    }

    // Interface en arabe : les polices système n'ont pas les lettres arabes, on les
    // remplace par la police vectorielle Noto Naskh Arabic du firmware (même rôle, taille proche).
    var _vx = null;
    var _vt = null;
    var _vs = null;
    var _vReady = false;

    function vec(size) {
        if (!(Graphics has :getVectorFont)) { return null; }
        try {
            return Graphics.getVectorFont({ :face => ["NotoNaskhArabicBold", "NotoNaskhArabicRegular"], :size => size });
        } catch (e) {
            return null;
        }
    }

    function f(font) {
        if (!L.ar()) { return font; }
        if (!_vReady) {
            _vReady = true;
            // Tailles pensées pour l'écran 280 px, mises à l'échelle des autres écrans.
            var k = System.getDeviceSettings().screenWidth / 280.0;
            _vx = vec((30 * k).toNumber());
            _vt = vec((34 * k).toNumber());
            _vs = vec((38 * k).toNumber());
        }
        var v = null;
        if (font == Graphics.FONT_XTINY) { v = _vx; }
        else if (font == Graphics.FONT_TINY) { v = _vt; }
        else if (font == Graphics.FONT_SMALL) { v = _vs; }
        return (v != null) ? v : font;
    }

    // Hauteur d'une ligne de liste (police XTINY ou son équivalent arabe).
    // Police des lignes de données : FONT_TINY, lisible sur la montre.
    const ROWF = Graphics.FONT_TINY;

    // Hauteur d'une ligne de données. La police arabe a de grandes marges haut/bas :
    // on resserre un peu les lignes.
    function lh(dc as Graphics.Dc) {
        var hgt = dc.getFontHeight(f(ROWF));
        return L.ar() ? (hgt * 0.80).toNumber() : hgt - 2;
    }

    // Dessine les lignes [libellé, valeur, couleur] de yTop à yBottom ; s'arrête à la
    // dernière qui tient (les plus importantes en premier). Retourne le nombre dessiné.
    function rows(dc as Graphics.Dc, yTop, yBottom, items as Array) {
        var step = lh(dc);
        var y = yTop + step / 2;
        var n = 0;
        for (var i = 0; i < items.size(); i++) {
            if (y + step / 2 > yBottom) { break; }
            row(dc, y, items[i][0], items[i][1], items[i][2]);
            y += step;
            n += 1;
        }
        return n;
    }

    // Anneau de progression (pct 0..1) démarrant à midi, sens horaire.
    function ring(dc as Graphics.Dc, cx, cy, r, pen, pct, color) as Void {
        dc.setPenWidth(pen);
        dc.setColor(0x333333, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(cx, cy, r);
        if (pct != null && pct > 0) {
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            if (pct >= 0.995) {
                dc.drawCircle(cx, cy, r);
            } else {
                var end = 90 - (360 * pct).toNumber();
                if (end < 0) { end += 360; }
                dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, 90, end);
            }
        }
        dc.setPenWidth(1);
    }

    // Barre horizontale arrondie.
    function bar(dc as Graphics.Dc, cx, y, w, h, pct, color) as Void {
        var x = cx - w / 2;
        dc.setColor(0x333333, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x, y - h / 2, w, h, h / 2);
        if (pct != null && pct > 0) {
            var fw = (w * ((pct > 1) ? 1 : pct)).toNumber();
            if (fw < h) { fw = h; }
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(x, y - h / 2, fw, h, h / 2);
        }
    }

    // Ligne "libellé ........ valeur" adaptée à la courbure de l'écran.
    function row(dc as Graphics.Dc, y, label as String, value as String, color) as Void {
        var font = ROWF;
        var cx = dc.getWidth() / 2;
        var hc = halfChord(dc, y, dc.getFontHeight(f(font))) - 16;
        var max = dc.getWidth() * 0.40;
        if (hc > max) { hc = max; }
        // Tronque le libellé s'il chevauche la valeur.
        value = clip(dc, value, font, hc * 1.2);
        var room = 2 * hc - dc.getTextWidthInPixels(value, f(font)) - 8;
        label = clip(dc, label, font, room);
        if (L.ar()) {
            // Lecture de droite à gauche : libellé à droite, valeur à gauche.
            text(dc, cx + hc, y, font, GRAY, label, RIGHT);
            text(dc, cx - hc, y, font, color, value, LEFT);
        } else {
            text(dc, cx - hc, y, font, GRAY, label, LEFT);
            text(dc, cx + hc, y, font, color, value, RIGHT);
        }
    }

    // Points de pagination sur le bord droit.
    function dots(dc as Graphics.Dc, n, idx) as Void {
        var x = dc.getWidth() - 9;
        var gap = 9;
        var y0 = dc.getHeight() / 2 - (n - 1) * gap / 2;
        for (var i = 0; i < n; i++) {
            if (i == idx) {
                dc.setColor(GOLD, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x, y0 + i * gap, 3);
            } else {
                dc.setColor(DKGRAY, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x, y0 + i * gap, 2);
            }
        }
    }

    // --------------------------------------------------------------- texte

    function split(s as String) as Array {
        var out = [];
        var idx = s.find(" ");
        while (idx != null) {
            if (idx > 0) {
                out.add(s.substring(0, idx));
            }
            s = s.substring(idx + 1, s.length());
            idx = s.find(" ");
        }
        if (s.length() > 0) {
            out.add(s);
        }
        return out;
    }

    // Découpe le texte en lignes qui suivent le bord rond entre yTop et yBottom.
    // Retourne null si ça déborde (sauf si truncate = true : ajoute "...").
    function wrap(dc as Graphics.Dc, s as String, font, yTop, yBottom, margin, truncate as Boolean) {
        var words = split(s);
        font = f(font);
        var lh = dc.getFontHeight(font);
        var maxLines = ((yBottom - yTop) / lh).toNumber();
        if (maxLines < 1) { maxLines = 1; }
        var lines = [];
        var cur = "";
        var i = 0;
        while (i < words.size()) {
            if (lines.size() >= maxLines) {
                if (!truncate) { return null; }
                var last = lines[maxLines - 1];
                lines[maxLines - 1] = last.substring(0, (last.length() > 3) ? last.length() - 3 : 0) + "...";
                return lines;
            }
            var yc = yTop + lines.size() * lh + lh / 2;
            var avail = 2 * (halfChord(dc, yc, lh) - margin);
            var test = (cur.length() == 0) ? words[i] : cur + " " + words[i];
            if (cur.length() == 0 || dc.getTextWidthInPixels(test, font) <= avail) {
                cur = test;
                i += 1;
            } else {
                lines.add(cur);
                cur = "";
            }
        }
        if (cur.length() > 0) {
            if (lines.size() >= maxLines) {
                if (!truncate) { return null; }
                lines[maxLines - 1] = lines[maxLines - 1] + "...";
            } else {
                lines.add(cur);
            }
        }
        return lines;
    }

    // Essaie chaque police (de la plus grande à la plus petite) et dessine le texte centré.
    // Retourne le y du bas du bloc dessiné.
    function para(dc as Graphics.Dc, s as String, fonts as Array, yTop, yBottom, margin, color, vcenter as Boolean) {
        var font = fonts[fonts.size() - 1];
        var lines = null;
        for (var f = 0; f < fonts.size(); f++) {
            lines = wrap(dc, s, fonts[f], yTop, yBottom, margin, false);
            if (lines != null) {
                font = fonts[f];
                break;
            }
        }
        if (lines == null) {
            lines = wrap(dc, s, font, yTop, yBottom, margin, true);
        }
        var lh = dc.getFontHeight(f(font));
        var y = yTop;
        if (vcenter) {
            y = yTop + ((yBottom - yTop) - lines.size() * lh) / 2;
        }
        for (var i = 0; i < lines.size(); i++) {
            text(dc, dc.getWidth() / 2, y + lh / 2, font, color, lines[i], CENTER);
            y += lh;
        }
        return y;
    }
}
