#!/usr/bin/env python3
"""Builds the figures, effects and tiles from the HD art of FLARE (three times as fine as the old one) at twice the old size.
Usage: build_hd.py <flare-game-art-src> <folder with the old anims.json, tiles.json and gfx/>
Writes assets/gfx/*.webp, data/anims.json and data/tiles.json (all in the old measure: a unit is a point of the game, not of the picture)
and data/sheets.json: how large each picture counts in that measure. What the game never shows is left out."""
import json, os, re, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); GFX = ROOT + '/assets/gfx/'
HD = sys.argv[1] + '/mods/hd-flare-game/'; OLD = sys.argv[2] + '/'
A = json.load(open(OLD + 'anims.json')); T = json.load(open(OLD + 'tiles.json')); K = 2; PAD = 4
BOSS = 'wyvern_adult wyvern_air_boss minotaur skeleton_knight_boss skeleton_mage_high_boss skeleton_mage_boss'.split()
LIKE = {1: 0, 2: 3, 4: 3}; LIKE_BOSS = {1: 0, 2: 0, 3: 0, 4: 6, 5: 6}  # a creature looks down at the party, a guardian never flees
def rel(n):
    if n == 'wyvern_adult': return 'enemies/wyvern'
    if n[:2] in ('m_', 'w_'): return 'avatar/%s/%s' % ({'m_': 'male', 'w_': 'female'}[n[:2]], n[2:])
    return 'powers/' + n[3:] if n[:3] == 'fx_' else 'enemies/' + n
def parse(p):  # animation -> {(frame, direction): (picture, numbers)}
    out = {}; cur = None; imgs = {}; now = None; n = {}
    for l in open(p):
        l = l.strip(); m = re.match(r'\[(\w+)\]', l)
        if m: cur = m[1]; out[cur] = {}; now = None; continue
        if '=' not in l or l[0] == '#': continue
        k, v = l.split('=', 1); a = v.split(',')
        if k == 'image':
            if cur is None: imgs[a[1] if len(a) > 1 else ''] = a[0]
            else: now = a[0]
        elif k == 'frame': out[cur][int(a[0]), int(a[1])] = (imgs[a[8]] if len(a) > 8 else now or imgs[''], [int(x) for x in a[2:8]])
        elif k == 'frames': n[cur] = int(v)
    return out, n
def pack(S, w):  # skyline, lowest place first
    sky = [(0, 0, w)]; at = {}; high = 0
    for q, bw, bh in S:
        best = None
        for i, (x, _, _) in enumerate(sky):
            if x + bw > w: break
            y = 0
            for sx, sy, sw in sky[i:]:
                if sx >= x + bw: break
                y = max(y, sy)
            if best is None or y + bh < best[0]: best = (y + bh, x, y)
        t, x, y = best; at[q] = (x, y); high = max(high, t); n = []
        for sx, sy, sw in sky:
            if sx + sw <= x or sx >= x + bw: n.append((sx, sy, sw)); continue
            if sx < x: n.append((sx, sy, x - sx))
            if sx + sw > x + bw: n.append((x + bw, sy, sx + sw - x - bw))
        sky = sorted(n + [(x, t, bw)])
    return at, high
def shrink(im, r, k):  # -> picture, x and y of the anchor in it; whole points of the new picture lie on the anchor
    x, y, w, h, ox, oy = r; p = im.crop((x, y, x + w, y + h)); f = 1 / k; lx, ty = int(np.ceil(ox / f)), int(np.ceil(oy / f)); rx, by = int(np.ceil((w - ox) / f)), int(np.ceil((h - oy) / f))
    W, H = max(1, lx + rx), max(1, ty + by); c = Image.new('RGBA', (int(np.ceil(W * f)) + 2, int(np.ceil(H * f)) + 2)); left, top = lx * f - ox, ty * f - oy; c.paste(p, (round(left), round(top)))
    q = c.convert('RGBa').resize((W, H), Image.LANCZOS if k < 1 else Image.BICUBIC, box=(0, 0, W * f, H * f)).convert('RGBA'); return np.array(q), lx, ty
def tight(p, ox, oy):
    a = p[:, :, 3] > 3; y = np.nonzero(a.any(1))[0]; x = np.nonzero(a.any(0))[0]
    return (np.zeros((2, 2, 4), np.uint8), 0, 0) if not len(y) else (p[y[0]:y[-1] + 1, x[0]:x[-1] + 1], ox - int(x[0]), oy - int(y[0]))
