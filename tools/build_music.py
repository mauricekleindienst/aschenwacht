#!/usr/bin/env python3
"""The score of the game, written out note by note and played by FluidR3 GM (MIT licence).
Usage: build_music.py [track ...]   needs fluidsynth, ffmpeg, numpy and /usr/share/sounds/sf2/FluidR3_GM.sf2"""
import numpy as np, os, random, struct, subprocess, sys, tempfile, wave, zlib
from concurrent.futures import ThreadPoolExecutor
OUT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/assets/music/'
SF = '/usr/share/sounds/sf2/FluidR3_GM.sf2'
N = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)
P = dict(celesta=8, glock=9, marimba=12, bells=14, organ=19, lute=24, violin=40, viola=41, cello=42, bass=43, trem=44, pizz=45, harp=46, timp=47, strings=48,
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
class Song:
    def __init__(s, bpm, beats=4, seed=1): s.bpm, s.bb, s.ev, s.ch, s.pos, s.r = bpm, beats, [], {}, 0.0, random.Random(seed)
    def inst(s, name, vol, pan):  # one MIDI channel per instrument and seat
        k = (name, pan)
        if k not in s.ch:
            c = len(s.ch); c += c >= 9; assert c < 16, 'too many instruments'; s.ch[k] = c
            s.ev += [(0, 0, bytes([0xC0 | c, P[name]])), (0, 1, bytes([0xB0 | c, 7, vol])), (0, 1, bytes([0xB0 | c, 10, pan])), (0, 1, bytes([0xB0 | c, 91, 40]))]
        return s.ch[k]
    def n(s, c, t, d, p, v, loose=.012):
        t = max(0, t + s.r.gauss(0, loose) * s.bpm / 60); v = int(max(8, min(124, v + s.r.gauss(0, 3))))
        s.ev += [(t, 3, bytes([0x90 | c, p, v])), (t + max(.05, d), 2, bytes([0x80 | c, p, 0]))]
    def swell(s, c, t, d, a, b):
        for i in range(17): s.ev.append((t + d * i / 16, 1, bytes([0xB0 | c, 11, int(a + (b - a) * i / 16)])))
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
            for h in bar.split('/'): d = s.bb / len(bar.split('/')); yield x, d, chord(h); x += d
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
    def go(s, bars): s.pos += bars * s.bb
    # --- to sound ---------------------------------------------------------------------------------
    def render(s, name, tail=5.0, loop=True, gain=-15.0):
        T = 960; ev = sorted(s.ev, key=lambda e: (e[0], e[1])); trk = bytearray(b'\x00\xff\x51\x03' + int(6e7 / s.bpm).to_bytes(3, 'big')); now = 0
        def var(n):
            o = [n & 127]; n >>= 7
            while n: o.append(n & 127 | 128); n >>= 7
            return bytes(o[::-1])
        for t, _, b in ev: k = int(t * T); trk += var(k - now) + b; now = k
        trk += var(int((tail + 1) * s.bpm / 60 * T)) + b'\xff\x2f\x00'
        d = tempfile.mkdtemp(); open(d + '/a.mid', 'wb').write(b'MThd' + struct.pack('>IHHH', 6, 0, 1, T) + b'MTrk' + struct.pack('>I', len(trk)) + trk)
        subprocess.run(['fluidsynth', '-ni', '-q', '-g', '0.35', '-r', '44100', '-o', 'synth.reverb.active=0', '-o', 'synth.chorus.active=0', '-o', 'synth.polyphony=512', '-F', d + '/a.wav', SF, d + '/a.mid'], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        with wave.open(d + '/a.wav') as w: x = np.frombuffer(w.readframes(w.getnframes()), '<i2').reshape(-1, 2).astype(np.float64) / 32768
        L = int(s.pos * 60 / s.bpm * 44100); need = L + int(tail * 44100); x = np.vstack([x[:need], np.zeros((max(0, need - len(x)), 2))])
        # a stone hall: early reflections, then a dense tail that loses its highs
        g = np.random.default_rng(3); m = int(2.8 * 44100); t = np.arange(m) / 44100; f = np.fft.rfftfreq(m, 1 / 44100); ir = np.zeros((m, 2))
        for c in (0, 1):
            for lo, hi, q in ((90, 700, 2.5), (700, 2600, 3.2), (2600, 8000, 5.5)):
                ir[:, c] += np.fft.irfft(np.fft.rfft(g.normal(size=m)) * ((f > lo) & (f < hi)), m) * np.exp(-t * q)
            ir[:int(.018 * 44100), c] = 0
            for k in range(7): ir[int((.011 + .009 * k + .003 * g.random()) * 44100), c] += 3.0 * .75 ** k
        ir /= np.sqrt((ir ** 2).sum(0)); n = 1 << int(np.ceil(np.log2(len(x) + m))); wet = np.fft.irfft(np.fft.rfft(x, n, axis=0) * np.fft.rfft(ir, n, axis=0), n, axis=0)[:len(x)]
        x = x * .8 + wet * .42
        if loop: y = x[:L].copy(); y[:len(x) - L] += x[L:]; x = y  # the last notes ring into the new beginning
        rms = np.sqrt((x ** 2).mean()); x *= 10 ** (gain / 20) / rms; x = np.tanh(x * 1.05) / 1.05  # soft ceiling
        pk = abs(x).max(); x *= min(1, .93 / pk)
        with wave.open(d + '/b.wav', 'wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(44100); w.writeframes((x * 32767).astype('<i2').tobytes())
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', d + '/b.wav', '-c:a', 'libvorbis', '-q:a', '3.5', OUT + name + '.ogg'], check=True)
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

ALL = dict(lange_nacht=lange_nacht, herrscher=herrscher, katakomben=katakomben, bruthoehlen=bruthoehlen, pestgewoelbe=pestgewoelbe, glutminen=glutminen, frostgruft=frostgruft, aschefelder=aschefelder, schneepass=schneepass, waechter=waechter, sieg=sieg)
if __name__ == '__main__':
    with ThreadPoolExecutor(3) as ex: list(ex.map(lambda k: ALL[k](), sys.argv[1:] or ALL))
