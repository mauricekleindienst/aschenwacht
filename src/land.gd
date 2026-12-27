class_name Land extends RefCounted
## The way, rolled anew for every descent. A stretch of ten rows is put together from three parts: what lies on the left, what lies on the right, what crosses the way; a theme decides what stands there.
## Every cell has a kind and a level. The party walks on x 1 to 5, which always stays level and free.
enum {VOID, FLOOR, WALL, POOL, BRIDGE, STAIR}
const X0 := -7
const X1 := 13
const LONG := 10
const RISE := 22.0 # picture points from one level to the next
const LEFT := {hall = ["flat", "alcove", "alcove", "dais", "pool", "stage", "falls", "crypt", "tower", "gallery", "isles", "tiers"], rock = ["flat", "alcove", "dais", "pool", "falls", "isles", "tower", "tiers"], open = ["wood", "terrace", "terrace", "pool", "ruin", "falls", "isles", "wood"]}
const RIGHT := {hall = ["sunk", "canal", "drop", "columns", "broken", "stones", "causeway", "quay"], rock = ["drop", "canal", "broken", "sunk", "stones", "causeway", "quay"], open = ["wood", "canal", "drop", "sunk", "stones", "causeway", "quay"]}
const CROSS := {hall = ["door", "river", "none", "row", "chasm", "moat", "none", "span"], rock = ["river", "none", "door", "chasm", "span", "none"], open = ["river", "none", "row", "chasm", "none", "moat", "none"]}
## Below floor 60 the old builders grew bolder, or the ground gave way.
const BELOW := {l = ["abyss", "abyss", "well", "pyramid"], r = ["piers", "piers", "descent"], x = ["slant", "slant"]}
## Seen only now and then: a place that is remembered, and what lies there is worth more.
const RARE := {dungeon = "thron", cave = "kristall", grassland = "steinkreis", snowplains = "steinkreis"}
const SELDOM := 14 # one stretch out of so many
## Themes: name of the light in Rooms.TONE, what is set into the walls (facing right, facing the party), great things, small things, floor along the way
static var THEMES := {
	dungeon = [
		{n = "gruft", wx = [98, 98, 64], wy = [99, 65, 99], big = [134, 135, 128, 130], small = [176, 178, 180, 182], way = [32, 33, 34, 35]},
		{n = "saeulen", wx = [106, 64], wy = [107, 65], big = [110, 128, 129, 131], small = [180, 147], way = [32, 33, 34, 35], rug = Color(1.0, 0.42, 0.36)},
		{n = "bibliothek", wx = [100, 100, 106], wy = [101, 101, 107], big = [164, 148, 136, 137], small = [147, 163, 165], way = [16, 17, 18, 19], rug = Color(0.5, 0.62, 1.05)},
		{n = "kerker", wx = [114, 64, 114], wy = [115, 65, 115], big = [146, 162, 136], small = [182, 183, 178, 176], way = [36, 40, 44, 16, 51]},
		{n = "ritual", wx = [96, 98, 64], wy = [97, 99, 65], big = [128, 130, 134], small = [176, 180, 178], way = [60, 34, 61, 33, 62, 35, 63, 32]},
		{n = "einsturz", wx = [104, 64, 104], wy = [105, 105, 65], big = [118, 122, 124, 120], small = [126, 147, 163, 178], way = [36, 37, 39, 41, 43, 16, 45]},
		{n = "wachstube", wx = [106, 64, 68], wy = [107, 65, 69], big = [136, 144, 145, 147], small = [146, 147, 163, 162], way = [16, 17, 18, 19]},
		{n = "schatz", wx = [106, 98], wy = [107, 99], big = [288, 144, 160, 130], small = [145, 161, 146], way = [32, 33, 34, 35], rug = Color(1.0, 0.8, 0.4)}],
	cave = [
		{n = "stollen", wx = [104, 64, 108], wy = [105, 65, 109], big = [110, 128, 130, 158], small = [159, 150, 163, 129], way = range(16, 32)},
		{n = "pilze", wx = [112, 64, 112], wy = [113, 113, 65], big = [133, 132, 134], small = [134, 135, 132], way = range(16, 32)},
		{n = "nest", wx = [100, 64, 100], wy = [101, 65, 101], big = [150, 147, 153], small = [151, 152, 144], way = range(16, 32)},
		{n = "tropfstein", wx = [96, 64, 96], wy = [97, 97, 65], big = [148, 149, 147, 145], small = [144, 146, 151], way = range(16, 32)}],
	grassland = [
		{n = "friedhof", big = [142, 143, 140, 244, 246], small = [140, 141, 128, 122], tree = [244, 245, 246, 247], way = range(32, 48)},
		{n = "hain", big = [252, 253, 248, 254], small = [112, 116, 120, 136], tree = [248, 249, 252, 253, 254, 255, 250], way = range(32, 48)},
		{n = "felsen", big = [132, 133, 134, 135], small = [128, 130, 131, 124], tree = [248, 132, 134, 250], way = range(16, 32)},
		{n = "ruine", big = [296, 133, 142, 138], small = [128, 130, 126, 116], tree = [248, 250, 252, 247], way = range(32, 48)},
		{n = "rastplatz", big = [98, 100, 103, 76], small = [101, 137, 96, 136], tree = [249, 251, 253, 255], way = range(32, 48)}],
	snowplains = [
		{n = "friedhof", big = [142, 143, 140, 246], small = [140, 141, 553, 564], tree = [244, 245, 246, 247], way = range(16, 32)},
		{n = "eis", big = [562, 564, 134, 553], small = [556, 563, 566, 565], tree = [132, 134, 244, 133], way = range(16, 32)},
		{n = "felsen", big = [132, 133, 134, 135], small = [553, 556, 557, 560], tree = [132, 133, 134, 135], way = range(16, 32)},
		{n = "ruine", big = [744, 133, 142, 536], small = [553, 560, 565, 535], tree = [244, 245, 134, 247], way = range(16, 32)},
		{n = "rastplatz", big = [540, 541, 100, 520], small = [101, 538, 522, 532], tree = [244, 246, 133, 245], way = range(16, 32)}]}
