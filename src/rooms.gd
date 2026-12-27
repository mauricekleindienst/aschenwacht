class_name Rooms
## The places on the way. The way runs along x 1 to 5, which stays free; everything else may stand beside it.
## w = pieces of the wall, f = floor, c = share of cracked or littered tiles, l = {column: floor pieces}, p = [piece, x, r] things standing there,
## g = [x, r] fires, m = [x, r, colour, size, how high] lights that glow by themselves, rug = [from, to, colour] a carpet, e = [pieces, share] what grows at the left edge outdoors, road = share of paved tiles, s = [x, r, colour] light falling in from above, pit = column where the ground ends (from row 1 to 8)
const LONG := 10
static var only := "" # tests look at one place at a time
const SLAB := [32, 33, 34, 35]
const SETS := {
	dungeon = [
		{n = "gruft", s = [[4, 6, Color("8fa8d8")]], w = [98, 64, 68, 98, 64], f = SLAB, c = 0.1, p = [[134, 7, 1], [134, 7, 4], [134, 7, 7], [176, 6, 2], [180, 0, 3], [182, 8, 9], [130, 0, 8]], g = [[8, 2.5], [8, 5.5]]},
		{n = "saeulen", rug = [2, 4, Color(1.0, 0.42, 0.36)], w = [106, 64, 96, 68, 64], f = SLAB, c = 0.0, p = [[110, 0, 2], [110, 0, 7], [110, 8, 1], [110, 8, 4], [110, 8, 7]], g = [[7, 2.5], [7, 8.5]]},
		{n = "bibliothek", rug = [2, 4, Color(0.5, 0.62, 1.05)], w = [100, 100, 106, 100, 100], c = 0.05, p = [[164, 7, 2], [148, 8, 4], [136, 7, 6], [147, 8, 8], [148, 0, 1], [163, 0, 7], [147, 7, 9]], m = [[7, 2, Color("ffd890"), 0.35], [8, 4, Color("ffd890"), 0.3]]},
		{n = "kerker", w = [114, 64, 114, 68, 114], c = 0.35, l = {6: [51, 16, 51], 7: [16, 51]}, p = [[182, 8, 2], [162, 0, 2], [146, 8, 6], [178, 0, 6], [183, 7, 8], [147, 8, 9]]},
		{n = "ritual", w = [96, 64, 98, 64, 68], c = 0.15, l = {2: [56, 17, 57, 18], 5: [58, 16, 59, 19]}, p = [[265, 7, 5], [178, 0, 2], [180, 8, 1], [176, 8, 8]], g = [[6.4, 2.5], [6.4, 7.5]], m = [[7.6, 4.6, Color("6aa8ff"), 0.75]]},
		{n = "abgrund", w = [64, 68, 96, 64, 104], c = 0.3, pit = 6, p = [[120, 0, 4], [180, 0, 7]]},
		{n = "einsturz", s = [[2, 4, Color("d8d0b8")], [5, 7, Color("d8d0b8")]], w = [104, 64, 104, 104, 68], c = 0.75, p = [[118, 0, 2], [122, 7, 3], [124, 8, 5], [147, 8, 1], [178, 7, 7], [126, 0, 6], [163, 8, 8]]},
		{n = "wachstube", w = [106, 64, 64, 106, 68], c = 0.05, p = [[204, 7, 2], [205, 7, 3], [204, 7, 6], [205, 7, 7], [146, 0, 1], [146, 0, 2], [144, 8, 4], [147, 0, 7], [136, 8, 9]], g = [[8, 0.5]]}],
	cave = [
		{n = "stollen", w = [104, 64, 108, 68, 104], c = 0.05, l = {6: [33, 35]}, p = [[110, 0, 2], [110, 0, 7], [130, 6, 3], [128, 6, 7], [159, 8, 2], [158, 8, 4], [150, 8, 7], [163, 8, 9]], m = [[8, 4.4, Color("ffb060"), 0.4]]},
		{n = "pilze", w = [112, 64, 112, 68, 112], c = 0.0, p = [[132, 7, 1], [135, 8, 2], [134, 7, 4], [133, 8, 5], [132, 8, 7], [134, 0, 2], [135, 0, 6], [133, 7, 8]], m = [[7.4, 1.6, Color("7a8cff"), 0.5], [7.6, 4.6, Color("b070ff"), 0.6], [0.2, 2, Color("7a8cff"), 0.35], [7.6, 7.6, Color("70c8ff"), 0.5]]},
		{n = "nest", s = [[4, 7, Color("90a0d0")]], w = [100, 64, 100, 68, 100], c = 0.3, p = [[144, 7, 2], [151, 8, 3], [152, 0, 5], [146, 8, 7], [150, 7, 9]]},
		{n = "schlucht", w = [64, 68, 96, 64, 68], c = 0.1, pit = 6, p = [[144, 0, 3], [152, 0, 7]]},
		{n = "tropfstein", s = [[3, 5, Color("a8b8ff")]], w = [96, 64, 96, 68, 96], c = 0.08, p = [[148, 8, 1], [147, 7, 3], [145, 8, 4], [149, 8, 6], [144, 7, 8], [146, 0, 2], [145, 0, 7], [153, 9, 9]]}],
	grassland = [
		{n = "friedhof", e = [[244, 246, 142, 143], 0.45], road = 0.4, p = [[140, 0, 1], [142, 0, 3], [140, 0, 5], [140, 0, 7], [142, -1, 2], [140, -1, 4], [142, -1, 6], [140, -1, 8], [104, 6, 1], [104, 6, 4], [140, 7, 2], [142, 7, 5], [140, 7, 8]], m = [[-0.5, 3.5, Color("90b8ff"), 0.6], [0, 7, Color("90b8ff"), 0.45], [7.5, 4.5, Color("90b8ff"), 0.6]]},
		{n = "rastplatz", e = [[248, 249, 250], 0.5], road = 0.75, p = [[72, -1, 2], [73, -1, 3], [72, -1, 6], [73, -1, 7], [100, 0, 4], [97, 0, 8], [137, 7, 2], [98, 6, 5], [76, 7, 7]]},
		{n = "fluss", e = [[120, 121, 114, 115, 128, 250], 0.7], road = 0.9, pit = 6, p = [[114, 5, 2], [115, 5, 7], [138, 0, 5], [252, -2, 2], [254, -2, 7]]},
		{n = "ruine", e = [[128, 130, 116, 122], 0.6], road = 0.95, p = [[296, -4, 5], [128, 0, 1], [130, 0, 4], [116, 0, 7], [134, 7, 9], [129, 7, 6], [131, 6, 3]], s = [[3, 5, Color("e8c8a0")]]},
		{n = "hain", e = [[252, 253, 254, 255, 248], 0.9], road = 0.15, p = [[136, 0, 3], [116, 0, 1], [112, 0, 5], [118, 0, 7], [117, -1, 9], [116, 7, 2], [252, 8, 5], [118, 6, 6]], s = [[2, 4, Color("c8e090")], [5, 8, Color("c8e090")]]}],
	snowplains = [
		{n = "friedhof", e = [[244, 246, 142, 143], 0.45], road = 0.2, p = [[140, 0, 1], [142, 0, 3], [140, 0, 5], [140, 0, 7], [142, -1, 2], [140, -1, 4], [142, -1, 6], [140, -1, 8], [104, 6, 1], [104, 6, 4], [140, 7, 2], [142, 7, 5]], m = [[-0.5, 3.5, Color("90b8ff"), 0.6], [0, 7, Color("90b8ff"), 0.45]]},
		{n = "rastplatz", e = [[244, 247, 132], 0.4], road = 0.5, p = [[72, -1, 2], [73, -1, 3], [540, 0, 5], [100, 0, 7], [532, 0, 9], [137, 7, 2], [520, 6, 5]]},
		{n = "eis", e = [[562, 564, 553, 134], 0.6], road = 0.0, pit = 5, p = [[562, 5, 0], [564, 0, 6], [536, 0, 3]]},
		{n = "ruine", e = [[553, 556, 560], 0.5], road = 0.9, p = [[744, -4, 5], [553, 0, 1], [556, 0, 4], [560, 0, 7], [134, 7, 9], [562, 6, 3]]},
		{n = "felsen", e = [[132, 133, 134, 135], 0.95], road = 0.1, p = [[553, 0, 2], [557, 0, 5], [564, 0, 8], [132, 7, 2], [133, 7, 6], [557, 6, 4]], s = [[4, 5, Color("b8d0ff")]]}]}
