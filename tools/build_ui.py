#!/usr/bin/env python3
"""Bakes the UI art. Usage: build_ui.py <flare mods folder> <folder with the OpenGameArt packs>"""
import glob, math, os, sys
from PIL import Image, ImageDraw, ImageFilter
FL, OGA = sys.argv[1], sys.argv[2]
OUT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/assets/ui/'
os.makedirs(OUT, exist_ok=True)
kit = Image.open(f'{OGA}/rpg_gui_v1/RPG_GUI_v1.png').convert('RGBA')
def nine(xs, ys, mid=16):  # xs/ys: start of corner, end of corner, start of far corner, end; edge sample start
    (x0, x1, x2, x3, xe), (y0, y1, y2, y3, ye) = xs, ys
    a, b, c, d = x1 - x0, x3 - x2, y1 - y0, y3 - y2
    im = Image.new('RGBA', (a + mid + b, c + mid + d))
    for sx, w, dx in ((x0, a, 0), (xe, mid, a), (x2, b, a + mid)):
        for sy, h, dy in ((y0, c, 0), (ye, mid, c), (y2, d, c + mid)):
            if (w, h) != (mid, mid) or dx != a or dy != c: im.paste(kit.crop((sx, sy, sx + w, sy + h)), (dx, dy))
    return im
nine((856, 880, 978, 1002, 900), (188, 213, 294, 319, 240)).save(OUT + 'frame.png')
nine((865, 884, 982, 1001, 910), (398, 417, 498, 517, 440)).save(OUT + 'frame_thin.png')
for n, y in (('btn', 126), ('btn_on', 282), ('btn_off', 360)): kit.crop((13, y, 298, y + 54)).save(OUT + n + '.png')
kit.crop((120, 452, 198, 530)).save(OUT + 'slot.png')
s = Image.open(f'{FL}/fantasycore/images/menus/character.png').convert('RGB').crop((8, 150, 312, 408))
t = Image.new('RGB', (s.width * 2, s.height * 2))
f = s.transpose(Image.FLIP_LEFT_RIGHT)
for im, p in ((s, (0, 0)), (f, (s.width, 0))):
    t.paste(im, p); t.paste(im.transpose(Image.FLIP_TOP_BOTTOM), (p[0], s.height))
t.save(OUT + 'stone.png')
# metal ring, drawn here: brushed bronze with studs
S, R = 1024, 512
ring = Image.new('RGBA', (S, S)); px = ring.load()
for y in range(S):
    for x in range(S):
        dx, dy = x - R + .5, y - R + .5; r = math.hypot(dx, dy) / R
        if .845 < r < .985:
            a = math.atan2(dy, dx); k = (r - .845) / .14
            bev = math.sin(k * math.pi) ** .6 * (1 - .35 * (abs(k - .5) < .09))
            v = bev * (.52 + .30 * math.cos(a * 2 + 1.4) + .20 * math.cos(a + 2.2)) + .05 * math.sin(a * 190 + r * 40) * bev
            v = max(.05, v); px[x, y] = tuple(min(255, int(c * v)) for c in (255, 196, 118)) + (255,)
        elif .82 < r < 1.0: px[x, y] = (8, 5, 4, 235)
d = ImageDraw.Draw(ring)
for i in range(8):
    a = i * math.pi / 4 + math.pi / 8; c = (R + math.cos(a) * R * .915, R + math.sin(a) * R * .915)
    for q, col in ((34, (20, 13, 8)), (28, (122, 84, 42)), (20, (190, 142, 78)), (9, (255, 226, 160))):
        o = (34 - q) * .22; d.ellipse((c[0] - q - o, c[1] - q - o, c[0] + q - o, c[1] + q - o), fill=col + (255,))
ring.resize((256, 256), Image.LANCZOS).save(OUT + 'ring.png')
v = Image.new('L', (256, 144)); vp = v.load()
for y in range(144):
    for x in range(256):
        r = math.hypot((x - 127.5) / 128, (y - 71.5) / 72); vp[x, y] = int(255 * min(.85, max(0, (r - .55) * .8)) ** 1.25)
b = Image.new('RGBA', v.size, (0, 0, 0, 0)); b.putalpha(v); b.save(OUT + 'vignette.png')
SP = dict(meteor='fireball-eerie-3', lance='needles-blue-3', cry='haste-fire-3', orb='light-royal-3', guard='evil-eye-red-3', map='runes-magenta-3', echo='horror-acid-3', rift='wind-grasp-eerie-3', bounty='slice-spirit-3', codex='link-spirit-3',
    slash='slice-orange-2', fireball='fireball-red-3', whirl='wind-red-3', nova='ice-blue-3', blink='wind-grasp-magenta-3', chain='lightning-magenta-3',
    quake='rock-orange-3', shield='protect-orange-3', storm='lighting-sky-3', t0='runes-orange-3', fire='explosion-red-1', fire_n='fire-arrows-2', fire_k='horror-red-3',
    frost='ice-sky-1', frost_n='fog-blue-3', frost_k='runes-blue-3', blitz='lightning-blue-1', blitz_n='link-blue-3', blitz_k='light-magenta-3', jagd='leaf-jade-1', jagd_n='wild-jade-3', jagd_k='evil-eye-eerie-3',
    wall='protect-royal-1', wall_n='shielding-spirit-3', wall_k='heal-royal-3', stahl='enchant-red-1', stahl_n='needles-fire-3', stahl_k='rip-sky-3')
for k, n in SP.items():
    hit = [p for p in glob.glob(f'{OGA}/painterly*/**/{n}.png', recursive=True) if '._' not in p]
    if not hit: hit = [p for p in glob.glob(f'{OGA}/painterly*/**/{n[:-2]}-*.png', recursive=True) if '._' not in p]; print('fallback', k, n)
    Image.open(hit[0]).convert('RGB').resize((128, 128), Image.LANCZOS).save(OUT + f'sp_{k}.png')
for i in range(1, 7):
    a = Image.open(f'{OGA}/bloodsplats_000{i}.png').convert('RGBA').split()[3]
    im = Image.new('RGBA', a.size, (255, 255, 255, 0)); im.putalpha(a); im.save(OUT + f'blood{i}.png')
Image.open(f'{FL}/empyrean_campaign/images/parallax/fog.png').save(OUT + 'fog.png')
for n, f in dict(neria='female03', tamir='male10', oda='female13', quill='male08', jorun='female10', hroald='male18', sigga='female11', rabe='male03', marta='female05', anselm='male20', hedda='female14', ysra='female12', roderik='male01').items():
    Image.open(f'{FL}/fantasycore/images/portraits/{f}.png').convert('RGBA').save(OUT + f'por_{n}.png')
Image.open(f'{FL}/empyrean_campaign/images/portraits/goblin.png').convert('RGBA').save(OUT + 'por_fiks.png')
Image.open(f'{FL}/empyrean_campaign/images/menus/book2.png').convert('RGBA').save(OUT + 'parchment.png')