## Corners of the walls: standing out, going in.
const EDGE := {dungeon = [[73], [77], [64, 68, 96], [65, 69, 97]], cave = [[80, 84, 99], [72, 76, 98], [64, 68], [65, 69]]}
const TORCH := [102, 103]
static var FLOORS := {dungeon = [16, 17, 18, 19], cave = range(16, 32), grassland = range(16, 32), snowplains = range(16, 32)}
static var WORN := {dungeon = range(36, 48), cave = range(48, 56), grassland = range(16, 32), snowplains = range(16, 32)}

static var salt := randi() # another way with every start; tests set it
static var only := {} # tests and pictures may ask for certain parts
var region := 0
var below := false
var marks := []
## Every stretch has a name of its own: what sets it apart, what it is.
const NOUN := {gruft = ["Totenkammer", "Ruhestätte"], saeulen = ["Säulenhalle", "Prozessionshalle"], bibliothek = ["Bücherhalle", "Schreibstube"], kerker = ["Zellentrakt", "Folterkeller"], ritual = ["Beschwörungskreis", "Kapelle"], einsturz = ["Trümmerhalle", "Einsturz"], wachstube = ["Wachraum", "Rüstkammer der Alten"], schatz = ["Schatzgewölbe", "Königskammer"],
	stollen = ["Stollen der Alten", "Schacht"], pilze = ["Pilzgarten", "Sporengrotte"], nest = ["Brutnest", "Knochengrube"], tropfstein = ["Tropfsteinhöhle", "Kristallgrotte"], friedhof = ["Gräberfeld", "Totenacker"], hain = ["Hain der Krähen", "Dickicht"], felsen = ["Klippen", "Felsentor"], ruine = ["Gehöft", "Turmruine"], rastplatz = ["Lagerplatz", "Händlerrast"], eis = ["Eisfeld", "Gletscherspalte"],
	thron = ["Thron der Alten", "Hoher Saal"], kristall = ["Kristalldom", "Herz des Berges"], steinkreis = ["Steinkreis", "Ort der Ahnen"]}
const KIND := ["Verschollen", "Schweigend", "Hohl", "Flüsternd", "Namenlos", "Verflucht", "Verwaist", "Krumm", "Letzt", "Blind", "Ruhelos", "Verraten"]
const WET := {0: "Ertrunken", 1: "Trüb", 2: "Vergiftet", 3: "Brennend", 4: "Gefroren", 5: "Brennend", 6: "Vereist", 10: "Ertrunken", 11: "Trüb", 12: "Blutend", 13: "Kalt brennend", 14: "Vergoldet", 15: "Vergiftet", 16: "Vereist"}
func name_of(y: int) -> Array: # [what sets it apart, what it is], empty for a guardian's place
	var P: Dictionary = at(y)[0]; if not NOUN.has(P.n) or P.has("round"): return []
	var c := floori(-y / float(LONG)); var h := absi(hash([seed_of, c, "n"])); var wet: bool = "pool" in P.parts or "river" in P.parts or "canal" in P.parts
	return [WET.get(region % 100, KIND[0]) if wet and h % 3 else ("Gebrochen" if "broken" in P.parts or "drop" in P.parts else "Versunken") if h % 5 == 0 else KIND[h / 7 % KIND.size()], NOUN[P.n][h / 101 % 2]]
var set_of := ""
var seed_of := 0
var kept := {} # stretches worked out already
var arena := 1e9 # the row where a guardian waits, 1e9 = none
var ring := {}
var what := "arena" # which place of its own lies at that row
var shafts := [] # light that falls from above there
var gate := 1e9 # the row of the way out, 1e9 = none
var gate_light := Color.WHITE
var out := {}

func _init(s: String, n: int) -> void:
	set_of = s; seed_of = n
func family() -> String:
	return {dungeon = "hall", cave = "rock"}.get(set_of, "open")
func deal(L: Array, c: int, salt: int): # like cards from a shuffled deck: no part twice in a row
	return L[Rooms.deck(L.size(), floori(c / float(L.size())), seed_of + salt)[posmod(c, L.size())]]

## Which stretch a row belongs to and how far into it the row lies.
func at(y: int) -> Array:
	if gate < 1e8 and -y >= gate:
		if out.is_empty(): out = way_out()
		return [out, mini(-y - int(gate), out.rows - 1)]
	if arena < 1e8:
		var r := -y - int(arena); if ring.is_empty(): ring = arena_part() if what == "arena" else room()
		if r >= -3 and r <= 13: return [ring, r + 3]
		if ring.has("closed") and (r > 13 or what == "nacht"): return [ring, 16]
	var c := floori(-y / float(LONG)); if not kept.has(c): kept[c] = part(c)
	return [kept[c], posmod(-y, LONG)]
