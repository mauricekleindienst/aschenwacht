"""The pictures for the store pages, made from scenes of the game: python3 tools/store_art.py <folder with art.png, s1..s6.png, p1..p5.png> <out>
art.png is the campfire of the title without any words (play.tscn: show=title art=1 win=3840x2160)."""
import io, os, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from fontTools.ttLib import TTFont
src, out = sys.argv[1:3]; here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
f = TTFont(here + '/assets/fonts/title.woff2'); f.flavor = None; b = io.BytesIO(); f.save(b)
art = Image.open(src + '/art.png').convert('RGB'); AW, AH = art.size
def cut(w, h, part, cx=0.5, cy=0.46): # `part` = how much of the height of the scene is seen
    ch = AH * part; cw = ch * w / h
    if cw > AW: cw = AW; ch = cw * h / w
    x = min(max(cx * AW - cw / 2, 0), AW - cw); y = min(max(cy * AH - ch / 2, 0), AH - ch)
    return art.resize((w, h), Image.LANCZOS, (x, y, x + cw, y + ch))
def dark(im, edge=0.75): # towards the edges the night begins
    w, h = im.size; m = Image.new('L', (64, 64)); m.putdata([int(255 * max(0, 1 - edge * min(1, (((x - 31.5) / 32) ** 2 + ((y - 31.5) / 32) ** 2) / 1.7) ** 1.3)) for y in range(64) for x in range(64)])
    return Image.composite(im, Image.new('RGB', im.size, (8, 5, 8)), m.resize((w, h), Image.BICUBIC))
def logo(w, h, cx, cy, wide, shade=True):
    s = 20; font = ImageFont.truetype(io.BytesIO(b.getvalue()), 200); L = font.getbbox('ASHWATCH'); s = 200 * wide / (L[2] - L[0]); font = ImageFont.truetype(io.BytesIO(b.getvalue()), int(s))
    o = Image.new('RGBA', (w, h)); d = ImageDraw.Draw(o)
    if shade:
        d.text((cx, cy), 'ASHWATCH', font=font, anchor='mm', fill=(0, 0, 0, 255), stroke_width=int(s * 0.14), stroke_fill=(0, 0, 0, 255)); o = o.filter(ImageFilter.GaussianBlur(s * 0.16))
    g = Image.new('RGBA', (w, h)); ImageDraw.Draw(g).text((cx, cy), 'ASHWATCH', font=font, anchor='mm', fill=(255, 110, 25, 170), stroke_width=int(s * 0.06), stroke_fill=(255, 100, 20, 170)); o = Image.alpha_composite(o, g.filter(ImageFilter.GaussianBlur(s * 0.12)))
    ImageDraw.Draw(o).text((cx, cy), 'ASHWATCH', font=font, anchor='mm', fill=(255, 223, 154, 255), stroke_width=max(1, int(s * 0.035)), stroke_fill=(26, 13, 6, 255)); return o
def picture(name, w, h, part, wide=0.86, at=0.2, cy=0.46, **k):
    im = dark(cut(w, h, part, cy=cy)); 
    if wide: im = Image.alpha_composite(im.convert('RGBA'), logo(w, h, w / 2, h * at, w * wide)).convert('RGB')
    save(name, im)
def save(name, im):
    p = os.path.join(out, name); os.makedirs(os.path.dirname(p), exist_ok=True); im.save(p, **({'quality': 92} if p.endswith('.jpg') else {'optimize': True})); print(name, im.size, os.path.getsize(p) // 1024, 'KB')
picture('play/feature.png', 1024, 500, 0.52, 0.72, 0.17, 0.40)
save('play/icon.png', Image.open(here + '/assets/icon.png').convert('RGBA').resize((512, 512), Image.LANCZOS))
picture('steam/header.png', 920, 430, 0.50, 0.80, 0.19, 0.39)
picture('steam/small.png', 462, 174, 0.40, 0.92, 0.5, 0.42)
picture('steam/main.png', 1232, 706, 0.58, 0.80, 0.17, 0.41)
picture('steam/vertical.png', 748, 896, 0.80, 0.92, 0.17, 0.46)
picture('steam/library.png', 600, 900, 0.84, 0.92, 0.17, 0.46)
picture('steam/hero.jpg', 3840, 1240, 0.62, 0)
picture('steam/background.jpg', 1438, 810, 0.95, 0)
l = logo(1280, 720, 640, 360, 1180, False); save('steam/logo.png', l.crop(l.getbbox()))
for kind, many, to in [('s', 9, 'steam/screen'), ('p', 9, 'play/phone')]:
    for i in range(1, many):
        p = '%s/%s%d.png' % (src, kind, i)
        if os.path.exists(p): save('%s%d.jpg' % (to, i), Image.open(p).convert('RGB'))
