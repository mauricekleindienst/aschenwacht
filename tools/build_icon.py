"""The app icon, painted from scratch: an ember held by a shield of dark steel. python3 tools/build_icon.py"""
import numpy as np, pathlib
from PIL import Image, ImageDraw, ImageFilter
root = pathlib.Path(__file__).parent.parent; N = 1536; C = N / 2; rng = np.random.default_rng(4)
Y, X = np.mgrid[0:N, 0:N].astype(np.float32); U = (X - C) / C; V = (Y - C) / C

def noise(cells, seed): # soft clouds
    r = np.random.default_rng(seed).random((cells, cells)); return np.asarray(Image.fromarray((r * 255).astype('uint8')).resize((N, N), Image.BICUBIC), np.float32) / 255
def cloud(seed): return sum(noise(c, seed + c) * w for c, w in [(5, .5), (11, .28), (23, .14), (60, .08)])
def mask(pts): m = Image.new('L', (N, N)); ImageDraw.Draw(m).polygon([(C + x * C, C + y * C) for x, y in pts], fill=255); return np.asarray(m, np.float32) / 255
def blur(a, r): return np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(r)), np.float32) / 255
def curve(pts, n=40): # smooth closed line through the points
    P = np.array(pts); out = []
    for i in range(len(P)):
        a, b, c, d = P[i - 1], P[i], P[(i + 1) % len(P)], P[(i + 2) % len(P)]
        for t in np.linspace(0, 1, n, endpoint=False): out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return [tuple(p) for p in out]
def over(img, col, a): return img * (1 - a[..., None]) + np.array(col, np.float32) * a[..., None]
def shield(s): # heater shield, scaled about its middle
    half = [(0, -.66), (.30, -.60), (.56, -.62), (.57, -.20), (.50, .16), (.30, .46), (0, .70)]; pts = []
    def bez(p, q, r, n=30): return [tuple((1 - t) ** 2 * np.array(p) + 2 * t * (1 - t) * np.array(q) + t * t * np.array(r)) for t in np.linspace(0, 1, n)]
    right = bez((0, -.66), (.28, -.50), (.58, -.60)) + bez((.58, -.60), (.64, .22), (0, .72)); pts = right + [(-x, y) for x, y in reversed(right)]
    return mask([(x * s, (y - .02) * s + .02) for x, y in pts])

def paint():
    R = np.hypot(U, V); img = np.zeros((N, N, 3), np.float32)
    k = np.clip(1.15 - R * .95, 0, 1) ** 1.4; img += k[..., None] * np.array([.42, .10, .035]) + np.array([.035, .02, .03])
    img *= (.65 + .7 * cloud(1))[..., None]
    ang = np.arctan2(V - .02, U); rays = np.clip(np.sin(ang * 14 + cloud(9) * 5) * .5 + .3, 0, 1) * np.clip(1.2 - R, 0, 1); img += rays[..., None] * np.array([.30, .09, .02])
    outer, rim, inner = shield(1.10), shield(1.06), shield(.90)
    img *= (1 - .75 * blur(np.roll(outer, 34, 0), 40))[..., None]
    img = over(img, [.03, .018, .015], outer)
    # the rim: hammered gold, lit from above on the left
    h = blur(rim - inner, 9); gy, gx = np.gradient(h); lit = np.clip(.5 + (-gx * .6 - gy) * 28, 0, 1); tex = .85 + .3 * noise(90, 3); lo, mid, hi = np.array([.20, .09, .03]), np.array([.72, .42, .13]), np.array([1, .88, .52])
    gold = np.where(lit[..., None] < .5, lo + (mid - lo) * lit[..., None] * 2, mid + (hi - mid) * (lit[..., None] - .5) * 2) * tex[..., None]
    a = np.clip(rim - inner, 0, 1)[..., None]; img = img * (1 - a) + gold * a
    # the field: dark steel with the glow of the ember on it
    steel = (np.array([.085, .07, .085]) * (.6 + .9 * cloud(5))[..., None]); g = np.clip(1 - np.hypot(U * 1.25, V - .14) / .62, 0, 1) ** 1.6; steel = steel + g[..., None] * np.array([.62, .16, .03])
    img = img * (1 - inner[..., None]) + steel * inner[..., None]
    edge = np.clip(inner - blur(inner, 22), 0, 1) * inner; img *= (1 - .9 * edge)[..., None]
    # the flame, in four layers from red to white
    wob = lambda s: [(x * s, .40 + (y - .40) * s) for x, y in F]
    F = [(0, .47), (.22, .42), (.35, .22), (.31, .00), (.20, -.15), (.215, -.02), (.13, .03), (.12, -.20), (.02, -.40), (-.03, -.55), (-.07, -.36), (-.18, -.18), (-.20, -.04), (-.27, -.13), (-.34, .06), (-.34, .25), (-.21, .42)]
    body = mask(curve(wob(1.0))); img += blur(body, 70)[..., None] * np.array([.75, .22, .03]) * 1.0; img += blur(body, 22)[..., None] * np.array([.5, .16, .02])
    for s, c, soft in [(1.0, (.80, .13, .02), 3), (.83, (1.0, .37, .03), 9), (.62, (1.0, .68, .12), 12), (.40, (1.0, .93, .55), 14), (.22, (1, 1, .9), 14)]:
        img = over(img, c, blur(mask(curve(wob(s))), soft))
    img *= 1 + .16 * (cloud(12) - .5)[..., None] * body[..., None]
    # sparks
    d = Image.new('L', (N, N)); D = ImageDraw.Draw(d)
    for _ in range(46):
        x = rng.normal(0, .34); y = rng.uniform(-.95, .1); r = rng.uniform(3, 11) * (1 - .3 * abs(x)); D.ellipse([C + x * C - r, C + y * C - r * 1.3, C + x * C + r, C + y * C + r * 1.3], fill=int(rng.uniform(120, 255)))
    sp = np.asarray(d, np.float32) / 255; img += sp[..., None] * np.array([1, .72, .3]) + (blur(sp, 14) * 2.2)[..., None] * np.array([1, .35, .06])
    # light along the upper edge of the shield
    img += (np.clip(rim - np.roll(rim, 8, 0), 0, 1) * .5)[..., None] * np.array([1, .9, .6])
    return Image.fromarray((np.clip(img, 0, 1) ** .92 * 255).astype('uint8'))

full = paint(); full.resize((512, 512), Image.LANCZOS).save(root / 'assets/icon.png')
# Android puts its own shape over the picture: motif within the middle two thirds, background to the edge
big = full.resize((432, 432), Image.LANCZOS); bg = big.resize((10, 10), Image.BOX).resize((432, 432), Image.BICUBIC).point(lambda v: v // 3)
small = full.resize((288, 288), Image.LANCZOS); m = Image.fromarray((np.clip(shield(1.10), 0, 1) * 255).astype('uint8')).resize((288, 288), Image.LANCZOS)
fg = Image.new('RGBA', (432, 432)); fg.paste(small, (72, 72), m); fg.save(root / 'assets/icon_front.png'); bg.save(root / 'assets/icon_back.png')
a = np.asarray(small.convert('L'), np.float32); a = np.clip((a - 60) / 110, 0, 1) * np.asarray(m, np.float32) / 255
mono = np.zeros((432, 432, 4), 'uint8'); mono[..., :3] = 255; mono[72:360, 72:360, 3] = (a * 255).astype('uint8'); Image.fromarray(mono).save(root / 'assets/icon_mono.png')