## The light of each place: what it does to the darkness, and the colour its fires lean to.
const TONE := {
	gruft = [Color(0.72, 0.90, 1.35), Color("ffd8a0")], saeulen = [Color(1.20, 0.98, 0.92), Color("ff8038")], bibliothek = [Color(0.82, 0.86, 1.30), Color("ffe0a0")], kerker = [Color(0.80, 1.05, 0.72), Color("d0e060")],
	ritual = [Color(0.85, 0.74, 1.45), Color("8a80ff")], abgrund = [Color(1.40, 0.76, 0.66), Color("ff4a20")], einsturz = [Color(1.15, 1.22, 1.15), Color("ffd090")], wachstube = [Color(1.32, 1.06, 0.76), Color("ffa040")],
	schatz = [Color(1.28, 1.10, 0.78), Color("ffd870")], stollen = [Color(1.18, 1.0, 0.84), Color("ffb060")], pilze = [Color(0.76, 0.92, 1.36), Color("70c8ff")], nest = [Color(0.94, 1.14, 0.76), Color("c8e070")], schlucht = [Color(1.24, 0.82, 0.80), Color("ff7040")], tropfstein = [Color(0.86, 1.02, 1.28), Color("a0c8ff")],
	friedhof = [Color(0.84, 0.92, 1.22), Color("c0d8ff")], rastplatz = [Color(1.12, 1.0, 0.88), Color("ffb060")], fluss = [Color(0.90, 1.0, 1.14), Color("ffd0a0")], eis = [Color(0.88, 1.02, 1.18), Color("b0e0ff")], ruine = [Color(1.16, 1.0, 0.88), Color("ff9048")],
	hain = [Color(0.92, 1.12, 0.86), Color("e0e080")], felsen = [Color(0.88, 0.97, 1.14), Color("d0e0ff")]}