func kind(x: int, y: int) -> int:
	if x < X0 or x > X1: return VOID
	var a := at(y); return a[0].k[a[1]][x - X0]
func level(x: int, y: int) -> int:
	if x < X0 or x > X1: return -5
	var a := at(y); return a[0].h[a[1]][x - X0]

func blank(rows: int, k: int, h: int) -> Dictionary:
	var P := {land = true, k = [], h = [], things = [], fires = [], rows = rows}
	for r in rows:
		var K := PackedInt32Array(); K.resize(X1 - X0 + 1); K.fill(k); P.k.append(K); var H := PackedInt32Array(); H.resize(X1 - X0 + 1); H.fill(h); P.h.append(H)
	return P
func fill(P: Dictionary, x0: int, x1: int, r0: int, r1: int, k: int, h := 0) -> void:
	for r in range(maxi(0, r0), mini(P.rows - 1, r1) + 1): for x in range(maxi(X0, x0), mini(X1, x1) + 1): P.k[r][x - X0] = k; P.h[r][x - X0] = h

func part(c: int) -> Dictionary:
	var R := RandomNumberGenerator.new(); R.seed = hash([seed_of, c, set_of]); var F := family(); var T: Dictionary = deal(THEMES[set_of], c, 1); var P := blank(LONG, FLOOR, 0); P.merge(T)
	var more := func(a: Array, k: String) -> Array: return a + BELOW[k] if below else a
	var L: String = deal(more.call(LEFT[F], "l"), c, 2); var Q: String = deal(more.call(RIGHT[F], "r"), c, 3); var X: String = deal(more.call(CROSS[F], "x"), c, 4); P.parts = [L, Q, X]
	if only: L = only.get("l", L); Q = only.get("r", Q); X = only.get("x", X); P.parts = [L, Q, X]
	if posmod(hash([seed_of, c, "rare"]), SELDOM) == 0 and not only or only.has("rare"): rare(P, R, F); return P
	right(P, Q, R, F); left(P, L, R, F); across(P, X, R, F)
	for r in LONG: for x in range(1, 6): if P.k[r][x - X0] != BRIDGE: P.k[r][x - X0] = FLOOR; P.h[r][x - X0] = 0
	dress(P, R, F); return P

func rare(P: Dictionary, R: RandomNumberGenerator, F: String) -> void:
	P.n = RARE[set_of]; P.parts = ["mark", "mark", "mark"]; P.rare = true; P.off = 0; P.erase("rug")
	match P.n:
		"thron": # high above the way stands an empty chair
			fill(P, X0, -1, 0, 9, WALL); fill(P, -5, -1, 2, 9, FLOOR, 1); fill(P, -5, -3, 4, 9, FLOOR, 2); fill(P, 0, 0, 6, 8, STAIR, 0); fill(P, -2, -2, 6, 8, STAIR, 1)
			fill(P, 11, X1, 0, 9, VOID, -5); P.way = [32, 33, 34, 35]; P.rug = Color(1.0, 0.36, 0.3); P.things = [[133, -4, 7], [129, -3, 5], [129, -3, 9], [288, -4, 5], [110, 7, 1], [110, 7, 4], [110, 7, 7]]
			P.fires = [[-1, 4], [0, 9], [6, 5]]; P.m = [[-4, 7, Color("ffd070"), 1.0, 50]]; P.s = [[-4, 7, Color("ffe0a0")]]
		"kristall": # it glows out of the water, nobody knows how deep it goes
			fill(P, X0, -1, 0, 9, WALL); fill(P, -5, -1, 0, 8, POOL, -1); fill(P, 7, X1, 0, 9, POOL, -1); fill(P, 11, X1, 0, 9, VOID, -5); P.things = []; P.m = []; P.fires = [[0, 1], [6, 6]]
			for q in [[-3, 7, 148, 1.4], [-4, 3, 145, 0.8], [-2, 4, 147, 0.9], [-1, 8, 144, 0.7], [8, 3, 147, 0.9], [9, 8, 145, 0.9]]: fill(P, q[0], q[0], q[1], q[1], FLOOR, 0); P.things.append([q[2], q[0], q[1]]); P.m.append([q[0], q[1], Color("6ad8ff") if q[1] % 2 else Color("b48cff"), q[3], 46])
			P.s = [[-3, 7, Color("a8d8ff")]]
		_: # the old ones stand in a ring and wait
			fill(P, X0, -1, 0, 9, FLOOR, 1); fill(P, X0, X0, 0, 9, FLOOR, 2); fill(P, 0, 0, 6, 7, STAIR, 0); fill(P, 9, X1, 0, 9, FLOOR, -1); P.things = [[133, -5, 7], [134, -4, 5], [132, -2, 5], [134, -4, 9], [133, -2, 9], [132, 7, 4], [134, 8, 8]]; P.fires = [[0, 2], [6, 8]]
			if set_of == "grassland": P.things.append([264, -3, 7])
			P.m = [[-3, 7, Color("7affc0"), 1.2, 14]]; P.s = [[-3, 7, Color("b0ffd8")]]
	fill(P, 1, 5, 0, 9, FLOOR, 0); P.things = P.things.map(func(q): return q + [1.15])

