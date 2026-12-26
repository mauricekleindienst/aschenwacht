## What is each legendary and set effect worth? The same party and the same seeds, with and without it: how much faster it
## clears ordinary floors, and how much more it takes from a guardian nobody can beat.
## tools/run.sh worth lv=62 st=61 [seeds=8] [only=chill,echo]
extends Node

var arg := {lv = "62", st = "61", seeds = "8", only = ""}
var bases := {}

func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var p := a.split("="); if p.size() == 2: arg[p[0]] = p[1]
	Core.persist = false
	for k in (Array(arg.only.split(",", false)) if arg.only else Core.LEGEND.keys() + Core.SETS.keys()):
		var P := [0, 3, 2, 5] if k in ["falke", "sturm"] else [0, 1, 2, 4]
		if not bases.has(P): bases[P] = both("", P); print("WERT %s ohne: %.1f s je Ebene, Waechter %.2f%%" % [str(P), bases[P][0], bases[P][1]])
		var r := both(k, P); var b: Array = bases[P]
		print("WERT %-10s Ebenen %+6.1f%%  Waechter %+6.1f%%" % [k, (b[0] / r[0] - 1) * 100, (r[1] / b[1] - 1) * 100])
	print("WERT ok"); get_tree().quit()

func both(k: String, P: Array) -> Array:
	var time := 0.0; var hurt := 0.0; var n := int(arg.seeds); var st := int(arg.st)
	for sd in n:
		ready_up(k, st, sd, P)
		for floor_no in 4: # three waves each; whoever falls stands up again on the next floor
			Core.stage = st; Core.best = st; Core.record = st; Core.begin(); var last := 0
			for t in 3000:
				if Core.stage != st: break
				Core.meet = {}; Core.rival_in = 99
				if Core.wave < last: time += 60; break # beaten
				last = Core.wave; time += 0.1 * float(Core.walk <= 0); Core.tick()
		ready_up(k, st / 10 * 10 + 10, sd, P); Core.walk = 0
		var b: Dictionary = Core.foes[0]; b.max *= 40; b.hp = b.max; var full: float = b.max; var low := 0.0
		for t in 1200:
			if Core.foes.is_empty() or Core.foes[0].max != full or not Core.team.any(func(q): return q.up): break
			Core.tick(); if Core.foes and Core.foes[0].max == full: low = maxf(low, 1 - Core.foes[0].hp / full)
		hurt += low * 100
	return [time / n / 4, hurt / n]

func ready_up(k: String, st: int, sd: int, P: Array) -> void:
	var l := int(arg.lv)
	Core.reset_all(); Core.quiet = true; Core.runs = 1; Core.record = st; Core.best = st; Core.stage = st; Core.party = P.duplicate(); Core.lvl = [l, l, l, l, l, l]; Core.rng.seed = sd; seed(sd); Core.opts.auto = false; Core.opts.push = true
	for h in 6: for s in 3:
		var leg := k if k in Core.LEGEND and (s == 0 and Core.HEIR[h] == k if k in Core.HEIR else s == 2) else ""
		Core.worn[h][s] = {s = s, h = h if s < 2 else -1, il = st - 5, r = 2, up = 3, af = {}, leg = leg, n = "", id = 0, set = k if k in Core.SETS else ""}
	Core.begin()
