extends Node
## How much tougher a guardian may be, depending on the orders, for the same party to win: 1.0 = the orders of a new game.
const WAYS := {neu = {}, sofort = {0: [0, 0, 0], 1: [0, 0, 0], 2: [0, 0, 0], 4: [0, 0, 0]}, unterbrechen = {4: [7, 0, 0]}, fenster = {0: [0, 7, 8], 1: [0, 8, 8], 2: [2, 0, 2], 4: [7, 8, 8]}, rudel = {0: [0, 0, 0], 1: [1, 0, 1], 2: [0, 0, 0], 4: [1, 0, 1]}, helfer_zuerst = {-1: []}, nur_grosse = {0: [0, 7, 0], 1: [0, 0, 8], 4: [7, 0, 8]}, mit_segen = {0: [0, 7, 8], 1: [0, 8, 8], 2: [2, 8, 2], 4: [7, 8, 8]}}
func limit(st: int, l: int, way: Dictionary) -> float:
	var lo := 0.2; var hi := 6.0
	for _s in 8:
		var k := sqrt(lo * hi); var won := 0
		for i in 15:
			Core.reset_all(); Core.quiet = true; Core.opts.push = true; Core.rng.seed = i * 31 + 5; Core.record = st; Core.best = st; Core.stage = st; Core.party = [0, 1, 2, 4]
			for h in 6: Core.lvl[h] = l; Core.tree[h] = []; Core.grown[h] = null; Core.spend(h)
			for h in 6: for s in 3: Core.worn[h][s] = {s = s, h = h, il = st - 5, r = 1, up = 0, af = {}, leg = "", n = "", id = 0, set = ""}
			for h in way: if h >= 0: Core.orders[h] = way[h].duplicate()
			Core.begin(); Core.foes[0].max *= k; Core.foes[0].hp = Core.foes[0].max
			for t in 1500:
				if way.has(-1): # taps the helpers first, as a player would
					Core.focus = -1; for q in range(1, Core.foes.size()): if Core.foes[q].hp > 0: Core.focus = q; break
				Core.tick()
				if Core.stage != st: won += int(Core.stage > st); break
		if won >= 8: lo = k
		else: hi = k
	return lo
func _ready() -> void:
	Core.persist = false; var floors := "30,40,50,60,70"; var bad := 0
	for a in OS.get_cmdline_user_args(): if a.begins_with("st="): floors = a.get_slice("=", 1)
	for f in floors.split(","):
		var st := int(f)
		var l := int(st * 1.05 + 6); var base := limit(st, l, {}); var out := "TAKTIK Waechter %d (Grenze %.2f):" % [st, base]
		for w in WAYS:
			if w == "neu": continue
			var r := limit(st, l, WAYS[w]) / base; out += "  %s %.2f" % [w, r]
			if w == "helfer_zuerst" and st == 30 and r < 1.05: bad += 1; print("FEHLER Zielen lohnt nicht an ", st)
			if w == "fenster" and st >= 40 and r < 1.05: bad += 1; print("FEHLER Taktik lohnt nicht an ", st)
		print(out)
	if bad == 0: print("TAKTIK ok")
	get_tree().quit(bad)
