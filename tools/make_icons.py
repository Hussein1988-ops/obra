from PIL import Image, ImageDraw, ImageFont, features
import sys
assert features.check('raqm')
FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
S = 1024

def gradient(c1, c2):
    img = Image.new('RGB', (S, S))
    px = img.load()
    for y in range(S):
        for x in range(S):
            t = (x + y) / (2 * S)
            px[x, y] = tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3))
    return img

def text_center(d, cx, cy, txt, size, fill):
    f = ImageFont.truetype(FONT, size, layout_engine=ImageFont.Layout.RAQM)
    d.text((cx, cy), txt, font=f, fill=fill, anchor='mm', direction='rtl', language='ar')

def pin(d, cx, cy, r, fill, hole):
    # location pin: circle + triangle tip
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fill)
    d.polygon([(cx - r * 0.82, cy + r * 0.55), (cx + r * 0.82, cy + r * 0.55), (cx, cy + r * 2.0)], fill=fill)
    d.ellipse([cx - r * 0.42, cy - r * 0.42, cx + r * 0.42, cy + r * 0.42], fill=hole)

def draw_content(d, hole, sub=None):
    # content sized to fit inside the adaptive safe zone (central ~60%)
    if sub:
        pin(d, S // 2, 270, 80, (255, 255, 255, 255), hole)
        text_center(d, S // 2, 560, 'اوبرا', 230, (255, 255, 255, 255))
        text_center(d, S // 2, 790, sub, 100, (255, 255, 255, 235))
    else:
        pin(d, S // 2, 330, 95, (255, 255, 255, 255), hole)
        text_center(d, S // 2, 640, 'اوبرا', 270, (255, 255, 255, 255))

def make(name, c1, c2, sub=None):
    bg = gradient(c1, c2).convert('RGBA')
    # full icon (legacy / iOS-like)
    full = bg.copy()
    d = ImageDraw.Draw(full)
    draw_content(d, c2 + (255,), sub)
    full.convert('RGB').save(f'{name}_icon.png')
    # adaptive foreground (transparent)
    fg = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(fg)
    draw_content(d, (0, 0, 0, 0), sub)
    # punch real hole: redraw hole transparent
    fg.save(f'{name}_fg.png')

make('passenger', (0, 150, 136), (0, 77, 64))
make('driver', (251, 140, 0), (216, 67, 21), 'سائق')
print('ok')
