#!/usr/bin/env python3
"""Takes the black ground from the fine icons of FLARE. Usage: build_icons.py <icons.png of the HD set> <old icons.png>   Writes assets/gfx/icons.png"""
import os, sys
import numpy as np
from PIL import Image
from collections import deque
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); a = np.array(Image.open(sys.argv[1]).convert('RGBA')).astype(float); old = np.array(Image.open(sys.argv[2]).convert('RGBA')); n = 0
HOLES = [*range(112, 116), 198, 199, *range(200, 216)]  # bows, rings, chains
for i in range(old.shape[0] // 32 * 8):
    x, y = i % 8, i // 8
    if old[y * 32:y * 32 + 32, x * 32:x * 32 + 32, 3].min() > 200: continue  # painted to its edge
    c = a[y * 64:y * 64 + 64, x * 64:x * 64 + 64]
    if (c[..., 3] < 30).mean() > .3: continue  # clear already
    v = c[..., :3].max(2) * (c[..., 3] > 30); out = np.zeros((66, 66), bool); q = deque([(0, 0)]); out[0, 0] = True; w = np.pad(v, 1)
    while q:  # everything dark that hangs together with the edge
        j, k = q.popleft()
        for J, L in ((j + 1, k), (j - 1, k), (j, k + 1), (j, k - 1)):
            if 0 <= J < 66 and 0 <= L < 66 and not out[J, L] and w[J, L] < 9: out[J, L] = True; q.append((J, L))
    was = Image.fromarray(old[y * 32:y * 32 + 32, x * 32:x * 32 + 32, 3]).resize((64, 64), Image.BILINEAR); out[1:-1, 1:-1] &= np.array(was) < 170  # the old icon knows what belongs to it, even where it is black
    g = np.pad(out, 2, constant_values=True); grow = lambda m: np.lib.stride_tricks.sliding_window_view(m, (3, 3)); e = grow(g).all((2, 3)); out &= grow(np.pad(e, 1, constant_values=True)).any((2, 3))[1:-1, 1:-1]
    seen = out.copy()
    for s in np.argwhere((w < 9) & ~out) if i in HOLES else ():  # holes: through a ring one sees what lies behind it
        if seen[tuple(s)]: continue
        G = [tuple(s)]; seen[tuple(s)] = True; q = deque(G)
        while q:
            j, k = q.popleft()
            for J, L in ((j + 1, k), (j - 1, k), (j, k + 1), (j, k - 1)):
                if 0 <= J < 66 and 0 <= L < 66 and not seen[J, L] and w[J, L] < 9: seen[J, L] = True; G.append((J, L)); q.append((J, L))
        if len(G) > 90: out[tuple(np.array(G).T)] = True
    o = out[1:-1, 1:-1]; p = np.pad(o, 1, 'edge'); near = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]  # the points beside it are half ground
    al = np.where(o, 0, np.where(near, np.clip(v / 90, .25, 1), 1)); edge = near & ~o; c[edge, :3] = np.clip(c[edge, :3] / al[edge][:, None], 0, 255); c[..., 3] = al * 255; n += 1
Image.fromarray(a.round().astype(np.uint8)).save(ROOT + '/assets/gfx/icons.png', optimize=True); print('ICONS ok:', n, 'without their ground')