func left(P: Dictionary, how: String, R: RandomNumberGenerator, F: String) -> void:
	var wall := func(x: int, r0 := 0, r1 := LONG - 1): if F != "open": fill(P, X0, x, r0, r1, WALL)
	match how:
		"flat":
			wall.call(-1); if F == "rock": for i in 3: var r := R.randi() % 9; fill(P, 0, 0, r, r + R.randi() % 2, WALL)
		"alcove": # the wall steps back, once or twice
			wall.call(-1); var r := R.randi_range(0, 2)
			while r < 8:
				var tall := R.randi_range(2, 4); var deep := R.randi_range(2, 4); fill(P, -1 - deep, -1, r, mini(9, r + tall - 1), FLOOR); P.things.append(["heart", -deep + R.randi() % 2, r + tall / 2]); r += tall + R.randi_range(1, 3)
		"dais", "terrace", "stage":
			var a := R.randi_range(0, 2); var b := R.randi_range(7, 9); if how == "stage": a = 0; b = 9
			wall.call(-1); if F == "open": a = 0; b = 9
			fill(P, -5, -1, a, b, FLOOR, 1); wall.call(-6)
			if F == "open":
				for r in LONG: fill(P, X0, -2 - R.randi() % 2, r, r, FLOOR, 2); if R.randf() < 0.4: fill(P, -1, -1, r, r, FLOOR, 0)
				if R.randf() < 0.6: fill(P, X0, -4, 0, 9, FLOOR, 3)
			elif how == "dais": fill(P, -5, -3, a + 1, b - 1, FLOOR, 2); P.things.append(["heart", -4, (a + b) / 2]); fill(P, -2, -2, (a + b) / 2, (a + b) / 2 + 1, STAIR, 1)
			else: fill(P, X0, -4, 0, 9, WALL); P.things.append(["heart", -2, 2]); P.things.append(["heart", -2, 7])
			if F != "open" or R.randf() < 0.7: var m := (a + b) / 2; fill(P, 0, 0, m, m + 1, STAIR, 0); fill(P, -1, -1, m, m + 1, FLOOR, 1)
		"pool":
			var a := R.randi_range(0, 2); var b := R.randi_range(6, 9); wall.call(-1)
			fill(P, -5, -1, a, b, POOL, -1); wall.call(-6)
			if F == "rock": for r in range(a, b + 1): if R.randf() < 0.5: fill(P, -5, -4 - R.randi() % 2, r, r, WALL)
			if R.randf() < 0.6: var m := R.randi_range(a + 1, b - 2); fill(P, -4, -3, m, m + 1, FLOOR, 0); P.things.append(["heart", -4, m])
			if F == "open": fill(P, X0, -5, 0, 9, FLOOR, 1)
		"falls": # out of the wall it comes and falls into a basin
			var a := R.randi_range(2, 5); fill(P, X0, -1, 0, 9, WALL); if F != "hall": fill(P, -5, -3, 0, 9, FLOOR, 2)
			if F == "open": fill(P, X0, -6, 0, 9, FLOOR, 2)
			fill(P, -2, -1, a - 2, a + 3, POOL, -1); fill(P, X0, -3, a, a + 1, POOL, 2)
			if F != "hall": for r in LONG: if r < a - 2 or r > a + 3: fill(P, -2, -1, r, r, FLOOR, 1 if R.randf() < 0.6 else 0)
		"crypt": # the dead lie side by side
			wall.call(-1); fill(P, -4, -1, 0, 8, FLOOR, 1); wall.call(-5); for r in [1, 4, 7]: P.things.append([134 + R.randi() % 2, -3, r])
			fill(P, 0, 0, 4, 5, STAIR, 0); fill(P, -1, -1, 4, 5, FLOOR, 1)
		"tower": # step by step around the corner and up
			var a := R.randi_range(0, 3); wall.call(-1); fill(P, -5, -1, a, a + 5, FLOOR, 1); fill(P, -5, -3, a, a + 2, FLOOR, 2); fill(P, -5, -4, a + 3, a + 5, FLOOR, 3); fill(P, 0, 0, a + 3, a + 4, STAIR, 0); fill(P, -2, -2, a + 1, a + 1, STAIR, 1); P.things.append(["heart", -5, a + 4]); P.things.append(["heart", -4, a + 1])
		"gallery": # somebody could stand up there and look down
			fill(P, X0, -3, 0, 9, FLOOR, 3); fill(P, X0, -6, 0, 9, WALL); for r in [1, 4, 7]: P.things.append(["heart", -4, r]); P.things.append([110, -2, r])
		"isles":
			fill(P, -5, -1, 0, 9, POOL, -1); wall.call(-6); if F == "open": fill(P, X0, -6, 0, 9, FLOOR, 1)
			for q in [[R.randi_range(-5, -4), 1], [R.randi_range(-3, -2), 4], [R.randi_range(-5, -4), 7]]: fill(P, q[0], q[0] + 1, q[1], q[1] + R.randi() % 2, FLOOR, 0); P.things.append(["heart", q[0], q[1]])
		"tiers": # broad steps, as if many had sat here
			fill(P, -2, -1, 0, 9, FLOOR, 1); fill(P, -4, -3, 0, 9, FLOOR, 2); fill(P, -6, -5, 0, 9, FLOOR, 3); fill(P, X0, X0, 0, 9, WALL); for r in [2, 7]: P.things.append(["heart", -5, r])
		"wood": pass
		"abyss": # here too it goes down, and pieces of a floor hang in it
			fill(P, -5, -1, 0, 9, VOID, -5); wall.call(-6); if F == "open": fill(P, X0, -6, 0, 9, FLOOR, 1)
			for q in [[-3, 1, 0], [-5, 4, -1], [-3, 7, -1]]: var x: int = q[0] + R.randi() % 2; fill(P, x, x + 1, q[1], q[1] + 1, FLOOR, q[2]); P.things.append(["heart", x, q[1]])
		"well": # a hole with a rim, and nobody hears the stone hit the ground
			wall.call(-1); fill(P, -5, -1, 1, 8, FLOOR, 1); fill(P, -4, -2, 3, 6, VOID, -5); fill(P, 0, 0, 4, 5, STAIR, 0); fill(P, -1, -1, 4, 5, FLOOR, 1); for q in [[-5, 2], [-5, 7]]: P.things.append(["heart", q[0], q[1]])
			P.fires.append([-1, 2]); P.fires.append([-1, 7])
		"pyramid": # three steps up to something that was worth it once
			wall.call(-1); fill(P, -6, -1, 0, 9, FLOOR, 1); fill(P, -5, -2, 1, 8, FLOOR, 2); fill(P, -4, -3, 3, 6, FLOOR, 3); fill(P, 0, 0, 4, 5, STAIR, 0); fill(P, -1, -1, 4, 5, STAIR, 1); P.things.append(["heart", -4, 4]); P.fires.append([-1, 2]); P.fires.append([-1, 8])
		"ruin": fill(P, -5, -2, 3, 7, FLOOR, 1); P.things.append(["heart", -3, 5]); fill(P, X0, -5, 0, 9, FLOOR, 2)

