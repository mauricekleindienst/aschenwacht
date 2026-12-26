#!/usr/bin/env python3
"""Own sounds of the game, computed: python3 tools/build_sfx.py -> assets/sfx (then run tools/build_loud.py)"""
import subprocess, wave, os
import numpy as np
R = 44100
rng = np.random.default_rng(5)

def bell(f, n, decay=1.6, soft=1.0):
    t = np.arange(n) / R
    return sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t * d / decay) for m, a, d in
               [(1, 1, 2.2), (2.0, .55 * soft, 3.4), (2.76, .28 * soft, 5), (4.07, .16 * soft, 8), (5.4, .08 * soft, 12)]) * np.minimum(1, t / .003)

def put(x, y, at, g=1.0):
    i = int(at * R); m = min(len(y), len(x) - i); x[i:i + m] += y[:m] * g

def hall(x, sec=1.8, wet=.35):
    n = int(sec * R); h = rng.normal(size=n) * np.exp(-np.arange(n) / R * 3.6); h = np.convolve(h, np.ones(6) / 6, 'same'); h /= np.sqrt((h ** 2).sum())
    m = len(x) + n; return x + wet * np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(h, m), m)[:len(x)]

def save(name, x):
    x = x / np.abs(x).max() * .8; k = int(.05 * R); x[-k:] *= np.linspace(1, 0, k)
    w = '/tmp/%s.wav' % name
    with wave.open(w, 'wb') as f: f.setnchannels(1); f.setsampwidth(2); f.setframerate(R); f.writeframes((x * 32767).astype('<i2').tobytes())
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', w, '-c:a', 'libvorbis', '-q:a', '4', 'assets/sfx/%s.ogg' % name], check=True); os.remove(w)

def legend():  # something wakes, breaks open, and rings out
    x = np.zeros(int(3.8 * R)); n = int(.78 * R); t = np.arange(n) / R; k = t / t[-1]
    air = np.diff(rng.normal(size=n + 1)) * k ** 3 * .16
    rise = sum(np.sin(2 * np.pi * np.cumsum(f * (1 + k ** 2)) / R) for f in (146.8, 220, 293.7)) * k ** 2.2 * .16
    put(x, air + rise, 0)
    m = int(.9 * R); u = np.arange(m) / R; put(x, np.sin(2 * np.pi * np.cumsum(44 + 70 * np.exp(-u * 16)) / R) * np.exp(-u * 5), .78, .9)
    for i, f in enumerate((293.7, 440, 587.3, 740, 880, 1174.7)): put(x, bell(f, int(2.8 * R), 1.9), .78 + i * .075, .34 - i * .025)
    for i in range(14): put(x, bell(1174.7 * 2 ** (rng.choice([0, 2, 4, 7, 9, 12]) / 12), int(.6 * R), .4), 1.15 + rng.random() * 1.2, .035)
    return hall(x)

def epic():
    x = np.zeros(int(1.9 * R))
    for i, f in enumerate((440, 659.3, 880)): put(x, bell(f, int(1.6 * R), 1.0), i * .09, .4 - i * .05)
    return hall(x, 1.2, .28)

def noise(n, lo, hi):  # a band of breath
    X = np.fft.rfft(rng.normal(size=n)); q = np.fft.rfftfreq(n, 1 / R); X *= np.exp(-(np.log(np.maximum(q, 1) / np.sqrt(lo * hi)) / np.log(hi / lo) * 2) ** 2); x = np.fft.irfft(X, n); return x / np.abs(x).max()

def swept(f0, f1, n, shape=1.0):
    k = np.linspace(0, 1, n) ** shape; return np.sin(2 * np.pi * np.cumsum(f0 * (f1 / f0) ** k) / R)

def mending():  # a dark little chord that breathes in
    x = np.zeros(int(1.3 * R)); n = int(.9 * R); t = np.arange(n) / R
    for i, f in enumerate((311.1, 370, 466.2)): put(x, np.sin(2 * np.pi * f * t + 3 * np.sin(2 * np.pi * 5.5 * t) * .2) * np.sin(np.pi * t / t[-1]) ** 1.5, i * .05, .3)
    put(x, noise(n, 1500, 5000) * np.sin(np.pi * t / t[-1]) ** 2, 0, .1); return hall(x, .9, .3)

