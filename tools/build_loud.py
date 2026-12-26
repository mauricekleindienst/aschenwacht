#!/usr/bin/env python3
"""Measures how loud every sound is at its loudest and writes what it needs to sit right: python3 tools/build_loud.py -> data/loud.json
--check only says whether every sound has an entry."""
import json, os, subprocess, sys
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
R = 44100; AIM = -14.0
# what matters less or more than a skill: the menu and small change stay behind, great moments come forward
ROLE = {'inventory': -6, 'flying': -5, 'fund': 3, 'zorn': 3, 'quake': 1, 'warcry': -1, 'level': 0, 'schwinge': -1, 'heilung': -4}

def loud(f):
    x = np.frombuffer(subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', f, '-ac', '1', '-ar', str(R), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, '<f4').astype(float)
    peak = 20 * np.log10(np.abs(x).max()); X = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / R)
    X *= q ** 2 / (q ** 2 + 90 ** 2) * (1 + .58 * q ** 2 / (q ** 2 + 1700 ** 2))  # the ear: little of the lowest, a bit more of the highest
    e = np.fft.irfft(X, len(x)) ** 2; n = min(len(e), int(.2 * R)); c = np.cumsum(np.concatenate([[0], e]))
    return 10 * np.log10(((c[n:] - c[:-n]) / n).max()), peak

names = sorted(f[:-4] for f in os.listdir('assets/sfx') if f.endswith('.ogg'))
if '--check' in sys.argv:
    t = json.load(open('data/loud.json')); bad = set(names) ^ set(t); print('TON ok: %d Toene' % len(names) if not bad else 'FEHLER ohne Messung: %s' % sorted(bad)); sys.exit(bool(bad))
out = {}
for n in names:
    l, p = loud('assets/sfx/%s.ogg' % n); role = next((v for k, v in ROLE.items() if n.startswith(k)), 0)
    out[n] = round(min(AIM + role - l, 3 - p, 24), 1)  # a short peak may touch the limiter, no more
    print('%-18s laut %6.1f  Spitze %6.1f  Ausgleich %+5.1f' % (n, l, p, out[n]))
json.dump(out, open('data/loud.json', 'w'), indent=0)
