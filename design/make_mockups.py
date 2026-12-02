#!/usr/bin/env python3
"""Design mockups for AIO Myanmar Calendar — rendered from the REAL design
tokens in lib/themes/app_themes.dart (exact hex colours) and the REAL
Padauk fonts, with Myanmar dates anchored to the verified engine result
(2026-12-02 = 1388 Tazaungmon waning 8). These are preview images for the
design gate; the real Flutter screens live in lib/screens/ and golden
screenshots are produced by test/design_preview_test.dart once the SDK lands.
"""
import os
import re
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.expanduser('~/workspace/aio-myanmar-calendar')
OUT = os.path.join(ROOT, 'design')
os.makedirs(OUT, exist_ok=True)
REG = os.path.join(ROOT, 'assets/fonts/Padauk-Regular.ttf')
DEJAVU = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
BOLD = os.path.join(ROOT, 'assets/fonts/Padauk-Bold.ttf')

W, H = 780, 1688
NAV_H = 120

THEMES = {
    'gold': dict(bg=(13, 13, 13), surface=(18, 18, 18), card=(30, 30, 30),
                 primary=(212, 175, 55), accent=(201, 162, 39),
                 text=(245, 239, 224), muted=(180, 170, 150),
                 sabbath=(232, 199, 102), holiday=(229, 115, 115),
                 today=(212, 175, 55), name='AIO Gold — ရွှေရောင်'),
    'jade': dict(bg=(244, 251, 247), surface=(255, 255, 255), card=(235, 245, 238),
                 primary=(0, 168, 107), accent=(46, 204, 113),
                 text=(16, 40, 30), muted=(90, 110, 100),
                 sabbath=(30, 132, 73), holiday=(192, 57, 43),
                 today=(0, 168, 107), name='Jade — ကျောက်စိမ်း'),
    'thadingyut': dict(bg=(18, 10, 26), surface=(29, 18, 38), card=(45, 30, 58),
                 primary=(255, 140, 0), accent=(255, 193, 7),
                 text=(255, 241, 214), muted=(200, 180, 200),
                 sabbath=(255, 183, 77), holiday=(255, 82, 82),
                 today=(255, 193, 7), name='Thadingyut — သီတင်းကျွတ်'),
    # DEFAULT theme (Alexander, 2026-12-02). Light frosted glass: pale
    # blue-grey background, translucent white cards, gold accent.
    'soft_glass': dict(bg=(233, 237, 243), surface=(255, 255, 255), card=(255, 255, 255),
                 primary=(201, 162, 39), accent=(212, 175, 55),
                 text=(27, 36, 48), muted=(74, 85, 104),
                 sabbath=(138, 109, 27), holiday=(211, 47, 47),
                 today=(201, 162, 39), name='Soft Glass — မှန်သား'),
}

def font(size, bold=False):
    return ImageFont.truetype(BOLD if bold else REG, size)

def sfont(size, bold=False):
    return ImageFont.truetype(DEJAVU, size)

def txt(d, xy, s, size, color, bold=False, anchor='la'):
    d.text(xy, s, font=font(size, bold), fill=color, anchor=anchor)

def rrect(d, box, radius, fill=None, outline=None, width=1):
    d.rounded_rectangle(box, radius=radius, fill=fill, outline=outline, width=width)

def base(theme):
    img = Image.new('RGB', (W, H), theme['bg'])
    return img, ImageDraw.Draw(img)

def status_bar(d, theme):
    txt(d, (36, 18), '9:41', 28, theme['text'], bold=True)
    txt(d, (W - 36, 18), '5G', 28, theme['text'], anchor='ra')

def app_bar(d, theme, title):
    txt(d, (36, 78), title, 40, theme['text'], bold=True)
    rrect(d, [W - 150, 78, W - 36, 132], 27, outline=theme['accent'], width=3)
    txt(d, (W - 93, 88), 'ဒီနေ့', 24, theme['accent'], anchor='ma')

