extends Node
## What a picture costs the processor in the thick of a fight, part by part. Run it in a tiny window, so that filling pixels hardly counts:
## godot --rendering-driver opengl3 --resolution 72x157 --disable-vsync res://tests/speed.tscn
const PARTS := ["alles", "ohne Menue", "ohne Kampf", "sparsam", "Lager", "Reisen", "Erfolge"]
var game: Node
var part := 0
var t := 0.0
var L: Array = []
var calls := 0.0
var last := 0
var many := 0.0
## With "ground": what the ground of each region costs, in a big window. The first line is the measure for the others.
const FIELDS := [5, 55, 75, 85, 95, 105, 115, 125, 135]
var field := -1
func fields() -> void:
	if field >= 0 and t < 5: return
	if field >= 0: L.sort(); print("TEMPO Boden Ebene %d%s: Mitte %.1f ms" % [FIELDS[field / 2], " sparsam" if field % 2 else "", L[L.size() / 2]])
	field += 1; if field == FIELDS.size() * 2: print("TEMPO ok"); get_tree().quit(); return
	Core.opts.eco = field % 2 == 1; Core.stage = FIELDS[field / 2]; Core.record = 140; Core.wave = 0; Core.begin(); Core.choose(0); game.stage.clear_foes(); game.stage.last_biome = -1; game.stage.scenery(); game.stage.line_up(); t = 0; L = []; last = 0
func _ready() -> void:
	Core.persist = false; Core.rng.seed = 7; seed(7); Core.reset_all(); Upd.api = "http://127.0.0.1:9/"; Db.testing = true
	Core.record = 58; Core.best = 58; Core.stage = 58; Core.party = [0, 1, 4, 5]; Core.goals = 99
	for i in range(1, 80): Core.heard[i] = true
	for k in ["fight", "level", "goal", "edda", "tactic", "order", "talent", "forge", "focus", "trips", "gate", "hall", "trial", "open", "master"]: Core.seen[k] = 1
	for h in 6: Core.lvl[h] = 57; Core.spend(h)
	for i in 60: Core.take(Core.make(2.5))
	Core.begin(); Core.choose(0); game = load("res://src/main.tscn").instantiate(); add_child(game); game.enter()
	Engine.max_fps = 0

## Every kind of place once, half a second each
var tour := false
var spots: Array = []
var worst := ""
func go_on() -> void:
	if spots.is_empty() and been == 0:
		for b in 7: for i in 6: spots.append([b * 10 + (10 if i == 5 else 5), "Weg %d" % i])
		spots.append([54, "Horde"]); for o in ["reihe", "blut", "dunst"]: spots.append([104, o])
		for n in range(75, 140, 10): spots.append([n, "Weg 7"]) # the changed regions too
	if spots.is_empty(): finish(); return
	var q: Array = spots.pop_front(); been += 1; Land.salt = been * 77; game.stage.land = null; Core.stage = q[0]; Core.begin(); Core.choose(0); if q[1] == "Horde": Core.wave = 2; Core.new_wave()
	if Core.OMENS.has(q[1]): # the signs that only exist down there
		Core.way = {b = 10, o = q[1], p = Core.PRIZE.keys()[0], hard = 0}; Core.begin(); if q[1] == "blut": Core.foes[0].hp = 0.0
	game.stage.goal = game.stage.way; game.stage.arena = -1.0; game.stage.clear_foes(); game.stage.last_biome = -1; game.stage.scenery(); game.stage.line_up(); game.stage.place_foes(); t = 0; L = []; calls = 0; last = 0; worst_now = "%s %d" % [q[1], q[0]]
func finish() -> void:
	print("TEMPO %d Orte besucht, am teuersten: %s mit %d Zeichenaufrufen" % [been, worst, many]); print("TEMPO ok" if many < 550 else "FEHLER zu viele Zeichenaufrufe"); get_tree().quit()
func journey() -> void:
	Core.opts.eco = false; game.comfort(); Engine.max_fps = 0; game.hud.visible = true; game.stage.visible = true; game.hud.tab = "group"; Core.party = [0, 1, 4, 5]; tour = true; go_on()
var worst_now := ""
var been := 0

func _process(dt: float) -> void:
	for f in Core.foes: if f.hp > 0: f.max = 1e15; f.hp = 1e15 # the fight never ends, and everybody casts
	for m in Core.team: m.hp = m.max; for j in 3: m.sk[j] = minf(m.sk[j], 3.0)
	var now := Time.get_ticks_usec(); t += dt
	if t > 1.0 and last: L.append((now - last) / 1000.0); calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	last = now
	if "ground" in OS.get_cmdline_user_args(): for a in game.stage.foes + game.stage.heroes.values(): if is_instance_valid(a): a.hide()
	if "ground" in OS.get_cmdline_user_args(): game.hud.visible = false; fields(); return
	if tour:
		if t > 1.6 and L.size() > 2:
			if calls / L.size() > many: many = calls / L.size(); worst = worst_now
			go_on()
		return
	if "tour" in OS.get_cmdline_user_args(): # only the places: the two halves can run side by side
		if t > 1.5: journey()
		return
	if t < 7: return
	L.sort(); print("TEMPO %-12s Mitte %.2f ms, langsamste 5%% ab %.2f ms, laengstes %.1f ms, Zeichenaufrufe %d, Knoten %d" % [PARTS[part], L[L.size() / 2], L[int(L.size() * 0.95)], L[-1], calls / L.size(), get_tree().get_node_count()])
	if calls / L.size() > many: many = calls / L.size(); worst = PARTS[part]
	part += 1; t = 0; L = []; calls = 0; last = 0
	if part == PARTS.size() and "parts" in OS.get_cmdline_user_args(): finish(); return
	if part == PARTS.size(): journey(); return
	game.hud.visible = part != 1; game.stage.visible = part != 2; Core.opts.eco = part == 3; game.comfort(); Engine.max_fps = 0
	if part == 4: game.hud.tab = "loot"; game.hud.mart = 2; Core.party = [0, 1]; Core.trips = []; Core.gold = 1e9; Core.camp = range(6).map(func(i): return Core.CAMP[i][2])
	if part == 6: game.hud.road = 1
	if part == 5: game.hud.tab = "trips"; game.hud.road = -1; Core.party = [0, 1, 2, 4]
