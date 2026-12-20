#!/usr/bin/env python3
"""Generates the Arabic artwork for the watch face.

Garmin's drawText does not shape Arabic, so every Arabic string is drawn here:
  * prayer names and fixed phrases -> bitmap fonts where one glyph is a whole word
    (fonts can be tinted on the watch, so they follow the colour theme);
  * azkar -> one PNG per text, plus AzkarData.mc and the English strings.

Usage: python3 tools/gen_assets.py <ReemKufi.ttf> <NotoNaskhArabic.ttf>
Needs Pillow built with libraqm. Run tools/gen_icons.js first for icons.png.
"""
import os, sys
from PIL import Image, ImageDraw, ImageFont, features

assert features.check('raqm'), 'Pillow needs libraqm for Arabic shaping'
KUFI, NASKH = sys.argv[1], sys.argv[2]
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
FONTS = os.path.join(ROOT, 'resources', 'fonts')
AZ = os.path.join(ROOT, 'resources', 'azkar')

def font(path, size, weight):
    f = ImageFont.truetype(path, size, layout_engine=ImageFont.Layout.RAQM)
    f.set_variation_by_axes([weight])
    return f

def word_image(text, f):
    l, t, r, b = f.getbbox(text, direction='rtl', language='ar')
    im = Image.new('L', (r - l + 2, b - t + 2), 0)
    ImageDraw.Draw(im).text((1 - l, 1 - t), text, font=f, fill=255, direction='rtl', language='ar')
    return im

def write_font(name, images):
    """images: list of PIL 'L' images; glyph i is mapped to chr(65 + i)."""
    h = max(i.height for i in images)
    w = sum(i.width + 1 for i in images)
    atlas = Image.new('L', (w, h), 0)
    lines, x = [], 0
    for n, im in enumerate(images):
        y = (h - im.height) // 2
        atlas.paste(im, (x, y))
        lines.append('char id=%d x=%d y=0 width=%d height=%d xoffset=0 yoffset=0 xadvance=%d page=0 chnl=15'
                     % (65 + n, x, im.width, h, im.width))
        x += im.width + 1
    atlas.save(os.path.join(FONTS, name + '.png'))
    with open(os.path.join(FONTS, name + '.fnt'), 'w') as o:
        o.write('info face="%s" size=%d bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1 outline=0\n' % (name, h))
        o.write('common lineHeight=%d base=%d scaleW=%d scaleH=%d pages=1 packed=0 alphaChnl=0 redChnl=4 greenChnl=4 blueChnl=4\n' % (h, h, w, h))
        o.write('page id=0 file="%s.png"\n' % name)
        o.write('chars count=%d\n' % len(images))
        o.write('\n'.join(lines) + '\n')

# ---- prayer names (Kufi), glyphs A..E = Fajr, Dhuhr, Asr, Maghrib, Isha
NAMES = ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء']
for size in (30, 40, 52, 76):
    f = font(KUFI, size, 500)
    write_font('ar_names_%d' % size, [word_image(n, f) for n in NAMES])

# ---- fixed phrases (Naskh). A = "it is time for the prayer of"; B = "in";
# C..F = minute(s) forms: 3-10, 11+, exactly one, exactly two
PHRASES = ['حان وقت صلاة', 'بعد', 'دقائق', 'دقيقة', 'دقيقة واحدة', 'دقيقتين']
f = font(NASKH, 28, 600)
write_font('ar_phrases', [word_image(p, f) for p in PHRASES])
# ---- content labels. A..D = zikr, ayah, dua, hadith
f = font(NASKH, 18, 600)
write_font('ar_labels', [word_image(p, f) for p in ['ذكر', 'آية', 'دعاء', 'حديث']])

