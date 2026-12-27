#!/usr/bin/env python3
"""The score of the game, written out note by note. Recorded orchestra: VS Chamber Orchestra CE (CC0, tools/orchestra.py); choir, celesta, lute, pan flute and drums: MuseScore General (MIT).
Usage: build_music.py [track ...]   needs fluidsynth, ffmpeg, numpy, scipy; ORCHESTRA=<folder of VSCO-2-CE-SFZ> BANK=<MuseScore_General.sf2>; FluidR3_GM.sf2 as the scale the parts are weighed on"""
import numpy as np, os, random, struct, subprocess, sys, tempfile, wave, zlib
from concurrent.futures import ProcessPoolExecutor
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import orchestra
OUT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/assets/music/'
SF = '/usr/share/sounds/sf2/FluidR3_GM.sf2'; BANK = os.environ.get('BANK', SF)
N = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)
P = dict(piano=0, celesta=8, glock=9, marimba=12, bells=14, organ=19, lute=24, violin=40, viola=41, cello=42, bass=43, trem=44, pizz=45, harp=46, timp=47, strings=48,
         slow=49, choir=52, ooh=53, trumpet=56, bone=57, tuba=58, horn=60, brass=61, oboe=68, cor=69, bassoon=70, clar=71, flute=73, pan=75, warm=89, taiko=116)
Q = {'': (0, 4, 7), 'm': (0, 3, 7), 'dim': (0, 3, 6), 'sus': (0, 5, 7), '7': (0, 4, 7, 10), 'm7': (0, 3, 7, 10)}
def pc(s): return (N[s[0]] + s.count('#') - s[1:].count('b')) % 12
def note(s):
    i = len(s) - 1; return 12 * (int(s[i]) + 1) + N[s[0]] + s.count('#') - s[1:].count('b')
def chord(s):
    k = 2 if len(s) > 1 and s[1] in '#b' else 1; r = pc(s[:k]); return r, [(r + q) % 12 for q in Q[s[k:]]]
def mel(txt):
    out = []
    for w in txt.replace('|', ' ').split(): n, d = w.split(':'); out.append((None if n == 'r' else note(n), float(d)))
    return out
