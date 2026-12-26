extends Node
## How far a party of the usual strength gets in the labyrinth: tools/run.sh lab
func _ready() -> void:
	Core.persist = false
	for n in [1, 2, 3]:
		for more in [-4, 0, 6]:
			var won := 0; var far := 0.0; var took := 0.0; var T := 12
			for i in T:
				var st: int = Core.lab_floor(n) + more
				Core.reset_all(); Core.quiet = true; Core.rng.seed = i * 31 + 5; Core.record = 300; Core.best = 300; Core.stage = st; Core.party = [0, 1, 2, 4]; Core.maze = 9; Core.keys = 1
				for h in 6: Core.lvl[h] = int(st * 1.05 + 4); Core.tree[h] = []; Core.grown[h] = null; Core.spend(h)
				for h in 6: for s in 3: Core.worn[h][s] = {s = s, h = h, il = st - 5, r = 1, up = 0, af = {}, leg = "", n = "", id = 0, set = ""}
				Core.enter(n); var step := 0; var t := 0
				while Core.lab and t < 40000:
					step = Core.lab.step; t += 1
					if Core.lab.at == "door": # a sensible player
						var D: Array = Core.lab.doors; var low := Core.team.any(func(m): return m.hp < m.max * 0.5); var W: Array = ["rast", "altar", "falle", "truhe", "kampf", "elite", "boss"] if low else ["altar", "falle", "truhe", "rast", "elite", "kampf", "boss"]
						for w in W: if w in D: Core.pick_door(D.find(w)); break
					elif Core.lab.at == "blade": Core.blade(Core.rng.randf() < 0.7)
					elif Core.lab.at == "altar": Core.take_gift_of(0)
					else: Core.tick()
				won += int(step == 8 and Core.keys == 0 and Core.maze == 9 and Core.done("maze") > 0); far += step; took += t * 0.1
			print("LABYRINTH %d, Gruppe wie Ebene %+d: %d von %d gewonnen, im Mittel Raum %.1f, %d s" % [n, more, won, T, far / T + 1, took / T])
	print("LABYRINTH ok"); get_tree().quit()
