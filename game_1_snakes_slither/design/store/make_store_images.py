"""Builds the Google Play store images for Snakes Slither.

Usage (from game_1_snakes_slither/):
  1. Render the screens:
       UI_SHOTS=<shots>/phone UI_SHOTS_WIDTH=390 UI_SHOTS_HEIGHT=844 UI_SHOTS_DPR=3 flutter test test/ui_screenshots_test.dart
       UI_SHOTS=<shots>/tab7  UI_SHOTS_WIDTH=600 UI_SHOTS_HEIGHT=960 UI_SHOTS_DPR=2 flutter test test/ui_screenshots_test.dart
       UI_SHOTS=<shots>/tab10 UI_SHOTS_WIDTH=800 UI_SHOTS_HEIGHT=1280 UI_SHOTS_DPR=2 flutter test test/ui_screenshots_test.dart
  2. python design/store/make_store_images.py <shots>

Writes design/store/out/: icon_512.png, feature_1024x500.png and
phone/, tablet_7in/, tablet_10in/ screenshots (9:16, captioned).
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, 'design', 'store', 'out')
FONTS = os.path.join(ROOT, 'assets', 'fonts')
SERIF = os.path.join(FONTS, 'SourceSerif4-Bold.ttf')
UI = os.path.join(FONTS, 'Roboto-Medium.ttf')

# Colours from lib/ui/theme/tokens.dart.
EMERALD_TOP = (31, 128, 80)
EMERALD = (13, 86, 52)
EMERALD_DEEP = (11, 74, 44)
CREAM = (255, 249, 232)
GOLD_ON_GREEN = (251, 233, 188)
GOLD = (217, 168, 73)

# (screen file, caption, sub-line)
PHONE = [
    ('play_l19_hard', 'Slide every snake\noff the board', 'A calm puzzle with a clever twist'),
    ('hint', 'Stuck? The Glow Firefly\nshows the way', 'Shield and Magic Hammer help too'),
    ('map', '500 levels\nto explore', 'New challenges as you climb'),
    ('mech_l261', 'New twists keep\nit fresh', 'Fresh obstacles every few levels'),
    ('daily', 'A new puzzle\nevery day', 'Build your jungle streak'),
    ('rush', 'Golden Slither Rush', '30 seconds to free every snake'),
    ('wheel', 'Spin the\nLucky Lily Wheel', 'One free spin every day'),
    ('home', 'Relax at your\nown pace', 'No login needed. Plays offline.'),
]
# Tablets: the home and wheel screens are mostly empty space at tablet size.
TABLET = [s for s in PHONE if s[0] not in ('home', 'wheel')] + [
    ('complete', 'Earn stars\nand coins', 'Three stars for the smartest solve'),
]


def font(path, size):
    return ImageFont.truetype(path, size)


def vertical_gradient(size, top, bottom):
    w, h = size
    g = Image.new('RGB', (1, h))
    for y in range(h):
        t = y / max(h - 1, 1)
        g.putpixel((0, y), tuple(round(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))
    return g.resize((w, h))


def glow(size, center, radius, colour, alpha):
    layer = Image.new('RGBA', size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cx, cy = center
    d.ellipse((cx - radius, cy - radius, cx + radius, cy + radius), fill=colour + (alpha,))
    return layer.filter(ImageFilter.GaussianBlur(radius * 0.45))


def background(size):
    w, h = size
    bg = vertical_gradient(size, EMERALD_TOP, EMERALD_DEEP).convert('RGBA')
    bg.alpha_composite(glow(size, (w // 2, int(h * 0.12)), int(w * 0.55), GOLD_ON_GREEN, 70))
    return bg


def rounded(img, radius):
    mask = Image.new('L', img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, img.size[0] - 1, img.size[1] - 1), radius, fill=255)
    out = img.convert('RGBA')
    out.putalpha(mask)
    return out


def centered_text(draw, y, text, fnt, fill, width, spacing):
    box = draw.multiline_textbbox((0, 0), text, font=fnt, spacing=spacing, align='center')
    draw.multiline_text(((width - (box[2] - box[0])) / 2 - box[0], y), text, font=fnt, fill=fill,
                        spacing=spacing, align='center')
    return y + box[3]


def screenshot(src, caption, sub, size, dest):
    w, h = size
    canvas = background(size)
    d = ImageDraw.Draw(canvas)
    unit = w / 1080
    title = font(SERIF, round(78 * unit))
    small = font(UI, round(38 * unit))
    y = centered_text(d, round(96 * unit), caption, title, CREAM, w, round(10 * unit))
    y = centered_text(d, y + round(26 * unit), sub, small, GOLD_ON_GREEN, w, 0)

    shot = Image.open(src).convert('RGB')
    top = y + round(64 * unit)
    bottom_margin = round(70 * unit)
    avail_h = h - top - bottom_margin
    avail_w = w - round(150 * unit)
    scale = min(avail_h / shot.height, avail_w / shot.width)
    sw, sh = round(shot.width * scale), round(shot.height * scale)
    shot = shot.resize((sw, sh), Image.LANCZOS)
    x = (w - sw) // 2
    radius = round(44 * unit)
    border = max(3, round(6 * unit))

    shadow = Image.new('RGBA', size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle((x, top + round(24 * unit), x + sw, top + sh + round(24 * unit)),
                                             radius, fill=(0, 30, 15, 150))
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(round(28 * unit))))
    ImageDraw.Draw(canvas).rounded_rectangle((x - border, top - border, x + sw + border, top + sh + border),
                                             radius + border, fill=GOLD)
    canvas.alpha_composite(rounded(shot, radius), (x, top))
    canvas.convert('RGB').save(dest, optimize=True)


def feature(dest):
    size = (1024, 500)
    w, h = size
    canvas = vertical_gradient(size, EMERALD_TOP, EMERALD_DEEP).convert('RGBA')
    canvas.alpha_composite(glow(size, (760, 250), 260, GOLD_ON_GREEN, 95))
    ferns = Image.open(os.path.join(ROOT, 'assets', 'images', 'hero', 'ferns_base.webp')).convert('RGBA')
    ferns = ferns.resize((560, round(ferns.height * 560 / ferns.width)), Image.LANCZOS)
    canvas.alpha_composite(ferns, (760 - 280, h - ferns.height + 30))
    pip = Image.open(os.path.join(ROOT, 'assets', 'images', 'pip', 'still_hero.webp')).convert('RGBA')
    pip = pip.resize((round(pip.width * 430 / pip.height), 430), Image.LANCZOS)
    canvas.alpha_composite(pip, (760 - pip.width // 2, h - 430 - 22))

    d = ImageDraw.Draw(canvas)
    title = font(SERIF, 82)
    d.text((72 + 3, 118 + 4), 'Snakes\nSlither', font=title, fill=(6, 40, 22), spacing=6)
    d.text((72, 118), 'Snakes\nSlither', font=title, fill=GOLD_ON_GREEN, spacing=6)
    d.text((76, 330), 'Set every snake free', font=font(UI, 34), fill=CREAM)
    d.rounded_rectangle((76, 390, 76 + 300, 392), 1, fill=GOLD)
    canvas.convert('RGB').save(dest, optimize=True)


def icon(dest):
    src = os.path.join(ROOT, 'design', 'brand', 'app_icon_1024.png')
    Image.open(src).convert('RGBA').resize((512, 512), Image.LANCZOS).save(dest, optimize=True)


def main():
    shots = sys.argv[1]
    os.makedirs(OUT, exist_ok=True)
    icon(os.path.join(OUT, 'icon_512.png'))
    feature(os.path.join(OUT, 'feature_1024x500.png'))
    for folder, src_dir, size, items in [
        ('phone', 'phone', (1080, 1920), PHONE),
        ('tablet_7in', 'tab7', (1206, 2144), TABLET),
        ('tablet_10in', 'tab10', (1620, 2880), TABLET),
    ]:
        out = os.path.join(OUT, folder)
        os.makedirs(out, exist_ok=True)
        for i, (name, caption, sub) in enumerate(items, 1):
            screenshot(os.path.join(shots, src_dir, name + '.png'), caption, sub, size,
                       os.path.join(out, f'{i:02d}_{name}.png'))
    print('written to', OUT)


if __name__ == '__main__':
    main()
