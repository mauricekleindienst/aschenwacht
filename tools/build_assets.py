#!/usr/bin/env python3
"""Converts the FLARE art package into data/anims.json, data/tiles.json and assets/.
Usage: build_assets.py <flare mods folder> <fonts folder>"""
import json, os, re, shutil, sys
SRC, FONTS = sys.argv[1], sys.argv[2]
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FC, EC = 'fantasycore', 'empyrean_campaign'
M = 'plate_helm plate_cuirass plate_gauntlets plate_greaves plate_boots greatsword mage_hood_alt1 mage_vest_alt1 mage_sleeves_alt1 mage_skirt_alt1 mage_boots_alt1 maul default_chest'.split()
W = 'leather_hood leather_chest leather_gloves leather_pants leather_boots longbow mage_vest mage_sleeves mage_skirt mage_boots head_long greatstaff staff wand chain_cuirass chain_gloves chain_greaves chain_boots default_chest'.split()
JOBS = [(FC, 'avatar/male/' + a, 'm_' + a) for a in M] + [(FC, 'avatar/female/' + a, 'w_' + a) for a in W]
JOBS += [(FC, 'enemies/' + e, e) for e in 'skeleton skeleton_archer skeleton_mage skeleton_weak zombie goblin goblin_elite antlion antlion_small fire_ant ice_ant minotaur wyvern wyvern_adult goblin_runner wyvern_water wyvern_fire'.split()]
JOBS += [(EC, 'enemies/' + e, e) for e in 'hobgoblin zombie_dark skeleton_knight_boss skeleton_mage_high_boss wyvern_air_boss hobgoblin_archer skeleton_mage_boss'.split()]
JOBS += [(FC, 'powers/' + p, 'fx_' + p) for p in 'arrows blast cleave fireball freeze icicle thunderstrike quake'.split()]
def ints(v): return [int(n) for n in v.split(',')]
def convert(mod, rel):
    txt = open(f'{SRC}/{mod}/animations/{rel}.txt').read()
    out, cur, img = {}, None, ''
    size, off = [0, 0], [0, 0]
    for line in txt.split('\n'):
        line = line.strip()
        m = re.match(r'\[(\w+)\]', line)
        if m:
            cur = {'n': 1, 'ms': 400, 'type': 'play_once', 'f': {}}; out[m[1]] = cur; continue
        if '=' not in line or line.startswith('#'): continue
        k, v = line.split('=', 1)
        if k == 'image': img = v
        elif k == 'render_size': size = ints(v)
        elif k == 'render_offset': off = ints(v)
        elif cur is None: continue
        elif k == 'frames': cur['n'] = int(v)
        elif k == 'duration': cur['ms'] = int(float(v.rstrip('ms')) * (1 if v.endswith('ms') else 1000))
        elif k == 'type': cur['type'] = v
        elif k == 'position': cur['pos'] = int(v)
        elif k == 'frame':
            a = ints(v); cur['f'].setdefault(a[0], {})[a[1]] = a[2:]
    path = next(p for p in (f'{SRC}/{m}/{img}' for m in (mod, FC)) if os.path.exists(p))
    from PIL import Image
    rows = Image.open(path).height // size[1] if size[1] else 0
    for a in out.values():
        if not a['f'] and size[0]:
            for i in range(a['n']):
                a['f'][i] = {d: [(a.get('pos', 0) + i) * size[0], d * size[1], *size, *off] for d in range(min(8, rows))}
        a.pop('pos', None)
        frames = []
        for i in range(a['n']):
            dirs = a['f'].get(i, {})
            first = next(iter(dirs.values()), [0, 0, 0, 0, 0, 0])
            nd = max(dirs) + 1 if dirs else 1
            frames.append([dirs.get(d, first) for d in range(nd)])
        a['f'] = frames
    return path, out
anims = {}
for mod, rel, name in JOBS:
    path, out = convert(mod, rel)
    shutil.copy(path, f'{ROOT}/assets/gfx/{name}.png')
    anims[name] = out
json.dump(anims, open(f'{ROOT}/data/anims.json', 'w'), separators=(',', ':'))
tiles = {}
for t in ('dungeon', 'cave', 'grassland', 'snowplains'):
    shutil.copy(f'{SRC}/{FC}/images/tilesets/tileset_{t}.png', f'{ROOT}/assets/gfx/tiles_{t}.png')
    tiles[t] = {}
    for l in open(f'{SRC}/{FC}/tilesetdefs/tileset_{t}.txt'):
        if l.startswith('tile='):
            a = ints(l[5:]); tiles[t][a[0]] = a[1:]
json.dump(tiles, open(f'{ROOT}/data/tiles.json', 'w'), separators=(',', ':'))
print(len(anims), 'animations')