func right(P: Dictionary, how: String, R: RandomNumberGenerator, F: String) -> void:
	var e := R.randi_range(6, 7)
	match how:
		"sunk": # a walk below, and below that nothing
			fill(P, e + 1, X1, 0, 9, FLOOR, -1); fill(P, e + 3 + R.randi() % 2, X1, 0, 9, FLOOR, -2); if F != "open": fill(P, 12, X1, 0, 9, VOID, -5)
			P.things.append(["low", e + 2, R.randi_range(1, 3)]); P.things.append(["low", e + 2, R.randi_range(6, 8)])
		"canal":
			var w := R.randi_range(2, 4); for r in LONG: fill(P, e + 1, e + w, r, r, POOL, -1)
			fill(P, e + w + 1, X1, 0, 9, FLOOR, 0); if F != "open": fill(P, e + w + 3, X1, 0, 9, VOID, -5)
			if F != "hall": for r in LONG: if R.randf() < 0.35: fill(P, e + 1, e + 1, r, r, FLOOR, 0)
		"drop":
			fill(P, e + 1, X1, 0, 9, VOID, -5); for r in LONG: if F != "hall" and R.randf() < 0.5: fill(P, e + 1, e + 1, r, r, FLOOR, 0)
			if R.randf() < 0.7: var m := R.randi_range(1, 6); fill(P, e + 3, e + 5, m, m + 2, FLOOR, -1); P.things.append(["low", e + 4, m + 1]) # something stands out of the deep
		"stones": # single stones stand in what flows there
			fill(P, e + 1, X1, 0, 9, POOL, -1); if F != "open": fill(P, 12, X1, 0, 9, VOID, -5)
			for i in 5: var r := R.randi_range(0, 9); var x := R.randi_range(e + 2, 11); fill(P, x, x, r, r, FLOOR, -R.randi_range(0, 1)); if i % 2: P.things.append(["low", x, r])
		"columns": fill(P, 11, X1, 0, 9, VOID, -5); for r in [1, 4, 7]: P.things.append([110, 7, r])
		"broken":
			fill(P, 10, X1, 0, 9, VOID, -5); var x := e + 2
			for r in LONG: x = clampi(x + R.randi_range(-1, 1), 7, 10); fill(P, x, X1, r, r, VOID, -5)
			for i in 2: var r := R.randi_range(0, 8); fill(P, 8, 9, r, r + 1, FLOOR, -2)
		"wood": fill(P, 9, X1, 0, 9, FLOOR, -1)
		"causeway": # a narrow way out to a place where something stands
			var m := R.randi_range(2, 6); var wet := R.randf() < 0.5; fill(P, e + 1, X1, 0, 9, POOL if wet else VOID, -1 if wet else -5); if F != "open": fill(P, 12, X1, 0, 9, VOID, -5)
			fill(P, e + 1, e + 2, m, m, FLOOR, 0); fill(P, e + 3, e + 5, m - 1, m + 1, FLOOR, 0); P.things.append(["low", e + 4, m])
		"piers": # they lead out and end
			fill(P, e + 1, X1, 0, 9, VOID, -5); for r in [1, 4, 7]: var far := e + R.randi_range(2, 4); fill(P, e + 1, far, r, r, FLOOR, 0); P.things.append(["low", far, r])
		"descent": # step below step into the dark
			for i in 3: fill(P, e + 1 + i * 2, X1, 0, 9, FLOOR, -1 - i)
			if F != "open": fill(P, 13, X1, 0, 9, VOID, -5)
			P.things.append(["low", e + 1, R.randi_range(1, 4)]); P.things.append(["low", e + 3, R.randi_range(5, 8)])
		"quay": # down to the water
			fill(P, e + 1, X1, 0, 9, FLOOR, -1); fill(P, e + 3, X1, 0, 9, POOL, -2); if F != "open": fill(P, 12, X1, 0, 9, VOID, -5)
			P.things.append(["low", e + 2, R.randi_range(1, 8)])

