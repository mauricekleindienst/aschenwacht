#!/usr/bin/env python3
"""Takes out of the creature sheets what the game never shows, and packs the rest tightly. No pixel that is shown changes.
Runs after build_assets.py; running it again changes nothing.  Usage: pack_sheets.py [--check]
A creature looks down at the party: 7, a little to either side (6, 5, 0), or it flees (3). A direction that was taken out points to its neighbour."""
import json, os, sys
import numpy as np
from PIL import Image
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); GFX = ROOT + '/assets/gfx/'
A = json.load(open(ROOT + '/data/anims.json')); BOSS = 'wyvern_adult wyvern_air_boss minotaur skeleton_knight_boss skeleton_mage_high_boss skeleton_mage_boss'.split()
LIKE = {1: 0, 2: 3, 4: 3}; LIKE_BOSS = {1: 0, 2: 0, 3: 0, 4: 6, 5: 6}  # guardians never flee
NEVER = {'block', 'cast_alt', 'dash_attack'}; PAD = 2
def tight(im, r):  # without the empty rim
    a = im[r[1]:r[1] + r[3], r[0]:r[0] + r[2], 3]; y = np.nonzero(a.any(1))[0]; x = np.nonzero(a.any(0))[0]
    if not len(y): return [r[0], r[1], 1, 1, 0, 0]
    return [r[0] + int(x[0]), r[1] + int(y[0]), int(x[-1] - x[0]) + 1, int(y[-1] - y[0]) + 1, r[4] - int(x[0]), r[5] - int(y[0])]
def pack(S, w):  # skyline, lowest place first
    sky = [(0, 0, w)]; at = {}; high = 0
    for q in S:
        bw, bh = q[2] + PAD, q[3] + PAD; best = None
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
old = new = 0
for name, an in A.items():
    if name[:2] in ('m_', 'w_') or name.startswith('fx_'): continue
    like = LIKE_BOSS if name in BOSS else LIKE; drop = NEVER | (set() if 'archer' in name else {'shoot'}) | ({'run'} if name in BOSS else set()); im = np.array(Image.open(GFX + name + '.png').convert('RGBA')); old += im.shape[0] * im.shape[1]
    for a in list(an):
        if a in drop: del an[a]
    memo = {}; new_a = json.loads(json.dumps(an))
    for a in new_a.values():
        for D in a['f']:
            for d in range(len(D)):
                r = D[like.get(d, d)] if d in like else D[d]; k = tuple(r); memo.setdefault(k, tuple(tight(im, r))); D[d] = memo[k]
    S = sorted({m[:4] for m in memo.values()}, key=lambda q: (-q[3], -q[2], q)); area = sum((q[2] + PAD) * (q[3] + PAD) for q in S); wide = max(q[2] for q in S) + PAD
    w, (at, h) = min(((w, pack(S, w)) for w in sorted({max(wide, int(area ** .5 * k)) for k in (.8, .9, 1, 1.05, 1.1, 1.2, 1.35, 1.5)})), key=lambda c: c[0] * c[1][1]); out = np.zeros((h, w, 4), np.uint8)
    for q in S: x, y = at[q]; out[y:y + q[3], x:x + q[2]] = im[q[1]:q[1] + q[3], q[0]:q[0] + q[2]]
    if w * h >= im.shape[0] * im.shape[1] * .97: new += im.shape[0] * im.shape[1]; continue  # tight already
    if '--check' in sys.argv: print('not packed:', name); sys.exit(1)
    for a in new_a.values(): a['f'] = [[[*at[tuple(r[:4])], *r[2:]] for r in D] for D in a['f']]
    A[name] = new_a; Image.fromarray(out).save(GFX + name + '.png', optimize=True); new += w * h; print('%-24s %d x %d -> %d x %d  (%d%%)' % (name, im.shape[1], im.shape[0], w, h, 100 * w * h / im.shape[0] / im.shape[1]))
if '--check' not in sys.argv: json.dump(A, open(ROOT + '/data/anims.json', 'w'), separators=(',', ':'))
print('SHEETS ok: %.1f -> %.1f million pixels' % (old / 1e6, new / 1e6))
