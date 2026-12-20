#!/usr/bin/env python3
"""Génère les images des textes arabes de Sakina avec la police Amiri.

Les polices Garmin dessinent l'arabe de façon sommaire. Ce script rend les
textes fixes (titres, hadiths, références, libellés) en images, avec la mise
en forme arabe complète (ligatures, sens droite-gauche), pour un écran rond.

    python3 tools/arabic_art.py [diamètre]   (280 par défaut : Fenix 8 51 mm)

Écrit resources/drawables/arabic/*.png, resources/drawables/arabic.xml et
source/ArabicArt.mc. Nécessite Pillow compilé avec libraqm.
"""
import math, os, re, sys
from PIL import Image, ImageDraw, ImageFont, features

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT_R = os.path.join(ROOT, "tools/fonts/Amiri-Regular.ttf")
FONT_B = os.path.join(ROOT, "tools/fonts/Amiri-Bold.ttf")
D = int(sys.argv[1]) if len(sys.argv) > 1 else 280
R = D / 2

GOLD, SUNNAH, GRAY, DKGRAY, TEAL = 0xFFAA00, 0xFFFFAA, 0xAAAAAA, 0x555555, 0x00AAAA
CAT_COLORS = [0x55AAFF, 0xFFAA55, 0xFF5555, 0x55FF55, 0xAA55FF, 0xFFAA00]
CAT_AR = ["النوم", "التوتر", "القلب", "النشاط", "الليل والصلاة", "الصحة"]
LABELS = {"advice": ("نصيحة", GRAY), "sunnah": ("من السنة", TEAL), "next": ("التالي: من السنة", DKGRAY)}

# Écran MIP 64 couleurs : chaque canal vaut 0, 85, 170 ou 255. Le texte est
# lissé sur fond noir (celui de l'application), le reste devient transparent,
# puis l'image est recadrée au plus près des lettres.
def finish(img):
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a < 64:
                px[x, y] = (0, 0, 0, 0)
            else:
                px[x, y] = tuple(min(255, int(round(c * a / 255.0 / 85.0)) * 85) for c in (r, g, b)) + (255,)
    box = img.getbbox()
    return img.crop(box) if box else img

def rgb(c):
    return ((c >> 16) & 255, (c >> 8) & 255, c & 255)

def font(size, bold):
    return ImageFont.truetype(FONT_B if bold else FONT_R, size, layout_engine=ImageFont.Layout.RAQM)

def width(f, s):
    return f.getlength(s, direction="rtl", language="ar")

def chord(y):  # demi-largeur de l'écran rond à la hauteur y
    dy = abs(y - R)
    return math.sqrt(max(0.0, R * R - dy * dy))

def wrap(text, f, y0, y1, margin, lh):
    """Coupe le texte en lignes centrées dans [y0, y1], chacune assez étroite
    pour tenir dans le cercle à sa hauteur. Renvoie None si ça ne tient pas."""
    words = text.split()
    for n_guess in range(1, 9):
        top = (y0 + y1) / 2 - n_guess * lh / 2
        if top < y0 - 0.5:
            return None
        lines, cur = [], ""
        for wd in words:
            i = len(lines)
            yt, yb = top + i * lh, top + (i + 1) * lh
            maxw = 2 * min(chord(yt), chord(yb)) - 2 * margin
            cand = (cur + " " + wd).strip()
            if cur and width(f, cand) > maxw:
                lines.append(cur)
                cur = wd
            else:
                cur = cand
        lines.append(cur)
        ok = all(width(f, l) <= 2 * min(chord(top + i * lh), chord(top + (i + 1) * lh)) - 2 * margin + 1
                 for i, l in enumerate(lines))
        if len(lines) == n_guess and ok:
            return lines
    return None