func across(P: Dictionary, how: String, R: RandomNumberGenerator, F: String) -> void:
	match how:
		"river":
			var a := R.randi_range(1, 5); var b := a + R.randi_range(1, 2); fill(P, X0 if F == "open" else -5, X1, a, b, POOL, -1); fill(P, 1, 5, a, b, BRIDGE, 0); P.things = P.things.filter(func(q): return q[2] < a or q[2] > b)
			if F != "open": fill(P, X0, -6, a, b, WALL)
			for r in [a - 1, b + 1]: fill(P, 0, 0, r, r, FLOOR, 0); fill(P, 6, 6, r, r, FLOOR, 0)
		"chasm": # the ground is torn open, a bridge is all that is left
			var a := R.randi_range(1, 5); var b := a + R.randi_range(1, 2); fill(P, -5 if F != "open" else X0, X1, a, b, VOID, -5); fill(P, 1, 5, a, b, BRIDGE, 0); P.things = P.things.filter(func(q): return q[2] < a or q[2] > b); P.dry = true
			for r in [a - 1, b + 1]: fill(P, 0, 0, r, r, FLOOR, 0); fill(P, 6, 6, r, r, FLOOR, 0)
		"moat", "span": # twice across, or far out
			var dry := how == "span" and R.randf() < 0.5; if dry: P.dry = true
			for q in ([[1, 1], [6, 6]] if how == "moat" else [[2, 6]]):
				var a: int = q[0]; var b: int = q[1]; fill(P, X0 if F == "open" else -5, X1, a, b, VOID if dry else POOL, -5 if dry else -1); fill(P, 1, 5, a, b, BRIDGE, 0); if F != "open": fill(P, X0, -6, a, b, WALL)
				P.things = P.things.filter(func(t): return t[2] < a or t[2] > b); for r in [a - 1, b + 1]: fill(P, 0, 0, r, r, FLOOR, 0); fill(P, 6, 6, r, r, FLOOR, 0)
		"slant": # the crack does not care for right angles
			P.dry = true; var a := R.randi_range(1, 2); var turn := R.randf() < 0.5
			for x in range(X0 if F == "open" else -5, X1 + 1):
				var r := clampi(a + (x + 5 if turn else 12 - x) / 3, 1, 7); fill(P, x, x, r, r + 1, BRIDGE if x >= 1 and x <= 5 else VOID, 0 if x >= 1 and x <= 5 else -5)
			P.things = P.things.filter(func(q): return P.k[q[2]][q[1] - X0] == FLOOR)
		"row": # pillars, or old stones, on both sides
			var id := 110 if F == "hall" else 134; for r in [1, 4, 7]: for x in [0, 6]: if P.k[r][x - X0] == FLOOR and P.h[r][x - X0] == 0: P.things.append([id, x, r])
		"door": # a wall across, the way leads through
			fill(P, X0, 0, 9, 9, WALL); fill(P, 6, 10, 9, 9, WALL); fill(P, 6, 10, 8, 8, FLOOR, 0); if F == "hall": P.gate = 9

## What stands where: on the marked spots first, then along the walls, at last what lies about.
func dress(P: Dictionary, R: RandomNumberGenerator, F: String) -> void:
	var one := func(a: Array): return a[R.randi() % a.size()]
	var S := []; var used := {}
	var free := func(x: int, r: int) -> bool: return r >= 0 and r < P.rows and x >= X0 and x <= X1 and P.k[r][x - X0] == FLOOR and not used.has(x * 100 + r)
	var put := func(id, x: int, r: int, k := 1.0): used[x * 100 + r] = true; id = P.small[0] if id in [296, 744] and x > -2 else id; S.append([id, x, r, k])
	for q in P.things:
		if not free.call(q[1], q[2]): continue
		if q[0] is int: put.call(q[0], q[1], q[2])
		else: put.call(one.call(P.big), q[1], q[2], 0.75 if q[0] == "low" else 1.0)
	for r in P.rows:
		for x in range(X0, X1 + 1):
			if x >= 0 and x <= 6 or not free.call(x, r): continue
			var h: int = P.h[r][x - X0]; var left_side := x < 0; var p := 0.0
			if F == "open":
				if left_side and (h >= 2 or P.parts[0] == "wood" and x <= -1): p = 0.6 if x < -1 else 0.35
				elif not left_side and P.parts[1] == "wood" and x >= 8: p = 0.22
				if R.randf() < p: put.call(one.call(P.tree), x, r, clampf(1.0 - 0.13 * (-x - 1), 0.4, 1.0) if left_side else 0.55); continue
			if R.randf() < (0.16 if left_side else 0.10): put.call(one.call(P.small if R.randf() < 0.75 else P.big), x, r, 1.0 if left_side else 0.8)
	P.things = S
	for r in [2, 7]: # light, wherever there is a place for it
		for x in ([0, -1, -2, -3] if R.randf() < 0.7 else [6, 7, 0, -1]): if free.call(x, r) and P.h[r][x - X0] >= 0: P.fires.append([x, r]); used[x * 100 + r] = true; break