def rising():  # earth moves, a groan climbs out of it
    n = int(1.1 * R); t = np.arange(n) / R; k = t / t[-1]; e = np.minimum(1, t / .08) * np.exp(-t * 2.2)
    f = 62 + 46 * k + 5 * np.sin(2 * np.pi * 9 * t); ph = 2 * np.pi * np.cumsum(f) / R; g = sum(np.sin(ph * m) / m for m in range(1, 14))
    X = np.fft.rfft(g); q = np.fft.rfftfreq(n, 1 / R); X *= .15 + np.exp(-((q - 480) / 160) ** 2) + .6 * np.exp(-((q - 950) / 200) ** 2); g = np.fft.irfft(X, n)
    x = g / np.abs(g).max() * e * .8 + noise(n, 250, 1800) * e * .3 * (rng.random(n) > .4); return hall(x, .7, .25)

def bursting():  # wet and short
    n = int(.6 * R); t = np.arange(n) / R; x = noise(n, 300, 2600) * np.exp(-t * 17) + swept(260, 48, n, .4) * np.exp(-t * 11) * .9
    for _ in range(9): m = int(.05 * R); u = np.arange(m) / R; f = rng.uniform(500, 1300); put(x, np.sin(2 * np.pi * (f * u + f * 5 * u ** 2)) * np.exp(-u * 70), .05 + rng.random() * .3, .3)
    return x

def wing():  # past from right to left, with wind behind it
    n = int(.9 * R); t = np.arange(n) / R; k = t / t[-1]; e = np.exp(-((k - .42) / .17) ** 2)
    lo = noise(n, 180, 700); hi = noise(n, 900, 4200); return (lo + hi * e * .8) * e + swept(170, 85, n) * e * .25

def wrath():  # the fight turns: a blow, low brass, and the ground answers
    n = int(2.2 * R); t = np.arange(n) / R; x = np.sin(2 * np.pi * np.cumsum(38 + 90 * np.exp(-t * 18)) / R) * np.exp(-t * 3.2)
    for f in (73.4, 110, 155.6): # a fifth and a tritone, bright at first, dark later
        ph = 2 * np.pi * f * (1 + .004 * np.sin(2 * np.pi * 5 * t)) * t; x += sum(np.sin(ph * m) / m * np.exp(-t * m * .35) for m in range(1, 16)) * np.minimum(1, t / .05) * np.exp(-t * 1.5) * .22
    return hall(x + noise(n, 60, 400) * np.exp(-t * 4) * .5, 1.6, .3)

def stone():  # a small hard gem, struck and turning
    x = np.zeros(int(.9 * R))
    for i, f in enumerate((1318.5, 1975.5, 2637)): put(x, bell(f, int(.7 * R), .55), i * .045, .3 - i * .06)
    n = int(.12 * R); put(x, noise(n, 2500, 9000) * np.exp(-np.arange(n) / R * 45), 0, .35); return hall(x, .6, .2)

def rune():  # carved letters begin to hum
    n = int(1.4 * R); t = np.arange(n) / R; x = sum(np.sin(2 * np.pi * f * t + .8 * np.sin(2 * np.pi * 3 * t)) for f in (146.8, 220, 329.6)) * np.sin(np.pi * np.minimum(1, t / 1.3)) ** 2 * .2
    for i in range(3): m = int(.1 * R); put(x, noise(m, 900, 5000) * np.exp(-np.arange(m) / R * 38), .04 + i * .13, .5)
    put(x, bell(587.3, int(.9 * R), .8), .42, .3); return hall(x, 1.0, .3)

def heavy(sec, f0, f1, crack, tail):  # felt more than heard: a drop into the deep, a crack on top, dust behind; the overtones carry it on small speakers
    n = int(sec * R); t = np.arange(n) / R; f = f1 + (f0 - f1) * np.exp(-t * 26); b = np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-t * 4.2 / sec)
    x = np.tanh(b * 3.2) * .8 + noise(n, 900, 5200) * np.exp(-t * 60) * crack + noise(n, 90, 700) * np.exp(-t * 6 / sec) * tail; return hall(x, .8, .2)

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
save('fund', legend()); save('fund_klein', epic())
save('heilung', mending()); save('erwachen', rising()); save('platzen', bursting()); save('schwinge', wing()); save('zorn', wrath()); save('stein', stone()); save('rune', rune())
save('wucht', heavy(1.2, 190, 38, .7, .45)); save('schlag', heavy(.45, 240, 62, .8, .3))
