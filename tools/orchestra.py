"""A small sampler for the score: plays a part with the recorded instruments of VS Chamber Orchestra, Community Edition
(Versilian Studios, CC0), from its .sfz files. Every note picks a take by loudness, short notes get the short bow or tongue,
takes alternate, slow attacks begin a little early, and notes longer than their recording are carried on by a crossfade.
ORCHESTRA = folder with the unpacked library."""
import json, numpy as np, os, re, wave
from scipy.signal import resample_poly
R = 44100
DIR = os.environ.get('ORCHESTRA', os.path.expanduser('~/VSCO-2-CE-SFZ')) + '/'
# instrument of the score: [(highest key, long, short)], fade after the note, share of the hall, is plucked or struck
def by(*a): return list(a)
VL, VA, VC, CB = ('ViolinEnsSusVib', 'ViolinEnsSpic'), ('ViolaEnsSusVib', 'ViolaEnsSpic'), ('CelloEnsSusVib', 'CelloEnsSpic'), ('ContrabassSusVB', 'ContrabassSpic')
SEAT = {
 'violin': (by((127, 'SViolinVib', 'SViolinSpic')), .30, .46, 0), 'viola': (by((47, *VC), (127, *VA)), .35, .44, 0), 'cello': (by((35, *CB), (127, *VC)), .38, .44, 0), 'bass': (by((60, *CB), (127, *VC)), .40, .40, 0),
 'strings': (by((52, *VC), (59, *VA), (127, *VL)), .40, .50, 0), 'slow': (by((54, 'CelloEnsSusVib-Quiet', None), (64, 'ViolaEnsSusVib-Quiet', None), (127, 'ViolinEnsSusVib-Quiet', None)), .60, .55, 0),
 'trem': (by((52, 'CelloEnsTrem', None), (59, 'ViolaEnsTrem', None), (127, 'ViolinEnsTrem', None)), .30, .50, 0), 'pizz': (by((42, 'ContrabassPizz', None), (54, 'CelloEnsPizz', None), (62, 'ViolaEnsPizz', None), (127, 'ViolinEnsPizz', None)), .9, .45, 1),
 'harp': (by((127, 'Harp', None)), 1.6, .48, 1), 'timp': (by((127, 'Timpani', None)), 3.0, .55, 1), 'glock': (by((127, 'Glockenspiel', None)), 3.0, .55, 1), 'marimba': (by((127, 'Marimba', None)), 1.5, .45, 1), 'bells': (by((127, 'TubularBells', None)), 5.0, .60, 1), 'piano': (by((127, 'VSUpright1', None)), .5, .45, 1),
 'horn': (by((127, 'FHornSus', 'FHornStac')), .30, .62, 0), 'trumpet': (by((127, 'TrumpetSusVib', 'TrumpetStac')), .22, .55, 0), 'bone': (by((127, 'TromboneSus', 'TromboneStac')), .25, .55, 0), 'tuba': (by((127, 'TubaSus', 'TubaStac')), .28, .55, 0),
 'brass': (by((54, 'TromboneSus', 'TromboneStac'), (66, 'FHornSus', 'FHornStac'), (127, 'TrumpetSus', 'TrumpetStac')), .28, .58, 0),
 'oboe': (by((127, 'OboeSusVib', 'OboeStac')), .20, .50, 0), 'cor': (by((127, 'OboeSusVib', 'OboeStac')), .22, .52, 0), 'bassoon': (by((127, 'BassoonVib', 'BassoonStac')), .20, .48, 0), 'clar': (by((127, 'ClarinetSus', 'ClarinetStac')), .20, .50, 0), 'flute': (by((127, 'FluteSusVib', 'FluteStac')), .22, .52, 0),
 'drums': (by((127, 'GM-StylePerc', None)), 6.0, .55, 1),
 'organ': (by((47, 'OrganLoudPedal', None), (127, 'OrganLoud', None)), .45, .65, 0),
}
TUNE = json.load(open(os.path.dirname(os.path.abspath(__file__)) + '/orchestra_tune.json'))  # what single recordings are off, in cents, measured
patches, sounds, tuned = {}, {}, {}
def patch(n):
    if n in patches: return patches[n]
    s = open(DIR + n + '.sfz', errors='replace').read(); s = re.sub(r'//[^\n]*', '', s); path = re.search(r'default_path=([^\n\r]*)', s); path = path.group(1).strip().replace('\\', '/') if path else ''
    out = []; group = {}
    for kind, body in re.findall(r'<(\w+)>([^<]*)', s):
        d = dict(re.findall(r'(\w+)=([^\n\r]*?)(?=\s+\w+=|\s*[\n\r]|\s*$)', body))
        if kind == 'group': group = d
        if kind == 'region' and 'sample' in d: d = {**group, **d}; out.append((int(d['lokey']), int(d['hikey']), int(d['pitch_keycenter']), int(d['lovel']), int(d['hivel']), path + d['sample'].strip().replace('\\', '/')))
    patches[n] = out; return out
