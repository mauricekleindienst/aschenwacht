#!/usr/bin/env python3
"""Mixes the sounds of the game from public domain recordings (all CC0: OpenGameArt packs and VS Chamber Orchestra CE).
SOUNDS=<folder with one folder per pack> ORCHESTRA=<VSCO-2-CE-SFZ> python3 tools/build_sounds.py [name ...] -> assets/sfx, assets/amb; then tools/build_loud.py
A layer: 'PACK:file #piece @start *gain ^semitones <length >fade-in ~lowpass %highpass'. A piece is one of several sounds in one recording. =sub60 is a computed low blow."""
import os, re, subprocess, sys, wave
import numpy as np
from concurrent.futures import ProcessPoolExecutor
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
R = 44100; SRC = os.environ.get('SOUNDS', 'packs'); ORC = os.environ.get('ORCHESTRA', 'VSCO-2-CE-SFZ')
PACKS = dict(CM='150-combat-sound-effects', SW='20-sword-sound-effects-attacks-and-clashes', PU='37-hitspunches', BR='75-cc0-breaking-falling-hit-sfx', C1='80-cc0-creature-sfx', C2='80-cc0-creture-sfx-2', R8='80-cc0-rpg-sfx', R5='50-rpg-sound-effects',
 UI='51-ui-sound-effects-buttons-switches-and-clicks', RP='rpg-sound-pack', TI='fantasy-sound-effects-tinysized-sfx', FA='fantasy-weapons-and-apparel-sfx-library', MD='medieval-sound-effects-weapon-impacts', BW='battle-sound-effects', IS='10-impactshield-blocks', WO='35-wooden-crackshitsdestructions',
 M1='monster-sound-effects-pack', M2='monster-sound-effects-2', M3='monster-sound-pack-volume-1', ZO='zombies-sound-pack', ZS='zombie-skeleton-monster-voice-effects', TR='big-scary-troll-sounds', MI='osare-minotaur-sounds', SN='monster-snarls', DR='cc0-deep-monster-roar', CU='cure-magic', MG='magic-spell-sfx', SP='spell-sounds',
 DK='3-dark-magic-spells', EA='earth-element-magic-spell', TE='teleport-spell', EN='energy-drain', IC='ice-spells', FZ='freeze-spell-0', EX='explosions-4', CV='cave-in', GH='4-atmospheric-ghostly-loops', DP='dripping-water-loop', FC='fire-crackling', FP='fireplace-sound-loop', CK='crickets-ambient-noise-loopable', DU='loopable-dungeon-ambience',
 LR='low-rumbling', ST='storm-arwen-2022', W1='wind1', WY='windy-ambient-noise', SA='swamp-environment-audio', MT='metal-impact-sounds', SF='synthesized-fire-sound-effect', FM='fantasy-magic-spell', GU='gui-sound-effects', SL='40-cc0-water-splash-slime-sfx', FT='footsteps-leather-cloth-armor', SG='42-snow-and-gravel-footsteps', AT='atmospheric-interaction-sound-pack', FS='fire-staff-sound-effects')
index = {}
def find(a, stem):
    if a not in index:
        base = ORC + '/' + dict(VP='Percussion', VM='Miscellania Raw')[a] if a in ('VP', 'VM') else SRC + '/' + PACKS[a]; D = index[a] = {}
        for r, _, F in os.walk(base):
            if '__MACOSX' in r: continue
            for f in sorted(F):
                k, e = os.path.splitext(f)
                if e.lower() in ('.wav', '.ogg', '.mp3', '.flac', '.aif', '.aiff'): D.setdefault(re.sub(r'\.mp3_?$', '', k), r + '/' + f)
    if stem not in index[a]: raise SystemExit('not found: %s:%s' % (a, stem))
    return index[a][stem]
def load(f, ch=1): return np.frombuffer(subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', f, '-f', 'f32le', '-ac', str(ch), '-ar', str(R), '-'], capture_output=True, check=True).stdout, '<f4').reshape(-1, ch).astype(float)
def pieces(x, gap=.18):
    q = 441; n = len(x) // q; e = np.sqrt((x[:n * q].reshape(n, q) ** 2).mean(1)); th = max(e.max() * .06, 1e-4); out = []; s = None
    for i, o in enumerate(e > th):
        if o:
            s = i if s is None else s; last = i
        elif s is not None and (i - last) * q / R > gap: out.append((s * q, (last + 1) * q)); s = None
    if s is not None: out.append((s * q, len(x)))
    return out
def heard(x):  # how loud its loudest fifth of a second is to the ear
    if len(x) < 16: return 1e-9
    X = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / R); X = X * (q ** 2 / (q ** 2 + 90 ** 2) * (1 + .58 * q ** 2 / (q ** 2 + 1700 ** 2))); e = np.fft.irfft(X, len(x)) ** 2; n = min(len(e), int(.2 * R)); c = np.cumsum(np.concatenate([[0], e])); return np.sqrt(((c[n:] - c[:-n]) / n).max())