## Where a guardian waits: a round place in the middle of the deep, one way in and one way out.
func arena_part() -> Dictionary:
	var R := RandomNumberGenerator.new(); R.seed = hash([seed_of, arena]); var F := family(); var T: Dictionary = THEMES[set_of][R.randi() % THEMES[set_of].size()]; var deep: bool = F != "open" and R.randf() < 0.4
	var P := blank(17, VOID if deep else POOL, -5 if deep else -1); P.merge(T); P.n = "arena"; P.parts = ["ring", "ring", "ring"]; P.round = true
	for r in 17:
		for x in range(X0, X1 + 1):
			var d := Vector2(x - 3, r - 5.4).length()
			if d < 5.6: P.k[r][x - X0] = FLOOR; P.h[r][x - X0] = 0 if d < 4.9 or x > 3 and r < 6 else 0
			elif F != "open" and x < -4: P.k[r][x - X0] = WALL
			elif F == "open" and x < -4: P.k[r][x - X0] = FLOOR; P.h[r][x - X0] = 2
	fill(P, 1, 5, 0, 16, FLOOR, 0); fill(P, 1, 5, 11, 12, BRIDGE, 0)
	if F != "open": fill(P, X0, 0, 15, 15, WALL); fill(P, 6, 9, 14, 15, WALL)
	else: fill(P, X0, 0, 14, 16, FLOOR, 1); fill(P, 6, X1, 14, 16, FLOOR, 1)
	var S := [[264, 3, 6, 1.0]]
	for i in 8: # stones around it
		var v := Vector2.from_angle(TAU * (i + 0.5) / 8) * 4.7 + Vector2(3, 5.4); var x := roundi(v.x); var r := roundi(v.y)
		if x >= 1 and x <= 5: continue
		if i % 2: P.fires.append([x, r])
		else: S.append([{dungeon = 128 if x < 3 else 111, cave = 147, grassland = 133, snowplains = 133}[set_of], x, r, 1.0 if x < 3 else 0.8])
	if F == "open": for r in 17: for x in [-7, -6, -5]: if R.randf() < 0.6: S.append([P.tree[R.randi() % P.tree.size()], x, r, 0.6])
	P.things = S; P.m = marks; P.s = shafts; P.off = 3; return P

