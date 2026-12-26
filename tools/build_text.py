"""Turns tools/en.txt (German|English) into data/en.json and checks it: python3 tools/build_text.py [--check]"""
import json, re, sys, pathlib
root = pathlib.Path(__file__).parent.parent; D = {}; bad = 0
for l in (root / 'tools/en.txt').read_text().split('\n'):
    if l:
        a, b = l.split('|')
        if a in D: print('doppelt:', a); bad += 1
        D[a] = b; f = lambda s: re.findall(r'%[+0-9.]*[a-z%]', s)
        if re.search(r'%[ds]', a) and f(a) != f(b): print('Platzhalter:', a, '|', b); bad += 1
names = {'Bran', 'Edda', 'Tobin', 'Runa', 'Yrsa', 'Tamsin', 'Morvath', 'Vyrkath', 'Gorrak', 'Zharuun', 'Ossarius', 'Malgrin', 'Hrungar', 'Android', 'Deutsch', 'English'}
for p in ['core', 'hud', 'main', 'upd', 'stage', 'guide', 'craft', 'stars', 'starmap', 'maze', 'ascend', 'trek', 'atlas', 'pages', 'camp', 'road', 'reborn', 'pact']: # every German line in the code needs its English one
    s = re.sub(r'(?m)(^|\s)#+ .*$', '', (root / f'src/{p}.gd').read_text())
    for t in re.findall(r'"((?:[^"\\\n]|\\.)*)"', s):
        if (re.search(r'[äöüßÄÖÜ]', t) or re.match(r'^[ +]?(%\S+ )?[A-ZÄÖÜ]?[a-zäöüß]+[ .]', t) or re.match(r'^[A-ZÄÖÜ][a-zäöüß]{2,}$', t)) and t not in D and t not in names and not re.search(r'://|^[A-Z][a-zA-Z]+: application', t): print('fehlt:', p, repr(t)); bad += 1
out = json.dumps(D, ensure_ascii=False, indent=0)
if '--check' in sys.argv:
    if (root / 'data/en.json').read_text() != out: print('data/en.json ist veraltet'); bad += 1
else: (root / 'data/en.json').write_text(out)
print('TEXT ok: %d Zeilen' % len(D) if not bad else 'TEXT %d Fehler' % bad); sys.exit(bool(bad))