def band(x, lo, hi): q = np.fft.rfftfreq(len(x), 1 / R); return np.fft.irfft(np.fft.rfft(x) / np.sqrt((1 + (lo / np.maximum(q, 1)) ** 4) * (1 + (q / hi) ** 4)), len(x))
def layer(t):
    o = {k: float(v) for k, v in re.findall(r'\s([@*^<>~%#])(-?[\d.]+)', t)}; t = re.split(r'\s[@*^<>~%#]-?[\d.]', t)[0].strip()
    if t.startswith('=sub'):
        f = float(t[4:]); u = np.arange(int(o.get('<', .5) * R)) / R; x = np.sin(2 * np.pi * np.cumsum(f * (.62 + 1.5 * np.exp(-u * 30))) / R) * np.exp(-u * 4.2 / o.get('<', .5)) * np.minimum(1, u / .002); return x * .25 * o.get('*', 1), int(o.get('@', 0) * R)
    a, f = t.split(':'); x = load(find(a, f))[:, 0]; P = pieces(x)
    if '#' in o: s, e = P[int(o['#']) % len(P)]; x = x[max(0, s - 300):e + 2000]
    elif P: x = x[max(0, P[0][0] - 300):]
    if '^' in o: r = 2 ** (o['^'] / 12); u = np.arange(int(len(x) / r)) * r; x = np.interp(u, np.arange(len(x)), x)
    if '~' in o or '%' in o: x = band(x, o.get('%', 1), o.get('~', 30000))
    n = int(o.get('<', 1.6) * R); x = x[:n].copy(); k = min(len(x), int((.35 if len(x) == n else .02) * len(x)) + 1); x[-k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2
    k = min(len(x), int(o.get('>', .001) * R)); x[:k] *= np.linspace(0, 1, k); return x * .12 / max(1e-9, heard(x)) * o.get('*', 1), int(o.get('@', 0) * R)
rng = np.random.default_rng(3)
def mix(L, hall=0.0):
    A = [layer(t) for t in L]; n = max(len(x) + i for x, i in A); y = np.zeros(n + int(hall * 1.1 * R))
    for x, i in A: y[i:i + len(x)] += x
    if hall: m = int(1.4 * R); h = np.random.default_rng(3).normal(size=m) * np.exp(-np.arange(m) / R * 5.5); h = band(h, 200, 3800); h /= np.sqrt((h ** 2).sum()); N = len(y) + m; y += hall * np.fft.irfft(np.fft.rfft(y, N) * np.fft.rfft(h, N), N)[:len(y)]
    y = band(y, 34, 20000); y = np.tanh(y / max(1e-9, np.abs(y).max()) * 1.35); y = y / np.abs(y).max() * .82; end = np.nonzero(np.abs(y) > .004)[0][-1] + 1; y = y[:end]; k = min(len(y), int(.03 * R)); y[-k:] *= np.linspace(1, 0, k); return y
def save(name, x, q=4):
    w = '/tmp/snd_%s.wav' % name.replace('/', '_'); x = np.asarray(x); ch = 1 if x.ndim == 1 else 2
    with wave.open(w, 'wb') as f: f.setnchannels(ch); f.setsampwidth(2); f.setframerate(R); f.writeframes((np.clip(x, -1, 1) * 32767).astype('<i2').tobytes())
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', w, '-c:a', 'libvorbis', '-q:a', str(q), '-fflags', '+bitexact', '-flags:a', '+bitexact', 'assets/%s.ogg' % name], check=True); os.remove(w)

N = lambda t, a: [t.replace('$', str(i)) for i in a]
def Z(*cols): return [[c[i % len(c)] for c in cols] for i in range(max(len(c) for c in cols))]  # variant i takes the i-th of each column
two = lambda a, b: ['%02d' % i for i in range(a, b)]
S = {}; H = {}  # name -> variants; name -> how much hall is mixed in for good
# --- blows
S['swing'] = Z(N('BW:swish_$ *1', (2, 3, 4)) + N('RP:$ *1', ('swing', 'swing2', 'swing3')), N('FA:sword-knife-clash-0$ *.12 <.2 %1500', (1, 2, 3, 4, 5)))
S['slash'] = Z(N('MD:Seax Norse Sword Blade on Blade #$ *.5 <.55 %500', (0, 2, 4, 6, 8, 10)), N('PU:hit$ *1 <.4', ('02', '05', '08', '11', '14', '17')), ['=sub95 *.35 <.16'])
S['mace'] = Z(N('IS:impact.$ *.7 <.5', (1, 4, 6, 9, 10)), N('PU:hit$ *1 <.4 ^-3', ('20', '23', '26', '29', '32')), ['=sub70 *.5 <.22'])
S['crit'] = Z(N('VP:BDrumNewhit_v5_rr$_Sum *.8 <.9', (1, 2)), N('BR:bfh1_hit_$ *1 ^-4 <.6', ('02', '06', '09', '12')), N('MD:Spear Norse Sword Blade on Blade #$ *.55 <.8', (1, 4, 7, 10)), ['=sub58 *.9 <.4'])
S['schlag'] = Z(N('BR:bfh1_hit_$ *1 ^-3 <.5', ('01', '03', '05', '08', '11')), N('PU:hit$ *.6 ^-5 <.4', ('30', '33', '35', '36', '37')), ['=sub62 *.7 <.3'])
S['wucht'] = Z(N('VP:BDrumNewhit_v7_rr$_Sum *1 <1.3', (1, 2)), N('BR:bfh1_rock_falling_0$ *.5 @.05 <1.1', (1, 4, 7)), N('EX:explosion$ *.6 ~1800 <.9', (2, 3)), ['=sub46 *1.2 <.7'])
S['fall'] = Z(N('BR:bfh1_falling_0$ *1 <.6', (1, 3, 5, 7)), N('RP:$ *.35 @.05 <.5', ('chainmail1', 'chainmail2', 'armor-light')), ['=sub60 *.5 <.2'])
S['armour'] = Z(N('IS:impact.$ *1 <.45', (2, 3, 5, 7, 8)), N('MD:Seax Axe Blade on Haft #$ *.4 <.4', (1, 5, 9, 12, 15)))
S['shoot'] = Z(['BW:Bow *1'], N('FA:arrow-feathers-0$ *.3 @.03 <.3', (1, 2, 3)), N('BW:swish_$ *.35 @.06 ^4', (2, 4, 3, 2)))
S['arrow_hit'] = Z(N('WO:impactwood$ *.7 <.3 ^2', ('02', '05', '09', '14', '19')), N('PU:hit$ *.6 <.25 ^3', ('03', '07', '10', '13', '16')))
S['fireball'] = Z(N('R8:spell_fire_0$ *1 <.7', (1, 2, 3, 5, 7)), ['=sub80 *.2 <.2'])
S['fire_hit'] = Z(N('CM:Fire Spell Impact $_s06 *1 <.9', (1, 2, 3, 4, 5)))
S['ice_cast'] = Z(N('R8:spell_0$ *.5 <.5 ^5', (1, 2)), N('BR:bfh1_glass_hit_0$ *.35 ^4 <.4', (1, 2)), N('IC:$ *.6 <.5', ('coldsnap', 'ice')) + ['FZ:freeze *.6 <.5 ^3'])
S['ice_hit'] = Z(N('CM:Ice Spell Impact $_s06 *1 <.9', (1, 2, 3, 4, 5)))
S['zap'] = Z(N('CM:Lightning Spell Impact $_s06 *1 <.7', (1, 2, 3, 4, 5)))
S['boom'] = Z(N('EX:$ *1 <1.2', ('explosion3', 'explosion2', 'explosions4')), N('CM:Fire Spell Impact $_s06 *.5 <.8', (2, 4, 5)), ['=sub50 *.8 <.5'])
# --- the skills, one sound each and a second one so that it does not wear off
S['skill_00'] = Z(['BW:swish_3 *.7 ^-4', 'BW:swish_2 *.7 ^-5'], N('MD:Spear Spear Blade on Blade #$ *.7 @.1 <1', (2, 5)), N('BR:bfh1_rock_breaking_0$ *.9 @.12 <1', (1, 3)), ['=sub48 *1.1 @.1 <.6'])
S['skill_01'] = Z(N('IS:impact.$ *1 ^-4 <.9', (5, 9)), N('RP:chainmail$ *.4 <.6', (1, 2)), N('MG:magical_$ *.55 @.05 <1.4', ('4', '3')), N('VP:Anvil_Hit1_v$_Sum *.3 <1.2 ^-5', (2, 3)), ['=sub55 *.7 <.5'])
S['skill_02'] = Z(N('FA:seax-unsheathe-0$ *.5 <.5', (1, 2)), N('CU:Cure$ *.6 @.05 <1.3', ('5', '6')), N('MD:Seax Spear Blade on Blade #$ *.8 @.16 <1.1', (3, 8)), N('VP:BDrumNewhit_v6_rr$_Sum *.9 @.16 <1.1', (1, 2)))
S['skill_10'] = Z(N('R8:spell_fire_0$ *.8 <1 ^-3', (4, 6)), N('CM:Fire Spell Impact $_s06 *1 @.1 <1.4', (1, 3)), ['SF:fire_sound_effect_0 *.5 @.1 <1.4 >.1'], ['=sub52 *.6 @.1 <.5'])
S['skill_11'] = Z(['FS:LEGIT_FIR_Fire_Staff 3-Audio *.8 <1.4', 'FS:LEGIT_FIR_Fire_Staff 8-Audio *.8 <1.4'], N('CM:Fire Spell Impact $_s06 *1 @.08 <1.3', (5, 2)), ['EX:explosion3 *.4 @.05 <1.2'])
S['skill_12'] = [['LR:low-rumbling-176033 *.5 <2.4 >.2'] + ['CM:Fire Spell Impact %d_s06 *%.2f @%.2f <1.3 ^%d' % (a, .9 - .05 * i, .1 + .27 * i, -i % 4 - 1) for i, a in enumerate(b)] + ['EX:explosion3 *.7 @.95 <1.4', '=sub44 *.9 @.1 <.7', '=sub44 *.9 @.95 <.8'] for b in ((1, 4, 2, 5, 3, 1), (3, 5, 1, 2, 4, 5))]
S['skill_20'] = Z(N('CU:Cure$ *1 <1.5', (1, 3)), N('CM:Healing Spell Impact $_s08 *.6 @.05 <1.3', (2, 6)))
S['skill_21'] = Z(N('CU:Cure$ *.8 <1.8', (6, 7)), N('CM:Healing Spell Impact $_s08 *.6 @.1 <1.6', (10, 13)), N('VP:BellTree_Stroke$_v1_Sum *.5 @.05 <1.8', (1, 3)))
S['skill_22'] = Z(N('CU:Cure$ *.8 <1.9', (7, 8)), N('CM:Healing Spell Impact $_s08 *.8 <1.8', (14, 5)), ['VP:susCymb1-cresc-Short_v1 *.35 <1.2', 'VP:BellTree_Stroke2_v1_Sum *.5 <1.8'], N('MG:magical_$ *.5 @.1 <1.6', ('7_0', '5')))
S['skill_30'] = [['BW:Bow *%.2f @%.2f ^%d' % (.9 - .1 * i, .055 * i + .01 * (i * k % 3), (i * k) % 5 - 2) for i in range(5)] + ['BW:swish_%d *.6 @.08 ^3' % (3 - k % 2), 'FA:arrow-feathers-0%d *.3 @.1 <.4' % k] for k in (1, 2, 3)]
S['skill_31'] = Z(['BW:Bow *.8', 'BW:Bow *.8 ^-1'], N('SL:splash_$ *.6 @.13 <.7', ('03', '08')), N('SL:slime_$ *.8 @.15 <.8 ^-3', ('05', '11')), ['SL:bubble_02 *.4 @.4 <.7', 'SL:bubble_03 *.4 @.4 <.7'], N('CM:Plant Spell Impact $_s07 *.6 @.12 <1.2', (2, 4)))
S['skill_32'] = Z(N('FA:quiver-leather-squeeze-0$ *.4 <.25', (3, 5)), ['BW:Bow *1 @.12 ^-4', 'BW:Bow *1 @.12 ^-5'], ['TI:tin-whistle-whoosh-01 *.4 @.14 <.5', 'TI:tin-whistle-whoosh-02 *.4 @.14 <.5'], N('BR:bfh1_hit_$ *.9 @.2 <.6 ^-2', ('04', '10')), ['=sub56 *.8 @.2 <.4'])
S['skill_40'] = Z(['FZ:freeze *1 <1.6', 'FZ:freeze *1 <1.6 ^-2'], N('CM:Ice Spell Impact $_s06 *.9 @.05 <1.4', (3, 1)), N('BR:bfh1_glass_falling_0$ *.35 @.3 <1', (1, 3)), ['=sub60 *.5 @.03 <.4'])
S['skill_41'] = Z(['BW:swish_4 *.6 ^4', 'BW:swish_2 *.6 ^5'], N('CM:Ice Spell Impact $_s06 *1 @.1 <1.3', (5, 2)), N('BR:bfh1_glass_breaking_0$ *.5 @.12 <1', (2, 5)))
S['skill_42'] = Z(['W1:wind2 *.7 <2.8 >.4 ^3', 'W1:wind4 *.7 <2.8 >.4 ^4'], ['IC:coldsnap *.8 <2.6', 'IC:coldsnap *.8 <2.6 ^-2'], N('CM:Ice Spell Impact $_s06 *.8 @.2 <1.3', (4, 3)), N('CM:Ice Spell Impact $_s06 *.7 @.62 <1.3 ^2', (1, 5)), N('BR:bfh1_glass_falling_0$ *.45 @1.0 <1.2', (2, 4)), ['=sub50 *.5 @.2 <.5'])
S['skill_50'] = [['CM:Lightning Spell Impact %d_s06 *%.2f @%.2f <.9 ^%d' % (a, 1 - .15 * i, .1 * i, i) for i, a in enumerate(b)] + ['CM:ElectroZap_s01 *.4 <.5'] for b in ((1, 3, 5), (2, 4, 1))]
S['skill_51'] = Z(['SP:electricspell #0 *.7 <1.5', 'SP:electricspell #2 *.7 <1.5'], N('CU:Cure$ *.6 @.1 <1.5', (5, 8)), ['CM:PowerZap_01_s01 *.4 <1', 'CM:EnergyZap_s01 *.4 <1'], ['=sub52 *.4 <.4'])
S['skill_52'] = Z(N('CM:Lightning Spell Impact $_s06 *1 <1.4 ^-4', (4, 2)), ['CM:ElectricExplosion_s01 *.8 <1.6 ^-3', 'CM:HeavyZap_s01 *.8 <1.6 ^-4'], N('CM:Lightning Spell Impact $_s06 *.7 @.5 <1.2 ^-2', (3, 5)), ['EX:explosion1_0 *.7 <2.8 ~900', 'EX:explosion3 *.7 <2.8 ~900'], ['=sub40 *1.1 <1'])
for k in list(S):
    if k.startswith('skill'): H[k] = .22
H |= dict(crit=.15, boom=.2, wucht=.25)
# --- who lives down there
S['skeleton_hit'] = Z(N('R8:wood_0$ *.8 <.35 ^4', (1, 2, 3, 4, 5)), N('R8:item_wood_0$ *.6 @.03 <.3 ^5', (1, 2, 3)))
S['skeleton_die'] = Z(N('BR:bfh1_wood_falling_0$ *.8 ^4 <.9', (1, 2)), N('WO:crack0$ *.5 ^5 <.3', (2, 5, 7)), N('RP:shade$ *.4 <.9', (3, 8, 12)))
S['skeleton_war'] = Z(N('RP:shade$ *1 <1', (1, 5, 10, 14)), N('R8:wood_0$ *.3 <.3 ^5', (1, 4)))
S['zombie_hit'] = Z(N('ZO:zombie-$ *1 <.7', (2, 6, 11, 17, 21)), N('PU:hit$ *.35 <.3', ('12', '19', '25')))
S['zombie_die'] = Z(N('ZS:zombieDeath$ *1 <1', (1, 2, 3, 4)), N('SL:slime_$ *.5 @.15 <.6 ^-4', ('02', '07', '13', '16')))
S['zombie_war'] = Z(N('ZO:zombie-$ *1 <1.4', (1, 4, 9, 14)))
S['goblin_hit'] = Z(N('C1:hurt_0$ *1 <.5 ^2', (1, 2, 3)) + N('M3:Monster-$ *1 <.4', (4, 7)))
S['goblin_die'] = Z(N('C2:die_0$ *1 <.8 ^2', (1, 2)) + ['M3:Monster-1 *1 <.8'], N('BR:bfh1_falling_0$ *.4 @.25 <.4', (2, 4, 6)))
S['goblin_war'] = Z(['C2:attack_02 *1', 'M3:Monster-3 *1', 'M3:Monster-6 *1', 'M3:monster-12 *1'])
S['brute_hit'] = Z(N('RP:ogre$ *1 <.7', (1, 2, 4)) + N('C1:grunt_0$ *1 <.6', (1, 3)))
S['brute_die'] = Z(N('RP:giant$ *1 <1.2 ^2', (1, 3)) + ['RP:ogre5 *1 <1.2 ^-3'], N('BR:bfh1_falling_0$ *.5 @.4 <.5 ^-3', (1, 5)))
S['brute_war'] = Z(N('C1:troll_0$ *1 <.9', (1, 2, 3)), N('RP:ogre$ *.6 <.9', (3, 5)))
S['antlion_hit'] = Z(N('C1:bug_0$ *1 <.5 ^-2', (1, 2, 4)) + N('C2:bug_0$ *1 <.4 ^-2', (6, 8)), N('WO:crack0$ *.4 <.2 ^3', (1, 3, 6)))
S['antlion_die'] = Z(N('C2:bug_$ *1 <.7 ^-5', ('10', '13', '07')), N('SL:slime_$ *.7 @.08 <.6', ('04', '09', '14')), N('WO:crack0$ *.6 <.3', (4, 8, 9)))
S['antlion_war'] = Z(N('C1:alien_0$ *1 <.8 ^-4', (1, 2, 4)), N('C1:bug_0$ *.5 <.6 ^-4', (2, 3)))
S['wyvern_hit'] = Z(N('M3:$ *1 <.6 ^-3', ('Monster-2', 'monster-11', 'monster-18', 'Monster-7')))
S['wyvern_die'] = Z(N('C1:scream_0$ *1 <1.2 ^-3', (1, 2)) + ['C2:monster_19 *1 <1.4 ^-3'], ['RP:cloth-heavy *.5 @.3 <.6 ^-5'])
S['wyvern_war'] = Z(['C2:monster_17 *1 ^-4', 'C1:monster_01 *1 ^-4', 'C2:monster_16 *1 ^-4'], ['C2:roar_05 *.5'])
S['minotaur_hit'] = Z(N('C2:grunt_0$ *1 <.8', (6, 7, 8, 9)), N('M1:monster-$ *.5 <.5', (1, 7, 9)))
S['minotaur_die'] = Z(N('RP:giant$ *1 <1.4 ^-2', (2, 4, 5)), N('C2:roar_0$ *.7 <1.3 ^-4', (4, 6)))
S['minotaur_war'] = Z(N('TR:troll-roars_0 #$ *1 <1.4', (0, 2, 4)), N('SN:monster-snarls_0 #$ *.5 <1.3', (0, 1)))
S['roar'] = Z(['DR:monster_roar *1 <2.8', 'TR:troll-roars_0 #1 *1 <2.4 ^-5', 'TR:scrapped-troll-sounds #2 *1 <2.4 ^-4'], N('SN:monster-snarls-2_0 #$ *.6 <2.2 ^-5', (0, 1)), N('C2:roar_0$ *.7 ^-7 <1.8', (4, 5, 6)), ['=sub40 *.6 <1.4']); H['roar'] = .4
S['zorn'] = Z(N('SN:monster-snarl-attack #$ *1 <1.4 ^-4', (1, 4, 7)), N('C2:roar_0$ *.8 ^-5 <1.4', (5, 6, 4)), N('RP:giant$ *.6 ^-3 <1.3', (3, 1, 5)), ['=sub45 *.7 <.9']); H['zorn'] = .3
S['male_hit'] = Z(N('ZS:humanYell$ *1 <.6', (3, 4, 5)) + ['C2:human_06 *1 <.6'])
S['male_die'] = Z(N('ZS:humanDeath$ *1 <1', (1, 2)), ['BR:bfh1_falling_03 *.5 @.4 <.5'])
# --- the world
S['quake'] = Z(N('BR:bfh1_rock_falling_0$ *.8 <1.5 ^-3', (2, 5, 8)), N('VP:BDrumNewhit_v7_rr$_Sum *.9 <1.4 ^-3', (1, 2)), ['CV:cave_in_-_starninjas_0 *.5 <1.7', 'EA:Earth_20Element_20Magic_20Spell_0 *.6 <1.7'], ['=sub40 *1.2 <1']); H['quake'] = .3
S['burn'] = Z(N('CM:Fire Spell Impact $_s06 *.8 <1.3', (2, 5, 3)), ['SF:fire_sound_effect_0 *.7 <1.6 >.05'], N('R8:spell_fire_0$ *.5 <1', (2, 4, 6)))
S['freeze'] = Z(['FZ:freeze *1 <1.6', 'IC:coldsnap *1 <1.5', 'IC:ice *1 <1.2'], N('CM:Ice Spell Impact $_s06 *.6 <1.2', (2, 4, 5)))
S['platzen'] = Z(N('BR:bfh1_glass_breaking_0$ *.8 <1.2', (1, 3, 6)), N('CM:Ice Spell Impact $_s06 *.4 <1', (1, 3, 4)), N('BR:bfh1_hit_$ *.5 <.4', ('07', '12')), ['=sub60 *.6 <.3'])
S['holz'] = Z(N('BR:bfh1_wood_breaking_0$ *1 <.9', (1, 2, 3, 4)), N('WO:crack$ *.5 <.4', ('02', '06', '10')))
S['stein'] = Z(N('R8:stones_0$ *.8 <.8 ^-2', (1, 2, 3)), N('BR:bfh1_rock_falling_0$ *.6 <.8', (3, 6, 9)))
S['kette'] = Z(N('R8:chain_0$ *1 <1.1 ^-2', (1, 2, 3)), N('MT:thud$ *.4 <.4', (2, 3)))
S['schwinge'] = Z(['RP:cloth-heavy *1 <.5 ^-5', 'RP:cloth-heavy *1 <.5 ^-7'], N('BW:swish_$ *1 @.05 ^-7 <.7', (3, 2)), N('C2:roar_0$ *.35 @.1 <.9', (5, 4)))
S['shield'] = Z(N('IS:impact.$ *1 <.9', (4, 5, 6)), N('MD:Spear Spear Blade on Haft #$ *.4 <.4', (1, 4, 8)), ['=sub75 *.4 <.25'])
S['timestop'] = Z(['CM:GravityBomb_01_s01 *.8 <1.4', 'CM:GravityBomb_02_s01 *.8 <1.4'], ['VM:cymb_gong *.6 <1.6', 'VM:cymb_gong2 *.6 <1.6'], ['=sub50 *.6 <.5']); H['timestop'] = .3
S['drain'] = Z(['EN:qubodup-PowerDrain *1 <2', 'DK:fout-01 *1 <2'], ['C1:breath *.5 ^-5 <1'])
S['teleport'] = Z(['TE:teleport *1 <1.5', 'SP:teleport #0 *1 <1.5'], N('MG:magical_$ *.5 <1.4', ('2', '3')))
S['heal'] = Z(N('CU:Cure$ *1 <1.4', (1, 2, 4)))
S['heilung'] = Z(N('CU:Cure$ *1 <1.2 ^-4', (3, 5)), N('DK:fout-0$ *.35 <1.1', (2, 1)))
S['erwachen'] = Z(['DK:fout-03 *.8 <2 ^-3', 'DK:fout-01 *.8 <2 ^-3'], N('RP:shade$ *.7 @.2 <1.2 ^-3', (7, 13)), ['=sub45 *.5 <.8']); H['erwachen'] = .4
S['bat'] = Z(['RP:cloth *.7 <.2 ^7', 'RP:cloth *.7 <.2 ^9'], ['C1:cute_04 *.25 ^12 <.3', 'C1:cute_05 *.25 ^12 <.3'])
S['step_stone'] = Z(N('R5:footstep$ *1 <.3', two(0, 8)), N('RP:$ *.12 <.25', ('chainmail1', 'armor-light', 'chainmail2')))
S['step_soft'] = Z(N('TI:mud-steps-0$ *.6 <.3', (1, 2, 3, 4, 5)), N('FA:boots-leather-step-0$ *.8 <.3', (1, 2, 3, 4)))
S['step_snow'] = Z(N('SG:Corsica_S-Walking_on_snow_covered_gravel_$ *1 <.4', ('01', '04', '07', '10', '13', '16')))
# --- the hand on the glass
S['tap'] = Z(N('UI:$ *1 <.12', ('click1', 'click3', 'click4')), N('R8:item_wood_0$ *.35 <.12 ~3000', (1, 2, 3)))
S['tab'] = Z(N('R5:bookFlip$ *1 <.35', (1, 2, 3)), N('UI:rollover$ *.3 <.1', (2, 4, 6)))
S['toggle'] = Z(N('UI:switch$ *1 <.2', (3, 8, 14)))
S['no'] = Z(['R5:metalLatch *.8 <.3 ^-4', 'R8:lock_02 *.8 <.3 ^-4'], N('PU:hit$ *.4 ~900 <.2', ('01', '04')))
S['page'] = Z(['R5:bookOpen *1 <.6', 'R8:book_01 *1 <.6', 'R8:book_03 *1 <.6', 'TI:book-page-01 *1 <.6'])
S['inventory_cloth'] = Z(N('R5:cloth$ *1 <.6', (1, 2, 3, 4)), N('FA:quiver-leather-squeeze-1$ *.3 <.4', (0, 2, 4)))
S['inventory_metal'] = Z(['FA:seax-sheathe-01 *.6 <.5', 'FA:sheath-buckle-01 *.7 <.5', 'FA:knife-sheathe-02 *.6 <.5', 'FA:belt-buckle-03 *.7 <.5'], N('R5:$ *.6 @.03 <.5', ('metalClick', 'beltHandle1', 'metalLatch', 'beltHandle2')), N('RP:chainmail$ *.35 <.4', (1, 2)))
S['inventory_coins'] = Z(['R5:handleCoins *1 <.6', 'R5:handleCoins2 *1 <.6'] + N('R8:item_coins_0$ *1 <.6', (1, 2, 4)))
S['coin'] = Z(N('RP:$ *1 <.35', ('coin', 'coin2', 'coin3')) + ['R8:item_coins_03 *1 <.35'])
S['inventory_gem'] = Z(N('R8:item_gem_0$ *1 <.6', (1, 2, 3, 4)), N('VP:Triangle6-HitFM_v1_rr1_Sum *.0$ <.5', (6, 5)))
S['flying_loot'] = Z(N('BW:swish_$ *.7 ^5', (2, 4, 3)), N('RP:$ *.35 @.05 <.3', ('metal-small1', 'metal-small2', 'metal-small3')))
S['hammer'] = Z(N('VP:Anvil_Hit1_v$_Sum *1 <1.2', (1, 2, 3)), N('TI:metal-hammer-hit-0$ *.6 <.4', (1, 2)), ['=sub80 *.4 <.2']); H['hammer'] = .15
S['rune'] = Z(N('VM:vibraring$ *.8 <1.8', (1, 2, 3)), N('MG:magical_$ *.6 <1.5 ^-4', ('1_0', '4', '3'))); H['rune'] = .35

A = {}  # places: what is heard there when nobody fights; stereo, 26-40 s, each layer goes round on its own
A['keller'] = (34, ['DP:atmosbasement *.7', 'DU:dungeon_ambient_1_0 *.8', 'WY:windy_ambiance_0 *.25 ~600'])
A['hoehle'] = (34, ['DP:atmosbasement *.45 ^-3', 'SA:bubbling_3 *.25 ^-4', 'DU:dungeon_ambient_1_0 *.8 ^-3'])
A['sumpf'] = (36, ['SA:swamp *1', 'SA:bubbling_2 *.4', 'SA:fly_3 *.10'])
A['glut'] = (30, ['FP:fire *.9', 'SF:fire_sound_effect_0 *.15 ~1500', 'LR:low-rumbling-176033 *.5', 'DU:dungeon_ambient_1_0 *.4'])
A['frost'] = (38, ['W1:wind1 *.8 ~1800', 'WY:windy_ambiance_0 *.6 ^3', 'GH:atmoseerie03 *.2'])
A['ebene'] = (38, ['WY:windy_ambiance_0 *1', 'W1:wind3 *.35 ~900', 'FC:fire-1_0 *.12'])
A['sturm'] = (40, ['ST:storm_arwen_2022 *1', 'W1:wind2 *.4 ~1500'])
A['nacht'] = (30, ['CK:crickets_1 *.35', 'FP:fire *.6', 'WY:windy_ambiance_0 *.35'])
A['geister'] = (34, ['GH:atmoseerie03 *.7', 'GH:atmoseerie04 *.5', 'DP:atmosbasement *.3 ^-5', 'DU:dungeon_ambient_1_0 *.5'])
A['uhrwerk'] = (32, ['DU:dungeon_ambient_1_0 *.7 ^2', 'GH:atmoseerie04 *.4', 'VM:chain_loop *.12 ~2500', 'DP:atmosbasement *.25'])
def place(n):
    sec, L = A[n]; m = int(sec * R); y = np.zeros((m, 2)); f = int(2.5 * R); w = np.sin(np.linspace(0, np.pi / 2, f))[:, None]
    for t in L:
        o = {k: float(v) for k, v in re.findall(r'\s([*^~])(-?[\d.]+)', t)}; a, g = re.split(r'\s[*^~]', t)[0].split(':'); x = load(find(a, g), 2)
        if '^' in o: r = 2 ** (o['^'] / 12); u = np.arange(int(len(x) / r)) * r; x = np.stack([np.interp(u, np.arange(len(x)), x[:, c]) for c in (0, 1)], 1)
        e = np.convolve((x ** 2).mean(1), np.ones(4410) / 4410, 'same'); k = np.nonzero(e > e.max() * 1e-4)[0]; x = x[k[0]:k[-1]]; h = min(f, len(x) // 4); v = np.sin(np.linspace(0, np.pi / 2, h))[:, None]
        while len(x) < m + f: x = np.vstack([x[:-h], x[-h:] * v[::-1] + x[:h] * v, x[h:]])
        if np.abs(x[:, 0] - x[:, 1]).max() < 1e-4: x[:, 1] = np.roll(x[:, 1], len(x) // 3)  # a mono recording gets width from its own later self
        x = x[:m + f]; z = x[:m].copy(); z[:f] = x[:f] * w + x[m:m + f] * w[::-1]
        z = np.stack([band(z[:, c], 40, o.get('~', 9000)) for c in (0, 1)], 1); e = np.sqrt((z ** 2).mean(1)); s = np.sqrt((z ** 2).mean()); over = np.maximum(1, np.convolve(e, np.ones(2205) / 2205, 'same') / (s * 2.5)); y += z / over[:, None] / s * .05 * o.get('*', 1)
    y *= .06 / np.sqrt((y ** 2).mean()); y = np.tanh(y * 1.2) / 1.2; save('amb/' + n, y, 1); return '%-10s %4.0f s  peak %.2f  seam %.3f' % (n, sec, np.abs(y).max(), np.abs(y[0] - y[-1]).max())
def make(k):
    if k in A: return place(k)
    for i, L in enumerate(S[k]): save('sfx/%s.%d' % (k, i + 1), mix(L, H.get(k, 0)))
    return '%-16s %d' % (k, len(S[k]))
if __name__ == '__main__':
    os.makedirs('assets/amb', exist_ok=True); W = sys.argv[1:] or [*S, *A]
    with ProcessPoolExecutor(int(os.environ.get('JOBS', 3))) as ex:
        for r in ex.map(make, W): print(r, flush=True)
