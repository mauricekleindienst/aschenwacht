## What is each legendary and set effect worth (kind=gear), each mastery, each big talent (alone, for the hero it belongs to), each rune (level 3 on every skill), each bond of two? The same party and the same seeds, with and without it: how much faster it
## clears ordinary floors, and how much more it takes from a guardian nobody can beat.
## tools/run.sh worth lv=62 st=61 [seeds=8] [only=chill,echo] [kind=mastery|rune|pact|talent|turn|klass] (turn = a turning point on top of a grown tree)
extends Node

var arg := {lv = "62", st = "61", seeds = "8", only = "", kind = "gear"}
var bases := {}

func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var p := a.split("="); if p.size() == 2: arg[p[0]] = p[1]
	Core.persist = false
	var all: Array = {gear = Core.LEGEND.keys() + Core.SETS.keys(), rune = Core.RUNES.keys(), pact = Pact.PAIRS.keys(), mastery = range(12).map(func(i): return "%d%d" % [i / 2, i % 2]), talent = nodes(), turn = nodes().slice(0, 6), klass = range(36).map(func(i): return "%d%d%d" % [i / 6, i / 3 % 2, i % 3])}[arg.kind]
	for k in (Array(arg.only.split(",", false)) if arg.only else all):
		var P := [0, 3, 2, 5] if k in ["falke", "sturm"] or arg.kind in ["mastery", "talent", "turn", "klass"] and int(k[0]) in [3, 5] else [0, 1, 2, 4]
		if arg.kind == "pact": # both, and whoever else is needed for four
			P = [int(k[0]), int(k[1])]; for h in [2, 0, 1, 4]: if P.size() < 4 and not h in P: P.append(h)
			P.sort()
		if not bases.has(P): bases[P] = both("", P); print("WERT %s ohne: %.1f s je Ebene, Waechter %.2f%%" % [str(P), bases[P][0], bases[P][1]])
		var r := both(k, P); var b: Array = bases[P]
		print("WERT %-10s Ebenen %+6.1f%%  Waechter %+6.1f%%" % [k, (b[0] / r[0] - 1) * 100, (r[1] / b[1] - 1) * 100])
	print("WERT ok"); get_tree().quit()

func nodes() -> Array: # "hero:node", the turning points first
	Stars.build(); var o := range(Stars.N.size()).filter(func(n): return Stars.N[n].k in [Stars.TURN, Stars.NAMED]); o.sort_custom(func(a, b): return Stars.N[a].k > Stars.N[b].k)
	return o.map(func(n): return "%d:%d" % [Stars.N[n].s, n])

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
				if arg.kind == "pact" and not k: Core.accord = 0.0
				last = Core.wave; time += 0.1 * float(Core.walk <= 0); Core.tick()
		ready_up(k, st / 10 * 10 + 10, sd, P); Core.walk = 0
		var b: Dictionary = Core.foes[0]; b.max *= 40; b.hp = b.max; var full: float = b.max; var low := 0.0
		for t in 1200:
			if Core.foes.is_empty() or Core.foes[0].max != full or not Core.team.any(func(q): return q.up): break
			if arg.kind == "pact" and not k: Core.accord = 0.0
			Core.tick(); if Core.foes and Core.foes[0].max == full: low = maxf(low, 1 - Core.foes[0].hp / full)
		hurt += low * 100
	return [time / n / 4, hurt / n]

func ready_up(k: String, st: int, sd: int, P: Array) -> void:
	var l := int(arg.lv)
	Core.reset_all(); Core.quiet = true; Core.runs = 1; Core.record = st; Core.best = st; Core.stage = st; Core.party = P.duplicate(); Core.lvl = [l, l, l, l, l, l]; Core.rng.seed = sd; seed(sd); Core.opts.auto = false; Core.opts.push = true
	for h in 6: for s in 3:
		var leg := k if arg.kind == "gear" and k in Core.LEGEND and (s == 0 and Core.HEIR[h] == k if k in Core.HEIR else s == 2) else ""
		Core.worn[h][s] = {s = s, h = h if s < 2 else -1, il = st - 5, r = 2, up = 3, af = {}, leg = leg, n = "", id = 0, set = k if arg.kind == "gear" and k in Core.SETS else ""}
		if arg.kind == "rune" and k: Core.worn[h][s].so = 1; Core.worn[h][s].ru = [k + "3"]
	kind(k)
	Core.begin()

func kind(k: String) -> void:
	if arg.kind == "turn": # on top of a grown tree
		for h in 6: Core.tree[h] = []; Core.grown[h] = null; Core.spend(h); if k and int(k[0]) == h: Core.tree[h].append(int(k.split(":")[1])); Core.grown[h] = null
	else: for h in 6: Core.tree[h] = [int(k.split(":")[1])] if arg.kind == "talent" and k and int(k[0]) == h else []; Core.grown[h] = null
	if arg.kind == "pact" and k: Core.bond = [int(k[0]), int(k[1])]
	for h in 6: Core.ascent[h] = [int(k[1]), [int(k[2]) * 2 + 1]] if arg.kind == "klass" and k and int(k[0]) == h else [-1, []]; Core.grown[h] = null # hero, class, branch: only the big one
	Core.master = [-1, -1, -1, -1, -1, -1]
	if arg.kind == "mastery" and k: Core.master[int(k[0])] = int(k[1])