## Where a guardian waits. Rows count from the party: it stands around 0, he at 3.5.
const ARENA := {
	dungeon = {n = "arena", rug = [2, 3, Color(1.0, 0.42, 0.36)], w = [106, 102, 98, 106, 64], f = SLAB, c = 0.0, l = {0: [60, 61, 62, 63], 6: [62, 63, 60, 61]}, p = [[264, 2, 3], [130, 0, 1], [130, 0, 5], [130, 8, 0], [130, 8, 4], [133, 2, 7], [178, 7, 2], [183, 8, 6]], g = [[0, -1], [0, 3], [7, -1], [7, 5], [6, 8]]},
	cave = {n = "arena", w = [96, 64, 100, 68, 96], c = 0.25, l = {}, pit = 7, p = [[264, 2, 3], [147, 0, 1], [149, 0, 5], [145, 6, 7], [152, 0, -1], [148, 1, 9], [149, 5, 9]], g = [[0, 3], [6, -1], [6, 5]]},
	grassland = {n = "arena", road = 0.0, e = [[132, 133, 134, 135], 0.9], p = [[264, 2, 3], [132, 0, 1], [134, 0, 5], [133, 8, 0], [135, 8, 3], [132, 8, 6], [134, 6, 9], [133, 3, 10], [142, 7, 2], [140, 7, 5]], g = [[0, 3], [7, -1], [7, 4], [5, 8]]},
	snowplains = {n = "arena", road = 0.0, e = [[132, 133, 134, 135], 0.9], p = [[264, 2, 3], [132, 0, 1], [134, 0, 5], [133, 8, 0], [135, 8, 3], [132, 8, 6], [134, 6, 9], [133, 3, 10], [564, 7, 2], [553, 7, 6]], g = [[0, 3], [7, -1], [7, 4], [5, 8]]}}

