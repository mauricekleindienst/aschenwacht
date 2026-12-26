"""Paints the surfaces of the interface (buttons, cards, slots, bars) into one sheet: python3 tools/build_skin.py"""
import numpy as np, pathlib
from PIL import Image, ImageFilter
root = pathlib.Path(__file__).parent.parent; N = 96
yy, xx = np.mgrid[0:N, 0:N] + 0.5; X = np.abs(xx - N / 2); Y = np.abs(yy - N / 2)
rng = np.random.default_rng(7); grain = np.asarray(Image.fromarray((rng.random((N, N)) * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(0.8))) / 255.0 - 0.5
def hexc(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
def cut(i, c): # a plate with cut corners, i inside the edge
    w = N / 2 - i; return np.maximum(np.maximum(X - w, Y - w), (X + Y - (2 * w - c)) / 1.4142)
def soft(i, r):
    w = N / 2 - i - r; return np.hypot(np.maximum(X - w, 0), np.maximum(Y - w, 0)) + np.minimum(np.maximum(X - w, Y - w), 0) - r
def a(d): return np.clip(0.5 - d, 0, 1)
def ramp(stops): # colour from top to bottom
    v = yy / N; o = np.zeros((N, N, 3)); P = [s[0] for s in stops]
    for c in range(3): o[..., c] = np.interp(v, P, [hexc(s[1])[c] for s in stops])
    return o
class Pic:
    def __init__(s): s.c = np.zeros((N, N, 3)); s.a = np.zeros((N, N))
    def put(s, col, al):
        al = np.clip(al, 0, 1); col = np.broadcast_to(col, (N, N, 3)); n = al + s.a * (1 - al); k = np.where(n > 0, al / np.maximum(n, 1e-6), 0)[..., None]
        s.c = col * k + s.c * (1 - k); s.a = n; return s
    def out(s): return np.dstack([np.clip(s.c, 0, 1), s.a])
def shade(p, d, al): return p.put(np.zeros(3), al * np.clip(1 - np.maximum(d, 0) / 9, 0, 1) ** 2)
def metal(top, mid, low, end, rim, lite, c=15, gr=0.05):
    p = Pic(); d = cut(7, c); shade(p, np.roll(d, 4, 0), 0.75)
    p.put(hexc('08070a'), a(cut(5, c))); p.put(hexc(rim), a(cut(8, c - 1)))
    body = ramp([(0, top), (0.16, top), (0.47, mid), (0.53, low), (0.86, end), (1, end)]) * (1 + gr * 2 * grain[..., None]); p.put(body, a(cut(11, c - 3)))
    edge = a(cut(11, c - 3)) - a(cut(14, c - 4)); p.put(hexc(lite), edge * np.clip(1.15 - yy / N * 1.9, 0, 1)); p.put(np.zeros(3), edge * np.clip(yy / N * 1.8 - 0.9, 0, 0.55)); return p.out()
def inset(col, al, lip, r=14, warm=0.0):
    p = Pic(); p.put(hexc(col), a(soft(3, r)) * al); d = soft(3, r); inner = np.clip(1 + d / 16, 0, 1) ** 2 * a(d)
    p.put(np.zeros(3), inner * np.clip(1.1 - yy / N * 1.5, 0, 1) * 0.55); line = a(d) - a(soft(5, r - 2))
    p.put(hexc(lip), line * np.clip(yy / N * 1.6 - 0.75, 0, 1) * 0.75)
    if warm: p.put(hexc('ffb050'), a(d) * warm * np.clip(1 - yy / N * 1.1, 0, 1) ** 1.6); p.put(hexc('ffcf80'), line * np.clip(1.3 - yy / N * 1.5, 0, 1) * 0.8)
    return p.out()
def slot(c, power): # a socket lit from below in the colour of the find
    k = hexc(c); p = Pic(); p.put(hexc('060508'), a(soft(2, 14))); p.put(k * 0.62 + 0.03, a(soft(4, 13))); p.put(k * 0.25, a(soft(4, 13)) * np.clip(yy / N * 1.3 - 0.3, 0, 1)); p.put(np.minimum(k * 1.1 + 0.22, 1), (a(soft(4, 13)) - a(soft(6, 12))) * np.clip(1.2 - yy / N * 1.7, 0, 1))
    p.put(hexc('0c0b10'), a(soft(9, 9))); g = np.exp(-(((xx - N / 2) / 44) ** 2 + ((yy - N * 0.98) / 58) ** 2) * 1.2); p.put(k, a(soft(9, 9)) * g * power)
    p.put(np.zeros(3), a(soft(9, 9)) * np.clip(1 + soft(9, 9) / 9, 0, 1) ** 2 * 0.5); return p.out()
def bar(col=None): # empty rail or its filling
    p = Pic(); w = N / 2; d = np.hypot(np.maximum(X - (w - 28 - 2), 0), np.maximum(Y - (w - 28 - 2), 0)) - 28
    if col is None: p.put(hexc('050407'), a(d) * 0.92); p.put(hexc('77738a'), (a(d) - a(d + 3)) * np.clip(yy / N * 2 - 1, 0, 1) * 0.7)
    else: v = np.interp(yy / N, [0, 0.12, 0.45, 0.55, 1], [1.0, 1.0, 0.82, 0.62, 0.45])[..., None]; p.put(np.ones(3) * v, a(d))
    return p.out()
def glow():
    p = Pic(); g = np.exp(-((xx - N / 2) / 26) ** 2 - ((yy - N * 0.98) / 40) ** 2); p.put(hexc('ffa840'), g * 0.62); return p.out()
def ring_(): # chosen
    p = Pic(); p.put(hexc('ffe6ae'), a(soft(3, 13)) - a(soft(8, 9))); p.put(hexc('ffb84a'), np.clip(1 + soft(8, 9) / 13, 0, 1) ** 2 * a(soft(8, 9)) * 0.45); return p.out()
def rim(): # metal around a portrait, hides its square corners
    p = Pic(); p.put(hexc('17161b'), 1 - a(soft(2, 12))); d = a(soft(2, 12)) - a(soft(7, 9)); p.put(ramp([(0, 'a9a5b5'), (0.4, '55525f'), (1, '2c2a33')]), d); p.put(np.zeros(3), np.clip(1 + soft(7, 9) / 7, 0, 1) ** 2 * a(soft(7, 9)) * 0.6); return p.out()
def pop(): # the plate of a card that opens over everything
    p = Pic(); c = 24; d = cut(8, c); shade(p, np.roll(d, 3, 0), 0.9); p.put(hexc('050407'), a(cut(4, c))); p.put(ramp([(0, 'ffdf9a'), (0.3, 'c08a3c'), (1, '5c3f1f')]), a(cut(7, c - 1))); p.put(hexc('0a090d'), a(cut(10, c - 2)))
    p.put(ramp([(0, '34313d'), (0.35, '221f29'), (1, '17151c')]) * (1 + 0.1 * grain[..., None]), a(cut(12, c - 3))); return p.out()
S = dict(card=inset('15141c', 0.8, '5a5666'), lit=inset('2a2018', 0.92, '8a6a3c', warm=0.2), btn=metal('54525f', '3b3944', '32303a', '25232c', '6d6a78', 'b9b6c6'),
    main=metal('ffc65c', 'e08b28', 'c56d1a', '8f430f', 'ffdf92', 'fff3c4'), off=inset('1a1920', 0.65, '34323c'), pop=pop(), tabon=glow(), pick=ring_(), rail=bar(), fill=bar(1),
    slot0=slot('8c8a96', 0.35), slot1=slot('4f8dff', 0.55), slot2=slot('ffc93a', 0.55), slot3=slot('b45cff', 0.65), slot4=slot('ff7a26', 0.85), trough=inset('08070b', 0.72, '4a4754', r=16), rim=rim())
sheet = np.zeros((N * 5, N * 4, 4))
for i, k in enumerate(S): sheet[i // 4 * N:(i // 4 + 1) * N, i % 4 * N:(i % 4 + 1) * N] = S[k]
Image.fromarray((np.clip(sheet, 0, 1) * 255 + 0.5).astype('uint8')).save(root / 'assets/ui/skin.png')
# the wall behind it all: dark slate, lighter at the top
H, W = 640, 360; g = np.zeros((H, W))
for s, m in [(48, 1.0), (16, 0.5), (5, 0.28)]:
    n = Image.fromarray((rng.random((H, W)) * 255).astype('uint8')); b = np.asarray(n.filter(ImageFilter.GaussianBlur(s)), float); g += (b - b.mean()) / (b.std() + 1e-6) * m
v = (np.arange(H) / H)[:, None]; base = np.interp(v, [0, 0.12, 1], [0.165, 0.115, 0.07]) * (1 + 0.075 * g); base = base[..., None] * np.array([1.0, 0.97, 1.1]); u = np.abs(np.linspace(-1, 1, W))[None, :, None]; base = base * (1 - 0.35 * u ** 3)
Image.fromarray((np.clip(base, 0, 1) * 255).astype('uint8')).save(root / 'assets/ui/wall.png')
print('ok', list(S))