def block(text, color, y0, y1, sizes, margin, bold=False, spacing=1.0):
    """Image d'un bloc de texte pour la zone [y0, y1] (fractions de l'écran)."""
    y0, y1 = y0 * D, y1 * D
    for s in sizes:
        f = font(s, bold)
        asc, desc = f.getmetrics()
        lh = int((asc + desc) * spacing)
        lines = wrap(text, f, y0, y1, margin, lh)
        if lines:
            break
    else:
        raise SystemExit("Texte trop long pour sa zone : " + text)
    wmax = int(max(width(f, l) for l in lines)) + 4
    img = Image.new("RGBA", (wmax, lh * len(lines)), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    for i, l in enumerate(lines):
        dr.text((wmax / 2, i * lh + lh / 2), l, font=f, fill=rgb(color), anchor="mm",
                direction="rtl", language="ar")
    return finish(img)

def line(text, color, maxw, size, bold=False):
    """Une seule ligne, réduite jusqu'à tenir dans maxw pixels."""
    while size > 10:
        f = font(size, bold)
        if width(f, text) <= maxw:
            break
        size -= 1
    asc, desc = f.getmetrics()
    w, h = int(width(f, text)) + 4, asc + desc
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(img).text((w / 2, h / 2), text, font=f, fill=rgb(color), anchor="mm",
                             direction="rtl", language="ar")
    return finish(img)

def parse_ar():
    src = open(os.path.join(ROOT, "source/AdviceText.mc"), encoding="utf-8").read()
    body = src[src.index("function ar()"):src.index("function fr()")]
    out = {}
    for m in re.finditer(r':(\w+)\s*=>\s*\[(.*?)\]\s*,?\s*\n', body, re.S):
        out[m.group(1)] = re.findall(r'"((?:[^"\\]|\\.)*)"', m.group(2))
    return out

def main():
    if not features.check("raqm"):
        raise SystemExit("Pillow doit être compilé avec libraqm (mise en forme arabe).")
    outdir = os.path.join(ROOT, "resources/drawables/arabic")
    os.makedirs(outdir, exist_ok=True)
    for f in os.listdir(outdir):
        os.remove(os.path.join(outdir, f))
    images = {}

    def save(name, img):
        img.save(os.path.join(outdir, name + ".png"))
        images[name] = img

    texts = parse_ar()
    for key, (title, _health, sunnah, ref) in texts.items():
        if "{" in title + sunnah + ref:
            raise SystemExit("Valeur variable dans un texte fixe : " + key)
        save("ar_%s_t" % key, block(title, GOLD, 0.13, 0.27, range(30, 15, -1), 14, bold=True))
        save("ar_%s_l" % key, line(title, 0xFFFFFF, int(D * 0.56), 20, bold=True))
        save("ar_%s_s" % key, block(sunnah, SUNNAH, 0.35, 0.77, range(26, 13, -1), 12, spacing=0.92))
        save("ar_%s_r" % key, block(ref, GRAY, 0.78, 0.95, range(19, 11, -1), 8, bold=True, spacing=0.85))
    for i, c in enumerate(CAT_AR):
        save("ar_cat%d" % i, line(c, CAT_COLORS[i], int(D * 0.5), 15, bold=True))
    for k, (t, c) in LABELS.items():
        save("ar_lbl_%s" % k, line(t, c, int(D * 0.6), 18, bold=True))

    with open(os.path.join(ROOT, "resources/drawables/arabic.xml"), "w", encoding="utf-8") as x:
        x.write("<!-- Généré par tools/arabic_art.py : ne pas modifier à la main. -->\n<drawables>\n")
        for n in sorted(images):
            x.write('    <bitmap id="%s" filename="arabic/%s.png" dithering="none"/>\n' % (n.upper(), n))
        x.write("</drawables>\n")

    keys = sorted(texts)
    with open(os.path.join(ROOT, "source/ArabicArt.mc"), "w", encoding="utf-8") as mc:
        mc.write("""import Toybox.Lang;
import Toybox.WatchUi;

// Généré par tools/arabic_art.py : ne pas modifier à la main.
// Textes arabes fixes rendus en images avec la police Amiri (licence OFL).
module ArabicArt {
    function cat(i as Number) {
        return [%s][i];
    }

    // [titre, titre de liste, texte de la Sunnah, référence] pour un conseil.
    function ids(key as Symbol) {
%s        return null;
    }

    function label(key as Symbol) {
        if (key == :advice) { return Rez.Drawables.AR_LBL_ADVICE; }
        if (key == :sunnah) { return Rez.Drawables.AR_LBL_SUNNAH; }
        if (key == :next) { return Rez.Drawables.AR_LBL_NEXT; }
        return null;
    }

    // Charge une image ; null si elle manque, pour revenir aux polices de la montre.
    function load(id) {
        if (id == null) { return null; }
        try {
            return WatchUi.loadResource(id);
        } catch (e) {
            return null;
        }
    }
}
""" % (", ".join("Rez.Drawables.AR_CAT%d" % i for i in range(len(CAT_AR))),
       "".join("        if (key == :%s) { return [Rez.Drawables.AR_%s_T, Rez.Drawables.AR_%s_L, Rez.Drawables.AR_%s_S, Rez.Drawables.AR_%s_R]; }\n"
               % (k, k.upper(), k.upper(), k.upper(), k.upper()) for k in keys)))
    print("%d images pour un écran de %d px" % (len(images), D))

if __name__ == "__main__":
    main()