def bottom_nav(d, theme, active=0):
    y0 = H - NAV_H
    d.rectangle([0, y0, W, H], fill=theme['surface'])
    d.line([0, y0, W, y0], fill=theme['accent'], width=2)
    labels = ['ပြက္ခဒိန်', 'ပိတ်ရက်', 'အဖြစ်အပျက်', 'စတူဒီယို', 'ပြောင်းလဲ', 'ဆက်တင်']
    icons = ['▦', '✦', '✎', '◐', '⇄', '⚙']
    for i, (ic, lb) in enumerate(zip(icons, labels)):
        x = W * (i + 0.5) / 6
        c = theme['accent'] if i == active else theme['muted']
        d.text((x, y0 + 14), ic, font=sfont(34), fill=c, anchor='ma')
        txt(d, (x, y0 + 62), lb, 22, c, anchor='ma')

def promo_banner(d, theme, y):
    rrect(d, [24, y, W - 24, y + 108], 16, fill=theme['surface'],
          outline=theme['accent'], width=2)
    rrect(d, [44, y + 28, 124, y + 68], 8, fill=theme['accent'])
    txt(d, (84, y + 30), 'AIO', 26, (0, 0, 0), bold=True, anchor='ma')
    txt(d, (144, y + 16), 'AIO HUB PSM VPN', 28, theme['text'], bold=True)
    txt(d, (144, y + 52), 'မြန်နှုန်းမြင့် VPN — လုံခြုံစိတ်ချစွာ သုံးပါ', 24,
        theme['muted'])
    d.text((W - 60, y + 30), '×', font=sfont(32), fill=theme['muted'], anchor='ma')
    # dots
    for i in range(5):
        x = 400 + i * 22
        d.ellipse([x, y + 88, x + 10, y + 98],
                  fill=theme['accent'] if i == 0 else theme['muted'])

# --- Myanmar dates for Dec 2026, anchored: Dec 2 = Tazaungmon day 23 (waning 8)
def myanmar_day(dec_day):
    if dec_day <= 9:
        day = 21 + dec_day  # Tazaungmon 22..30
        month = 'တန်ဆောင်မုန်း'
    else:
        day = dec_day - 9   # Natdaw 1..22
        month = 'နတ်တော်'
    phase = 'လဆန်း' if day <= 15 else 'လဆုတ်'
    num = day if day <= 15 else day - 15
    return day, month, phase, num

