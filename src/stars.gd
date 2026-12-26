class_name Stars
## The talent tree: one map for all, each hero starts in another place. 97 nodes: small ones, named ones, six turning points, the heart.
enum {SMALL, NAMED, TURN, START, HEART}
const ORDER := [0, 2, 4, 1, 5, 3] # heroes around the ring
const THEME := {0: ["hp", "dr", "atk"], 2: ["heal", "hp", "cdr"], 4: ["cdr", "skill", "hp"], 1: ["skill", "react", "atk"], 5: ["haste", "react", "atk"], 3: ["crit", "critd", "boss"]}
const GAIN := {atk = 0.045, hp = 0.045, skill = 0.05, boss = 0.06, react = 0.08, heal = 0.07, crit = 0.011, critd = 0.05, haste = 0.022, cdr = 0.022, dr = 0.01, own = 1.0}
const NAMES := {0: [["Schildschule", {dr = 0.03, hp = 0.06}], ["Wucht der Wacht", {atk = 0.08, own = 1.0}], ["Standhaft", {hp = 0.08, heal = 0.1}]],
	2: [["Sanfte Hände", {heal = 0.2, hp = 0.05}], ["Stilles Gebet", {cdr = 0.05, own = 1.0}], ["Klarer Geist", {cdr = 0.05, skill = 0.06}]],
	4: [["Tiefer Winter", {cdr = 0.04, skill = 0.1}], ["Eisherz", {hp = 0.08, own = 1.0}], ["Heißer Dampf", {react = 0.25, skill = 0.05}]],
	1: [["Feuersturm", {skill = 0.14, react = 0.1}], ["Zunder", {atk = 0.07, own = 1.0}], ["Kettenreaktion", {react = 0.3, atk = 0.03}]],
	5: [["Sturmlauf", {haste = 0.06, atk = 0.04}], ["Donnerschlag", {atk = 0.07, own = 1.0}], ["Jagdfieber", {haste = 0.04, crit = 0.02}]],
	3: [["Adlerblick", {crit = 0.03, critd = 0.1}], ["Wächterjägerin", {boss = 0.15, own = 1.0}], ["Blutige Klinge", {critd = 0.15, atk = 0.05}]]}
## Turning points change how somebody fights, and take something for it.
const TURNS := {0: ["wille", "Eiserner Wille", "Erleidet 35% weniger Schaden, richtet aber 20% weniger an."], 2: ["gabe", "Opfergabe", "Jede Fähigkeit heilt die ganze Gruppe um 3% ihres Lebens. Eigener Schaden 15% geringer."],
	4: ["stille", "Ruhe vor dem Sturm", "Fähigkeiten sind 45% stärker, normale Angriffe 60% schwächer."], 1: ["funke", "Entfesselung", "Reaktionen sind doppelt so stark, alles andere 15% schwächer."],
	5: ["rast", "Rastlos", "Greift 30% schneller an. Fähigkeiten brauchen 25% länger."], 3: ["glas", "Glasklinge", "Richtet 35% mehr Schaden an, hat aber 35% weniger Leben."]}
static var N: Array = [] # {p, k, s, g, n, t}
static var L: Array = [] # neighbours by node
static var starts := {} # hero -> node

static func add(ang: float, r: float, k: int, s: int, g: Dictionary, n := "", t := "") -> int:
	N.append({p = Vector2.from_angle(deg_to_rad(ang - 90)) * r, k = k, s = s, g = g, n = n, t = t}); L.append([]); return N.size() - 1
static func tie(a: int, b: int) -> void:
	L[a].append(b); L[b].append(a)
static func small(ang: float, r: float, s: int, key: String) -> int:
	return add(ang, r, SMALL, s, {key: GAIN[key]})

static func build() -> void:
	if N: return
	add(0, 0, HEART, -1, {atk = 0.02, hp = 0.02}, "Herz der Wacht", "Kann beliebig oft gewählt werden.")
	var S := []
	for i in 6:
		var h: int = ORDER[i]; var a := i * 60.0; var T: Array = THEME[h]; var M: Array = NAMES[h]
		var st := add(a, 3.4, START, h, {}, "", ""); starts[h] = st
		var a1 := small(a - 9, 4.8, h, T[0]); var a2 := small(a - 15, 6.1, h, T[1]); var na := add(a - 13, 7.6, NAMED, h, M[0][1], M[0][0])
		var b1 := small(a + 9, 4.8, h, T[2]); var b2 := small(a + 15, 6.1, h, "own"); var nb := add(a + 13, 7.6, NAMED, h, M[1][1], M[1][0])
		var m1 := small(a, 6.6, h, "atk"); var m2 := small(a, 8.3, h, "hp"); var kn := add(a, 10.0, TURN, h, {}, TURNS[h][1], TURNS[h][2]); N[kn].key = TURNS[h][0]
		var r1 := small(a + 20, 3.5, h, "atk"); var r2 := small(a + 40, 3.5, h, "hp"); var i1 := small(a, 1.7, h, T[0])
		var o1 := small(a + 23, 8.7, h, T[0]); var nc := add(a + 30, 7.0, NAMED, h, M[2][1], M[2][0]); var o2 := small(a + 37, 8.7, ORDER[(i + 1) % 6], THEME[ORDER[(i + 1) % 6]][0])
		for e in [[st, a1], [a1, a2], [a2, na], [st, b1], [b1, b2], [b2, nb], [a1, m1], [b1, m1], [m1, m2], [m2, kn], [st, r1], [r1, r2], [st, i1], [i1, 0], [nb, o1], [o1, nc], [nc, o2]]: tie(e[0], e[1])
		S.append({st = st, na = na, r2 = r2, o2 = o2})
	for i in 6: tie(S[i].r2, S[(i + 1) % 6].st); tie(S[i].o2, S[(i + 1) % 6].na)

static func way(have: Dictionary, h: int, to: int) -> Array: # nodes still to learn on the shortest way to one
	if to == 0 and have.has(0): return [0]
	if have.has(to) or to == starts[h]: return []
	var from := {}; var q: Array = have.keys(); q.append(starts[h]); for n in q: from[n] = -1
	while q:
		var n: int = q.pop_front()
		if n == to: break
		for m in L[n]: if not from.has(m): from[m] = n; q.append(m)
	var out: Array = []; var n := to
	while from.get(n, -1) != -1: out.push_front(n); n = from[n]
	return out