## Places that are not a guardian's: rooms of the labyrinth, the fire of the long night, the camp of the title.
func room() -> Dictionary:
	var R := RandomNumberGenerator.new(); R.seed = hash([seed_of, arena, what]); var F := family(); var P := blank(17, FLOOR, 0); P.merge(THEMES[set_of][R.randi() % THEMES[set_of].size()]); P.erase("rug"); P.n = what; P.parts = ["ring", "ring", "ring"]; P.round = true; P.off = 3; P.m = marks; P.s = shafts; var S := []
	match what:
		"nacht": # a piece of ground in the middle of nothing
			fill(P, X0, X1, 0, 16, VOID, -5); P.closed = true
			for r in 17: for x in range(X0, X1 + 1):
				var d := Vector2(x - 2.8, (r - 4.6) * 0.95).length(); if d < 5.4 or d < 6.2 and R.randf() < 0.5: P.k[r][x - X0] = FLOOR; P.h[r][x - X0] = 0
				elif d > 7.0 and r < 16 and R.randf() < 0.13: P.k[r][x - X0] = FLOOR; P.h[r][x - X0] = R.randi_range(-2, 1)
			S = [[264, 3, 6, 1.0], [140, -1, 2, 1.0], [142, -1, 6, 1.0], [143, 0, 9, 1.0], [141, 7, 3, 0.8], [142, 7, 7, 0.8], [133, 2, 9, 1.0], [134, 5, 9, 0.9], [104, -2, 4, 1.0]]; P.fires.append([2.5, 3])
		"lager": # a clearing with a view
			if F == "open": fill(P, X0, -1, 0, 16, FLOOR, 1); fill(P, X0, -3, 0, 16, FLOOR, 2); fill(P, X0, 0, 9, 16, FLOOR, 1); fill(P, 1, 4, 10, 16, FLOOR, 1); fill(P, 8, X1, 0, 16, POOL, -1); fill(P, 7, 7, 3, 16, POOL, -1)
			else: fill(P, X0, -1, 0, 16, WALL); fill(P, -3, -1, 3, 6, FLOOR, 0); fill(P, 8, X1, 0, 16, VOID, -5); S.append([P.big[0], -2, 4, 1.0])
			if F == "open": for r in 17: for x in [-6, -5, -4, -2]: if R.randf() < 0.5: S.append([P.tree[R.randi() % P.tree.size()], x, r, 0.9 if x > -4 else 0.6])
			for q in [[-1, 8], [0, 11], [6, 1], [5, 9]]: if P.k[q[1]][q[0] - X0] == FLOOR: S.append([P.small[R.randi() % P.small.size()], q[0], q[1], 0.9])
		_:
			P.way = [32, 33, 34, 35]; fill(P, X0, -1, 0, 16, WALL)
			match what:
				"tuer": # three doors, and behind them nobody knows
					fill(P, X0, 10, 8, 16, WALL); P.closed = true; P.face = {0: 65, 1: 113, 2: 107, 3: 113, 4: 107, 5: 113, 6: 65, 7: 103, 8: 65}; fill(P, -4, -1, 2, 5, FLOOR, 0); fill(P, 9, X1, 0, 7, VOID, -5)
					S = [[128, -3, 3, 1.0], [130, 0, 7, 1.0], [130, 6, 7, 1.0], [129, 7, 3, 0.8]]; P.fires = [[0, 5], [6, 5]]
				"falle": # nothing but a narrow way
					fill(P, X0, X1, 0, 16, VOID, -5); fill(P, 0, 6, 0, 16, FLOOR, 0); fill(P, X0, -4, 0, 16, WALL); P.way = [51, 56, 57, 51, 58, 59, 51, 60]; for i in 4: var r := 2 + i * 3; var x := 8 + R.randi() % 3; fill(P, x, x + 1, r, r + 1, FLOOR, -1 - i % 2)
					S = [[182, 0, 5, 1.0], [178, 0, 8, 1.0], [183, 6, 7, 0.9], [180, 6, 10, 0.9]]; P.fires = [[0, 2], [6, 3]]
				"altar": # still water on both sides
					fill(P, -5, -1, 0, 9, POOL, -1); fill(P, X0, -6, 0, 16, WALL); fill(P, 7, 11, 0, 9, POOL, -1); fill(P, 12, X1, 0, 16, VOID, -5); fill(P, -5, 11, 10, 16, FLOOR, 1); fill(P, -5, 11, 13, 16, FLOOR, 2)
					for q in [[-3, 3], [-3, 7], [9, 4]]: fill(P, q[0], q[0], q[1], q[1], FLOOR, 0); S.append([128 if q[0] < 0 else 130, q[0], q[1], 1.0])
					S += [[265, 3, 6, 1.0], [164, 3, 11, 1.0], [130, 0, 11, 1.0], [130, 6, 11, 1.0]]; P.fires = [[1, 11], [5, 11], [0, 2]]
				"truhe": # who kept all this here?
					fill(P, -5, -1, 1, 12, FLOOR, 1); fill(P, -5, -3, 3, 10, FLOOR, 2); fill(P, 0, 0, 6, 7, STAIR, 0); fill(P, 8, X1, 0, 16, FLOOR, -1); fill(P, 11, X1, 0, 16, VOID, -5)
					S = [[288, -4, 6, 1.0], [288, -4, 9, 1.0], [144, -4, 4, 1.0], [145, -2, 3, 1.0], [146, -2, 10, 1.0], [160, 0, 10, 1.0], [288, 9, 8, 0.85], [147, 9, 4, 0.85], [161, 10, 6, 0.85], [130, -2, 5, 1.0], [130, -2, 8, 1.0]]; P.fires = [[0, 3], [0, 9], [6, 9]]
				_: # somebody great has made his lair here
					fill(P, -4, -1, 4, 9, FLOOR, 0); fill(P, 8, X1, 0, 16, VOID, -5); fill(P, 7, 7, 5, 8, VOID, -5); fill(P, X0, 0, 13, 16, WALL); fill(P, 5, 9, 13, 16, WALL)
					S = [[178, -2, 5, 1.0], [182, -1, 8, 1.0], [180, 6, 6, 0.9], [176, 6, 9, 0.9], [147, 0, 11, 1.0], [135, -3, 7, 1.0]]; P.fires = [[0, 6], [6, 2]]
	P.things = S; return P

## The way out of a region: an old gate, and behind it already the light of the next one.
func way_out() -> Dictionary:
	var R := RandomNumberGenerator.new(); R.seed = hash([seed_of, gate]); var F := family(); var P := blank(30, FLOOR, 0); P.merge(THEMES[set_of][0]); P.erase("rug"); P.n = "tor"; P.parts = ["ring", "ring", "ring"]; P.round = true; P.off = 0; var c := gate_light
	fill(P, X0, X1, 6, 29, VOID, -5); fill(P, 1, 5, 6, 29, BRIDGE, 0)
	if F == "open": fill(P, X0, -1, 0, 3, FLOOR, 1); fill(P, X0, 0, 4, 5, FLOOR, 3); fill(P, 6, X1, 4, 5, FLOOR, 2); P.over = [[110, 0, 3], [110, 6, 3]]
	else: fill(P, X0, -1, 0, 3, WALL); fill(P, X0, 0, 5, 5, WALL); fill(P, 6, 10, 5, 5, WALL); fill(P, 8, X1, 0, 4, VOID, -5); P.over = [[110, 0, 4], [110, 6, 4]] if F == "hall" else []
	P.fires = [[0, 2], [6, 2]]; P.m = [[3, 4, c, 1.2], [3, 6, c, 1.5, 30], [3, 8, c, 1.6, 40], [3, 11, c.lerp(Color.WHITE, 0.4), 1.7, 40]]; return P
