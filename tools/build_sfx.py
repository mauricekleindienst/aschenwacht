#!/usr/bin/env python3
"""Own sounds of the game, computed: python3 tools/build_sfx.py -> assets/sfx/fund*.ogg"""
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

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
save('fund', legend()); save('fund_klein', epic())
