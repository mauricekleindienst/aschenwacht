extends Node
## How far a party of the usual strength gets on maps and against the lords: tools/run.sh atlas
func ready_party(st: int, sd: int) -> void:
	Core.reset_all(); Core.quiet = true; Core.rng.seed = sd * 31 + 5; Core.record = 300; Core.best = 300; Core.stage = st; Core.party = [0, 1, 2, 4]
	for h in 6: Core.lvl[h] = int(st * 0.75 + 9); Core.tree[h] = []; Core.grown[h] = null; Core.spend(h)
	for h in 6: for s in 3:
		var it: Dictionary = {}; Core.stage = st
		while it.is_empty() or it.s != s or s < 2 and it.h != h: it = Core.make(4.0, st - 2)
		it.up = 6; Core.worn[h][s] = it
	Core.refresh()
func play() -> float:
	var t := 0
	while Core.trek and t < 30000: t += 1; Core.tick()
	return t * 0.1
func _ready() -> void:
	Core.persist = false
	for st in [60, 80, 100]: # for comparison: the guardians of the descent
		for more in [0, 6]:
			var won := 0; var T := 10
			for i in T:
				ready_party(st + more, i); Core.stage = st; Core.opts.push = true; Core.begin(); var b: int = Core.done("boss"); var t := 0
				while Core.stage == st and Core.done("boss") == b and t < 30000: t += 1; Core.tick()
				won += int(Core.done("boss") > b)
			print("ATLAS Waechter %d, Gruppe wie Ebene %+d: %d von %d" % [st, more, won, T])
	for n in [1, 6, 12]:
		for r in [0, 2]:
			for more in [-6, 0, 6]:
				var won := 0; var took := 0.0; var T := 10
				for i in T:
					ready_party(Trek.floor_of(n) + more, i); var m := {t = n, r = r, af = {}}; if r: Core.danger(m, 4)
					Core.maps = [m]; Core.open_map(0); took += play(); won += int(Core.done("trek") > 0)
				print("ATLAS Karte %d %s, Gruppe wie Ebene %+d: %d von %d, %d s" % [n, "mit 4 Gefahren" if r else "schlicht", more, won, T, took / T])
	for k in 4:
		for more in [-6, 0, 6, 12]:
			var won := 0; var took := 0.0; var T := 8
			for i in T: ready_party(Trek.LORDS[k].f + more, i); Core.frags = [4, 4, 4, 1, 1, 1]; Core.call_lord(k); took += play(); won += int(Core.done("lord") > 0)
			print("ATLAS %s, Gruppe wie Ebene %+d: %d von %d, %d s" % [Trek.LORDS[k].n, more, won, T, took / T])
	print("ATLAS ok"); get_tree().quit()