def sheet(name, P, k):  # P: key -> (picture, ox, oy); saves it and gives back key -> numbers in the old measure
    S = sorted(((q, p[0].shape[1] + PAD, p[0].shape[0] + PAD) for q, p in P.items()), key=lambda s: (-s[2], -s[1], str(s[0]))); area = sum(s[1] * s[2] for s in S); wide = max(s[1] for s in S)
    w, (at, h) = min(((w, pack(S, w)) for w in sorted({min(4092, max(wide, int(area ** .5 * f))) for f in (.9, 1, 1.05, 1.1, 1.2)})), key=lambda c: c[0] * c[1][1] + (1e9 if c[1][1] > 4092 else 0)); assert h <= 4096, name
    w += -w % 12; h += -h % 12; out = np.zeros((h, w, 4), np.uint8); r = {}
    for q, (p, ox, oy) in P.items(): x, y = at[q]; out[y:y + p.shape[0], x:x + p.shape[1]] = p; r[q] = [round(v / k, 3) if v % k else int(v // k) for v in (x, y, p.shape[1], p.shape[0], ox, oy)]
    Image.fromarray(out).save(GFX + name + '.webp', quality=94, alpha_quality=100, method=5); return r, [w / k, h / k], w * h
def figure(name):
    src, n = parse(HD + 'animations/' + rel(name) + '.txt'); a = json.loads(json.dumps(A[name])); own = name[:2] in ('m_', 'w_') or name[:3] == 'fx_'; big = 2 if name == 'wyvern_adult' else 1; fine = 3 if name in BOSS and 'wyvern' not in name else K; k = fine / big  # who is shown large gets every point there is
    like = {} if own else (LIKE_BOSS if name in BOSS else LIKE); im = {}; P = {}; seen = {}
    for an, v in a.items():
        if n[an] != v['n']: v['n'] = n[an]
        F = []
        for f in range(v['n']):
            D = []
            for d in range(len(v['f'][0])):
                g = src[an].get((f, like.get(d, d))) or src[an][f, 0]; q = (g[0], *g[1])
                if q not in P:
                    if g[0] not in im: im[g[0]] = Image.open(HD + g[0]).convert('RGBA')
                    P[q] = tight(*shrink(im[g[0]], g[1], fine / 3))
                D.append(q)
            F.append(D)
        v['f'] = F
    r, size, px = sheet(name, P, k)
    for v in a.values(): v['f'] = [[r[q] for q in D] for D in v['f']]
    return name, a, size, px
def snowy(i):  # the bridge of the snow is missing in the fine art: the planks of the grassland with snow lying on them
    img = None
    for l in open(HD + 'tilesetdefs/tileset_grassland.txt'):
        if l.startswith('img='): img = l[4:].strip()
        elif l.startswith('tile=%d,' % i): r = [int(x) for x in l[5:].split(',')][1:]; break
    p, ox, oy = shrink(Image.open(HD + img).convert('RGBA'), r, K / 3); p = p.copy(); f = p[..., :3].astype(float); h, w = f.shape[:2]; p[oy + 40:, :, 3] = 0  # without the black water below
    g = np.random.default_rng(i); n = sum(np.array(Image.fromarray(g.random((h // q + 3, w // q + 3)).astype(np.float32)).resize((w, h), Image.BICUBIC)) * v for q, v in ((26, .5), (9, .32), (3, .18)))
    lum = f.mean(2); m = np.clip((n - .44) * 5, 0, 1) * np.clip((lum - 34) / 40, 0, 1)  # none in the joints
    wood = lum[..., None] * .45 + f * .45; f = wood * (1 - m[..., None]) + (np.array([196, 206, 220]) + (n[..., None] - .5) * 40) * m[..., None]; p[..., :3] = f.clip(0, 255).round(); return p, ox, oy
def round_stone():  # the guardian's disc without the square of floor it was painted on: against snow the stone is easy to tell apart
    g = [l for l in open(HD + 'tilesetdefs/tileset_snowplains.txt')]; img = None
    for l in g:
        if l.startswith('img='): img = l[4:].strip()
        elif l.startswith('tile=264,'): r = [int(x) for x in l[5:].split(',')][1:]; break
    p, ox, oy = shrink(Image.open(HD + img).convert('RGBA'), r, K / 3); p = p.copy(); f = p[..., :3].astype(float); lum = f.mean(2); a = np.clip((150 - lum) / 60, 0, 1) * (p[..., 3] / 255)
    solid = a > .5; y = np.arange(len(a))[:, None]; x = np.arange(a.shape[1])[None]  # light spots inside the stone stay: only what is open to the side is floor
    left = np.maximum.accumulate(solid, 1); right = np.maximum.accumulate(solid[:, ::-1], 1)[:, ::-1]; up = np.maximum.accumulate(solid, 0); down = np.maximum.accumulate(solid[::-1], 0)[::-1]
    a = np.where(left & right & up & down, p[..., 3] / 255, a); edge = (a < 1) & (a > 0); f[edge] = np.minimum(f[edge], 70); p[..., :3] = f; p[..., 3] = (a * 255).round(); return p, ox, oy
def ground(t):
    img = None; im = {}; P = {}; old = Image.open(OLD + 'gfx/tiles_%s.png' % t).convert('RGBA'); lost = []
    src = {}
    for l in open(HD + 'tilesetdefs/tileset_%s.txt' % t):
        if l.startswith('img='): img = l[4:].strip()
        elif l.startswith('tile='): a = [int(x) for x in l[5:].split(',')]; src[str(a[0])] = (img, a[1:])
    for i in T[t]:
        if i in src:
            g, r = src[i]
            if g not in im: im[g] = Image.open(HD + g).convert('RGBA')
            P[i] = shrink(im[g], r, K / 3)
        else: P[i] = shrink(old, T[t][i], K); lost.append(i)
    if '264' in P: P['264'] = round_stone()
    if t == 'snowplains': P['301'] = snowy(201); P['303'] = snowy(203)
    r, size, px = sheet('tiles_' + t, P, K); return 'tiles_' + t, r, size, px
def job(q): return figure(q[1]) if q[0] else ground(q[1])
if __name__ == '__main__':
    J = [(0, t) for t in T] + sorted(((1, n) for n in A), key=lambda q: 'wyvern' not in q[1]); size = {}; na = {}; nt = {}; total = 0
    with Pool(4) as pool:
        for n, r, s, px in pool.imap_unordered(job, J, 1):
            (nt if n[:6] == 'tiles_' else na)[n.replace('tiles_', '')] = r; size[n] = s; total += px
    dump = lambda f, d: json.dump(d, open(ROOT + '/data/' + f, 'w'), separators=(',', ':'))
    dump('anims.json', {n: na[n] for n in A}); dump('tiles.json', {t: nt[t] for t in T}); dump('sheets.json', {n: size[n] for n in sorted(size)}); print('HD ok: %d sheets, %.1f million pixels' % (len(size), total / 1e6))
