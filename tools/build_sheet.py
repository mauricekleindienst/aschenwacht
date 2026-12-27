#!/usr/bin/env python3
"""Puts all small pictures of the interface on one sheet, so that any number of them in a row is drawn in one go.
Reads art/ui/*.png and assets/gfx/icons.png, writes assets/ui/sheet.png and data/sheet.json.  Usage: build_sheet.py [--check]"""
import glob, hashlib, json, os, sys
import numpy as np
from PIL import Image
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); W = 2048; PAD = 2
FACE = dict(hroald=(50, 40), hedda=(53, 30), tamir=(50, 15), sigga=(85, 45), jorun=(58, 62), neria=(14, 55))  # as Hud.CROP
def load(f): return np.array(Image.open(f).convert('RGBA'))
def cut(a, cx, cy, r, size):  # a round piece with a soft edge
    k = 4; im = Image.fromarray(a).resize((size * k, size * k), Image.LANCZOS, (cx - r, cy - r, cx + r, cy + r)); q = np.array(im).astype(float)
    y, x = np.mgrid[0:size * k, 0:size * k] - (size * k - 1) / 2; q[..., 3] *= np.hypot(x, y) <= size * k / 2 - k; p = q.reshape(size, k, size, k, 4); al = p[..., 3:]; s = al.sum((1, 3)); o = np.zeros((size, size, 4))
    rgb = p[..., :3].mean((1, 3)); o[..., :3] = rgb; o[..., 3:] = s / k / k; return o.round().clip(0, 255).astype(np.uint8)
def rounds():  # cells of 128: rim, shine, disc; then a small disc of 32
    y, x = np.mgrid[0:128, 0:128] - 63.5; l = np.hypot(x, y); up = np.clip((-y / np.maximum(l, 1) - .25) * 2.2, 0, 1); o = np.full((128, 416, 4), 255, np.uint8); A = np.zeros((128, 416))
    A[:, :128] = np.clip(4.6 - abs(l - 57), 0, 1); A[:, 128:256] = np.clip(2.4 - abs(l - 51), 0, 1) * up; A[:, 256:384] = np.clip(60.5 - l, 0, 1)
    y, x = np.mgrid[0:32, 0:32] - 15.5; A[:32, 384:] = np.clip(15 - np.hypot(x, y), 0, 1); o[..., 3] = (A * 255).round(); return o
def light():  # a soft glow: 1, 0.42 at 0.45, 0
    y, x = np.mgrid[0:128, 0:128] - 63.5; l = np.hypot(x, y) / 64; o = np.full((128, 128, 4), 255, np.uint8); o[..., 3] = (np.interp(l, [0, .45, 1], [1, .42, 0]) * 255).round(); return o
P = {os.path.basename(f)[:-4]: load(f) for f in sorted(glob.glob(ROOT + '/art/ui/*.png'))}
for n in [n for n in P if n.startswith('sp_')] + ['por_marta']: a = P[n]; r = a.shape[0] / 2; P['o_' + n] = cut(a, r, r, r, min(144, a.shape[0]))
for n, (x, y) in FACE.items(): P['o_face_' + n] = cut(P['por_' + n], x + 110, y + 110, 105, 210)
P['rounds'] = rounds(); P['light'] = light(); P['icons'] = load(ROOT + '/assets/gfx/icons.png'); P['white'] = np.full((8, 8, 4), 255, np.uint8)
x = y = row = 0; at = {}; big = []
for n in sorted(P, key=lambda n: (-P[n].shape[0], -P[n].shape[1], n)):
    h, w = P[n].shape[:2]
    if x + w + 2 * PAD > W: x = 0; y += row; row = 0
    at[n] = [x + PAD, y + PAD, w, h]; x += w + 2 * PAD; row = max(row, h + 2 * PAD)
H = (y + row + 3) // 4 * 4; o = np.zeros((H, W, 4), np.uint8)
for n, (x, y, w, h) in at.items(): o[y - PAD:y + h + PAD, x - PAD:x + w + PAD] = np.pad(P[n], ((PAD, PAD), (PAD, PAD), (0, 0)), 'edge')  # the border repeats, as at the edge of a file of its own
J = json.dumps(at, separators=(',', ':')); png = ROOT + '/assets/ui/sheet.png'
if '--check' in sys.argv:
    ok = os.path.exists(png) and (load(png) == o).all() and open(ROOT + '/data/sheet.json').read() == J; print('SHEET ok' if ok else 'SHEET is old: run tools/build_sheet.py'); sys.exit(not ok)
Image.fromarray(o).save(png, optimize=True); open(ROOT + '/data/sheet.json', 'w').write(J); print('SHEET %d pictures, %d x %d, %.1f MB' % (len(at), W, H, os.path.getsize(png) / 1e6))