def month_grid(d, theme, y0, year=2026, month=12):
    # Dec 2026: Dec 1 = Tuesday. Week header Mon..Sun.
    days_my = ['လာ', 'ဂါ', 'ဟူး', 'တေး', 'ကြာ', 'နေ', 'နွေ']
    cw = (W - 48) // 7
    for i, nm in enumerate(days_my):
        txt(d, (24 + cw * i + cw // 2, y0), nm, 22, theme['accent'],
            bold=True, anchor='ma')
    y = y0 + 44
    # first row starts at col 1 (Tue)
    cells = [None] * 1 + list(range(1, 32))
    row = 0
    for idx, dec_day in enumerate(cells):
        col = idx % 7
        if idx and col == 0:
            row += 1
        if dec_day is None:
            continue
        x0 = 24 + col * cw
        y1 = y + row * 104
        mday, _m, phase, num = myanmar_day(dec_day)
        is_today = dec_day == 2
        is_sabbath = dec_day in (2, 9, 17, 24)
        is_holiday = dec_day == 25
        if is_today:
            rrect(d, [x0 + 4, y1, x0 + cw - 4, y1 + 96], 14,
                  outline=theme['today'], width=3)
        elif is_sabbath:
            pass  # Sabbath shown by gold dot only (no box)
        txt(d, (x0 + cw // 2, y1 + 6), str(dec_day), 30,
            theme['text'] if not is_holiday else theme['holiday'],
            bold=is_today, anchor='ma')
        txt(d, (x0 + cw // 2, y1 + 46), str(num), 22,
            theme['holiday'] if is_holiday else theme['muted'], anchor='ma')
        # moon dot
        if dec_day in (9, 24):
            d.ellipse([x0 + cw // 2 - 9, y1 + 70, x0 + cw // 2 + 9, y1 + 88],
                      outline=theme['accent'], width=3)
        elif is_sabbath:
            d.ellipse([x0 + cw // 2 - 5, y1 + 76, x0 + cw // 2 + 5, y1 + 86],
                      fill=theme['sabbath'])
        if is_holiday:
            d.ellipse([x0 + cw // 2 - 5, y1 + 76, x0 + cw // 2 + 5, y1 + 86],
                      fill=theme['holiday'])

def home(theme_key, fname):
    t = THEMES[theme_key]
    img, d = base(t)
    status_bar(d, t)
    app_bar(d, t, 'AIO မြန်မာ ပြက္ခဒိန်')
    # today hero
    rrect(d, [24, 160, W - 24, 380], 24, fill=t['primary'])
    txt(d, (56, 184), 'ဒီနေ့ — ဗုဒ္ဓဟူးနေ့', 28, (20, 20, 20), bold=True)
    # Live clock (HH:MM:SS, Myanmar time) — ticks every second in the app.
    txt(d, (W - 56, 184), '18:13:22', 28, (40, 40, 40), bold=True, anchor='ra')
    txt(d, (56, 228), '၁၃၈၈ တန်ဆောင်မုန်း လဆုတ် ၈ ရက်', 38, (0, 0, 0), bold=True)
    txt(d, (56, 284), '2 ဒီဇင်ဘာ 2026  |  ဥပုသ် နေ့', 28, (40, 40, 40))
    txt(d, (56, 330), 'လပြည့်နေ့အထိ ၂၁ ရက် လိုပါသေးတယ်', 24, (60, 60, 60))
    txt(d, (56, 400), '2026 — ဒီဇင်ဘာ', 34, t['text'], bold=True)
    txt(d, (W - 56, 400), '<  >', 34, t['accent'], anchor='ra')
    month_grid(d, t, 460)
    # legend
    y = 460 + 5 * 104 + 56
    for j, (col, lb) in enumerate([(t['sabbath'], 'ဥပုသ်'), (t['holiday'], 'ပိတ်ရက်'), (t['accent'], 'အဖြစ်အပျက်')]):
        lx = 36 + j * 200
        d.ellipse([lx, y + 8, lx + 14, y + 22], fill=col)
        txt(d, (lx + 24, y), lb, 24, t['muted'])
    promo_banner(d, t, H - NAV_H - 128)
    bottom_nav(d, t, 0)
    img.save(os.path.join(OUT, fname))
    print('wrote', fname)

def day_detail():
    t = THEMES['gold']
    img, d = base(t)
    status_bar(d, t)
    txt(d, (36, 78), '<  နေ့အသေးစိတ်', 36, t['text'], bold=True)
    y = 160
    def card(title, lines, y):
        h = 64 + len(lines) * 52
        rrect(d, [24, y, W - 24, y + h], 20, fill=t['surface'])
        txt(d, (56, y + 18), title, 30, t['accent'], bold=True)
        for i, (k, v) in enumerate(lines):
            txt(d, (56, y + 66 + i * 52), k, 28, t['muted'])
            txt(d, (W - 56, y + 66 + i * 52), v, 28, t['text'], bold=True, anchor='ra')
        return y + h + 24
    y = card('မြန်မာရက်', [('မြန်မာနှစ်', '၁၃၈၈'), ('မြန်မာလ', 'တန်ဆောင်မုန်း'),
                            ('ရက်', 'လဆုတ် ၈ ရက်'), ('သာသနာနှစ်', '၂၅၇၀')], y)
    y = card('လ နှင့် နက္ခတ်', [('လအခြေအနေ', 'လဆုတ်'), ('နောက်လပြည့်', '၂၄/၁၂/၂၀၂၆'),
                                ('နောက်လကွယ်', '၉/၁၂/၂၀၂၆'), ('နောက်ဥပုသ်', '၉/၁၂/၂၀၂၆')], y)
    rrect(d, [24, y, W - 24, y + 120], 20, fill=t['surface'],
          outline=t['accent'], width=2)
    txt(d, (56, y + 20), 'နဂါးခေါင်း လှည့်ရာ: အရှေ့တောင်', 28, t['text'], bold=True)
    txt(d, (56, y + 66), 'ရက်ရာဇာ  |  ပြဿဒါး  |  ဘင်္ဂဖွား  |  လူနက္ခတ်', 24, t['muted'])
    y += 144
    rrect(d, [24, y, W - 24, y + 110], 20, fill=t['surface'])
    txt(d, (56, y + 18), 'ဒီနေ့ရဲ့ အဖြစ်အပျက်များ', 30, t['accent'], bold=True)
    txt(d, (56, y + 60), 'အဖြစ်အပျက် မရှိပါ', 26, t['muted'])
    bottom_nav(d, t, 0)
    img.save(os.path.join(OUT, 'day_detail.png'))
    print('wrote day_detail.png')

def _circle_day(sub):
    """Day number for the gold circle, matching the real Flutter app
    (HolidaysScreen shows next.day). '13–16/4/2027' -> '13'; a full-moon
    row ('မြန်မာလ ၇ လပြည့်') is day 15; a row with no date -> '—'."""
    m = re.match(r'\s*(\d+)\s*[–\-/]', sub)
    if m:
        return m.group(1)
    if 'လပြည့်' in sub:
        return '15'
    return '—'


def list_screen(fname, title, rows, active):
    t = THEMES['gold']
    img, d = base(t)
    status_bar(d, t)
    app_bar(d, t, title)
    y = 170
    for head, sub, tag in rows:
        rrect(d, [24, y, W - 24, y + 108], 18, fill=t['surface'])
        d.ellipse([48, y + 24, 108, y + 84], fill=t['accent'])
        txt(d, (78, y + 30), _circle_day(sub), 24, (0, 0, 0), bold=True, anchor='ma')
        txt(d, (130, y + 18), head, 28, t['text'], bold=True)
        txt(d, (130, y + 58), sub, 24, t['muted'])
        if tag:
            txt(d, (W - 48, y + 36), tag, 22, t['accent'], anchor='ra')
        y += 124
        if y > H - 260:
            break
    bottom_nav(d, t, active)
    img.save(os.path.join(OUT, fname))
    print('wrote', fname)

def converter():
    t = THEMES['gold']
    img, d = base(t)
    status_bar(d, t)
    app_bar(d, t, 'ရက်ပြောင်းလဲခြင်း')
    y = 170
    def section(title, y):
        txt(d, (36, y), title, 30, t['accent'], bold=True)
        return y + 52
    y = section('အင်္ဂလိပ် → မြန်မာ', y)
    rrect(d, [24, y, W - 24, y + 150], 18, fill=t['surface'])
    txt(d, (56, y + 20), '2 ဒီဇင်ဘာ 2026', 30, t['text'], bold=True)
    txt(d, (56, y + 76), '→  ၁၃၈၈ တန်ဆောင်မုန်း လဆုတ် ၈ ရက်', 30, t['primary'], bold=True)
    y += 174
    y = section('မြန်မာ → အင်္ဂလိပ်', y)
    rrect(d, [24, y, W - 24, y + 150], 18, fill=t['surface'])
    txt(d, (56, y + 20), '၁၃၈၈  |  တန်ဆောင်မုန်း  |  လဆုတ် ၈', 30, t['text'], bold=True)
    txt(d, (56, y + 76), '→  2 December 2026', 30, t['primary'], bold=True)
    y += 174
    y = section('ရက်အကွာအဝေး', y)
    rrect(d, [24, y, W - 24, y + 110], 18, fill=t['surface'])
    txt(d, (56, y + 30), '2/12/2026 မှ 1/1/2027 အထိ  30 ရက်', 28, t['text'])
    y += 134
    y = section('လပြည့် ရှာဖွေရန်', y)
    rrect(d, [24, y, W - 24, y + 110], 18, fill=t['accent'])
    txt(d, (W // 2, y + 30), 'နောက်လပြည့်နေ့ ရှာမည်', 30, (0, 0, 0), bold=True, anchor='ma')
    bottom_nav(d, t, 4)
    img.save(os.path.join(OUT, 'converter.png'))
    print('wrote converter.png')

def studio():
    t = THEMES['gold']
    img, d = base(t)
    status_bar(d, t)
    app_bar(d, t, 'Calendar Studio')
    txt(d, (36, 168), 'Template ရွေးပါ', 30, t['text'], bold=True)
    templates = [('ရွှေရောင်', (212, 175, 55)), ('စေတီတော်', (184, 134, 11)),
                 ('သင်္ကြန်', (0, 172, 193)), ('သီတင်းကျွတ်', (255, 140, 0))]
    x = 24
    for name, col in templates:
        rrect(d, [x, 220, x + 168, 380], 16, fill=t['surface'],
              outline=t['accent'] if name == 'ရွှေရောင်' else None, width=3)
        d.rectangle([x + 12, 232, x + 156, 300], fill=col)
        txt(d, (x + 84, 316), name, 24, t['text'], bold=True, anchor='ma')
        x += 184
    rrect(d, [24, 410, W - 24, 1150], 24, fill=(245, 239, 224))
    txt(d, (W // 2, 440), 'AIO Myanmar Calendar', 34, (30, 30, 30), bold=True, anchor='ma')
    txt(d, (W // 2, 492), '2026  |  ဒီဇင်ဘာ', 26, (100, 100, 100), anchor='ma')
    # mini grid inside preview
    for r in range(5):
        for c in range(7):
            x0, y0 = 70 + c * 96, 560 + r * 104
            d.rectangle([x0, y0, x0 + 80, y0 + 88], outline=(200, 190, 170), width=2)
            n = r * 7 + c - 1
            if 1 <= n <= 31:
                txt(d, (x0 + 40, y0 + 8), str(n), 26, (30, 30, 30), bold=True, anchor='ma')
    txt(d, (W // 2, 1108), 'Made by AIO HUB PSM', 22, (201, 162, 39), anchor='ma')
    rrect(d, [24, 1180, W - 24, 1290], 16, fill=t['accent'])
    txt(d, (W // 2, 1210), '⬇  PDF ထုတ်မည်', 30, (0, 0, 0), bold=True, anchor='ma')
    rrect(d, [24, 1310, W - 24, 1420], 16, fill=t['surface'])
    txt(d, (W // 2, 1340), '🖼  PNG / JPEG ထုတ်မည်', 30, t['text'], bold=True, anchor='ma')
    bottom_nav(d, t, 3)
    img.save(os.path.join(OUT, 'studio.png'))
    print('wrote studio.png')

def settings_about():
    # Default theme is Soft Glass now; the mockup shows it selected first.
    t = THEMES['soft_glass']
    img, d = base(t)
    status_bar(d, t)
    app_bar(d, t, 'ဆက်တင်')
    y = 170
    txt(d, (36, y), 'Theme', 28, t['accent'], bold=True)
    y += 50
    chips = ['မှန်သား', 'ရွှေရောင်', 'ကျောက်စိမ်း', 'သီတင်းကျွတ်', 'သင်္ကြန်']
    x = 36
    for c in chips:
        wch = 30 + len(c) * 22
        rrect(d, [x, y, x + wch, y + 56], 28,
              fill=t['accent'] if c == 'မှန်သား' else t['surface'],
              outline=t['accent'] if c != 'ရွှေရောင်' else None, width=2)
        txt(d, (x + wch // 2, y + 12), c, 24,
            (0, 0, 0) if c == 'ရွှေရောင်' else t['text'], bold=True, anchor='ma')
        x += wch + 14
        if x > W - 160:
            break
    y += 90
    rows = [('အမှောင် ပုံစံ', 'ON'), ('App ဘာသာစကား', 'မြန်မာ'),
            ('ပြက္ခဒိန် ဘာသာစကား', 'မြန်မာ'), ('အပတ် အစနေ့', 'တနင်္လာ'),
            ('သတိပေးချက်များ', 'ON'), ('Update စစ်ဆေးရန်', 'v1.0.0')]
    for k, v in rows:
        rrect(d, [24, y, W - 24, y + 84], 16, fill=t['surface'])
        txt(d, (56, y + 24), k, 28, t['text'])
        txt(d, (W - 56, y + 24), v, 28, t['accent'], bold=True, anchor='ra')
        y += 100
    # Font size — slider + presets + live preview (matches SettingsScreen).
    txt(d, (36, y + 10), 'စာလုံးအရွယ်အစား', 28, t['accent'], bold=True)
    txt(d, (W - 36, y + 10), '100%', 28, t['text'], bold=True, anchor='ra')
    y += 62
    d.rounded_rectangle([36, y + 16, W - 36, y + 24], radius=4, fill=(60, 60, 60))
    d.rounded_rectangle([36, y + 16, 36 + int((W - 72) * 0.33), y + 24],
                        radius=4, fill=t['accent'])
    d.ellipse([36 + int((W - 72) * 0.33) - 14, y + 2,
               36 + int((W - 72) * 0.33) + 14, y + 30], fill=t['accent'])
    y += 56
    x = 36
    for c, sel in [('သေး', False), ('ပုံမှန်', True), ('ကြီး', False), ('အကြီးဆုံး', False)]:
        wch = 30 + len(c) * 22
        rrect(d, [x, y, x + wch, y + 56], 28,
              fill=t['accent'] if sel else t['surface'],
              outline=t['accent'] if not sel else None, width=2)
        txt(d, (x + wch // 2, y + 12), c, 24,
            (0, 0, 0) if sel else t['text'], bold=True, anchor='ma')
        x += wch + 14
    y += 80
    rrect(d, [24, y, W - 24, y + 130], 16, fill=t['surface'])
    txt(d, (56, y + 16), 'ပြင်ဆင်နေပါတယ် | ကြည့်ရှုပါ', 28, t['text'], bold=True)
    txt(d, (56, y + 64), '၁၃၈၈ တန်ဆောင်မုန်း လဆုတ် ၈ ရက်', 26, t['muted'])
    y += 160
    txt(d, (36, y + 10), 'AIO Myanmar Calendar v1.0.0+1', 24, t['muted'])
    txt(d, (36, y + 48), 'Made by AIO HUB PSM', 24, t['accent'], bold=True)
    txt(d, (36, y + 86), 'Developer By Thant Zin Myo', 24, t['muted'])
    bottom_nav(d, t, 5)
    img.save(os.path.join(OUT, 'settings.png'))
    print('wrote settings.png')

    # About
    img, d = base(t)
    status_bar(d, t)
    txt(d, (36, 78), '<  About', 36, t['text'], bold=True)
    icon = Image.open(os.path.join(ROOT, 'assets/icon/icon-1024.png')).resize((220, 220))
    img.paste(icon, (W // 2 - 110, 170))
    txt(d, (W // 2, 420), 'AIO Myanmar Calendar', 36, t['text'], bold=True, anchor='ma')
    txt(d, (W // 2, 470), 'Version 1.0.0+1', 26, t['muted'], anchor='ma')
    txt(d, (W // 2, 540), 'AIO HUB PSM', 34, t['primary'], bold=True, anchor='ma')
    txt(d, (W // 2, 590), 'Premium Service Myanmar', 28, t['text'], anchor='ma')
    txt(d, (W // 2, 640), 'ALL-IN-ONE | CONNECTED | PREMIUM', 22, t['muted'], anchor='ma')
    txt(d, (W // 2, 682), 'Developer By Thant Zin Myo', 28, t['text'], bold=True, anchor='ma')
    txt(d, (W // 2, 720), 'Products by AIO HUB PSM', 26, t['accent'], anchor='ma')
    y = 770
    for label, handle in [('Telegram Channel', '@aiohubpsmshop'),
                          ('Admin', '@DoubleT2245'),
                          ('Support Group', '@aiohubsupport')]:
        rrect(d, [24, y, W - 24, y + 96], 16, fill=t['surface'])
        txt(d, (56, y + 16), label, 28, t['text'], bold=True)
        txt(d, (56, y + 54), handle, 26, t['accent'])
        y += 116
    txt(d, (W // 2, y + 30), 'Made by AIO HUB PSM', 28, t['text'], bold=True, anchor='ma')
    bottom_nav(d, t, 5)
    img.save(os.path.join(OUT, 'about.png'))
    print('wrote about.png')

def views():
    """Views hub (Soft Glass default): Week, Myanmar Month, Agenda,
    Day View, Merit diary, Notes; Explore: Holidays, Good days.
    Counts are the real computed values (18 public holidays; 7 yatyaza
    days in the next 30 days from 2026-12-02)."""
    t = THEMES['soft_glass']
    img, d = base(t)
    status_bar(d, t)
    app_bar(d, t, 'ရှုထောင့်များ')
    y = 170
    txt(d, (36, y), 'Views', 30, t['text'], bold=True)
    y += 56
    rows = [
        ('▦', 'အပတ်စဉ်', '၇ ရက် — မြန်မာရက် နှင့် လအခြေအနေ'),
        ('▣', 'မြန်မာလ', 'လဆန်း နှင့် လဆုတ် အလိုက်'),
        ('☰', 'Agenda', 'လာမည့် ရက် ၃၀ — ပိတ်ရက်၊ ဥပုသ်'),
        ('▢', 'နေ့အလိုက် ကြည့်ရန်', 'ရက်ရွေးပြီး နေ့အသေးစိတ် ကြည့်ရန်'),
        ('♥', 'ကုသိုလ် မှတ်တမ်း', 'လှူဒါန်းမှု၊ သီလ၊ တရားထိုင်မှတ်တမ်း'),
        ('✎', 'မှတ်စုများ', 'နေ့စွဲ အလိုက် မှတ်စုများ'),
    ]
    for ic, head, sub in rows:
        rrect(d, [24, y, W - 24, y + 108], 22, fill=t['surface'],
              outline=t['accent'], width=2)
        d.ellipse([48, y + 24, 108, y + 84], fill=t['accent'])
        d.text((78, y + 28), ic, font=sfont(30), fill=(0, 0, 0), anchor='ma')
        txt(d, (130, y + 18), head, 28, t['text'], bold=True)
        txt(d, (130, y + 58), sub, 24, t['muted'])
        d.text((W - 48, y + 30), '›', font=sfont(40), fill=t['muted'], anchor='ra')
        y += 124
        if y > H - 420:
            break
    txt(d, (36, y + 6), 'Explore', 30, t['text'], bold=True)
    y += 62
    for ic, head, sub in [
        ('✦', 'ပိတ်ရက်များ', 'အများပြည်သူ ပိတ်ရက် 18 ရက်'),
        ('★', 'ရက်ကောင်းများ', 'လာမည့် ရက် ၃၀ တွင် ရက်ရာဇာ 7 ရက်'),
    ]:
        rrect(d, [24, y, W - 24, y + 108], 22, fill=t['surface'],
              outline=t['accent'], width=2)
        d.ellipse([48, y + 24, 108, y + 84], fill=t['accent'])
        d.text((78, y + 28), ic, font=sfont(30), fill=(0, 0, 0), anchor='ma')
        txt(d, (130, y + 18), head, 28, t['text'], bold=True)
        txt(d, (130, y + 58), sub, 24, t['muted'])
        d.text((W - 48, y + 30), '›', font=sfont(40), fill=t['muted'], anchor='ra')
        y += 124
    bottom_nav(d, t, 0)
    img.save(os.path.join(OUT, 'views.png'))
    print('wrote views.png')

def widget_mockup():
    """Today home widget (Soft Glass): translucent white card with gold
    border on a phone wallpaper. The real native widget lives in
    android/app/src/main/res/layout/aio_widget_today.xml."""
    # Wallpaper: soft vertical gradient, pale blue-grey to pale gold.
    img = Image.new('RGB', (W, 900), (233, 237, 243))
    d = ImageDraw.Draw(img)
    for i in range(900):
        f = i / 900
        r = int(233 + (245 - 233) * f)
        g = int(237 + (238 - 237) * f)
        b = int(243 + (220 - 243) * f)
        d.line([0, i, W, i], fill=(r, g, b))
    # Fake app icons behind the widget, dimmed.
    for row in range(2):
        for col in range(4):
            x = 40 + col * 190
            yy = 40 + row * 190
            d.rounded_rectangle([x, yy, x + 120, yy + 120], radius=28,
                                fill=(210, 216, 226))
    # Widget card (translucent white simulated as near-white).
    d.rounded_rectangle([32, 470, W - 32, 830], radius=40,
                        fill=(250, 251, 253), outline=(212, 175, 55), width=4)
    txt(d, (80, 510), '2', 150, (27, 36, 48), bold=True)
    # '•' is absent in Padauk (tofu) — use '|' like the real app.
    txt(d, (250, 530), '၁၃၈၈ တန်ဆောင်မုန်း', 32, (27, 36, 48), bold=True)
    txt(d, (250, 580), 'လဆုတ် ၈ ရက်', 32, (27, 36, 48), bold=True)
    txt(d, (250, 640), '2/12/2026', 30, (74, 85, 104))
    txt(d, (250, 690), 'လဆုတ်  |  လပြည့်နေ့အထိ 21 ရက်', 28, (138, 109, 27))
    # Live clock (TextClock, HH:MM:SS) — ticks every second in the real widget.
    txt(d, (250, 726), '18:13:22', 30, (138, 109, 27), bold=True)
    txt(d, (80, 760), 'AIO Myanmar Calendar', 26, (138, 148, 166))
    img.save(os.path.join(OUT, 'widget_today.png'))
    print('wrote widget_today.png')

home('gold', 'home_gold.png')
home('jade', 'home_jade.png')
home('thadingyut', 'home_thadingyut.png')
home('soft_glass', 'home_soft_glass.png')
day_detail()
list_screen('holidays.png', 'ပိတ်ရက်များ', [
    ('လွတ်လပ်ရေးနေ့', '4/1/2027  |  အများပြည်သူ', 'ပိတ်ရက်'),
    ('ပြည်ထောင်စုနေ့', '12/2/2027  |  အများပြည်သူ', 'ပိတ်ရက်'),
    ('သင်္ကြန်', '13–16/4/2027  |  အများပြည်သူ', 'ပိတ်ရက်'),
    ('နှစ်ဆန်းတစ်ရက်', '17/4/2027  |  အများပြည်သူ', 'ပိတ်ရက်'),
    ('အာဇာနည်နေ့', '19/7/2027  |  အများပြည်သူ', 'ပိတ်ရက်'),
    ('သီတင်းကျွတ် လပြည့်', 'မြန်မာလ ၇ လပြည့်  |  ဘာသာ', 'ဘာသာ'),
    ('တန်ဆောင်တိုင်', 'မြန်မာလ ၈ လပြည့်  |  ဘာသာ', 'ဘာသာ'),
    ('ခရစ္စမတ်', '25/12/2026  |  အများပြည်သူ', 'ပိတ်ရက်'),
], 1)
list_screen('events.png', 'အဖြစ်အပျက်များ', [
    ('အလုပ်အစည်းအဝေး', '3/12/2026 09:00  |  နေ့စဉ်', 'အလုပ်'),
    ('ဥပုသ် သတိပေးချက်', '9/12/2026  |  လစဉ်', 'ဘာသာ'),
    ('မိသားစု ညစာ', '12/12/2026 19:00', 'မိသားစု'),
    ('ကျောင်းသင်တန်း', 'Mon / Wed / Fri  |  အပတ်စဉ်', 'ပညာ'),
], 2)
converter()
studio()
settings_about()
views()
widget_mockup()
print('done ->', OUT)