def sound(f, hit):  # twice the rate, begun where it begins, all takes equally loud
    if f in sounds: return sounds[f]
    with wave.open(DIR + f) as w: k = w.getsampwidth(); c = w.getnchannels(); r = w.getframerate(); b = w.readframes(w.getnframes())
    if k == 3: a = np.frombuffer(b, np.uint8).reshape(-1, 3); x = ((a[:, 0].astype(np.int32) << 8 | a[:, 1].astype(np.int32) << 16 | a[:, 2].astype(np.int32) << 24) >> 8) / 8388608
    else: x = np.frombuffer(b, '<i2') / 32768
    x = x.reshape(-1, c).astype(np.float64); x = np.repeat(x, 2, 1) if c == 1 else x[:, :2]
    if r != R: g = np.gcd(r, R); x = resample_poly(x, R // g, r // g, axis=0)
    m = np.abs(x).max(1); q = int(.02 * R); e = np.sqrt(np.convolve((x ** 2).mean(1), np.ones(q) / q, 'same')); top = e.max(); on = int(np.argmax(e > top * .03)); x = x[max(0, on - 200):]; e = e[max(0, on - 200):]
    x[:100] *= np.linspace(0, 1, 100)[:, None]
    long = e[int(.15 * R):int(3 * R)]; level = top if hit or len(long) < R // 2 else np.sqrt((long ** 2).mean())
    late = 0 if hit else min(.11, np.argmax(e > level * .55) / R)
    alive = np.nonzero(e > level * .12)[0]; end = alive[-1] if len(alive) else len(e)
    sounds[f] = (resample_poly(x / level * .1, 2, 1, axis=0).astype(np.float32), late, end); return sounds[f]
def take(f, semis, hit):
    k = (f, round(semis, 2))
    if k not in tuned:
        x, late, end = sound(f, hit); r = 2 ** (semis / 12); t = np.arange(int((len(x) - 2) / 2 / r)) * 2 * r; i = t.astype(int); u = (t - i)[:, None].astype(np.float32); tuned[k] = (x[i] * (1 - u) + x[i + 1] * u, late, int(end / r))
    return tuned[k]
def carry(x, end, need):  # longer than the recording: the steady middle goes round, seam by seam
    a, b = int(end * .30), int(end * .80); f = min(int(.35 * R), (b - a) // 3); body = x[a:b]; out = x[:b].copy(); w = np.sin(np.linspace(0, np.pi / 2, f))[:, None].astype(np.float32)
    while len(out) < need: out = np.vstack([out[:-f], out[-f:] * w[::-1] + body[:f] * w, body[f:]])
    return out
def part(name, notes, length, seed=1):  # notes: (start s, length s, key, velocity) -> stereo, not yet weighed
    zones, fade, _, hit = SEAT[name]; out = np.zeros((length, 2), np.float32); g = np.random.default_rng(seed); used = {}
    for t, d, p, v in notes:
        z = next(z for z in zones if p <= z[0]); short = not hit and d < .27 and z[2]; P = patch(z[2] if short else z[1]); vel = v * .9
        near = min(max(0, q[0] - p, p - q[1]) for q in P); L = [q for q in P if max(0, q[0] - p, p - q[1]) == near]; loud = min(max(0, q[3] - vel, vel - q[4]) for q in L); L = [q for q in L if max(0, q[3] - vel, vel - q[4]) == loud]
        if len(L) > 1: L = [q for q in L if q[5] != used.get(p)] or L
        q = L[g.integers(len(L))]; used[p] = q[5]; x, late, end = take(q[5], p - q[2] - TUNE.get(q[5], 0) / 100 + (0 if hit else g.normal(0, .03)).__round__(2), hit or bool(short)); amp = (v / 100) ** 1.7
        if hit: n = min(len(x), int((d + fade) * R)); cut = int(fade * R)
        elif short: n = min(len(x), int((d + .35) * R)); cut = int(.2 * R)
        else:
            n = int((d + late + fade) * R); cut = int(fade * R)
            if n > end: x = carry(x, end, n)
            n = min(n, len(x))
        y = x[:n].copy(); cut = min(cut, n); y[-cut:] *= np.cos(np.linspace(0, np.pi / 2, cut))[:, None] ** 2; i = max(0, int((t - late) * R)); m = min(n, length - i)
        if m > 0: out[i:i + m] += y[:m] * amp
    sounds.clear(); tuned.clear(); return out  # a whole orchestra would not fit into memory