## The one fire of the long night. It burns in the middle of the party, the old stones of the watch stand around it.
const NIGHT := {n = "nacht", road = 0.0, e = [[132, 133, 134, 135], 0.7], p = [[264, 2, 3], [140, 0, 2], [142, 0, 5], [104, -1, 0], [140, 7, 1], [142, 7, 4], [104, 6, 7], [134, 0, 8], [133, 7, 8], [140, 3, 10], [142, 5, 9]], g = [[2.5, 0]], m = [[2.4, 3, Color("6a80ff"), 1.1], [0, 5.5, Color("90b8ff"), 0.4], [6, 7, Color("90b8ff"), 0.4]]}
## The labyrinth is built of stone wherever it lies. tuer = three doors to choose from, cross = [row, pieces] a wall across the way, behind it lies nothing.
const LAB := {
	tuer = {n = "tuer", w = [106, 64, 98, 64, 96], f = SLAB, c = 0.0, cross = [4, [65, 113, 107, 113, 107, 113, 65, 103, 65, 65]], p = [[130, 0, 0], [130, 7, 2]], g = [[0, 2.5], [6, 2.5]],
		m = [[1, 4, Color("ffa040"), 0.42, 44], [3, 4, Color("ffa040"), 0.42, 44], [5, 4, Color("ffa040"), 0.42, 44], [1.2, 3.6, Color("ffa040"), 0.5], [3.2, 3.6, Color("ffa040"), 0.5], [5.2, 3.6, Color("ffa040"), 0.5]]},
	falle = {n = "falle", w = [96, 114, 96, 64, 114], c = 0.1, l = {1: [51, 56], 2: [57, 51], 3: [51, 58], 4: [59, 51], 5: [51, 57]}, p = [[182, 0, 2], [178, 0, 5], [183, 6, 4], [181, 7, 1], [180, 6, 7]], m = [[3, 4, Color("ff4a30"), 0.8]]},
	altar = {n = "altar", w = [106, 98, 64, 98, 106], f = SLAB, c = 0.0, rug = [2, 4, Color(0.5, 0.62, 1.05)], p = [[265, 2, 3], [128, 0, 1], [128, 0, 5], [164, 1, 6], [130, 7, 1], [130, 7, 4]], g = [[0, 3], [5, 6], [6, 1]], m = [[2.6, 2.6, Color("6aa8ff"), 1.0]], s = [[2, 3, Color("a8c8ff")]]},
	truhe = {n = "truhe", w = [100, 64, 106, 64, 100], f = SLAB, c = 0.0, rug = [2, 4, Color(1.0, 0.8, 0.4)], p = [[288, 0, 3], [144, 0, 5], [145, 0, 1], [160, 7, 2], [288, 6, 6], [146, 0, 7], [147, 7, 4]], g = [[7, 0], [6, 7]], m = [[0, 3, Color("ffd060"), 0.7], [6, 6, Color("ffd060"), 0.6]]},
	elite = {n = "elite", w = [108, 96, 108, 64, 108], c = 0.4, p = [[178, 0, 2], [182, 0, 5], [180, 6, 3], [176, 7, 5], [147, 7, 1]], g = [[0, 3.5], [7, 2.5]], m = [[3, 5, Color("ff3a20"), 0.9]]}}
## The way out of a region: an old gate of the watch, and behind it already the light of the next one.
static func gate(set_of: String, c: Color) -> Dictionary:
	var hall: bool = set_of in ["dungeon", "cave"]; var P: Dictionary = (LAB.elite if set_of == "dungeon" else SETS[set_of][0]).duplicate()
	for k in ["pit", "l", "s", "rug"]: P.erase(k)
	P.n = "tor"; P.p = []; P.c = 0.1; P.g = [[0, 2], [5, 2]] if hall else [[0, 2], [6, 2]]
	P.cross = [4, [65, 0, 0, 0, 65, 107, 65, 103, 65, 65] if hall else [65, 0, 0, 0, 65]]
	P.m = [[2, 3.4, c, 0.9], [2, 5, c, 1.3, 30], [2, 6, c, 1.5, 40], [2, 8, c.lerp(Color.WHITE, 0.4), 1.6, 40]]
	return P
## What the lords and the hall of guardians add to the arena.
const LORD := [Color("d8b878"), Color("ff6a28"), Color("5ab8ff"), Color("b060ff")]
static func arena(set_of: String, lord := -1, hall := false) -> Dictionary:
	var P: Dictionary = ARENA[set_of].duplicate()
	if lord >= 0:
		var c: Color = LORD[lord]; P.m = [[2.6, 3.0, c, 1.5]]; for i in 6: var v := Vector2.from_angle(i * TAU / 6) * 2.6; P.m.append([2.6 + v.x, roundf(3.0 + v.y), c, 0.45])
		if P.has("rug"): P.rug = [2, 3, Color(c.r, c.g, c.b) * 0.8]; P.w = [108, 98, 108, 98, 106]
	if hall: P.s = [[2, 3, Color("ffd890")], [0, 6, Color("ffd890")]]; if P.has("rug"): P.rug = [1, 4, Color(1.0, 0.78, 0.36)]; P.w = [98, 106, 98, 106, 98]
	return P
## The place at a stretch of the way. They come like cards from a shuffled deck: each one once before any comes again, and never the same twice in a row.
static func pick(set_of: String, k: int, seed_of: int) -> Dictionary:
	var L: Array = SETS[set_of]; if only != "": for q in L: if q.n == only: return q
	return L[deck(L.size(), floori(k / float(L.size())), seed_of)[posmod(k, L.size())]]
static func deck(n: int, block: int, seed_of: int, plain := false) -> Array:
	var R := RandomNumberGenerator.new(); R.seed = hash(block * 7349 + seed_of * 131 + 17); var o := range(n)
	for i in range(n - 1, 0, -1): var j := R.randi() % (i + 1); var c: int = o[i]; o[i] = o[j]; o[j] = c
	if not plain and o[0] == deck(n, block - 1, seed_of, true)[-1]: o[0] = o[1]; o[1] = deck(n, block - 1, seed_of, true)[-1]
	return o