TRIM = dict(harp=1.1, timp=1.1, taiko=1.1, brass=.9, trumpet=.85, trem=.85, organ=.9)  # by ear of the meters
WAR = 'katakomben bruthoehlen pestgewoelbe glutminen frostgruft aschefelder schneepass tiefe glas sonne nordlicht labyrinth lange_nacht'.split()  # places where people fight
class Song:
    def __init__(s, bpm, beats=4, seed=1): s.bpm, s.bb, s.ev, s.ch, s.pos, s.r, s.map = bpm, beats, [], {}, 0.0, random.Random(seed), {}
    def inst(s, name, vol, pan):  # one MIDI channel per instrument and seat
        k = (name, pan)
        if k not in s.ch:
            c = len(s.ch); c += c >= 9; c += c >= 25; s.ch[k] = c; h = c & 15  # every seat is played on its own, so there may be more than sixteen
            s.ev += [(0, 0, bytes([0xC0 | h, P[name]]), c), (0, 1, bytes([0xB0 | h, 7, vol]), c), (0, 1, bytes([0xB0 | h, 10, pan]), c), (0, 1, bytes([0xB0 | h, 91, 40]), c)]
        return s.ch[k]
    def n(s, c, t, d, p, v, loose=.012):
        t = max(0, t + s.r.gauss(0, loose) * s.bpm / 60); v = int(max(8, min(124, v + s.r.gauss(0, 3))))
        s.ev += [(t, 3, bytes([0x90 | c & 15, p, v]), c), (t + max(.05, d), 2, bytes([0x80 | c & 15, p, 0]), c)]
    def swell(s, c, t, d, a, b):
        for i in range(17): s.ev.append((t + d * i / 16, 1, bytes([0xB0 | c & 15, 11, int(a + (b - a) * i / 16)]), c))
    # --- parts, all relative to the running section ---------------------------------------------
    def line(s, name, m, v=80, tr=0, vol=100, pan=64, leg=.98, at=0.0, stretch=1.0):
        c = s.inst(name, vol, pan); t = s.pos + at; tot = sum(d for _, d in m) * stretch; x = 0
        for i, (p, d) in enumerate(m):
            d *= stretch
            if p is not None:
                arc = np.sin(np.pi * min(1, x / tot * 1.15)) * 10; top = 5 if d >= 2 * stretch else 0
                s.n(c, t + x, d * leg, p + tr, v + arc + top - 4 * (x % s.bb != 0))
                if d >= 1.5: s.swell(c, t + x, d * .6, 88, 118)
                else: s.swell(c, t + x, .05, 104, 104)
            x += d
    def second(s, name, m, ch, v=66, vol=84, pan=80, tr=0):  # an inner voice: the next chord tone at least a third below
        out = []; x = 0
        for p, d in m:
            tones = s.at(ch, x)[1]; q = None
            if p is not None:
                q = p - 3
                while q % 12 not in tones: q -= 1
            out.append((q, d)); x += d
        s.line(name, out, v, tr, vol, pan)
    def at(s, ch, x):
        b = ch[int(x // s.bb) % len(ch)].split('/'); return chord(b[int((x % s.bb) / s.bb * len(b))])
    def spans(s, ch):
        x = 0
        for bar in ch:
            for h in bar.split('/'): d = s.bb / len(bar.split('/')); s.map[round(s.pos + x, 3)] = chord(h); yield x, d, chord(h); x += d
    def pad(s, name, ch, v=58, lo=55, vol=84, pan=64, k=3, a=80, b=108):  # close voicing, every voice moves as little as possible
        c = s.inst(name, vol, pan); last = None
        for x, d, (r, t) in s.spans(ch):
            best = None
            for base in range(lo, lo + 12):
                if base % 12 in t:
                    v0 = [base]; q = base + 1
                    while len(v0) < k:
                        if q % 12 in t: v0.append(q)
                        q += 1
                    cost = sum(abs(i - j) for i, j in zip(v0, last)) if last else abs(base - lo - 3)
                    if best is None or cost < best[0]: best = (cost, v0)
            last = best[1]
            for p in last: s.n(c, s.pos + x, d * 1.02, p, v)
        for i in range(0, len(ch), 4): L = min(4, len(ch) - i) * s.bb; s.swell(c, s.pos + i * s.bb, L * .6, a, b); s.swell(c, s.pos + i * s.bb + L * .62, L * .36, b, a)
    def low(s, name, ch, v=66, lo=36, vol=90, pan=64, pat=((0, 1.0),)):  # bass; pattern in bars: (start, length)
        c = s.inst(name, vol, pan)
        for x, d, (r, t) in s.spans(ch):
            p = lo + (r - lo) % 12
            for i, (a, l) in enumerate(pat): s.n(c, s.pos + x + a * d, l * d * .95, p + (7 if len(pat) > 2 and i == len(pat) - 1 and p < lo + 6 else 0), v - 6 * (i > 0))
        s.swell(c, s.pos, .1, 105, 105)
    def arp(s, name, ch, step=.5, pat=(0, 1, 2, 3, 4, 3, 2, 1), v=54, lo=50, vol=88, pan=44, ring=2.5):
        c = s.inst(name, vol, pan)
        for x, d, (r, t) in s.spans(ch):
            base = lo + (r - lo) % 12; tones = [base + (q - r) % 12 + 12 * o for o in range(3) for q in t]
            for i in range(int(round(d / step))): s.n(c, s.pos + x + i * step, step * ring, tones[pat[i % len(pat)] % len(tones)], v + 6 * (i == 0) + 3 * (i % 4 == 0))
    def drum(s, name, pat, bars, p, v=80, vol=100, pan=64, d=.4):  # pat: (beat, loudness) per bar
        c = s.inst(name, vol, pan)
        for b in range(bars):
            for t, l in pat: s.n(c, s.pos + b * s.bb + t, d, p[0] if isinstance(p, list) and t % 2 == 0 else (p[-1] if isinstance(p, list) else p), v * l, .006)
    def hit(s, notes, bars, v=70):  # orchestral percussion on the drum channel: 49 cymbal, 36 bass drum
        for b in bars: 
            for p in notes: s.n(9, s.pos + b * s.bb, 2, p, v)
    def roll(s, name, beat, beats, p, v0=30, v1=95, vol=100):
        c = s.inst(name, vol, 64); k = int(beats * 6)
        for i in range(k): s.n(c, s.pos + beat + i / 6, .2, p, v0 + (v1 - v0) * i / k)
    def perc(s, pat, bars, key, v=70):  # recorded percussion, keys as in GM-StylePerc: 36 bass drum, 46 gong, 49 crash, 47 swell, 54 tambourine, 63 65 congas, 67 anvil, 75 claves, 76 77 log drums, 81 triangle
        for b in range(bars):
            for t, l in pat: s.n(9, s.pos + b * s.bb + t, 1.5, key, v * l, .006)
    def go(s, bars): s.pos += bars * s.bb
    def war(s, name):  # the same piece when it gets dangerous: drums, driving low strings and brass over the very same chords; heard on top of it
        w = Song(s.bpm, s.bb, 99); bars = int(round(s.pos / s.bb)); K = sorted(s.map); fast = 60 / s.bpm < .3
        step = .25 if 30 / s.bpm > .36 else (.5 if not fast else 1.0)  # the drive always runs at three to five notes a second
        n = int(s.bb / step); per = max(1, round(1 / step)); low = w.inst('cello', 112, 74); deep = w.inst('bass', 112, 56); hot = w.inst('bone', 96, 82); cor = w.inst('horn', 100, 46); tk = w.inst('taiko', 110, 64); tb = w.inst('timp', 100, 58)
        heavy = [0, 2, 4] if s.bb == 7 else ([0] if s.bb == 3 else ([0, 3] if s.bb == 5 else [0, 2]))
        for b in range(bars):
            w.pos = b * s.bb; now = lambda x: s.map[max([q for q in K if q <= w.pos + x + 1e-6] or K[:1])]; big = b % 8 >= 4; last = b % 8 == 7
            for i in range(n):
                x = i * step; r, t = now(x); on = i % per == 0; gallop = per == 4 and i % 4 == 1
                if gallop and not big: continue
                p = 36 + (r - 36) % 12; p += 12 if i == n - per else (7 if i % per and i // per % 2 and 7 in [(q - r) % 12 for q in t] else 0)
                w.n(low, w.pos + x, step * .6, p, 104 if x in heavy else (88 if on else 70), .006)
                if on and (x in heavy or big): w.n(deep, w.pos + x, step * .7, 26 + (r - 26) % 12, 92 if x in heavy else 72, .006)
                if on or big and i % 2: w.n(tk, w.pos + x, .4, 41 if x in heavy else 48, 104 if x in heavy else (60 if on else 40), .006)
            r, t = now(0); w.n(tb, w.pos, .8, 36 + (r - 36) % 12 + (12 if (r - 36) % 12 < 2 else 0), 92 if b % 2 == 0 else 74, .006); w.perc(((0, 1),), 1, 36, 84 if b % 2 == 0 else 62)
            for x in ([0] if b % 2 == 0 else [heavy[-1]]) if not big else heavy:  # brass answers in short chords
                r, t = now(x); d = min(1.0, s.bb / 4) * (1 if x else 1.5)
                for q in t[:3]: w.n(hot, w.pos + x, d, 46 + (q - 46) % 12, 84 if big else 66, .008); w.n(cor, w.pos + x, d, 53 + (q - 53) % 12, 82 if big else 64, .008)
            if last: w.roll('timp', s.bb / 2, s.bb / 2, 36 + (now(s.bb / 2)[0] - 36) % 12 + 0, 30, 96); w.perc(((s.bb / 2, 1),), 1, 47, 70)
            if b % 8 == 0 and b: w.perc(((0, 1),), 1, 49, 74)
        w.pos = s.pos; w.render(name + '_kampf', gain=-17.5)
    # --- to sound ---------------------------------------------------------------------------------
    def synth(s, E, d, bank, need):
        T = 960; ev = sorted(E, key=lambda e: (e[0], e[1])); trk = bytearray(b'\x00\xff\x51\x03' + int(6e7 / s.bpm).to_bytes(3, 'big')); now = 0
        def var(n):
            o = [n & 127]; n >>= 7
            while n: o.append(n & 127 | 128); n >>= 7
            return bytes(o[::-1])
        for t, _, b, _ in ev: k = int(t * T); trk += var(k - now) + b; now = k
        trk += var(int(6 * s.bpm / 60 * T)) + b'\xff\x2f\x00'
        open(d + '/a.mid', 'wb').write(b'MThd' + struct.pack('>IHHH', 6, 0, 1, T) + b'MTrk' + struct.pack('>I', len(trk)) + trk)
        subprocess.run(['fluidsynth', '-ni', '-q', '-g', '0.35', '-r', '44100', '-o', 'synth.reverb.active=0', '-o', 'synth.chorus.active=0', '-o', 'synth.polyphony=512', '-F', d + '/a.wav', bank, d + '/a.mid'], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        with wave.open(d + '/a.wav') as w: x = np.frombuffer(w.readframes(w.getnframes()), '<i2').reshape(-1, 2).astype(np.float64) / 32768
        return np.vstack([x[:need], np.zeros((max(0, need - len(x)), 2))])
    def render(s, name, tail=5.0, loop=True, gain=-15.0):
        if name in WAR: s.war(name)
        if os.environ.get('ONLY') == 'war' and not name.endswith('_kampf'): return
        d = tempfile.mkdtemp(); sec = 60 / s.bpm; L = int(s.pos * sec * 44100); need = L + int(tail * 44100); dry = np.zeros((need, 2)); send = np.zeros((need, 2))
        for (inst, pan), c in list(s.ch.items()) + [(('drums', 64), 9)]:  # every seat on its own: weighed against the plain bank, so that the balance stays as written
            E = [e for e in s.ev if e[3] == c]
            if not any(e[2][0] >> 4 == 9 for e in E): continue
            old = s.synth(E, d, SF, need); wet = .5
            if inst in orchestra.SEAT:
                on = {}; notes = []; cc = [(0, 127)]
                for t, _, b, _ in sorted(E, key=lambda e: (e[0], e[1])):
                    if b[0] >> 4 == 9: on.setdefault(b[1], []).append((t, b[2]))
                    elif b[0] >> 4 == 8 and on.get(b[1]): a, v = on[b[1]].pop(0); notes.append((a * sec, (t - a) * sec, b[1], v))
                    elif b[0] >> 4 == 11 and b[1] == 11: cc.append((t * sec, b[2]))
                x = orchestra.part(inst, sorted(notes), need, 7 + c).astype(np.float64); wet = orchestra.SEAT[inst][2]
                if len(cc) > 1: a = np.array(cc[1:]); x *= (np.interp(np.arange(need) / 44100, a[:, 0], a[:, 1])[:, None] / 127) ** 2
                th = (pan - 64) / 64 * .8; mid = x.mean(1); side = (x[:, 0] - x[:, 1]) / 2 * .7; x = np.stack([(mid + side) * np.cos((th + 1) * np.pi / 4), (mid - side) * np.sin((th + 1) * np.pi / 4)], 1) * 1.41
            else: x = s.synth(E, d, BANK, need); wet = {'choir': .75, 'ooh': .75, 'taiko': .5}.get(inst, .55)
            q = lambda y: np.sqrt((y[(y ** 2).mean(1) > (y ** 2).mean() * .05] ** 2).mean()) if abs(y).max() > 0 else 1
            x *= q(old) / max(1e-9, q(x)) * TRIM.get(inst, 1); dry += x; send += x * wet / .42
        x = dry
        # a stone hall: early reflections, then a dense tail that loses its highs
        g = np.random.default_rng(3); m = int(2.8 * 44100); t = np.arange(m) / 44100; f = np.fft.rfftfreq(m, 1 / 44100); ir = np.zeros((m, 2))
        for c in (0, 1):
            for lo, hi, q in ((90, 700, 2.5), (700, 2600, 3.2), (2600, 8000, 5.5)):
                ir[:, c] += np.fft.irfft(np.fft.rfft(g.normal(size=m)) * ((f > lo) & (f < hi)), m) * np.exp(-t * q)
            ir[:int(.018 * 44100), c] = 0
            for k in range(7): ir[int((.011 + .009 * k + .003 * g.random()) * 44100), c] += 3.0 * .75 ** k
        ir /= np.sqrt((ir ** 2).sum(0)); n = 1 << int(np.ceil(np.log2(len(x) + m))); wet = np.fft.irfft(np.fft.rfft(send, n, axis=0) * np.fft.rfft(ir, n, axis=0), n, axis=0)[:len(x)]
        x = x * .8 + wet * .42
        # mastering: less wool around 350 Hz, more air above 3 kHz, nothing below 32 Hz
        n = len(x); q = np.fft.rfftfreq(n, 1 / 44100); eq = 1 / (1 + (32 / np.maximum(q, 1)) ** 4) * 10 ** ((-2.6 * np.exp(-(np.log2(np.maximum(q, 1) / 350) / .9) ** 2) + 4.5 / (1 + (3000 / np.maximum(q, 1)) ** 2)) / 20)
        x = np.fft.irfft(np.fft.rfft(x, axis=0) * eq[:, None], n, axis=0)
        if loop: y = x[:L].copy(); y[:len(x) - L] += x[L:]; x = y  # the last notes ring into the new beginning
        if loop:  # quiet passages stay quiet, but a phone in a bus must still carry them
            k = 4 * 44100; e = np.sqrt(np.convolve(np.concatenate([x[-k:], x, x[:k]]).__pow__(2).mean(1)[::441], np.ones(800) / 800, 'same')); e = np.interp(np.arange(len(x)) + k, np.arange(len(e)) * 441, e); x = x * np.clip((e / np.median(e)) ** -.38, .75, 1.9)[:, None]
        rms = np.sqrt((x ** 2).mean()); x *= 10 ** (gain / 20) / rms; x = np.tanh(x * 1.05) / 1.05  # soft ceiling
        pk = abs(x).max(); x *= min(1, .93 / pk)
        if '/' in name: x = np.repeat(x.mean(1, keepdims=True), 2, 1); e = np.nonzero(abs(x[:, 0]) > .003)[0][-1] + 1; x = x[:e]; x[-2000:] *= np.linspace(1, 0, 2000)[:, None]
        with wave.open(d + '/b.wav', 'wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(44100); w.writeframes((x * 32767).astype('<i2').tobytes())
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', d + '/b.wav', *(['-ac', '1'] if '/' in name or name.endswith('_kampf') else []), '-c:a', 'libvorbis', '-q:a', '2' if name.endswith('_kampf') else '3.5', OUT + name + '.ogg'], check=True)
        print('%-12s %5.1f s  %d Stimmen  Spitze %.2f  Naht %.3f' % (name, len(x) / 44100, len(s.ch), abs(x).max(), abs(x[0] - x[-1]).max()))

# === The main theme: a fifth that climbs out of the ashes and falls back ===========================
TA = mel('D4:1.5 E4:.5 F4:1 A4:1 | Bb4:2 A4:1 F4:1 | C5:1.5 Bb4:.5 A4:1 F4:1 | G4:3 E4:1 | F4:1.5 G4:.5 A4:1 D5:1 | D5:1.5 C5:.5 Bb4:1 G4:1 | F4:1.5 D4:.5 E4:2 | D4:4')
CA = 'Dm Bb F C Dm Gm Bb/A Dm'.split()
TB = mel('A4:1 C5:1 F5:2 | E5:1.5 D5:.5 C5:1 G4:1 | A4:1 D5:1 F5:1.5 E5:.5 | D5:3 C5:.5 Bb4:.5 | Bb4:1 D5:1 G5:1.5 F5:.5 | F5:1 E5:.5 D5:.5 A4:2 | Bb4:1.5 A4:.5 G4:1 E4:1 | A4:2 C#5:2')
CB = 'F C Dm Bb Gm Dm Gm A'.split()
def tr(ch, k):
    names = 'C C# D Eb E F F# G Ab A Bb B'.split(); out = []
    for b in ch:
        o = []
        for h in b.split('/'): i = 2 if len(h) > 1 and h[1] in '#b' else 1; o.append(names[(pc(h[:i]) + k) % 12] + h[i:])
        out.append('/'.join(o))
    return out

def katakomben():  # "Aschenwacht": the theme, first alone, then carried by everyone
    s = Song(76, seed=2); I = 'Dm Dm Bb Dm'.split()
    s.arp('harp', I, .5, v=50); s.pad('slow', I, 40, 50, 80); s.low('bass', I, 50, 26); s.go(4)
    s.line('cello', TA, 84, -12, 112, 74); s.arp('harp', CA, .5, v=48); s.pad('slow', CA, 42, 53, 78); s.low('bass', CA, 52, 26); s.go(8)
    s.line('horn', TA, 78, 0, 100, 50); s.second('viola', TA, CA, 58, 84, 78); s.arp('harp', CA, .5, v=50); s.pad('strings', CA, 50, 50, 82); s.low('bass', CA, 60, 26); s.line('flute', TB[:4] + [(None, 28)], 50, 12, 70, 84); s.drum('timp', ((0, 1),), 8, 38, 46); s.go(8)
    s.line('strings', TB, 88, 0, 82, 64); s.line('oboe', TB, 66, 0, 80, 82); s.second('horn', TB, CB, 64); s.pad('choir', CB, 58, 53, 86); s.arp('harp', CB, .5, v=56); s.low('bass', CB, 68, 26); s.low('cello', CB, 66, 38, pan=74); s.drum('timp', ((0, 1), (3.5, .6)), 7, 45, 56); s.roll('timp', 28, 4, 45, 30, 90); s.go(8)
    s.line('strings', TA, 98, 12, 82, 64); s.line('horn', TA, 92, 0, 100, 50); s.second('viola', TA, CA, 74, 84, 78); s.pad('choir', CA, 74, 55, 86); s.pad('brass', CA, 52, 48, 62, 76); s.arp('harp', CA, .25, v=52, pat=(0, 1, 2, 3, 4, 5, 4, 3)); s.low('bass', CA, 84, 26, pat=((0, .5), (.5, .5))); s.drum('timp', ((0, 1), (2, .7), (3, .5), (3.5, .7)), 8, [38, 45], 78); s.hit([49], [0, 4], 62); s.go(8)
    s.line('cello', mel('F4:1.5 D4:.5 E4:2 | D4:4 | D4:1.5 E4:.5 F4:1 A4:1 | A4:4'), 66, -12, 112, 74); O = 'Bb/A Dm Dm Dm'.split(); s.arp('harp', O, .5, v=44); s.pad('slow', O, 38, 50, 78); s.low('bass', O, 48, 26); s.go(4)
    s.render('katakomben')

def bruthoehlen():  # a crooked waltz for things with too many legs
    s = Song(132, 3, 5); A = 'Gm D Gm Cm Eb Cm D Gm'.split(); B = 'Eb Bb Cm Gm Ab Eb D D'.split(); I = 'Gm Gm D Gm'.split()
    a = mel('G4:1 A4:.5 Bb4:.5 D5:1 | C5:1 A4:1 F#4:1 | G4:1 Bb4:1 D5:1 | Eb5:2 D5:1 | G5:1 F5:.5 Eb5:.5 Bb4:1 | C5:1 D5:.5 Eb5:.5 C5:1 | D5:1 C5:.5 A4:.5 F#4:1 | G4:3')
    b = mel('Bb4:1 Eb5:1 G5:1 | F5:2 D5:1 | Eb5:1 D5:.5 C5:.5 G4:1 | Bb4:2 G4:1 | C5:1 Eb5:1 Ab5:1 | G5:1.5 F5:.5 Eb5:1 | D5:1 Eb5:.5 D5:.5 C5:1 | A4:1 F#4:1 D4:1')
    def waltz(ch, v): # bass on one, plucked chords on two and three
        s.low('pizz', ch, v + 14, 31, 104, 60, ((0, .3),)); c = s.inst('pizz', 104, 60); m = s.inst('marimba', 92, 88)
        for x, d, (r, t) in s.spans(ch):
            for k in (1, 2):
                for q in t: s.n(c, s.pos + x + k, .3, 55 + (q - 55) % 12, v)
            for k, q in ((.5, 0), (1.5, 1), (2, 2), (2.5, 1)): s.n(m, s.pos + x + k, .4, 67 + (t[q] - 67) % 12, v - 8)
    waltz(I, 48); s.go(4)
    s.line('bassoon', a, 88, -12, 116, 48, .8); waltz(A, 50); s.go(8)
    s.line('clar', a, 80, 0, 96, 80, .85); s.second('bassoon', a, A, 74, 116, 48); waltz(A, 54); s.pad('trem', A, 40, 55, 66); s.go(8)
    s.line('violin', b, 88, 0, 92, 50); s.line('flute', b, 62, 12, 76, 84); s.pad('slow', B, 52, 55, 80); waltz(B, 54); s.low('bass', B, 60, 31); s.go(8)
    s.pad('trem', I, 58, 58, 80, a=50, b=118); s.line('bassoon', mel('G3:1 A3:.5 Bb3:.5 G3:1 | F#3:1 G3:.5 A3:.5 D3:1 | A3:1 Bb3:.5 C4:.5 F#3:1 | G3:3'), 90, 0, 116, 48, .7); s.drum('taiko', ((0, 1), (1.5, .5)), 4, 48, 62); s.go(4)
    for k, (m, ch) in enumerate(((a, A), (b, B))):
        s.line('strings', m, 92, 0, 84, 60); s.line('clar', m, 74, 0, 96, 80); s.second('horn', m, ch, 70, 88, 40); waltz(ch, 60); s.low('bass', ch, 74, 31); s.drum('taiko', ((0, 1), (2, .5), (2.5, .6)), 8, 48, 72); s.line('glock', [(p, d) for p, d in m], 44, 12, 60, 96); s.go(8)
    s.line('bassoon', a, 78, -12, 116, 48, .8); s.line('pan', a, 54, 0, 78, 84); waltz(A, 46); s.go(8); waltz(I, 42); s.go(4)
    s.render('bruthoehlen')

def pestgewoelbe():  # a mass nobody came back from; E phrygian
    s = Song(66, seed=7); A = 'Em F Em Dm C F B Em'.split(); B = 'Am Em F C Am Em F B'.split(); I = 'Em F Em Em'.split()
    a = mel('B4:2 C5:1 B4:1 | A4:3 F4:1 | G4:1.5 A4:.5 B4:1 G4:1 | F4:2 D4:2 | E4:1 G4:1 C5:1.5 B4:.5 | A4:2 C5:1 A4:1 | B4:2 A4:1 F#4:1 | E4:4')
    b = mel('C5:1 D5:1 E5:2 | D5:1 B4:1 G4:2 | A4:1 C5:1 F5:1.5 E5:.5 | E5:2 C5:2 | C5:1 B4:.5 A4:.5 E5:2 | D5:1 C5:.5 B4:.5 G4:2 | F4:1 A4:1 C5:1 A4:1 | B4:2 D#5:2')
    def toll(bars, v=62): s.drum('bells', ((0, 1),), 1, 52, v, 92, 70, 6); [s.n(s.inst('bells', 92, 70), s.pos + i * 4, 6, 52, v) for i in range(2, bars, 2)]
    s.pad('ooh', I, 52, 52, 92); s.low('bass', I, 56, 28); toll(4); s.go(4)
    s.line('cor', a, 82, 0, 112, 52); s.pad('slow', A, 42, 52, 80); s.low('bass', A, 56, 28); s.arp('harp', A, 1, (0, 2, 4, 2), 44, 52, 84, 84, 2); toll(8, 50); s.go(8)
    s.pad('organ', B, 46, 52, 66, 64); s.line('choir', b, 84, 0, 104, 64); s.second('viola', b, B, 64, 88, 84); s.low('cello', B, 66, 36, pan=44); s.low('bass', B, 64, 28); s.drum('timp', ((0, 1), (2.5, .5), (3, .6)), 8, 40, 48); s.go(8)
    s.line('strings', a, 88, 0, 84, 58); s.line('cor', a, 74, 0, 112, 52); s.second('horn', a, A, 66, 90, 84); s.pad('choir', A, 70, 52, 104); s.pad('organ', A, 44, 48, 66); s.low('bass', A, 78, 28); toll(8, 66); s.drum('timp', ((0, 1), (3, .5), (3.5, .7)), 8, 40, 62); s.go(8)
    s.line('viola', mel('B3:2 C4:1 B3:1 | A3:3 F3:1 | G3:2 F3:2 | E3:4'), 62, 0, 88, 84); s.pad('ooh', 'Em F Em Em'.split(), 44, 52, 92); s.low('bass', I, 48, 28); toll(4, 44); s.go(4)
    s.render('pestgewoelbe')

def glutminen():  # hammers, bellows, brass
    s = Song(122, seed=9); A = 'Cm Cm Ab Bb Cm Fm G G'.split(); B = 'Ab Eb Fm Cm Ab Bb G G'.split()
    a = mel('C4:1.5 C4:.5 G4:2 | G4:1 F4:.5 Eb4:.5 C4:2 | Ab4:1.5 Bb4:.5 C5:2 | Bb4:1 Ab4:.5 F4:.5 D4:2 | Eb4:1.5 F4:.5 G4:1 C5:1 | Ab4:1.5 G4:.5 F4:1 C5:1 | B4:2 D5:1 B4:1 | G4:4')
    b = mel('C5:2 Eb5:1 C5:1 | Bb4:3 G4:1 | Ab4:1 C5:1 F5:1.5 Eb5:.5 | Eb5:1 D5:.5 C5:.5 G4:2 | C5:1 Eb5:1 Ab5:2 | F5:1.5 Eb5:.5 D5:1 Bb4:1 | D5:2 B4:1 G4:1 | D5:4')
    def drive(ch, v, bars): # low strings run, hammers answer
        for nm, lo, pn in (('cello', 36, 76), ('viola', 48, 50)):
            c = s.inst(nm, 104 if nm == 'cello' else 88, pn)
            for x, d, (r, t) in s.spans(ch):
                p = lo + (r - lo) % 12; th = (t[1] - r) % 12
                for i, q in enumerate((0, 0, th, 0, 7, 0, th, 0) if d == 4 else (0, 0, th, 0)): s.n(c, s.pos + x + i * .5, .24, p + q, v + 12 * (i % 4 == 0) + 5 * (i == 3), .007)
            s.swell(c, s.pos, .1, 112, 112)
        s.drum('taiko', ((0, 1), (1.5, .7), (2, .85), (3, .6), (3.5, .8)), bars, [41, 48], v + 14)
    I = 'Cm Cm Cm G'.split()
    drive(I, 58, 4); s.go(4)
    for ch, m, k in ((A, a, 0), (A, a, 1), (B, b, 2)):
        drive(ch, 62 + 4 * k, 8); s.low('bass', ch, 74, 31, pat=((0, .5), (.5, .5)))
        if k < 2: s.line('horn', m, 90, 0, 108, 44)
        if k == 1: s.line('bone', m, 78, -12, 96, 84); s.pad('trem', ch, 54, 60, 74); s.drum('bells', ((2, 1),), 8, 60, 34, 70, 100, 1)
        if k == 2: s.line('strings', m, 96, 0, 90, 60); s.line('trumpet', m, 70, 0, 74, 80); s.second('horn', m, ch, 80, 108, 44); s.pad('choir', ch, 76, 55, 88); s.hit([49], [0, 4], 66)
        s.go(8)
    drive(I, 54, 4); s.pad('trem', I, 60, 60, 78, a=45, b=120); s.roll('timp', 12, 4, 43, 30, 100); s.go(4)
    for ch, m in ((A, a), (B, b)):
        drive(ch, 74, 8); s.low('bass', ch, 86, 31, pat=((0, .5), (.5, .5))); s.line('brass', m, 88, 0, 84, 70); s.line('strings', m, 92, 12, 90, 60); s.line('horn', m, 90, 0, 108, 44); s.pad('choir', ch, 82, 55, 88); s.low('tuba', ch, 70, 31, 86); s.drum('timp', ((0, 1), (2, .7)), 8, 43, 78); s.hit([49], [0, 4], 72); s.go(8)
    s.render('glutminen')

def frostgruft():  # breath that hangs in the air; the theme returns, frozen
    s = Song(64, seed=11); A = 'Bm G D A Bm Em F# F#'.split(); I = 'Bm G Bm F#'.split(); C = tr(CA, -3)
    a = mel('F#5:3 E5:1 | D5:2 B4:2 | A4:1 D5:1 F#5:2 | E5:4 | F#5:1.5 G5:.5 F#5:1 D5:1 | B4:1 E5:1 G5:2 | F#5:1.5 E5:.5 C#5:1 A#4:1 | C#5:4')
    ice = (0, 2, 4, 6, 5, 4, 2, 1)
    s.arp('celesta', I, .5, ice, 46, 71, 88, 84, 3); s.pad('ooh', I, 40, 54, 84); s.go(4)
    s.line('flute', a, 74, 0, 100, 54); s.arp('celesta', A, .5, ice, 44, 71, 88, 84, 3); s.arp('harp', A, 1, (0, 2, 3, 4), 46, 47, 88, 42, 3); s.pad('slow', A, 40, 54, 78); s.low('bass', A, 46, 28); s.go(8)
    s.line('cello', TA, 82, -15, 112, 74); s.arp('harp', C, .5, v=48, lo=47); s.pad('ooh', C, 48, 54, 84); s.pad('slow', C, 40, 57, 78); s.low('bass', C, 52, 28); s.line('glock', mel('F#5:4 D5:4 A5:4 E5:4 F#5:4 G5:4 F#5:4 B5:4'), 36, 12, 66, 92); s.go(8)
    s.line('violin', a, 86, 0, 96, 50); s.line('flute', a, 60, 12, 100, 54); s.second('horn', a, A, 60, 88, 82); s.pad('choir', A, 66, 54, 90); s.pad('slow', A, 54, 54, 78); s.arp('celesta', A, .25, ice, 42, 71, 88, 84, 5); s.low('cello', A, 64, 35, pan=74); s.low('bass', A, 62, 28); s.drum('timp', ((0, 1),), 8, 42, 46); s.go(8)
    s.line('cor', TA[:len(TA)], 66, -3, 96, 66); s.arp('harp', C, .5, v=44, lo=47); s.pad('slow', C, 38, 54, 78); s.low('bass', C, 46, 28); s.go(8)
    s.render('frostgruft')

def aschefelder():  # the sky, for the first time; A dorian in three
    s = Song(100, 3, 19); A = 'Am G D Am C G Em Am'.split(); B = 'C D Am G Am G G Am'.split(); I = 'Am G D Am'.split()
    a = mel('A4:1.5 B4:.5 C5:1 | B4:1 G4:2 | A4:1 D5:1 F#5:1 | E5:3 | G5:1.5 F#5:.5 E5:1 | D5:1 B4:2 | C5:.5 B4:.5 A4:.5 G4:.5 E4:1 | A4:3')
    b = mel('C5:1 E5:1 G5:1 | F#5:2 D5:1 | E5:1.5 D5:.5 C5:1 | B4:3 | C5:1 E5:1 A5:1 | G5:1.5 F#5:.5 D5:1 | C5:.5 B4:.5 D5:1 G5:1 | E5:3')
    six = (0, 2, 3, 4, 3, 2)
    s.arp('harp', I, .5, six, 48, 45, 88, 44); s.pad('slow', I, 38, 52, 72); s.low('bass', I, 46, 28); s.go(4)
    s.line('pan', a, 78, 0, 108, 74); s.arp('harp', A, .5, six, 46, 45, 88, 44); s.pad('slow', A, 38, 52, 76); s.low('bass', A, 48, 28); s.go(8)
    s.line('violin', a, 84, 0, 98, 52); s.second('viola', a, A, 60, 84, 80); s.arp('harp', A, .5, six, 48, 45, 88, 44); s.arp('lute', A, .5, (0, 1, 2, 3, 2, 1), 44, 52, 74, 90, 1.5); s.pad('slow', A, 44, 52, 78); s.low('bass', A, 54, 28); s.go(8)
    s.line('strings', b, 86, 0, 84, 60); s.line('cor', b, 62, 0, 104, 48); s.second('horn', b, B, 66, 90, 44); s.arp('harp', B, .5, six, 52, 45, 88, 44); s.pad('choir', B, 48, 53, 78); s.low('cello', B, 62, 36, pan=76); s.low('bass', B, 60, 28); s.go(8)
    s.line('cor', a, 74, 0, 104, 48); s.arp('lute', A, .5, (0, 1, 2, 3, 2, 1), 50, 52, 74, 90, 1.5); s.pad('slow', A, 38, 55, 64); s.low('bass', A, 48, 28); s.drum('taiko', ((0, 1), (2, .45)), 8, 45, 48); s.go(8)
    s.line('horn', a, 90, 0, 108, 44); s.line('strings', a, 90, 12, 82, 60); s.second('viola', a, A, 72, 84, 80); s.pad('choir', A, 64, 53, 84); s.arp('harp', A, .5, six, 54, 45, 88, 44); s.low('cello', A, 70, 36, pan=76); s.low('bass', A, 68, 28); s.drum('taiko', ((0, 1), (1.5, .5), (2, .6)), 8, 45, 62); s.hit([49], [0], 56); s.go(8)
    s.line('strings', b, 98, 0, 88, 60); s.second('horn', b, B, 80, 106, 44); s.pad('choir', B, 72, 53, 88); s.pad('brass', B, 46, 48, 60, 72); s.arp('harp', B, .5, six, 56, 45, 88, 44); s.low('cello', B, 76, 36, pan=76); s.low('bass', B, 74, 28); s.drum('taiko', ((0, 1), (1, .4), (2, .6)), 8, 45, 66); s.hit([49], [0, 4], 62); s.go(8)
    s.line('pan', a, 64, 12, 108, 74); s.line('cello', a, 72, -12, 108, 76); s.arp('harp', A, .5, six, 44, 45, 88, 44); s.pad('slow', A, 38, 52, 76); s.low('bass', A, 46, 28); s.go(8)
    s.render('aschefelder')

def schneepass():  # horns that answer each other across the snow; the theme climbs with the party
    s = Song(74, seed=23); A = 'Em C G D Am Em C B'.split(); I = 'Em C Em B'.split(); T = tr(CA, 2)
    a = mel('E5:3 B4:1 | C5:2 G4:2 | D5:1.5 E5:.5 G5:2 | F#5:4 | E5:1.5 D5:.5 C5:1 A4:1 | B4:3 G4:1 | C5:1 E5:1 G5:1 E5:1 | D#5:2 F#5:2')
    call = mel('E4:1 B4:3 | r:4 | E4:1 G4:.5 B4:2.5 | r:4'); reply = mel('r:4 | E4:1 G4:3 | r:4 | F#4:1 B4:3')
    s.pad('trem', I, 38, 57, 74); s.line('horn', call, 82, 0, 108, 44); s.line('horn', reply, 56, 0, 84, 98); s.low('bass', I, 46, 28); s.go(4)
    s.line('clar', a, 74, -12, 104, 56); s.arp('celesta', A, 1, (0, 2, 4, 3), 36, 72, 78, 88, 3); s.pad('slow', A, 42, 52, 80); s.low('bass', A, 50, 28); s.go(8)
    s.line('strings', a, 84, 0, 90, 60); s.second('viola', a, A, 62, 84, 80); s.arp('harp', A, .5, v=48, lo=47); s.pad('choir', A, 46, 53, 84); s.low('cello', A, 60, 36, pan=74); s.low('bass', A, 56, 28); s.drum('timp', ((0, 1), (3, .5)), 8, 40, 40); s.go(8)
    s.line('horn', TA, 88, 2, 108, 44); s.pad('trem', T, 54, 57, 74); s.arp('harp', T, .5, v=52, lo=47); s.low('cello', T, 68, 36, pan=74); s.low('bass', T, 64, 28); s.drum('timp', ((0, 1), (2, .6), (3.5, .5)), 8, 43, 58); s.go(8)
    s.line('strings', a, 100, 0, 90, 60); s.line('horn', a, 86, -12, 108, 44); s.pad('choir', A, 74, 53, 88); s.pad('brass', A, 48, 48, 60, 72); s.arp('harp', A, .25, v=50, lo=47); s.low('cello', A, 78, 36, pan=74); s.low('bass', A, 76, 28); s.drum('timp', ((0, 1), (2, .6), (3, .7)), 8, 40, 66); s.hit([49], [0, 4], 64); s.go(8)
    s.line('clar', a, 62, 0, 104, 56); s.arp('celesta', A, 1, (0, 2, 4, 3), 34, 72, 78, 88, 3); s.pad('slow', A, 38, 52, 80); s.low('bass', A, 44, 28); s.go(8)
    s.render('schneepass')

def waechter():  # the theme again, in long notes, above a storm
    s = Song(148, seed=13); A = 'Dm Dm Bb A Dm Gm Bb A'.split(); I = 'Dm Dm Dm A'.split()
    a = mel('D5:1.5 C#5:.5 D5:1 A4:1 | F5:1.5 E5:.5 D5:2 | Bb4:1 D5:1 F5:1 G5:1 | E5:2 C#5:2 | D5:1.5 E5:.5 F5:1 D5:1 | G5:1.5 F5:.5 D5:1 Bb4:1 | F5:1 D5:1 Bb4:1 D5:1 | C#5:2 E5:2')
    def storm(ch, v, bars, heavy=True):
        for nm, lo, pn, vol in (('viola', 50, 48, 92), ('cello', 38, 78, 106)):
            c = s.inst(nm, vol, pn)
            for x, d, (r, t) in s.spans(ch):
                p = lo + (r - lo) % 12; th = (t[1] - r) % 12; pat = (0, 12, 0, th, 0, 7, 0, th) if nm == 'viola' else (0, 0, 7, 0, th, 0, 7, 0)
                for i in range(int(d * 2)): s.n(c, s.pos + x + i * .5, .2, p + pat[i], v + 14 * (i % 8 in (0, 3, 6)), .006)
            s.swell(c, s.pos, .1, 114, 114)
        s.drum('taiko', ((0, 1), (1.5, .8), (3, .9)) if not heavy else ((0, 1), (.5, .5), (1.5, .85), (2, .6), (3, .95), (3.5, .6)), bars, [41, 45], v + 18, 108)
        s.low('bass', ch, v + 14, 26, pat=((0, .375), (.375, .375), (.75, .25)))
    storm(I, 60, 4, False); s.pad('trem', I, 60, 62, 76, a=50, b=118); s.go(4)
    s.line('horn', a, 94, -12, 110, 44); s.line('bone', a, 80, -12, 92, 84); storm(A, 64, 8); s.go(8)
    s.line('strings', a, 98, 0, 92, 60); s.line('trumpet', a, 76, 0, 78, 80); s.second('horn', a, A, 84, 110, 44); storm(A, 68, 8); s.pad('trem', A, 58, 60, 76); s.hit([49], [0, 4], 70); s.go(8)
    L = [c for b in CA for c in ((b, b) if '/' not in b else tuple(b.split('/')))]
    s.line('choir', TA, 96, 0, 112, 64, stretch=2); s.line('horn', TA, 86, 0, 110, 44, stretch=2); storm(L, 66, 16); s.pad('brass', L, 60, 48, 66, 76); s.drum('timp', ((0, 1), (2, .6)), 16, 38, 80); s.hit([49], [0, 8], 70); s.go(16)
    storm(I, 56, 4, False); s.pad('choir', I, 70, 57, 112, a=40, b=118); s.roll('timp', 8, 8, 45, 25, 105); s.go(4)
    s.line('strings', a, 104, 0, 92, 60); s.line('brass', a, 92, 0, 66, 76); s.line('horn', a, 94, -12, 110, 44); s.line('choir', [(p, d) for p, d in a], 84, 0, 112, 64); storm(A, 76, 8); s.drum('timp', ((0, 1), (2, .7), (3, .8)), 8, [38, 45], 86); s.hit([49], [0, 2, 4, 6], 72); s.go(8)
    s.render('waechter', gain=-14)

def sieg():  # a guardian falls
    s = Song(96, seed=17); C = 'Bb C D D'.split(); s.bb = 2
    s.line('trumpet', mel('F4:.5 Bb4:.5 D5:1 | E5:1 G5:1 | F#5:4'), 86, 0, 86, 74); s.line('horn', mel('D4:.5 F4:.5 Bb4:1 | C5:1 E5:1 | D5:4'), 88, 0, 106, 48); s.pad('strings', C, 84, 55, 92); s.pad('choir', C, 80, 55, 90); s.low('bass', C, 84, 26); s.low('tuba', C, 72, 31, 84); s.roll('timp', 2, 2, 45, 40, 100); s.n(s.inst('timp', 100, 64), 4, 1, 38, 100); s.arp('harp', C, .25, (0, 1, 2, 3, 4, 5, 6, 7), 60); s.go(4)
    s.render('sieg', 3.0, False)

def herrscher():  # an organ that nobody plays any more, and those who still sing to it; C minor, the accents fall 3+3+2
    s = Song(138, seed=23); I = 'Cm Cm Ab G'.split(); A = 'Cm Ab Fm G Cm Eb Ab/Fm G'.split(); B = 'Fm Cm Db G Fm Cm/Ab Db G'.split()
    a = mel('C5:1.5 D5:1.5 Eb5:1 | C5:1.5 Ab4:1.5 C5:1 | F5:1.5 Eb5:1.5 D5:1 | B4:3 G4:1 | C5:1.5 D5:1.5 Eb5:1 | G5:1.5 F5:1.5 Eb5:1 | C5:1.5 Eb5:.5 F5:1 Ab5:1 | G5:2 B4:2')
    b = mel('Ab4:3 C5:1 | G4:3 Eb5:1 | F5:2 Db5:1 Ab4:1 | G4:2 B4:2 | C5:3 F5:1 | Eb5:2 C5:2 | Db5:1.5 F5:1.5 Ab5:1 | G5:4')
    def drive(ch, v, bars, full):
        for nm, lo, pn, vol in (('viola', 48, 46, 92), ('cello', 36, 80, 108)):
            c = s.inst(nm, vol, pn)
            for x, d, (r, t) in s.spans(ch):
                p = lo + (r - lo) % 12; th = (t[1] - r) % 12; pat = (0, 7, 12, 0, 7, 12, th + 12, 7) if nm == 'viola' else (0, 0, 0, 7, 0, 0, 12, 7)
                for i in range(int(d * 2)): s.n(c, s.pos + x + i * .5, .22, p + pat[i], v + 16 * (i in (0, 3, 6)), .006)
            s.swell(c, s.pos, .1, 112, 112)
        s.drum('taiko', ((0, 1), (1.5, .9), (3, .95)) if not full else ((0, 1), (.5, .45), (1.5, .95), (2, .5), (3, 1), (3.5, .7)), bars, [41, 45], v + 20, 110)
        s.low('bass', ch, v + 14, 24, pat=((0, .375), (.375, .375), (.75, .25)))
    # the hall: pedal, bells, breath
    s.low('organ', I, 84, 24, 92, 64); s.pad('organ', I, 62, 48, 92, 64); s.drum('bells', ((0, 1),), 4, 60, 74, 96, 40, 4); s.drum('timp', ((0, 1), (1.5, .6), (3, .7)), 4, 36, 78); s.roll('timp', 12, 4, 43, 25, 105); s.go(4)
    s.line('horn', a, 96, -12, 112, 44); s.line('bone', a, 88, -12, 98, 84); s.pad('organ', A, 58, 48, 92, 64); drive(A, 66, 8, False); s.go(8)
    s.line('choir', a, 98, 0, 114, 64); s.line('strings', a, 94, 0, 92, 60); s.second('horn', a, A, 86, 112, 44); drive(A, 72, 8, True); s.arp('organ', A, .5, (0, 2, 3, 5, 3, 2, 4, 1), 56, 48, 92, 64, 1.0); s.hit([49], [0, 4], 72); s.go(8)
    s.line('trumpet', b, 90, 0, 84, 78); s.line('bone', b, 92, -12, 98, 84); s.pad('choir', B, 76, 55, 114, 64); s.pad('trem', B, 66, 60, 78); drive(B, 74, 8, True); s.hit([49], [0, 2, 4, 6], 70); s.go(8)
    # for a moment nobody fights: the theme of the watch, in the wrong key, on glass
    s.line('celesta', [(p, d) for p, d in TA], 74, 10, 104, 70); s.pad('choir', tr(CA, -2), 52, 55, 114, 64); s.low('organ', tr(CA, -2), 60, 24, 92, 64); s.drum('bells', ((0, 1),), 8, 60, 52, 96, 40, 4); s.roll('timp', 24, 8, 43, 18, 110); s.go(8)
    s.line('brass', a, 98, 0, 78, 76); s.line('strings', a, 104, 0, 92, 60); s.line('choir', a, 98, 0, 114, 64); s.line('horn', a, 98, -12, 112, 44); s.pad('organ', A, 72, 48, 92, 64); drive(A, 80, 8, True); s.drum('timp', ((0, 1), (1.5, .8), (3, .9)), 8, [36, 43], 90); s.hit([49], [0, 2, 4, 6], 76); s.go(8)
    s.line('choir', b, 100, 0, 114, 64); s.line('trumpet', b, 90, 0, 84, 78); s.line('horn', b, 96, -12, 112, 44); s.pad('organ', B, 74, 48, 92, 64); drive(B, 82, 8, True); s.drum('timp', ((0, 1), (1.5, .8), (3, .9)), 8, [41, 43], 90); s.hit([49], [0, 4], 78); s.go(8)
    s.render('herrscher', gain=-13.5)

def lange_nacht():  # they sit around one fire and count the hours; a heart that beats, a watchman who calls and is answered, E minor
    s = Song(84, seed=29); I = 'Em Em C B'.split(); A = 'Em C G D Am Em C B'.split(); B = 'G D Em C G D C/Am B'.split(); T = tr(CA, 2)
    call = mel('B4:.5 E5:2.5 r:1 | r:4 | B4:.5 E5:1.5 D5:1 B4:1 | r:4'); answer = mel('r:4 | E4:.5 G4:2.5 r:1 | r:4 | B3:.5 F#4:3.5')
    a = mel('E5:1.5 F#5:.5 G5:2 | E5:1 C5:3 | D5:1.5 C5:.5 B4:2 | A4:3 F#4:1 | C5:1.5 B4:.5 A4:1 C5:1 | B4:1 E5:3 | G5:1.5 F#5:.5 E5:1 C5:1 | D#5:2 B4:2')
    b = mel('B4:1 D5:1 G5:2 | F#5:1.5 E5:.5 D5:2 | E5:1 G5:1 B5:2 | A5:1 G5:.5 F#5:.5 E5:2 | D5:1 G5:1 B5:2 | A5:1.5 G5:.5 F#5:2 | E5:1 G5:1 C5:1 E5:1 | D#5:2 F#5:2')
    turn = (0, 2, 3, 2, 4, 2, 3, 2)
    def heart(bars, v): s.drum('taiko', ((0, 1), (.5, .55)), bars, 41, v, 104); s.drum('timp', ((2, .6),), bars, 40, v - 10, 88)
    # dusk: only the heart, the coals and somebody far away
    heart(4, 46); s.arp('lute', I, .5, turn, 46, 52, 80, 88, 1.8); s.pad('ooh', I, 34, 52, 78); s.line('horn', call, 74, -12, 106, 44); s.line('cor', answer, 58, 0, 106, 50); s.low('bass', I, 48, 28); s.go(4)
    s.line('cor', a, 74, 0, 106, 50); s.arp('lute', A, .5, turn, 46, 52, 80, 88, 1.8); s.pad('slow', A, 38, 52, 76); s.low('bass', A, 50, 28); heart(8, 40); s.go(8)
    # the middle of the night: the strings take over, the choir hums below them
    s.line('violin', a, 86, 0, 98, 52); s.second('viola', a, A, 62, 84, 80); s.arp('harp', A, .5, turn, 48, 45, 86, 42); s.pad('ooh', A, 50, 52, 86); s.low('cello', A, 64, 36, pan=76); s.low('bass', A, 56, 28); heart(8, 48); s.go(8)
    s.line('strings', b, 90, 0, 88, 60); s.line('horn', b, 74, -12, 106, 44); s.pad('choir', B, 58, 53, 84); s.arp('harp', B, .5, turn, 52, 45, 86, 42); s.low('cello', B, 70, 36, pan=76); s.low('bass', B, 62, 28); heart(8, 58); s.roll('timp', 28, 4, 47, 22, 78); s.go(8)
    # the old theme of the watch, alone over the coals
    s.line('cello', TA, 84, -10, 104, 76); s.arp('lute', T, .5, turn, 42, 52, 80, 88, 1.8); s.pad('ooh', T, 38, 53, 80); s.low('bass', T, 46, 28); heart(8, 36); s.go(8)
    # the hour before dawn: everybody stands
    s.line('strings', b, 100, 0, 90, 60); s.line('horn', b, 90, -12, 110, 44); s.line('choir', b, 78, 0, 104, 64); s.pad('brass', B, 48, 48, 60, 72); s.arp('harp', B, .25, v=48, lo=45, vol=86, pan=42); s.low('cello', B, 80, 36, pan=76); s.low('bass', B, 76, 28); s.drum('taiko', ((0, 1), (.5, .6), (2, .8), (3, .5), (3.5, .7)), 8, [41, 45], 78, 104); s.hit([49], [0], 58); s.go(8)
    s.line('cor', call, 62, 0, 106, 50); s.line('horn', answer, 56, 0, 106, 44); s.arp('lute', I, .5, turn, 42, 52, 80, 88, 1.8); s.pad('slow', I, 36, 52, 76); s.low('bass', I, 46, 28); heart(4, 42); s.go(4)
    s.render('lange_nacht')

def titel():  # the theme as somebody remembers it: a piano, one violin, then all who ever stood on that wall
    s = Song(72, seed=31); I = 'Dm Bb F C'.split()
    s.arp('piano', I, .5, (0, 2, 3, 4, 5, 4, 3, 2), 44, 38, 100, 60, 3); s.pad('slow', I, 30, 53, 74); s.go(4)
    s.line('violin', TA, 74, 0, 104, 54); s.arp('piano', CA, .5, (0, 2, 3, 4, 5, 4, 3, 2), 42, 38, 96, 60, 3); s.pad('slow', CA, 36, 50, 78); s.low('bass', CA, 44, 26); s.go(8)
    s.line('violin', TB, 82, 0, 106, 54); s.line('cello', [(p, d) for p, d in TB[:len(TB) // 2]] + [(None, 16)], 60, -12, 96, 78); s.arp('harp', CB, .5, v=48); s.pad('slow', CB, 46, 52, 82); s.low('cello', CB, 58, 38, pan=76); s.low('bass', CB, 54, 26); s.perc(((0, 1),), 1, 47, 44); s.go(8)
    s.line('strings', TA, 94, 12, 88, 60); s.line('horn', TA, 90, 0, 108, 46); s.second('viola', TA, CA, 74, 86, 80); s.pad('choir', CA, 72, 55, 90); s.arp('harp', CA, .25, v=50, pat=(0, 1, 2, 3, 4, 5, 4, 3)); s.low('cello', CA, 76, 38, pan=76); s.low('bass', CA, 78, 26); s.drum('timp', ((0, 1), (3, .5)), 8, 38, 66); s.hit([49], [0], 62); s.go(8)
    s.line('piano', TA[:9], 60, 12, 100, 60); s.line('flute', TA[9:], 52, 12, 88, 80, at=12.0); s.arp('harp', CA, .5, v=40); s.pad('slow', CA, 34, 50, 78); s.low('bass', CA, 42, 26); s.go(8)
    s.render('titel')

def labyrinth():  # seven steps where there should be eight, and something that counts along
    s = Song(252, 7, 37); I = 'Fm Fm Db C'.split(); A = 'Fm Db Bbm C Fm Ab Gdim C'.split(); B = 'Db Ab Bbm Fm Gdim Db C C'.split()
    a = mel('F4:2 Ab4:2 C5:3 | Db5:2 C5:2 Ab4:3 | Bb4:2 Db5:1 C5:1 Bb4:3 | G4:4 E4:3 | F4:2 C5:2 F5:3 | Eb5:2 C5:2 Ab4:3 | Bb4:2 G4:2 Db5:3 | C5:7')
    b = mel('F5:4 Db5:3 | Eb5:2 C5:2 Ab4:3 | Db5:2 F5:2 Bb5:3 | Ab5:4 F5:3 | G5:2 Bb5:2 Db5:3 | F5:2 Ab5:2 F5:3 | E5:4 G5:3 | C5:7')
    def clock(ch, v, bars): # 2+2+3 on wood and on strings
        s.perc(((0, 1), (2, .6), (4, .8), (6, .45)), bars, 77, v); s.perc(((1, .5), (3, .5), (5, .7)), bars, 76, v - 6)
        c = s.inst('pizz', 104, 60)
        for x, d, (r, t) in s.spans(ch):
            for i, q in ((0, 0), (2, 7), (4, 12), (5, (t[1] - r) % 12 + 12), (6, 7)): s.n(c, s.pos + x + i, .8, 36 + (r - 36) % 12 + q, v + 10 * (i == 0), .006)
    clock(I, 50, 4); s.pad('trem', I, 34, 58, 70); s.go(4)
    s.line('bassoon', a, 88, -12, 114, 46, .85); clock(A, 52, 8); s.go(8)
    s.line('clar', a, 82, 0, 100, 80, .9); s.second('bassoon', a, A, 70, 110, 46); s.arp('marimba', A, 1, (0, 2, 3, 4, 3, 2, 5), 46, 60, 84, 92, .8); clock(A, 56, 8); s.go(8)
    s.line('violin', b, 90, 0, 98, 52); s.line('celesta', b, 54, 12, 84, 96); s.pad('slow', B, 52, 54, 84); s.low('cello', B, 64, 36, pan=76); clock(B, 58, 8); s.go(8)
    # it closes behind them
    s.pad('ooh', I + I, 48, 53, 90, a=50, b=118); s.drum('taiko', ((0, 1), (4, .7)), 8, 41, 58); s.line('bells', mel('F4:14 | C4:14 | Db4:14 | C4:14'), 58, 0, 92, 70); s.perc(((0, 1),), 1, 46, 40); s.go(8)
    s.line('strings', a, 94, 12, 90, 60); s.line('horn', a, 86, 0, 108, 44); s.line('bassoon', a, 82, -12, 110, 46); clock(A, 66, 8); s.low('bass', A, 76, 29); s.drum('taiko', ((0, 1), (2, .6), (4, .9), (6, .5)), 8, [41, 45], 72); s.hit([49], [0, 4], 58); s.go(8)
    s.line('strings', b, 98, 0, 92, 60); s.line('trumpet', b, 66, 0, 78, 80); s.pad('choir', B, 66, 54, 90); clock(B, 66, 8); s.low('bass', B, 76, 29); s.drum('taiko', ((0, 1), (2, .6), (4, .9), (6, .5)), 8, [41, 45], 74); s.go(8); clock(I, 46, 4); s.go(4)
    s.render('labyrinth')

def tiefe():  # the second descent: the same stairs, but nobody has lit them for a hundred years; C# minor
    s = Song(63, seed=41); I = 'C#m A C#m G#'.split(); A = 'C#m A F#m G# C#m E D G#'.split(); B = 'A E F#m C#m D A G# G#'.split()
    a = mel('G#4:3 A4:1 | G#4:2 E4:2 | F#4:1.5 G#4:.5 A4:1 C#5:1 | B#4:3 G#4:1 | E5:2 D#5:1 C#5:1 | B4:3 G#4:1 | A4:1 F#4:1 D4:2 | D#4:2 G#4:2'.replace('B#4', 'C5'))
    b = mel('C#5:2 E5:2 | B4:3 E5:1 | A4:1 C#5:1 F#5:2 | E5:3 G#4:1 | F#5:2 D5:1 A4:1 | C#5:3 E5:1 | D#5:1.5 C5:.5 D#5:1 F#5:1 | G#5:4')
    def steps(bars, v): s.perc(((0, 1),), bars, 36, v); s.drum('timp', ((0, 1), (2.5, .45)), bars, 37, v - 8)
    s.low('cello', I, 58, 37, pan=76); s.low('bass', I, 58, 25); s.pad('ooh', I, 40, 49, 86); s.perc(((0, 1),), 1, 46, 34); steps(4, 40); s.go(4)
    s.line('cello', a, 88, -12, 114, 74); s.pad('slow', A, 40, 52, 78); s.low('bass', A, 56, 25); s.arp('harp', A, 1, (0, 2, 4, 3), 42, 49, 84, 42, 2); s.go(8)
    s.line('violin', b, 84, 0, 102, 52); s.second('viola', b, B, 62, 88, 82); s.pad('ooh', B, 48, 52, 88); s.low('cello', B, 64, 37, pan=76); s.low('bass', B, 58, 25); steps(8, 44); s.go(8)
    s.line('horn', a, 92, -12, 112, 44); s.line('bone', a, 70, -12, 92, 84); s.pad('choir', A, 72, 52, 104); s.low('tuba', A, 62, 30, 86); s.low('bass', A, 74, 25); steps(8, 62); s.perc(((0, 1),), 1, 46, 58); s.go(8)
    s.line('strings', b, 98, 0, 92, 60); s.line('horn', b, 82, -12, 110, 44); s.pad('choir', B, 74, 53, 98); s.low('cello', B, 78, 37, pan=76); s.low('bass', B, 74, 25); s.arp('harp', B, .5, v=50, lo=49); steps(8, 66); s.hit([49], [0, 4], 58); s.go(8)
    s.line('oboe', a, 60, 0, 100, 80); s.pad('slow', A, 36, 52, 78); s.low('bass', A, 46, 25); steps(8, 34); s.go(8)
    s.render('tiefe')

def glas():  # everything here rings when it is touched, and something underneath listens; three against two
    s = Song(96, 3, 43); I = 'Am F Am E'.split(); A = 'Am F Dm E Am C Bb E'.split(); B = 'F C Dm Am Bb F E E'.split()
    a = mel('E5:2 F5:1 | E5:1 C5:2 | D5:1.5 E5:.5 F5:1 | E5:2 G#4:1 | A4:1 C5:1 E5:1 | G5:2 E5:1 | F5:1 D5:.5 Bb4:1.5 | B4:3')
    b = mel('A5:2 G5:1 | E5:1 G5:2 | F5:1 E5:.5 D5:1.5 | C5:1 E5:2 | D5:1 F5:1 Bb5:1 | A5:2 F5:1 | G#5:1.5 F5:.5 D5:1 | E5:3')
    g = (0, 3, 5, 4, 2, 6)
    s.arp('glock', I, .5, g, 34, 69, 74, 90, 3); s.pad('trem', I, 34, 60, 70); s.go(4)
    s.line('celesta', a, 78, 0, 108, 70); s.arp('glock', A, .5, g, 30, 69, 70, 92, 3); s.pad('ooh', A, 36, 55, 80); s.low('bass', A, 46, 28); s.perc(((0, 1),), 8, 81, 26); s.go(8)
    s.line('flute', a, 78, 0, 104, 54); s.arp('harp', A, .5, (0, 2, 3, 4, 3, 2), 46, 45, 88, 42, 3); s.arp('marimba', A, .75, (3, 4, 5, 4), 34, 57, 76, 94, 1); s.pad('trem', A, 38, 57, 72); s.low('pizz', A, 60, 33, 100, 62, ((0, .3),)); s.go(8)
    s.line('violin', b, 88, 0, 100, 52); s.line('clar', b, 62, -12, 96, 80); s.arp('harp', B, .5, (0, 2, 3, 4, 3, 2), 48, 45, 88, 42, 3); s.pad('slow', B, 50, 55, 80); s.low('cello', B, 60, 36, pan=76); s.low('bass', B, 54, 28); s.go(8)
    # what lies under the floor turns over
    s.low('bass', I, 80, 28); s.low('tuba', I, 66, 33, 88); s.pad('trem', I, 60, 57, 78, a=45, b=120); s.drum('taiko', ((0, 1), (1.5, .6)), 4, 41, 62); s.arp('celesta', I, .25, g, 40, 69, 84, 90, 3); s.go(4)
    s.line('strings', a, 96, 0, 92, 60); s.line('horn', a, 84, -12, 110, 44); s.arp('glock', A, .5, g, 40, 69, 78, 92, 3); s.pad('choir', A, 64, 55, 90); s.low('cello', A, 74, 36, pan=76); s.low('bass', A, 72, 28); s.drum('taiko', ((0, 1), (1.5, .5), (2, .6)), 8, [41, 45], 66); s.hit([49], [0, 4], 52); s.go(8)
    s.line('strings', b, 100, 0, 92, 60); s.second('horn', b, B, 80, 108, 44); s.arp('harp', B, .25, v=46, lo=45); s.pad('choir', B, 68, 55, 90); s.low('cello', B, 76, 36, pan=76); s.low('bass', B, 74, 28); s.drum('taiko', ((0, 1), (1.5, .5), (2, .6)), 8, [41, 45], 68); s.go(8)
    s.line('celesta', a, 62, 0, 104, 70); s.pad('ooh', A, 34, 55, 80); s.low('bass', A, 42, 28); s.go(8)
    s.render('glas')

def sonne():  # a sun that was buried with its king; D phrygian with the raised third, hands on skins
    s = Song(104, seed=47); I = 'D Eb D D'.split(); A = 'D Eb D Cm D Gm Eb D'.split(); B = 'Gm Cm Gm D Eb Cm Eb D'.split()
    a = mel('A4:1.5 Bb4:.5 A4:1 F#4:1 | G4:.5 F#4:.5 Eb4:1 G4:2 | F#4:1 A4:1 D5:1.5 C5:.5 | Eb5:1 D5:.5 C5:.5 G4:2 | A4:1 D5:1 F#5:1.5 Eb5:.5 | D5:1 Bb4:1 G4:2 | G4:.5 A4:.5 Bb4:1 A4:.5 G4:.5 Eb4:1 | F#4:1.5 Eb4:.5 D4:2')
    b = mel('Bb4:1 D5:1 G5:2 | Eb5:1.5 D5:.5 C5:2 | D5:1 G5:.5 A5:.5 Bb5:2 | A5:1.5 G5:.5 F#5:2 | G5:1 Eb5:1 Bb4:2 | C5:1 Eb5:1 G5:1.5 F5:.5 | Eb5:.5 F5:.5 G5:1 Bb5:1 G5:1 | F#5:1.5 Eb5:.5 D5:2')
    def hands(bars, v): s.perc(((0, 1), (1.5, .6), (2.5, .85)), bars, 65, v); s.perc(((.5, .5), (1, .6), (2, .5), (3, .8), (3.5, .55)), bars, 62, v - 6); s.perc(((1, .7), (3, 1)), bars, 54, v - 16)
    s.low('bass', I, 56, 26); s.arp('lute', I, .5, (0, 3, 2, 3, 4, 3, 2, 3), 54, 50, 88, 84, 1.6); hands(4, 48); s.go(4)
    s.line('oboe', a, 90, 0, 112, 52); s.arp('lute', A, .5, (0, 3, 2, 3, 4, 3, 2, 3), 48, 50, 84, 84, 1.6); s.low('bass', A, 54, 26); hands(8, 50); s.go(8)
    s.line('flute', a, 74, 12, 96, 78); s.line('oboe', a, 82, 0, 112, 52); s.arp('harp', A, .5, v=46, lo=50); s.pad('slow', A, 40, 54, 78); s.low('pizz', A, 64, 38, 100, 62, ((0, .3), (.5, .3))); s.low('bass', A, 54, 26); hands(8, 54); s.go(8)
    s.line('strings', b, 94, 0, 92, 60); s.second('viola', b, B, 68, 88, 82); s.arp('lute', B, .5, (0, 3, 2, 3, 4, 3, 2, 3), 48, 50, 84, 84, 1.6); s.low('cello', B, 70, 38, pan=76); s.low('bass', B, 64, 26); hands(8, 58); s.drum('taiko', ((0, 1), (2.5, .7)), 8, 41, 56); s.go(8)
    s.pad('ooh', I, 50, 54, 92); s.line('cello', mel('D4:3 Eb4:1 | G4:2 F#4:1 Eb4:1 | F#4:3 A4:1 | D4:4'), 84, -12, 112, 74); s.low('organ', I, 46, 26, 78, 64); s.perc(((0, 1),), 1, 46, 44); s.go(4)
    s.line('horn', a, 94, 0, 110, 44); s.line('strings', a, 94, 12, 88, 60); s.pad('choir', A, 70, 54, 92); s.low('cello', A, 76, 38, pan=76); s.low('bass', A, 74, 26); hands(8, 64); s.drum('taiko', ((0, 1), (1.5, .6), (2.5, .85)), 8, [41, 45], 74); s.hit([49], [0, 4], 60); s.go(8)
    s.line('strings', b, 100, 0, 92, 60); s.line('trumpet', b, 72, 0, 80, 80); s.second('horn', b, B, 82, 110, 44); s.pad('choir', B, 72, 54, 92); s.low('cello', B, 78, 38, pan=76); s.low('bass', B, 76, 26); hands(8, 66); s.drum('taiko', ((0, 1), (1.5, .6), (2.5, .85)), 8, [41, 45], 76); s.go(8)
    s.line('oboe', a, 70, 0, 112, 52); s.arp('lute', A, .5, (0, 3, 2, 3, 4, 3, 2, 3), 44, 50, 84, 84, 1.6); s.low('bass', A, 46, 26); hands(8, 40); s.go(8)
    s.render('sonne')

def nordlicht():  # so wide that nobody speaks; E lydian, the raised fourth stays in the air
    s = Song(58, seed=53); I = 'E F# E F#'.split(); A = 'E F# C#m B A E F#m B'.split(); T = tr(CA, 2)
    a = mel('B4:3 A#4:1 | G#4:1 A#4:1 C#5:2 | E5:3 D#5:1 | B4:4 | C#5:1.5 E5:.5 A5:2 | G#5:3 E5:1 | F#5:1 E5:1 C#5:2 | D#5:4')
    shimmer = (0, 4, 2, 5, 3, 6, 4, 2)
    s.pad('trem', I, 32, 64, 66); s.arp('celesta', I, .5, shimmer, 36, 71, 84, 88, 4); s.low('bass', I, 44, 28); s.go(4)
    s.line('horn', a, 78, -12, 112, 46); s.pad('slow', A, 40, 56, 82); s.arp('harp', A, .5, v=42, lo=52); s.low('bass', A, 48, 28); s.perc(((0, 1),), 1, 47, 34); s.go(8)
    s.line('violin', a, 82, 12, 98, 52); s.line('flute', a, 50, 12, 86, 80); s.pad('ooh', A, 46, 54, 88); s.pad('trem', A, 34, 64, 66); s.arp('celesta', A, .5, shimmer, 36, 71, 80, 88, 4); s.low('cello', A, 60, 40, pan=76); s.low('bass', A, 54, 28); s.go(8)
    s.line('cello', TA, 86, -10, 114, 74); s.arp('harp', T, .5, v=44, lo=52); s.pad('slow', T, 42, 54, 82); s.low('bass', T, 52, 28); s.go(8)
    s.line('strings', a, 98, 0, 92, 60); s.line('horn', a, 90, -12, 112, 46); s.second('viola', a, A, 72, 88, 82); s.pad('choir', A, 74, 55, 98); s.arp('harp', A, .25, v=46, lo=52); s.low('cello', A, 74, 40, pan=76); s.low('bass', A, 72, 28); s.drum('timp', ((0, 1), (3, .5)), 8, 40, 60); s.hit([49], [0, 4], 54); s.go(8)
    s.line('horn', a[:9], 60, -12, 108, 46); s.pad('trem', A, 30, 64, 64); s.arp('celesta', A, .5, shimmer, 32, 71, 80, 88, 4); s.low('bass', A, 42, 28); s.go(8)
    s.render('nordlicht')

def koloss():  # the guardians have come back, and they remember: five beats, iron, the theme upside down
    s = Song(156, 5, 59); I = 'Em Em C B'.split(); A = 'Em Em C B Em Am F B'.split(); B = 'Am Em F C Am Em F# B'.split()
    a = mel('E5:1.5 D#5:.5 E5:1 B4:2 | G5:1 F#5:1 E5:3 | C5:1 E5:1 G5:1 C6:2 | B5:3 D#5:2 | E5:1.5 F#5:.5 G5:1 E5:2 | A5:1.5 G5:.5 E5:1 C5:2 | A4:1 C5:1 F5:1 A5:2 | F#5:3 D#5:2')
    b = mel('C5:3 E5:2 | B4:3 G4:2 | A4:1 C5:1 F5:3 | E5:3 G5:2 | A5:3 E5:2 | G5:1 F#5:1 E5:3 | F#5:1 A#4:1 C#5:1 F#5:2 | B5:5')
    def drive(ch, v, bars, iron=True):
        for nm, lo, pn, vol in (('viola', 52, 48, 94), ('cello', 40, 78, 108)):
            c = s.inst(nm, vol, pn)
            for x, d, (r, t) in s.spans(ch):
                p = lo + (r - lo) % 12; th = (t[1] - r) % 12; pat = (0, 12, 0, 7, 12, 0, th + 12, 0, 7, 12) if nm == 'viola' else (0, 0, 7, 0, 0, 12, 0, 0, 7, 0)
                for i in range(10): s.n(c, s.pos + x + i * .5, .2, p + pat[i], v + 16 * (i in (0, 3, 6, 8)), .006)
            s.swell(c, s.pos, .1, 114, 114)
        s.drum('taiko', ((0, 1), (1.5, .8), (3, .95), (4, .7), (4.5, .5)), bars, [41, 45], v + 20, 110); s.perc(((0, 1), (3, .8)), bars, 36, v + 10)
        if iron: s.perc(((1.5, .6), (4, 1)), bars, 67, v - 14)
        s.low('bass', ch, v + 14, 28, pat=((0, .3), (.3, .3), (.6, .4)))
    drive(I, 60, 4, False); s.pad('trem', I, 58, 60, 76, a=50, b=120); s.perc(((0, 1),), 1, 46, 60); s.go(4)
    s.line('bone', a, 94, -24, 104, 84); s.line('horn', a, 92, -12, 112, 44); drive(A, 66, 8); s.go(8)
    s.line('strings', a, 98, 0, 94, 60); s.line('horn', a, 84, -12, 110, 44); s.second('bone', a, A, 74, 96, 84, -12); drive(A, 70, 8); s.pad('trem', A, 54, 60, 74); s.hit([49], [0, 4], 66); s.go(8)
    s.line('choir', b, 98, 0, 114, 64); s.line('trumpet', b, 82, 0, 82, 80); s.low('tuba', B, 78, 33, 92); s.pad('brass', B, 56, 50, 64, 74); drive(B, 72, 8); s.hit([49], [0, 2, 4, 6], 64); s.go(8)
    # it kneels, and stands up again
    s.line('cello', mel('E4:3 F4:2 | E4:5 | C4:3 D#4:2 | B3:5'), 90, -12, 114, 74); s.pad('ooh', I, 50, 52, 96); s.drum('timp', ((0, 1), (3, .5)), 4, 40, 60); s.go(4); drive(I, 58, 4); s.pad('choir', I, 72, 55, 110, a=40, b=120); s.roll('timp', 10, 10, 47, 25, 110); s.perc(((0, 1),), 1, 50, 70); s.go(4)
    s.line('strings', a, 104, 0, 94, 60); s.line('choir', a, 90, 0, 112, 64); s.line('horn', a, 96, -12, 112, 44); s.line('bone', a, 90, -24, 104, 84); drive(A, 78, 8); s.drum('timp', ((0, 1), (3, .8)), 8, [40, 47], 86); s.hit([49], [0, 2, 4, 6], 72); s.go(8)
    s.line('strings', b, 104, 0, 94, 60); s.line('trumpet', b, 88, 0, 84, 80); s.line('horn', b, 96, -12, 112, 44); s.pad('choir', B, 86, 54, 110); s.low('tuba', B, 80, 33, 92); drive(B, 80, 8); s.hit([49], [0, 4], 74); s.go(8)
    s.render('koloss', gain=-13.8)

def niederlage():  # nobody dies here; they are carried back
    s = Song(66, seed=61); C = 'Gm Dm A Dm'.split(); s.bb = 2
    s.line('cello', mel('D4:1 Bb3:1 | A3:1.5 F3:.5 | E3:1 C#3:1 | D3:2'), 84, 0, 112, 74); s.line('horn', mel('r:2 | F4:1 D4:1 | C#4:2 | D4:2'), 64, -12, 100, 46); s.pad('slow', C, 50, 50, 86); s.low('bass', C, 58, 26); s.drum('timp', ((0, 1),), 4, 38, 40); s.perc(((0, 1),), 1, 46, 36); s.go(4)
    s.render('niederlage', 3.5, False)

def fanfaren():  # what the orchestra says to a single moment; these go to the sounds
    def do(name, f, bpm=96, tail=2.4, bars=1):
        for i, k in enumerate((0, 2)): s = Song(bpm, seed=5 + i); f(s, k); s.go(bars); s.render('../sfx/%s.%d' % (name, i + 1), tail, False)
    up = lambda s, n, m, v, k, vol=100, pan=60: s.line(n, mel(m), v, k, vol, pan)
    def level_up(s, k): up(s, 'glock', 'A4:.25 D5:.25 F#5:.25 A5:1.25', 78, k); up(s, 'harp', 'D3:.125 A3:.125 D4:.125 F#4:.125 A4:.125 D5:.125 F#5:.125 A5:1', 84, k); s.pad('strings', [('D', 'E')[k // 2]], 60, 55, 84); up(s, 'horn', 'r:.5 A3:.25 D4:1.25', 80, k)
    def erfolg(s, k): up(s, 'trumpet', 'D4:.25 D4:.25 A4:.5 F#4:.25 A4:.25 D5:1.5', 84, k, 92, 74); up(s, 'horn', 'D3:.5 F#3:.5 A3:.5 D4:1.5', 86, k); up(s, 'timp', 'D2:.25 D2:.25 A2:.5 A2:.5 D2:1', 90, 0); s.pad('strings', [('D', 'E')[k // 2]], 70, 57, 88); up(s, 'glock', 'r:1.5 D5:.125 F#5:.125 A5:1', 66, k); s.perc(((1.5, 1),), 1, 49, 60)
    def neu(s, k): up(s, 'harp', 'E3:.125 B3:.125 E4:.125 G#4:.125 B4:.125 E5:.125 G#5:.125 B5:.125 E6:1', 80, k); up(s, 'celesta', 'r:.5 B5:.25 E6:.25 G#6:1', 74, k - 12 if k else 0); s.pad('slow', [('E', 'F#')[k // 2]], 56, 57, 90)
    def waechterruf(s, k): up(s, 'bone', 'D3:1.5 Eb3:.5 D3:2', 98, k - 12, 108, 80); up(s, 'horn', 'A3:1.5 Bb3:.5 A3:2', 94, k - 12, 110, 44); up(s, 'tuba', 'D2:4', 92, k, 100, 88); s.roll('timp', 1.5, 1.5, 38 + k, 40, 112); up(s, 'timp', 'r:1.5 D2:2', 118, k); s.perc(((0, .7), (1.5, 1)), 1, 46, 88); s.perc(((1.5, 1),), 1, 36, 110); s.pad('trem', ['Dm' if not k else 'Em'], 66, 57, 88, a=60, b=120)
    def horn(s, k): up(s, 'horn', 'D3:.5 A3:1.5', 100, k, 118, 50); up(s, 'bone', 'D3:.5 A3:1.5', 78, k - 12, 92, 78); s.drum('taiko', ((0, .8), (.5, 1)), 1, [41, 45], 96)
    def ruf(s, k): up(s, 'horn', 'A3:.25 D4:.75 A3:.25 D4:.25 F4:1', 84, k, 110, 46); up(s, 'timp', 'r:.25 D2:1', 84, k)
    do('level_up', level_up, 100); do('erfolg', erfolg, 116); do('neu', neu, 92); do('waechter', waechterruf, 84); do('warcry', horn, 100, 1.6); do('ruf', ruf, 104, 1.8)

ALL = dict(fanfaren=fanfaren, titel=titel, labyrinth=labyrinth, tiefe=tiefe, glas=glas, sonne=sonne, nordlicht=nordlicht, koloss=koloss, niederlage=niederlage, lange_nacht=lange_nacht, herrscher=herrscher, katakomben=katakomben, bruthoehlen=bruthoehlen, pestgewoelbe=pestgewoelbe, glutminen=glutminen, frostgruft=frostgruft, aschefelder=aschefelder, schneepass=schneepass, waechter=waechter, sieg=sieg)
def one(k): ALL[k]()
if __name__ == '__main__':
    with ProcessPoolExecutor(int(os.environ.get('JOBS', 3))) as ex: list(ex.map(one, sys.argv[1:] or ALL))
