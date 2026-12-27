class_name Rooms
## What the places of Land look like in the light, and what a special one is marked with. Marks: [x, r, colour, size, how high], shafts of light: [x, r, colour].
const NIGHT := {n = "nacht", m = [[2.4, 3, Color("6a80ff"), 1.1], [0, 5.5, Color("90b8ff"), 0.4], [6, 7, Color("90b8ff"), 0.4]]}
const LAB := {
	tuer = {n = "tuer", m = [[1, 4, Color("ffa040"), 0.42, 44], [3, 4, Color("ffa040"), 0.42, 44], [5, 4, Color("ffa040"), 0.42, 44], [1.2, 3.6, Color("ffa040"), 0.5], [3.2, 3.6, Color("ffa040"), 0.5], [5.2, 3.6, Color("ffa040"), 0.5]]},
	falle = {n = "falle", m = [[3, 4, Color("ff4a30"), 0.8]]}, altar = {n = "altar", m = [[2.6, 2.6, Color("6aa8ff"), 1.0]], s = [[2, 3, Color("a8c8ff")]]},
	truhe = {n = "truhe", m = [[-4, 3, Color("ffd060"), 0.9, 40], [9, 6, Color("ffd060"), 0.6]]}, elite = {n = "elite", m = [[3, 5, Color("ff3a20"), 0.9]]}}
## What the lords and the hall of guardians add to the arena.
const LORD := [Color("d8b878"), Color("ff6a28"), Color("5ab8ff"), Color("b060ff")]
static func arena(lord := -1, hall := false) -> Dictionary:
	var P := {n = "arena", m = [], s = []}
	if lord >= 0:
		var c: Color = LORD[lord]; P.m = [[2.6, 3.0, c, 1.5]]; for i in 6: var v := Vector2.from_angle(i * TAU / 6) * 2.6; P.m.append([2.6 + v.x, roundf(3.0 + v.y), c, 0.45])
	if hall: P.s = [[2, 3, Color("ffd890")], [0, 6, Color("ffd890")]]
	return P
## The light of each place: what it does to the darkness, and the colour its fires lean to.
const TONE := {
	gruft = [Color(0.72, 0.90, 1.35), Color("ffd8a0")], saeulen = [Color(1.20, 0.98, 0.92), Color("ff8038")], bibliothek = [Color(0.82, 0.86, 1.30), Color("ffe0a0")], kerker = [Color(0.80, 1.05, 0.72), Color("d0e060")],
	ritual = [Color(0.85, 0.74, 1.45), Color("8a80ff")], abgrund = [Color(1.40, 0.76, 0.66), Color("ff4a20")], einsturz = [Color(1.15, 1.22, 1.15), Color("ffd090")], wachstube = [Color(1.32, 1.06, 0.76), Color("ffa040")],
	schatz = [Color(1.28, 1.10, 0.78), Color("ffd870")], stollen = [Color(1.18, 1.0, 0.84), Color("ffb060")], pilze = [Color(0.76, 0.92, 1.36), Color("70c8ff")], nest = [Color(0.94, 1.14, 0.76), Color("c8e070")], schlucht = [Color(1.24, 0.82, 0.80), Color("ff7040")], tropfstein = [Color(0.86, 1.02, 1.28), Color("a0c8ff")],
	friedhof = [Color(0.84, 0.92, 1.22), Color("c0d8ff")], rastplatz = [Color(1.12, 1.0, 0.88), Color("ffb060")], fluss = [Color(0.90, 1.0, 1.14), Color("ffd0a0")], eis = [Color(0.88, 1.02, 1.18), Color("b0e0ff")], ruine = [Color(1.16, 1.0, 0.88), Color("ff9048")],
	hain = [Color(0.92, 1.12, 0.86), Color("e0e080")], felsen = [Color(0.88, 0.97, 1.14), Color("d0e0ff")],
	thron = [Color(1.25, 1.02, 0.80), Color("ffd070")], kristall = [Color(0.80, 0.92, 1.42), Color("80d0ff")], steinkreis = [Color(0.82, 1.10, 1.08), Color("b0ffe0")]}
## Cards from a shuffled deck: each one once before any comes again, and never the same twice in a row.
static func deck(n: int, block: int, seed_of: int, plain := false) -> Array:
	var R := RandomNumberGenerator.new(); R.seed = hash(block * 7349 + seed_of * 131 + 17); var o := range(n)
	for i in range(n - 1, 0, -1): var j := R.randi() % (i + 1); var c: int = o[i]; o[i] = o[j]; o[j] = c
	if not plain and o[0] == deck(n, block - 1, seed_of, true)[-1]: o[0] = o[1]; o[1] = deck(n, block - 1, seed_of, true)[-1]
	return o