# ---- icons strip -> font (A..I)
strip = Image.open(os.path.join(ROOT, 'tools', 'icons_strip.png')).convert('L')
S = strip.height
write_font('icons', [strip.crop((i * S, 0, (i + 1) * S, S)) for i in range(strip.width // S)])

# ---- azkar. type: 0 zikr, 1 ayah, 2 dua, 3 hadith
AZKAR = [
    (0, 'سبحان الله وبحمده سبحان الله العظيم', 'Glory and praise be to Allah, glory be to Allah the Almighty'),
    (0, 'لا إله إلا الله', 'There is no god but Allah'),
    (0, 'الحمد لله', 'All praise is due to Allah'),
    (0, 'الله أكبر', 'Allah is the Greatest'),
    (0, 'سبحان الله', 'Glory be to Allah'),
    (0, 'أستغفر الله وأتوب إليه', 'I seek the forgiveness of Allah and turn to Him'),
    (0, 'لا حول ولا قوة إلا بالله', 'There is no might nor power except with Allah'),
    (0, 'لا إله إلا الله وحده لا شريك له', 'There is no god but Allah alone, He has no partner'),
    (0, 'اللهم صل وسلم على نبينا محمد', 'O Allah, send prayers and peace upon our Prophet Muhammad'),
    (1, 'ألا بذكر الله تطمئن القلوب', 'Surely in the remembrance of Allah do hearts find rest (13:28)'),
    (1, 'فاذكروني أذكركم', 'So remember Me, I will remember you (2:152)'),
    (1, 'إن مع العسر يسرا', 'Indeed, with hardship comes ease (94:6)'),
    (1, 'وقل رب زدني علما', 'And say: My Lord, increase me in knowledge (20:114)'),
    (1, 'إن الله مع الصابرين', 'Indeed, Allah is with the patient (2:153)'),
    (1, 'حسبنا الله ونعم الوكيل', 'Allah is sufficient for us, and He is the best Disposer of affairs (3:173)'),
    (1, 'وما توفيقي إلا بالله', 'My success is only through Allah (11:88)'),
    (2, 'ربنا آتنا في الدنيا حسنة وفي الآخرة حسنة وقنا عذاب النار', 'Our Lord, give us good in this world and good in the Hereafter, and protect us from the Fire (2:201)'),
    (2, 'رب اشرح لي صدري ويسر لي أمري', 'My Lord, expand my chest and ease my task for me (20:25-26)'),
    (2, 'رب اغفر لي ولوالدي', 'My Lord, forgive me and my parents'),
    (2, 'اللهم إني أسألك العفو والعافية', 'O Allah, I ask You for pardon and well-being'),
    (2, 'اللهم أعني على ذكرك وشكرك وحسن عبادتك', 'O Allah, help me to remember You, thank You and worship You well'),
    (2, 'اللهم إنك عفو تحب العفو فاعف عني', 'O Allah, You are Pardoning and love to pardon, so pardon me'),
    (2, 'ربنا تقبل منا إنك أنت السميع العليم', 'Our Lord, accept from us; You are the All-Hearing, the All-Knowing (2:127)'),
    (3, 'إنما الأعمال بالنيات', 'Actions are only by intentions (Bukhari, Muslim)'),
    (3, 'الدين النصيحة', 'The religion is sincere advice (Muslim)'),
    (3, 'الكلمة الطيبة صدقة', 'A good word is charity (Bukhari, Muslim)'),
]
IVORY = (246, 235, 203)
MAXW, MAXH = 350, 142

def wrap(text, f, maxw=None):
    maxw = maxw or MAXW
    words, lines, cur = text.split(' '), [], ''
    for w in words:
        t = (cur + ' ' + w).strip()
        if f.getlength(t, direction='rtl', language='ar') <= maxw or not cur:
            cur = t
        else:
            lines.append(cur); cur = w
    lines.append(cur)
    return lines

def azkar_image(text):
    for size in (44, 40, 36, 32, 28, 25):
        f = font(NASKH, size, 700)
        lines = wrap(text, f)
        lh = int(size * 1.5)
        if len(lines) * lh <= MAXH + (lh - size) and len(lines) <= 3:
            break
    im = Image.new('RGBA', (MAXW + 10, len(lines) * lh), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for i, ln in enumerate(lines):
        w = f.getlength(ln, direction='rtl', language='ar')
        d.text(((im.width - w) / 2, i * lh + lh / 2), ln, font=f, fill=IVORY + (255,), anchor='lm', direction='rtl', language='ar')
    return im

# small version for the band at the bottom of the face: at most 2 lines, 300 px wide
BANDW = 300
def band_image(text):
    for size in (30, 28, 26, 24, 22, 20):
        f = font(NASKH, size, 700)
        lines = wrap(text, f, BANDW)
        if len(lines) <= 2:
            break
    lh = int(size * 1.45)
    im = Image.new('RGBA', (BANDW + 6, len(lines) * lh), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for i, ln in enumerate(lines):
        w = f.getlength(ln, direction='rtl', language='ar')
        d.text(((im.width - w) / 2, i * lh + lh / 2), ln, font=f, fill=IVORY + (255,), anchor='lm', direction='rtl', language='ar')
    return im

for old in os.listdir(AZ):
    os.remove(os.path.join(AZ, old))
xml = ['<drawables>']
strs = ['<strings>']
for i, (t, ar, en) in enumerate(AZKAR):
    azkar_image(ar).save(os.path.join(AZ, 'az%d.png' % i))
    xml.append('    <bitmap id="Az%d" filename="az%d.png" />' % (i, i))
    band_image(ar).save(os.path.join(AZ, 'azb%d.png' % i))
    xml.append('    <bitmap id="Azb%d" filename="azb%d.png" />' % (i, i))
    strs.append('    <string id="Az%d">%s</string>' % (i, en.replace('&', '&amp;')))
xml.append('</drawables>'); strs.append('</strings>')
open(os.path.join(AZ, 'azkar.xml'), 'w').write('\n'.join(xml) + '\n')
open(os.path.join(ROOT, 'resources', 'strings', 'azkar_strings.xml'), 'w').write('\n'.join(strs) + '\n')
with open(os.path.join(ROOT, 'source', 'AzkarData.mc'), 'w') as o:
    o.write('// Generated by tools/gen_assets.py - do not edit by hand.\n')
    o.write('import Toybox.Lang;\n\nmodule AzkarData {\n')
    o.write('    // 0 zikr, 1 ayah, 2 dua, 3 hadith\n')
    o.write('    const TYPES = [%s] as Array<Number>;\n' % ', '.join(str(a[0]) for a in AZKAR))
    o.write('    function bitmapId(i as Number) as ResourceId {\n        var ids = [%s] as Array<ResourceId>;\n        return ids[i];\n    }\n'
            % ', '.join('Rez.Drawables.Az%d' % i for i in range(len(AZKAR))))
    o.write('    function bandId(i as Number) as ResourceId {\n        var ids = [%s] as Array<ResourceId>;\n        return ids[i];\n    }\n'
            % ', '.join('Rez.Drawables.Azb%d' % i for i in range(len(AZKAR))))
    o.write('    function textId(i as Number) as ResourceId {\n        var ids = [%s] as Array<ResourceId>;\n        return ids[i];\n    }\n}\n'
            % ', '.join('Rez.Strings.Az%d' % i for i in range(len(AZKAR))))
print('ok', len(AZKAR), 'azkar')
