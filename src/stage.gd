class_name Stage
extends Node2D
## The fight above the menus: a hall that scrolls past, the party on the left, foes on the right.

const LOOK := [
	["m_", {main = "m_greatsword", feet = "m_plate_boots", legs = "m_plate_greaves", hands = "m_plate_gauntlets", chest = "m_plate_cuirass", head = "m_plate_helm"}, "swing", Color.WHITE],
	["w_", {main = "w_greatstaff", feet = "w_mage_boots", legs = "w_mage_skirt", hands = "w_mage_sleeves", chest = "w_mage_vest", head = "w_head_long"}, "cast", Color(1.25, 0.95, 0.8)],
	["m_", {main = "m_maul", feet = "m_mage_boots_alt1", legs = "m_mage_skirt_alt1", hands = "m_mage_sleeves_alt1", chest = "m_mage_vest_alt1", head = "m_mage_hood_alt1"}, "swing", Color(1.15, 1.1, 0.95)],
	["w_", {main = "w_longbow", feet = "w_leather_boots", legs = "w_leather_pants", hands = "w_leather_gloves", chest = "w_leather_chest", head = "w_leather_hood"}, "shoot", Color.WHITE],
	["w_", {main = "w_staff", feet = "w_mage_boots", legs = "w_mage_skirt", hands = "w_mage_sleeves", chest = "w_mage_vest", head = "w_head_long"}, "cast", Color(0.75, 1.05, 1.45)],
	["w_", {main = "w_wand", feet = "w_chain_boots", legs = "w_chain_greaves", hands = "w_chain_gloves", chest = "w_chain_cuirass", head = "w_head_long"}, "cast", Color(1.1, 0.95, 1.35)]]
const PLACES := [Vector2(3.0, -0.8), Vector2(1.6, 0.4), Vector2(4.5, 0.4), Vector2(3.1, 1.6)] # by order in the party
const SPOTS := [Vector2(3.0, -3.3), Vector2(4.4, -4.0), Vector2(1.6, -4.3), Vector2(3.1, -5.1), Vector2(4.8, -5.5), Vector2(1.9, -5.9), Vector2(5.7, -4.5), Vector2(0.6, -5.2), Vector2(3.6, -6.5)]
const RAY: PackedVector2Array = [Vector2(-52, 0), Vector2(0, 8), Vector2(52, 0), Vector2(-4, -120), Vector2(40, -120), Vector2(88, -120), Vector2(74, -330), Vector2(120, -330), Vector2(172, -330)] # light falling in: bright in the middle, soft at every edge
const RAY_NET := [[0, 1, 4], [0, 4, 3], [1, 2, 5], [1, 5, 4], [3, 4, 7], [3, 7, 6], [4, 5, 8], [4, 8, 7]]
const BREAKS := {dungeon = {146: 162, 147: 163}, cave = {158: 178, 159: 179, 162: 178, 163: 179}, grassland = {96: 97, 98: 99}, snowplains = {520: 521}}
const VOICE := {skeleton = "skeleton", zombie = "zombie", goblin = "goblin", hobgoblin = "brute", antlion = "antlion", fire = "antlion", ice = "antlion", wyvern = "wyvern", minotaur = "minotaur"}

var B: Dictionary
var way := 0.0 # tiles walked
var goal := 0.0
var ents := Node2D.new()
var ground := Node2D.new()
var base := Node2D.new() # the floor, sorted so that cliffs lie right
var site := {} # what stands there
var behind := "tuer" # which room of the labyrinth the party is in
var frail: Array = [] # what breaks when a heavy blow lands: node, broken piece
var bats := 9.0 # until the next ones fly
var gate := -1.0 # where the way out of this region stands, in tiles walked; below zero = nowhere
var arena := -1.0 # where a guardian waits, in tiles walked; below zero = nowhere
var top := Node2D.new()
var amb := CanvasModulate.new()
var rows := {}
var heroes := {} # hero -> figure
var foes: Array = []
var stand: Array = [] # what the party has come upon
var extra: Array = [] # passing effects
var light_tex: GradientTexture2D
var flames: Array = []
var last_biome := -1
var fade := 0.0
var shake := 0.0
var wob := 0.0
var center := Vector2(360, 330)
var zoom := 1.75
var tm := 0.0
var extra_still: Array = [] # somebody who stands there and breathes
var react_t := 0.0
var mark_node := Node2D.new()
var real := 0.016 # seconds since the last picture, however slow the world goes
var drag := 0.0 # slow motion after a great kill
var rest := 0.0 # light blows stop the picture only now and then
var cam := Vector2.ZERO # the camera gives way to a blow and swings back
var cam_v := Vector2.ZERO
var low := 0.0 # it looks higher up while a choice covers the upper part
const SIGHT := 3.5
const FALL := 2.7
const REWARD := 1.1
var fall := 0.0 # a guardian goes down: the picture goes to him, and only when he lies there comes what he leaves behind; seconds left
var prey: ActorSprite
var look := 0.0 # a guardian steps in and the picture goes to him; seconds left
var near := 0.0 # and comes closer
var near_v := 0.0
var buzz: Callable
var buzzed := 0.0
var hold := 0.0 # the picture stops for a moment when a blow lands hard
var juice: Juice # sparks above the menus
var force := -1 # region of a picture in the prologue
var scene := -1
var cast: Array = [] # figures and fires that belong to it
var hearth: Array = [] # light and glow of its fire
var scene_t := 0.0
var air: CPUParticles2D

func _ready() -> void:
	light_tex = GradientTexture2D.new(); light_tex.width = 256; light_tex.height = 256; light_tex.fill = GradientTexture2D.FILL_RADIAL
	light_tex.fill_from = Vector2(0.5, 0.5); light_tex.fill_to = Vector2(1, 0.5)
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0, 0.25, 0.6, 1]); g.colors = PackedColorArray([Color.WHITE, Color(0.62, 0.62, 0.62), Color(0.17, 0.17, 0.17), Color.BLACK])
	light_tex.gradient = g
	Spark.make("text", Vector2.ZERO, 1, Color.WHITE).free()
	add_child(amb); add_child(ground); base.y_sort_enabled = true; ground.add_child(base); add_child(ents); add_child(top); ents.y_sort_enabled = true
	scenery(); line_up(); place_foes()

func scenery() -> void:
	var now := force if force >= 0 else Core.biome()
	var own := site_of() if force < 0 or scene >= 0 else {}
	if own and arena != goal or gate >= 0 and force < 0: last_biome = -1
	if force < 0 and Core.lab: now += 100 # built, not grown
	elif force < 0 and Core.night: now = 205
	elif force < 0 and Core.deep(): now += 10
	if last_biome == now: return
	var fresh := now != last_biome or land == null; last_biome = now; B = (Core.region() if now >= 10 and now < 100 else Core.BIOMES[now % 100]).duplicate(); if now >= 200: B.amb = Color(0.25, 0.27, 0.50); B.sky = Color("05060f")
	elif now >= 100: B.t = "dungeon"
	frail = []; amb.color = B.amb
	RenderingServer.set_default_clear_color(B.sky)
	for y in rows: for n in rows[y]: n.queue_free()
	rows = {}; flames = []; fade = 1.0; weather()
	arena = goal if own else -1.0; site = own; gate = -1.0
	if fresh or land.set_of != B.t: land = Land.new(B.t, hash([Land.salt, now, Core.runs])); land.region = now; land.below = Core.stage > 60; earth = Ground.new(land)
	settle(); provide()
func provide() -> void: # what is seen here and in the next region
	var L := ["tiles_" + B.t]; for h in 6: if h in Core.party: L += LOOK[h][1].values()
	for R in [B, Core.region(), Core.region(Core.stage + 10)]: L += R.foes + [R.boss, "tiles_" + R.t]
	Db.tidy(L); Db.want(L)
var land: Land # the way as it was rolled
var earth: Ground
var veils := [] # what would stand in front of the fight: [piece, row]
func settle() -> void: # the guardian's place lies in the middle of the way
	land.arena = roundf(arena) if arena >= 0 else 1e9; land.ring = {}; land.what = site.get("n", "arena"); land.marks = site.get("m", []); land.shafts = site.get("s", []); land.gate = roundf(gate) if gate >= 0 else 1e9; land.gate_light = Core.region().torch; land.out = {}

## A place of its own for guardians, lords, duels and everything in the labyrinth; empty = just the way.
func site_of() -> Dictionary:
	if scene >= 0: return Rooms.arena() if scene == 5 else {} if scene == 4 else {n = "lager"}
	if Core.night: return Rooms.NIGHT
	var boss: bool = Core.foes.any(func(f): return f.boss)
	if Core.lab: return Rooms.arena() if boss else Rooms.LAB.get(behind, {})
	return Rooms.arena(int(Core.trek.get("lord", -1)), not (Core.duel.is_empty() and Core.trial.is_empty())) if boss else {}

func line_up() -> void:
	for h in heroes.keys(): if not h in Core.party: heroes[h].queue_free(); heroes.erase(h)
	for i in Core.party.size():
		var h: int = Core.party[i]
		if not heroes.has(h): heroes[h] = make_hero(h); heroes[h].pos = PLACES[i] + Vector2(0, 2.5 - way); ents.add_child(heroes[h])
		heroes[h].set_meta("place", PLACES[i])
		if Core.team[i].up and heroes[h].anim == "die": heroes[h].play("stance")

func make_hero(h: int) -> ActorSprite:
	var a := ActorSprite.new(); var L: Array = LOOK[h]
	a.layers = L[1].duplicate(); a.ref = Db.anims[L[0] + "default_chest"]; a.tint = L[3]; a.dir = 3; a.play("stance"); a.animate(0)
	a.add_child(light(Core.EL[Core.HEROES[h].el], 0.55, 0.8)); a.add_child(bar(func(): return hero_life(h), Color("58c83a"), 40))
	return a

func hero_life(h: int) -> float:
	for m in Core.team: if m.h == h: return m.hp / m.max if m.up else -1.0
	return -1.0

func bar(life: Callable, c: Color, w: float) -> Node2D:
	var b := Node2D.new(); b.material = Spark.unshaded; b.z_index = 5
	b.draw.connect(func():
		var v: float = life.call()
		var was: float = b.get_meta("v", v); was = maxf(v, was - b.get_process_delta_time() * 0.7); b.set_meta("v", was)
		if v > 0 and v < 0.999 or v > 0 and w > 36: life_line(b, w, clampf(v, 0, 1), clampf(was, 0, 1), c))
	return b

## The life of somebody: a dark plate with pointed ends, a shining bar in it, notches at the quarters.
func life_line(b: Node2D, w: float, v: float, was: float, c: Color) -> void:
	var h := w / 2; var plate := func(g: float) -> PackedVector2Array: return PackedVector2Array([Vector2(-h - g, -47.5), Vector2(-h + 2.2, -50.4 - g), Vector2(h - 2.2, -50.4 - g), Vector2(h + g, -47.5), Vector2(h - 2.2, -44.6 + g), Vector2(-h + 2.2, -44.6 + g)])
	b.draw_colored_polygon(plate.call(2.2), Color(0, 0, 0, 0.55)); b.draw_colored_polygon(plate.call(1.3), Color("8a7a62")); b.draw_colored_polygon(plate.call(0.7), Color("120e12"))
	var x := -h + 1.8; var l := w - 3.6
	if was > v: b.draw_rect(Rect2(x + l * v, -49.4, l * (was - v), 3.8), Color(1, 0.9, 0.7, 0.85))
	var up := c.lerp(Color.WHITE, 0.38); var lo := c.darkened(0.42); var e := x + l * v
	if v > 0.01: b.draw_polygon([Vector2(x, -49.4), Vector2(e, -49.4), Vector2(e, -47.6), Vector2(x, -47.6)], [up, up, c, c]); b.draw_polygon([Vector2(x, -47.6), Vector2(e, -47.6), Vector2(e, -45.6), Vector2(x, -45.6)], [c, c, lo, lo])
	for i in [1, 2, 3]: b.draw_rect(Rect2(x + l * i / 4 - 0.3, -49.4, 0.6, 3.8), Color(0, 0, 0, 0.45))

func light(c: Color, e: float, sc: float) -> PointLight2D:
	var l := PointLight2D.new(); l.texture = light_tex; l.color = c; l.energy = e; l.scale = Vector2(sc, sc * 0.68); return l

func glow(at: Vector2, c: Color, sc: float) -> Sprite2D:
	var g := Sprite2D.new(); g.texture = light_tex; g.modulate = c; g.scale = Vector2(sc, sc); g.position = at; g.material = Spark.additive; return g

func unveil(n: Node2D) -> Node2D: # shows only once its bearer has landed
	n.modulate.a = 0; var tw := create_tween(); tw.tween_interval(1.05); tw.tween_callback(func(): if is_instance_valid(n): n.create_tween().tween_property(n, "modulate:a", 1.0, 0.35)); return n

func place_foes(from := 0) -> void:
	if from == 0: foes = []
	for f in range(from, Core.foes.size()):
		var d: Dictionary = Core.foes[f]
		var a := ActorSprite.new(); a.set_body(d.id); a.dir = 7; a.set_meta("foe", d)
		a.pos = (Vector2(3.2, -3.5) if d.boss else ([Vector2(2.4, -3.1), Vector2(4.7, -3.0)][f] if d.has("pair") else SPOTS[f % SPOTS.size()])) + Vector2(0, -goal)
		if d.elite != "" and not d.boss: a.scale = Vector2(1.28, 1.28); a.add_child(crest(d))
		if not d.boss and d.has("size"): a.scale = Vector2.ONE * float(d.size)
		if d.boss: # comes down from above
			a.scale = Vector2.ONE * float(d.get("size", B.get("bs", 1.35))); a.lift = 260; a.hang = 0.3
			a.landed = func(): thump(3, Vector2(0, 1)); Snd.play("quake"); spark("ring", a.position, 0.7, Color("ffcf9a"), 4.5); spark("smoke", a.position, 0.9, Color("c8b8a0"), 2.6); spray(a.position, Color("d8c0a0"), 18, 2.0)
		if d.boss and REGALIA.has(B.bn) and not d.has("tint"): for back in ([true] if B.bn == "Morvath" else [true, false]): a.add_child(unveil(regalia(d, back)))
		if d.boss and B.bn == "Malgrin" and not d.has("tint"): for back in [true, false]: a.add_child(unveil(souls(d, back)))
		if d.has("tint"): # a lord: the hall goes dark, then he falls into it
			var c: Color = [Color("d8b878"), Color("ff6a28"), Color("5ab8ff"), Color("b060ff")][maxi(0, Core.trek.get("lord", 0))]; a.lift = 520; a.hang = 0.8; darken(Color(0.25, 0.22, 0.3), 2.6); worn(a, "rays", 3.5, c, 2.6)
			for i in (2 if Core.opts.eco else 5): var at := a.pos + Vector2.from_angle(i * TAU / 5) * 2.2; later(0.15 + i * 0.16, func(): var p := ActorSprite.iso(at); spark("beam", p, 0.8, c, 1.5); spark("scorch", p, 3.0, Color(c, 0.6), 0.8); Snd.play("burn", -9))
			a.landed = func():
				thump(3, Vector2(0, 1.4)); shake = 24; hold = 0.2; Snd.play("quake", 2); Snd.play("zorn"); Snd.duck(1.2); spark("scorch", a.position, 5.0, Color(c, 0.75), 2.4); spray(a.position, c, 30, 2.8)
				for i in 4: later(i * 0.1, func(): if is_instance_valid(a): spark("ring", a.position, 0.8, c, 3.0 + i * 1.7))
				var glow := flame(Vector2.ZERO, 1.7 / a.scale.y, c); glow.show_behind_parent = true; glow.modulate.a = 0.5; a.add_child(glow)
		a.play("spawn" if from > 0 and a.ref.has("spawn") else "stance"); a.t = randf() * 0.3; a.animate(0); ents.add_child(a); foes.append(a)
		var life_bar := bar(func(): return -1.0 if d.boss else d.hp / d.max, Color("e0301c") if d.elite == "" else Color("ff9a2a"), 34); a.add_child(life_bar); a.move_child(life_bar, 0)

func dome(d: Dictionary, c: Color) -> Node2D: # the bulwark: a bell of light that shows its cracks
	var n := Node2D.new(); n.material = Spark.make("text", Vector2.ZERO, 1, Color.WHITE).material; var born := tm; var R := Vector2(33, 43); var mid := Vector2(0, -30)
	var cracks: Array = []
	for i in 9: var p := Vector2.from_angle(i * TAU / 9 + randf() * 0.5) * 0.98; var L := PackedVector2Array([mid + p * R]); for q in 3: p = p * 0.72 + Vector2(randf_range(-0.2, 0.2), randf_range(-0.2, 0.2)); L.append(mid + p * R); if q == 2: cracks.append(L)
	var tw := n.create_tween().set_loops(); tw.tween_interval(0.05); tw.tween_callback(n.queue_redraw)
	n.draw.connect(func():
		if d.ward <= 0 or d.hp <= 0: n.queue_free(); return
		var left: float = d.ward / d.ward_max; var up := minf(1, (tm - born) * 5); var P := PackedVector2Array(); var C := PackedColorArray(); var hurry: float = 0.5 + 0.5 * sin(tm * (4 if d.ward_t > 3 else 16))
		for i in 33: P.append(mid + Vector2.from_angle(i * TAU / 32) * R * up)
		for i in 32: C = PackedColorArray([Color(c, 0.05), Color(c, 0.42), Color(c, 0.42)]); n.draw_polygon(PackedVector2Array([mid, P[i], P[i + 1]]), C)
		n.draw_polyline(P, Color(c.lerp(Color.WHITE, 0.3 + 0.4 * hurry), 0.95), 2.4, true); n.draw_arc(mid + Vector2(-6, -10), 20, PI * 1.05, PI * 1.45, 10, Color(1, 1, 1, 0.55), 3, true)
		for i in int((1 - left) * 9.99): if i < cracks.size(): n.draw_polyline(cracks[i], Color(1, 0.97, 0.88, 0.9), 1.6, true))
	return n

func souls(d: Dictionary, back: bool) -> Node2D: # the dead he has woken circle him; with every wound some get away
	var n := Node2D.new(); n.material = Spark.additive; n.show_behind_parent = back; var tw := n.create_tween().set_loops(); tw.tween_interval(0.03); tw.tween_callback(n.queue_redraw); var free := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]; var last := [tm]
	n.draw.connect(func():
		var dt := clampf(tm - last[0], 0, 0.1); last[0] = tm; var held_now := ceili(clampf(d.hp / d.max, 0, 1) * 6)
		if back: n.draw_texture_rect(light_tex, Rect2(-62, -98, 124, 130), false, Color(0.2, 0.8, 0.55, 0.38 + 0.08 * sin(tm * 2.3)))
		for i in 6:
			if i >= held_now: free[i] = minf(1, free[i] + dt * 0.7)
			if free[i] >= 1: continue
			for q in 9: # head and trail
				var w := tm * 1.5 + i * TAU / 6 - q * 0.085; if (sin(w) < 0) != back: continue
				var p := Vector2(cos(w) * (36 + 40 * free[i]), sin(w) * 13 - 24 - 9 * sin(tm * 1.9 + i * 2.1) - 130 * free[i]); var s := 8.5 - q * 0.75
				n.draw_texture_rect(light_tex, Rect2(p - Vector2(s, s), Vector2(s, s) * 2), false, Color(Color("a8ffd8") if q == 0 else Color("3adf9a"), (1 - free[i]) * (0.85 if q == 0 else 0.42 - q * 0.04))))
	return n

## The mark of a guardian: what it is, how far it circles (0 = a fan behind him), how high. Piece by piece he loses it.
const REGALIA := {Morvath = ["blade", 0, 34], Ossarius = ["ice", 17, 70], Vyrkath = ["acid", 40, 62], Gorrak = ["skull", 34, 30], Zharuun = ["fire", 42, 66], Hrungar = ["rock", 38, 40]}
func regalia(d: Dictionary, back: bool) -> Node2D:
	var n := Node2D.new(); n.show_behind_parent = back; var tw := n.create_tween().set_loops(); tw.tween_interval(0.03); tw.tween_callback(n.queue_redraw); var Q: Array = REGALIA[B.bn]; var k: String = Q[0]; var N := 7; var gone := []; gone.resize(N); gone.fill(0.0); var last := [tm]
	n.material = Spark.make("text", Vector2.ZERO, 1, Color.WHITE).material
	var paint := func(): # a match cannot end inside a bracket
		var dt := clampf(tm - last[0], 0, 0.1); last[0] = tm; var left := ceili(clampf(d.hp / d.max, 0, 1) * N)
		for i in N:
			if i >= left: gone[i] = minf(1, gone[i] + dt * 1.3)
			var g: float = gone[i]; if g >= 1: continue
			var w := tm * (0.7 if k != "rock" else 0.45) + i * TAU / N; if Q[1] and (sin(w) < 0) != back: continue
			var al := minf(1, (1 - g) * 2.5); var c := Vector2(cos(w) * Q[1], sin(w) * Q[1] * 0.34 - Q[2] + 2 * sin(tm * 2 + i)) + Vector2(0, 95 * g * g)
			match k:
				"blade":
					var v := Vector2.from_angle(-PI / 2 + (i - (N - 1) / 2.0) * 0.36 + 0.02 * sin(tm * 1.7 + i)); c = Vector2(0, -34) + v * (40 + 1.5 * sin(tm * 2.2 + i * 1.3)) + Vector2(0, 95 * g * g); v = v.rotated(g * 2.6 * (1 if i % 2 else -1)); splinter(n, c, v, 17, 2.8, 0.7, Color("b8b2ac"), Color("5c5668"), al)
					var s := v.orthogonal() * 5.9; n.draw_line(c - v * 11.9 - s, c - v * 11.9 + s, Color(Color("b08a4a"), al), 2.6); n.draw_line(c - v * 11.9, c - v * 18.7, Color(Color("4a3a30"), al), 2.4)
				"ice": splinter(n, c, Vector2(cos(w) * 0.35, -1).normalized().rotated(g * 2.6), 7.5, 2.4, 0.5, Color("eafaff"), Color("58a8e8"), al)
				"rock": # lumps with a light top
					var R := 5.0 + 2.4 * fmod(i * 0.618, 1.0); var P := PackedVector2Array(); var T := PackedVector2Array(); var tilt := i * 1.9 + tm * 0.25 + g * 4
					for q in 7: var v := Vector2.from_angle(tilt + q * TAU / 7) * R * (0.82 + 0.3 * fmod((q * 3 + i) * 0.618, 1.0)); P.append(c + v); T.append(c + v * 0.62 + Vector2(-1.2, -1.8))
					var tx := Ui.t("rock"); var uv := func(L: PackedVector2Array) -> PackedVector2Array: return Ui.inside(tx, PackedVector2Array(Array(L).map(func(v): return Vector2(0.5, 0.5) + (v - c).rotated(-tilt) / R * 0.42)))
					n.draw_colored_polygon(P, Color(Color("565f78"), al), uv.call(P), Ui.page); n.draw_colored_polygon(T, Color(Color("c2cbe0"), al), uv.call(T), Ui.page)
				"skull":
					var m := Color(Color("8e8568"), al); n.draw_circle(c, 3.9, m, true, -1, true); n.draw_circle(c + Vector2(-0.8, -1.1), 2.5, Color(Color("b8ae8c"), al), true, -1, true); n.draw_rect(Rect2(c + Vector2(-1.9, 2.2), Vector2(3.8, 3.0)), m)
					for q in [-1, 1]: n.draw_circle(c + Vector2(q * 1.5, 0.7), 0.95, Color(0.08, 0.09, 0.04, al), true, -1, true)
				_: ember(n, c, i, k == "fire", al)
	n.draw.connect(paint); return n
func halo(n: Node2D, c: Vector2, r: float, k: Color) -> void:
	n.draw_texture_rect(Ui.t("light"), Rect2(c - Vector2(r, r), Vector2(r, r) * 2), false, k)
func ember(n: Node2D, c: Vector2, i: int, hot: bool, al: float) -> void: # a drop of acid or a spark with its trail
	var C := Color("ff7a28") if hot else Color("8ee83a")
	if not hot: # it drips
		var f := fmod(tm * 0.9 + i * 0.37, 1.0); n.draw_circle(c + Vector2(0, 4 + 46 * f * f), 1.5, Color(C, al * (1 - f)), true, -1, true); halo(n, c, 11, Color(C, al * 0.5))
	else: halo(n, c, 15, Color(C, al * 0.55))
	for q in 5: n.draw_circle(c + Vector2(sin(tm * 6 + i + q) * q * 0.5, (-2.9 if hot else -1.9) * q), 2.9 - q * 0.52, Color(C.lerp(Color.WHITE, 0.4 if q == 0 else 0.0), al * (0.9 - q * 0.16)), true, -1, true)
func splinter(n: Node2D, c: Vector2, v: Vector2, L: float, wide: float, tail: float, A: Color, Z: Color, al: float) -> void: # a long piece with a light and a dark side
	var s := v.orthogonal() * wide; var e := c - v * L * (0.9 if tail < 0.7 else 0.7)
	n.draw_colored_polygon(PackedVector2Array([c + v * L, c + v * L * 0.55 + s, c - v * L * tail + s * 0.8, e]), Color(Z, al)); n.draw_colored_polygon(PackedVector2Array([c + v * L, c + v * L * 0.55 - s, c - v * L * tail - s * 0.8, e]), Color(A, al))

func egg(at: Vector2, sc: float, turn: float) -> Node2D: # of glass; something moves in it
	var n := Node2D.new(); n.material = Spark.unshaded; n.position = at; n.scale = Vector2(sc, sc); var tw := n.create_tween().set_loops(); tw.tween_interval(0.06); tw.tween_callback(n.queue_redraw)
	n.draw.connect(func():
		var P := PackedVector2Array(); for i in 24: var v := Vector2.from_angle(i * TAU / 24); P.append(Vector2(v.x * (11 - 2.0 * maxf(0, -v.y)), v.y * 15 - 13))
		n.draw_circle(Vector2(0, 1), 10, Color(0, 0, 0, 0.3), true, -1, true); n.draw_colored_polygon(P, Color(0.85, 0.42, 0.72, 0.42)); var L := PackedVector2Array()
		for i in 9: var u := i / 8.0; L.append(Vector2(sin(u * 5 + tm * 2.2 + turn) * 4.6 * sin(u * PI), -23 + u * 19))
		n.draw_polyline(L, Color(0.32, 0.06, 0.24, 0.9), 3.4, true); n.draw_circle(L[0], 2.6, Color(1, 0.75, 0.9, 0.6 + 0.4 * sin(tm * 3 + turn)), true, -1, true)
		P.append(P[0]); n.draw_polyline(P, Color(1, 0.75, 0.92, 0.75), 1.4, true); n.draw_arc(Vector2(-3, -16), 6, PI * 1.02, PI * 1.45, 8, Color(1, 1, 1, 0.8), 2, true))
	return n

func saw(ok: bool) -> void: # a blade out of the wall: it passes in front of them, or right through
	var n := Node2D.new(); n.material = Spark.make("text", Vector2.ZERO, 1, Color.WHITE).material; var mid := ActorSprite.iso(Vector2(3.0, 0.2 - goal)) + (Vector2(50, -70) if ok else Vector2.ZERO); var way_s := Vector2(-300, -150) if ok else Vector2(300, -150)
	n.position = mid + way_s; top.add_child(n); var c := Color("dfe8ff") if ok else Color("ff9a8a"); var tw := n.create_tween(); tw.tween_property(n, "position", mid - way_s, 0.75); tw.parallel().tween_method(func(_v): n.queue_redraw(), 0.0, 1.0, 0.75); tw.tween_callback(n.queue_free)
	n.draw.connect(func():
		for t_s in 5: n.draw_set_transform(way_s.normalized() * t_s * 13, 0, Vector2(1, 0.62)); n.draw_circle(Vector2.ZERO, 30 - t_s * 4, Color(c, 0.10), true, -1, true)
		n.draw_set_transform(Vector2(0, 14), 0, Vector2(1, 0.4)); n.draw_circle(Vector2.ZERO, 26, Color(0, 0, 0, 0.35), true, -1, true); n.draw_set_transform(Vector2(0, -10), 0, Vector2(1, 0.62))
		var P := PackedVector2Array(); for i in 24: P.append(Vector2.from_angle(tm * 22 + i * TAU / 24) * (32.0 if i % 2 else 22.0))
		n.draw_colored_polygon(P, Color("8a93a8")); P.append(P[0]); n.draw_polyline(P, c, 2.2, true); n.draw_circle(Vector2.ZERO, 14, Color("4a5066"), true, -1, true); n.draw_circle(Vector2.ZERO, 5, c, true, -1, true))
	for i in 3: later(0.2 + i * 0.12, func(): spray(n.position if is_instance_valid(n) else mid, Color("ffd080"), 5, 1.3))
	if not ok: later(0.36, func(): thump(2, Vector2(-0.9, 0.45)); for q in heroes.values(): spray(q.position - Vector2(0, 26), Color("ff6a4a"), 9, 1.5); spark("ring", q.position, 0.35, Color("ff6a4a"), 1.2))

func shackle(d: Dictionary, a: ActorSprite, h: ActorSprite) -> Node2D: # links of light from him to the one he feeds on
	var n := Node2D.new(); n.material = Spark.make("text", Vector2.ZERO, 1, Color.WHITE).material; var born := tm; var c := OMEN[7]
	var tw := n.create_tween().set_loops(); tw.tween_interval(0.03); tw.tween_callback(n.queue_redraw)
	n.draw.connect(func():
		if d.chain < 0 or d.hp <= 0 or not is_instance_valid(a) or not is_instance_valid(h): n.queue_free(); return
		var p := h.position - Vector2(0, 26); var q := a.position - Vector2(0, 44); var up := minf(1, (tm - born) * 4); var left: float = d.chain_v / d.chain_max; var N := int(p.distance_to(q) / 9); var dir := (q - p).normalized(); var side := dir.orthogonal()
		for i in N:
			var k := (i + fmod(tm * 3, 1.0)) / N; if k > up: break
			var at := q.lerp(p, 1 - k) + Vector2(0, sin(k * PI) * 16) + side * sin(tm * 30 + i) * (1 - left) * 2.5; var wide := 4.2 if i % 2 else 1.6
			var P := PackedVector2Array(); for j in 9: var g := j * TAU / 8; P.append(at + dir * cos(g) * 6.0 + side * sin(g) * wide)
			n.draw_polyline(P, Color(0.1, 0.04, 0.2, 0.8), 4.0, true); n.draw_polyline(P, c.lerp(Color.WHITE, 0.35 + 0.3 * sin(tm * 9 - k * 14)), 2.0, true)
		for i in 3: n.draw_arc(p + Vector2(0, -8 + i * 9), 11, 0.2, PI - 0.2, 10, Color(c.lerp(Color.WHITE, 0.3), 0.95), 2.4, true))
	return n

func side_step(n: Node2D, half: float) -> float: # how far a name has to move to stay in the picture
	var a := n.get_parent() as Node2D; if a == null: return 0.0
	var k := a.scale.x * zoom; var x := seen(a.position).x; var m := half * k + 6; return (clampf(x, m, maxf(m, center.x * 2 - m)) - x) / k
func crest(d: Dictionary) -> Node2D: # name and light of a champion
	var n := Node2D.new(); n.material = Spark.make("text", Vector2.ZERO, 1, Color.WHITE).material; var c: Color = Core.TRAITS[d.elite][2]; var g := glow(Vector2(0, -4), Color(c, 0.55), 0.3); g.scale.y = 0.14; g.show_behind_parent = true; g.z_index = -1; n.add_child(g)
	n.draw.connect(func():
		if d.hp <= 0: g.hide(); return
		if d.has("rival"): return # his name stands at the top
		var a := n.get_parent() as Node2D; var al := clampf((seen(a.position).y - 66 * a.scale.y * zoom - 130) / 30, 0, 1) if a else 1.0 # never behind the buttons above
		if al <= 0: return
		var tx := Db.t(Core.TRAITS[d.elite][0]); var w := Db.font_title.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x; n.draw_set_transform(Vector2(-w * 0.3 + side_step(n, w * 0.3), -66), 0, Vector2(0.6, 0.6))
		n.draw_string_outline(Db.font_title, Vector2.ZERO, tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color(0, 0, 0, 0.85 * al)); n.draw_string(Db.font_title, Vector2.ZERO, tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(c, al)))
	var tw := n.create_tween().set_loops(); tw.tween_interval(0.1); tw.tween_callback(n.queue_redraw); return n

## A touch on the fight: the foe nearest to the finger becomes the target of all.
func touch(p: Vector2) -> bool:
	var b := -1; var near := 46.0 * zoom; var own: Vector2 = lure[0].position - Vector2(0, 16) if lure and is_instance_valid(lure[0]) else Vector2.INF; var off := seen(own).distance_to(p) if own != Vector2.INF else INF; var hot := seen(pyre[3] - Vector2(0, 14)).distance_to(p) if pyre and is_instance_valid(pyre[0]) else INF
	for i in foes.size():
		var a := foe_at(i); if a == null: continue
		var d := (seen(a.position - Vector2(0, 20 * a.scale.y)) - p).length() / a.scale.x
		if d < near: near = d; b = i
	if not Core.find.is_empty() and off < 50.0 * zoom and off <= minf(near, hot): Core.take_find(true); return true
	if hot < 50.0 * zoom and hot <= near and Core.embers: tip(); return true
	if b < 0: return false
	if b == 0 and Core.foes and Core.foes[0].ward > 0:
		if Core.tap_ward(): var a := foe_at(0); thump(1, Vector2(0.6, -0.3)); snd("shield", -3, a.position); spray(a.position - Vector2(0, 44), OMEN[Core.biome()], 8, 1.4); juice.get_parent().game.buzz(20)
		return true
	if b == 0 and Core.foes and Core.foes[0].chain >= 0:
		if Core.tap_chain(): var a := foe_at(0); thump(1, Vector2(0.6, -0.3)); snd("kette", -3, a.position); spray(a.position - Vector2(0, 44), OMEN[7], 8, 1.4); juice.get_parent().game.buzz(20)
		return true
	if b == 0 and Core.tap_rival(): var q := foe_at(0); thump(1, Vector2(0.6, -0.3)); snd("armour", -4, q.position); spray(q.position - Vector2(0, 44), Color("9fdcff"), 7, 1.4); juice.get_parent().game.buzz(15); return true
	Core.aim(b); Snd.play("toggle", -5); spark("ring", foes[b].position, 0.35, Color("ffe27a"), 1.6); return true

func draw_sign() -> void: # what the sign of these floors does to those who stand there
	var o := Core.omen(); if not o in ["reihe", "blut"] or scene >= 0 or goal - way > 0.3: return
	var L: Array = foes.filter(func(a): return is_instance_valid(a) and not a.has_meta("dead") and a.get_meta("foe").hp > 0 and not a.get_meta("foe").boss)
	if o == "reihe": # a band of light holds them together until only two are left
		if L.size() < 3: return
		var mid := Vector2.ZERO; for a in L: mid += a.position / L.size()
		L.sort_custom(func(a, b): return (a.position - mid).angle() < (b.position - mid).angle())
		var c := Color(0.62, 0.8, 1.0, 0.34 + 0.14 * sin(tm * 3))
		for i in L.size():
			var p: Vector2 = L[i].position; var q: Vector2 = L[(i + 1) % L.size()].position; mark_node.draw_line(p, q, Color(c, c.a * 0.28), 9, true); mark_node.draw_line(p, q, c, 2.2, true)
			var run := fmod(tm * 0.7 + i * 0.37, 1.0); mark_node.draw_circle(p.lerp(q, run), 3.0, Color(0.9, 0.97, 1.0, 0.9))
		for a in L: oval(a.position, 0.42 * a.scale.x, c, 1.8)
	else: # one ring more for each who has fallen
		var gone := mini(4, Core.foes.filter(func(f): return f.hp <= 0).size())
		for a in L: for i in gone: oval(a.position, (0.5 + 0.17 * i) * a.scale.x, Color(1.0, 0.2, 0.14, 0.55 + 0.35 * sin(tm * 5 - i)), 2.4)
func oval(at: Vector2, r: float, c: Color, w: float) -> void:
	var p := PackedVector2Array(); for i in 25: p.append(at + ActorSprite.iso(Vector2.from_angle(i * TAU / 24)) * r)
	mark_node.draw_polyline(p, c, w, true)
static var puffy: GradientTexture2D
static func soft_puff() -> GradientTexture2D: # fades to nothing before its edge
	if puffy: return puffy
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0, 0.35, 0.65, 0.97]); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.62), Color(1, 1, 1, 0.2), Color(1, 1, 1, 0)])
	puffy = GradientTexture2D.new(); puffy.width = 128; puffy.height = 128; puffy.fill = GradientTexture2D.FILL_RADIAL; puffy.fill_from = Vector2(0.5, 0.5); puffy.fill_to = Vector2(1, 0.5); puffy.gradient = g; return puffy
var haze: CPUParticles2D
func mist() -> void: # grave mist creeps over the ground, in front of their feet
	var want: bool = Core.omen() == "dunst" and not Core.opts.eco and not tight
	if want == (haze != null): return
	if haze: var old := haze; haze = null; old.emitting = false; var tw := old.create_tween(); tw.tween_property(old, "modulate:a", 0.0, 1.5); tw.tween_callback(old.queue_free); return
	haze = CPUParticles2D.new(); haze.material = Spark.unshaded; haze.texture = soft_puff(); haze.amount = 11; haze.lifetime = 9.0; haze.preprocess = 9.0; haze.z_index = 19; haze.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; haze.emission_rect_extents = Vector2(260, 120)
	haze.direction = Vector2(1, 0.12); haze.spread = 12; haze.gravity = Vector2.ZERO; haze.initial_velocity_min = 5; haze.initial_velocity_max = 13; haze.scale_amount_min = 1.2; haze.scale_amount_max = 2.3; haze.color = Color(0.72, 0.86, 0.78, 0.34)
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0, 0.25, 0.75, 1]); g.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]); haze.color_ramp = g; add_child(haze)

func draw_mark() -> void: # turning brackets under the chosen foe
	draw_sign()
	var a := foe_at(Core.focus); if a == null or scene >= 0: return
	for k in 4:
		var p := PackedVector2Array(); for i in 7: p.append(a.position + ActorSprite.iso(Vector2.from_angle(tm * 1.6 + k * TAU / 4 + i * 0.13)) * (0.85 + 0.05 * sin(tm * 6)) * a.scale.x)
		mark_node.draw_polyline(p, Color("ffe27a"), 2.6, true)

func bury() -> void: # whoever lies there crumbles while the party walks on
	for a in ents.get_children():
		if not a is ActorSprite or not a.has_meta("dead") or a.has_meta("ash") or a.get_meta("foe").boss: continue
		a.set_meta("ash", true); var tw: Tween = a.create_tween(); tw.tween_interval(randf_range(0.0, 0.35)); tw.tween_property(a, "modulate", Color(1.9, 1.3, 0.8), 0.15); tw.tween_property(a, "modulate", Color(0.5, 0.25, 0.12, 0), 0.55); tw.tween_callback(a.queue_free)
		if not (Core.opts.eco or tight): spark("motes", a.position, 0.9, Color("ffb468"), 1.1)

func clear_foes() -> void:
	hush_omen()
	for a in foes: if is_instance_valid(a) and not a.has_meta("dead"): spark("motes", a.position, 0.6, Color("c69bff"), 1.6); a.queue_free()
	foes = []

## Weight. 1 = a good blow, 2 = a heavy one, 3 = the ground shakes. `to` is where it pushes, on the screen.
func shatter(w: int) -> void: # what is made of wood near a heavy blow does not survive it
	frail = frail.filter(func(q): return is_instance_valid(q[0]) and not q[0].is_queued_for_deletion())
	var all := frail.duplicate(); var many := 1 if w == 2 else 4
	for q in all:
		var p := seen(q[0].position); if many == 0 or p.x < 0 or p.x > center.x * 2 or p.y < 60 or p.y > center.y * 2: continue
		many -= 1; frail.erase(q); var a: Array = Db.tiles[B.t][str(q[1])]; var n: Sprite2D = q[0]; n.region_rect = Rect2(a[0], a[1], a[2], a[3]); n.offset = Vector2(-a[4], -a[5])
		spray(n.position - Vector2(0, 14), Color("c89058"), 12, 1.6); spark("smoke", n.position, 0.7, Color("b8a080"), 0.9); snd("holz", -7, n.position)

func fly() -> void: # bats start up and cross the picture
	var b := Node2D.new(); b.material = Spark.unshaded; b.z_index = 21; add_child(b); var from := Vector2(-60, randf_range(60, 200)); var to := Vector2(center.x * 2 + 80, randf_range(-60, 60)); if randf() < 0.5: from.x = center.x * 2 + 60; to.x = -80
	if B.t in ["dungeon", "cave"]: for i in 7: later(0.3 + i * 0.27, func(): Snd.play("bat", -17 + 2 * sin(i * 0.5), 0.5))
	var l := [0.0]; var own := range(6).map(func(i): return [Vector2(randf_range(-70, 70), randf_range(-34, 34)), randf() * 9, randf_range(0.7, 1.15)])
	b.draw.connect(func():
		var k: float = l[0]; var at := (from.lerp(to, k) + Vector2(0, sin(k * PI) * 70) - position) / zoom
		for q in own:
			var p: Vector2 = at + q[0] + Vector2(sin(tm * 3 + q[1]) * 9, cos(tm * 4 + q[1]) * 6); var f := sin(tm * 22 + q[1]) * 6.0; var z: float = q[2]
			b.draw_colored_polygon(PackedVector2Array([p + Vector2(-11, -f) * z, p + Vector2(-5, -2 - f * 0.4) * z, p + Vector2(0, 1) * z, p + Vector2(5, -2 - f * 0.4) * z, p + Vector2(11, -f) * z, p + Vector2(5, 2) * z, p + Vector2(0, 5) * z, p + Vector2(-5, 2) * z]), Color(0.03, 0.02, 0.05, 0.92)))
	var tw := b.create_tween(); tw.tween_method(func(v: float): l[0] = v; b.queue_redraw(), 0.0, 1.0, 2.6); tw.tween_callback(b.queue_free)

func thump(w: int, to := Vector2(0.9, -0.45)) -> void:
	if w == 1 and rest > 0: return
	rest = 0.45 if w == 1 else 0.6; shake = maxf(shake, [0, 3, 8, 17][w]); hold = maxf(hold, [0.0, 0.045, 0.085, 0.15][w])
	cam_v += to * [0, 130, 300, 560][w]; near_v += [0.0, 0.12, 0.42, 0.9][w]
	if w > 1 and frail: shatter(w)
	if w > 1: Snd.play("wucht" if w == 3 else "schlag", 2 if w == 3 else -3)
	if w > 1 and buzz.is_valid() and buzzed <= 0: buzz.call(35 if w == 2 else 90); buzzed = 0.5

## How fast the world may go: it stands still in a blow and is slow after a great kill.
func tempo(dt: float) -> float:
	rest -= dt; buzzed -= dt; drag = maxf(0, drag - dt)
	if hold > 0: hold -= dt; return 0.04
	return lerpf(1.0, 0.28, clampf(drag * 2.2, 0, 1))

## A blow shows when the weapon arrives, and what follows waits for it.
const LAG := 0.2
var late: Array = [] # [when, event]
func show_event(e: Dictionary) -> void:
	var blow: bool = e.k in ["hit", "react", "hurt", "fall", "boom"]; var end: float = late[-1][0] if late else 0.0
	if blow and late.all(func(q): return not q[1].k in ["wave", "meet"]): late.append([maxf(tm + LAG, end), e])
	elif late and (blow or e.k in ["wave", "meet", "party", "join", "adds", "flee", "rise"]): late.append([end + {wave = 0.45, meet = 1.0}.get(e.k, 0.0), e]) # first the last blow, then what comes next
	else: show_now(e)

func later(s: float, f: Callable) -> void:
	var tw := create_tween(); tw.tween_interval(s); tw.tween_callback(f)

func show_now(e: Dictionary) -> void:
	match e.k:
		"wave":
			if Core.lab: behind = Core.lab.get("room", "tuer") # a wave from outside may still be on its way in
			step_on(); bury(); clear_foes(); scenery(); line_up(); place_foes(); hide_find(); pick_fire(); var old := stand; stand = []
			later(3.5, func(): for q in old: if is_instance_valid(q): q.queue_free())
		"rune":
			var at := foe_at(e.i)
			if at and heroes.has(e.h) and not (Core.opts.eco or tight): for r in e.n: var c: Color = Core.RUNES[r][3]; var own: bool = r in ["wucht", "hast", "hall", "blut", "wall"]; spark("ring" if own else "flare", heroes[e.h].position if own else at.position - Vector2(0, 22), 0.4, c, 1.1 if own else 1.7); spray((heroes[e.h] if own else at).position - Vector2(0, 16), c, 5, 0.9)
			if at and "gabel" in e.n: for i in foes.size(): var q := foe_at(i); if q and q != at: streak(at.position - Vector2(0, 20), q.position - Vector2(0, 20), Core.RUNES.gabel[3])
		"found": lift_find(e)
		"heir": heirloom(e.h, foe_at(e.i))
		"meet": goal += 5.0; bury(); clear_foes(); scenery(); line_up(); come_upon(e.m)
		"hour": clear_foes(); scenery(); line_up(); for q in heroes.values(): spark("ring", q.position, 0.7, Color("ffcf80"), 1.6)
		"lab": behind = "tuer"; step_on(); clear_foes(); scenery(); line_up()
		"room": if e.n in ["falle", "altar"]: behind = e.n; step_on(); clear_foes(); scenery(); line_up()
		"blade": saw(e.ok)
		"pact":
			darken(Color(0.9, 0.35, 0.35), 1.6); shake = 9; Snd.play("zorn", -2)
			for q in heroes.values(): pillar(q.position, Color("ff4a3a")); spray(q.position - Vector2(0, 26), Color("ff3a2a"), 10, 1.4)
		"embers":
			for i in 3: later(i * 0.3, func(): Snd.play("hammer", 0); for q in heroes.values(): spray(q.position - Vector2(0, 22), Color("ffa040"), 8, 1.6))
			for q in heroes.values(): pillar(q.position, Color("ffa050"))
		"blessed": for q in heroes.values(): pillar(q.position, Color("ffdf9a"))
		"fate": answer(e.m, e.i)
		"way":
			if stand.size() > 4 and is_instance_valid(stand[e.i * 4]): var p: Vector2 = stand[e.i * 4].position; var c := Color("ff5a2a") if e.i else Color("6ab8ff"); spark("beam", p, 0.8, Color(c, 0.6), 1.3); spark("ring", p, 0.7, c, 3.0); spray(p - Vector2(0, 20), c, 22, 2.0); Snd.play("burn"); shake = 6 if e.i else 0
		"party", "join": line_up()
		"adds":
			var n := foes.size(); place_foes(n)
			for a in foes.slice(n): var p: Vector2 = a.position; spark("beam", p, 0.7, OMEN[2], 1.4); spark("scorch", p, 1.6, OMEN[2], 1.1); spark("smoke", p, 0.9, Color("d8c8b8"), 1.2); a.hop(220)
		"atk": act(e.h, "", e.i)
		"skill": skill(e)
		"foe": foe_strikes(e)
		"care": # a staff mends another one
			var a := foe_at(e.i); var b := foe_at(e.j)
			if a and b: a.play("cast" if a.ref.has("cast") else "swing", 1.2, true); streak(a.position - Vector2(0, 40), b.position - Vector2(0, 26), Color("7dff9a")); spark("motes", b.position - Vector2(0, 8), 0.8, Color("7dff9a"), 1.1); spark("ring", b.position, 0.4, Color("7dff9a"), 1.0); snd("heilung", -4, a.position)
		"risen":
			var a := foe_at(e.i)
			if a: a.sq = 0.4; a.sq_v = -6.0; a.hop(150); spark("smoke", a.position, 0.9, Color("9ab87a"), 1.4); spark("ring", a.position, 0.5, Color("a8d070"), 1.3); number(a.position - Vector2(0, 62), "Steht wieder auf!", Color("b8e08a"), false); Snd.play("erwachen", -3)
		"burst":
			if e.i >= 0 and e.i < foes.size() and is_instance_valid(foes[e.i]):
				var a: ActorSprite = foes[e.i]; var c := Color("ff8a3a") if "fire" in a.layers.body else (Color("9fdcff") if "ice" in a.layers.body else Color("b4f04a"))
				spark("cloud", a.position, 0.9, c, 1.2); spark("scorch", a.position, 1.6, c, 0.9); spray(a.position - Vector2(0, 10), c, 14, 1.5); snd("boom", -4, a.position)
		"sweep": # swoops over all of them
			var a := foe_at(e.i)
			if a:
				var c := Color("ff7a2a") if "fire" in a.layers.body else (Color("7fc8ff") if "water" in a.layers.body else Color("c9b0ff")); var us := ActorSprite.iso(Vector2(3.0, 0.2 - goal)); a.play("swing", 1.0, true); a.hop(170)
				var s := Spark.make("jet", a.position - Vector2(0, 40), 0.6, c); s.pts = [us - Vector2(0, 14) - s.position]; s.r = 0.62; top.add_child(s); Snd.play("schwinge", -2)
		"hit":
			var a := foe_at(e.i)
			if a == null: return
			var part := clampf(e.v / a.get_meta("foe").max * (4.0 if a.get_meta("foe").boss else 1.0), 0, 1) # how much of him it took
			a.struck((0.75 if e.crit else 0.3) * (0.4 if a.get_meta("foe").boss else 1.0) + part); if e.v > 0: a.knock(Vector2(0.9, -0.45), (0.35 if a.get_meta("foe").boss else 1.0) * ((1.7 if e.crit else 0.8) + part))
			if e.v > 0: hit_fx(a, e); snd("crit" if e.crit else BITE.get(e.el, "slash"), (-5.0 if e.crit else -11.0) + 4 * part, a.position)
			if e.v > 0 and not e.dead and randf() < 0.3 + part: voice(a, "hit", -11 + 4 * part)
			if e.v > 0 and top.get_child_count() < 34: number(a.position + Vector2(randf_range(-18, 18), -56 * a.scale.y), Core.short(e.v), Color("ffd84a") if e.crit else Core.EL[e.el], e.crit, 0.9 + 0.55 * part)
			if e.v > 0 and (e.crit or part > 0.3): thump(2 if part > 0.45 and (e.crit or a.get_meta("foe").elite != "" or a.get_meta("foe").boss) else 1)
			if e.dead:
				if a.get_meta("foe").boss: hush_omen()
				elif foes.all(func(q): return not is_instance_valid(q) or q == a or q.has_meta("dead")): last_blow(a) # the last one of them
				a.set_meta("dead", true); a.set_meta("slide", Vector2(0.3, -2.6) * (1.6 if e.crit else 0.8) * (0.3 if a.get_meta("foe").boss else 1.0)); a.hop(230.0 if e.crit else 140.0)
				a.tint = Color.WHITE; for n in a.get_children(): if n is Node2D: n.hide()
				a.play("critdie" if e.crit and a.ref.has("critdie") else "die", 1.2, true); voice(a, "die"); var big: bool = a.get_meta("foe").boss
				if big: go_down(a)
				else: spoils(a)
				a.landed = func(): spark("smoke", a.position, 0.9, Color("d8c8b8"), a.scale.x * (2.2 if big else 1.0)); snd("wucht" if big else "fall", 1 if big else -10, a.position); if big: thump(3, Vector2(0, 1))
			elif a.anim == "stance" and a.ref.has("hit") and not a.get_meta("foe").boss: a.play("hit", 1.4, true)
		"boom":
			if e.i >= 0 and e.i < foes.size() and is_instance_valid(foes[e.i]): var p: Vector2 = foes[e.i].position; fx("blast", p, 1.0); spark("ring", p, 0.4, Color("ff9a4a"), 2.2); spray(p - Vector2(0, 20), Color("ffb060"), 12, 1.6); thump(1); snd("boom", -5, p)
		"react":
			var a := foe_at(e.i)
			if a:
				var fresh: bool = tm - react_t > 0.35; if fresh: react_t = tm; number(a.position - Vector2(0, 84), e.n, MEET[e.n], true)
				meeting(e.n, a, fresh)
		"hurt":
			if not heroes.has(e.h): return
			var part := clampf(e.v / life_of(e.h), 0, 1); var a: ActorSprite = heroes[e.h]; a.struck(0.25 + 2 * part); a.knock(Vector2(-0.9, 0.45), 0.6 + 2 * part); wound(a, e.h, part)
			if a.anim == "stance": # behind the shield, or it goes through them
				if Core.team.any(func(q): return q.h == e.h and q.wall > 0): a.play("block", 0.16, true)
				elif part > 0.08: a.play("hit", 0.55, true)
			if part > 0.16: thump(2 if part > 0.32 else 1, Vector2(-0.9, 0.45)); juice.get_parent().pain = maxf(juice.get_parent().pain, minf(1, part * 2.4))
			if part > 0.04: snd("armour", -13 + 14 * minf(0.6, part), a.position)
			if part > 0.16 and e.h in [0, 2] and randf() < 0.4: snd("male_hit", -8, a.position)
			if part > 0.16 or randf() < 0.5: number(a.position - Vector2(randf_range(-10, 10), 58), Core.short(e.v), Color("ff7a6a"), part > 0.32, 0.9 + part)
		"heal": if heroes.has(e.h): number(heroes[e.h].position - Vector2(0, 62), "+" + Core.short(e.v), Color("8affa0"), false); spark("motes", heroes[e.h].position - Vector2(0, 10), 0.6, Color("8affa0"), 0.9)
		"rise": if heroes.has(e.h): heroes[e.h].play("stance"); spark("ring", heroes[e.h].position, 0.6, Color("ffe27a"), 2.0); Snd.play("heal")
		"fall": if heroes.has(e.h): heroes[e.h].play("die", 1.0, true); heroes[e.h].hop(110); thump(2, Vector2(-0.5, 0.8)); juice.get_parent().pain = 1.0; snd("male_die" if e.h in [0, 2] else "fall", -2, heroes[e.h].position)
		"froz": if heroes.has(e.h): spark("ring", heroes[e.h].position, 0.6, Color("7fd4ff"), 1.4); Snd.play("freeze")
		"windup": omen()
		"sig": menace(e.b)
		"sigbrk":
			hush_omen(); var a := foe_at(0)
			if a: number(a.position - Vector2(0, 60), "Unterbrochen!", Color("9fe4ff"), true); spark("ring", a.position, 0.5, Color("7fd4ff"), 3.0); spark("flare", a.position - Vector2(0, 40), 0.35, Color("dff4ff"), 2.4); spray(a.position - Vector2(0, 40), Color("bfeaff"), 24, 2.2); a.knock(Vector2(0.9, -0.45), 2.0); thump(3, Vector2(0.9, -0.45)); hold = 0.1; Snd.play("timestop", -4); Snd.play("platzen", -2)
		"sighit": menaced(e.b)
		"stolen": # a clock hand of light runs from the hero to the thief
			var th := foe_at(e.i); if th and heroes.has(e.h): streak(heroes[e.h].position - Vector2(0, 26), th.position - Vector2(0, 26), Core.TRAITS.zeit[2]); spark("ring", heroes[e.h].position, 0.5, Core.TRAITS.zeit[2], 0.9)
		"mirror": # what they throw comes back
			var a := foe_at(e.i)
			if a and heroes.has(e.h): streak(a.position - Vector2(0, 30), heroes[e.h].position - Vector2(0, 26), Color("7af0e0")); spark("ring", a.position - Vector2(0, 24), 0.35, Color("7af0e0"), 1.0); spark("flare", heroes[e.h].position - Vector2(0, 26), 0.3, Color("7af0e0"), 1.2); snd("shield", -8, heroes[e.h].position)
		"oath":
			var a := foe_at(e.i)
			if a: a.hop(60); spark("ring", a.position, 0.5, Color("ff3a2a"), 1.7); if a == foe_at(Core.front()): snd("zorn", -13, a.position)
		"rage":
			var a := foe_at(e.i)
			if a: a.hop(200); spark("ring", a.position, 0.6, Color("ff5a3a"), 2.6); spark("beam", a.position, 0.6, Color("ff5a3a"), 1.4); worn(a, "rays", 1.6, Color("ff5a3a"), 1.3); number(a.position - Vector2(0, 96), "Tobt!", Color("ff8a6a"), true); thump(1); voice(a, "war", -2); Snd.play("zorn", -6)
		"alone": # the last of his helpers is gone
			var a := foe_at(0)
			if a: number(a.position - Vector2(0, 50), "Ohne Rudel!", Color("ffd24a"), true); spark("ring", a.position, 0.6, Color("ffd24a"), 2.6); worn(a, "swirl", 1.0, Color("ffd24a"), 1.6); shake = 6; Snd.play("shield")
		"wrath": # below half his life he changes
			hush_omen(); var a := foe_at(0); var c := OMEN[Core.wrath_no()]
			if a:
				a.play("cast" if a.ref.has("cast") else "swing", 0.7, true); a.sq_v -= 9.0; a.hop(200); thump(3, Vector2(0, -1)); darken(c.lerp(Color(0.5, 0.5, 0.6), 0.6), 1.6); Snd.play("zorn"); Snd.duck(1.4)
				for i in 3: var r := 2.4 + i * 1.5; later(i * 0.11, func(): if is_instance_valid(a): spark("ring", a.position, 0.7, c, r))
				spark("scorch", a.position, 2.6, c, 2.4); spray(a.position - Vector2(0, 40), c, 26, 2.4); worn(a, "rays", 1.6, c, 2.2)
				var f := flame(Vector2.ZERO, 2.0 / a.scale.y, c); f.show_behind_parent = true; f.modulate.a = 0.55; a.add_child(f) # it stays on him until the end
		"break":
			hush_omen(); var a := foe_at(0)
			if a:
				number(a.position - Vector2(0, 60), "Unterbrochen!", Color("9fe4ff"), true); spark("ring", a.position, 0.5, Color("7fd4ff"), 3.0); spray(a.position - Vector2(0, 40), Color("bfeaff"), 18, 2.0); spray(a.position - Vector2(0, 40), OMEN[Core.biome()], 10, 1.4)
				a.knock(Vector2(0.9, -0.45), 1.8); thump(2); Snd.play("timestop", -4)
		"move": unleash(e)
		"crowd":
			later(0.5, func():
				if e.n == "koloss":
					var a := foe_at(0); if a and a.get_meta("foe").worth > 2: a.hop(240); thump(2, Vector2(0, 1)); Snd.play("quake", -5); voice(a, "war", -2); spark("ring", a.position, 0.6, Color("ffcf9a"), 3.0); spark("smoke", a.position, 0.9, Color("c8b8a0"), 1.8)
				else: Snd.play("warcry", -4))
		"ward": var a := foe_at(e.i); if a and randf() < 0.5: spray(a.position - Vector2(randf_range(-20, 20), randf_range(20, 70)), Color("ffe9c0"), 3, 0.9)
		"bulwark":
			hush_omen(); var a := foe_at(0); var c := OMEN[Core.biome()]
			if a: a.play("cast" if a.ref.has("cast") else "swing", 0.5, true); thump(2, Vector2(0, -1)); Snd.play("shield", 2); Snd.play("zorn", -6); Snd.duck(1.0); darken(c.lerp(Color(0.4, 0.4, 0.5), 0.6), 1.4); spark("ring", a.position, 0.6, c, 4.0); a.add_child(dome(a.get_meta("foe"), c))
		"bond": unite(e)
		"chain":
			var a := foe_at(0); if a and heroes.has(e.h): top.add_child(shackle(a.get_meta("foe"), a, heroes[e.h])); spark("ring", heroes[e.h].position, 0.6, OMEN[7], 1.8); Snd.play("kette"); Snd.play("zorn", -8); shake = maxf(shake, 8)
		"unchain":
			if heroes.has(e.h):
				var p: Vector2 = heroes[e.h].position
				if e.broken: number(p - Vector2(0, 64), "Frei!", Color("e2d0ff"), true); spray(p - Vector2(0, 26), OMEN[7], 22, 2.2); spark("ring", p, 0.5, OMEN[7], 2.4); Snd.play("kette", 1); Snd.play("platzen", -5); thump(2); var a := foe_at(0); if a: a.knock(Vector2(0.9, -0.45), 1.4)
		"unward":
			var a := foe_at(0); var c := OMEN[Core.biome()]
			if a: number(a.position - Vector2(0, 60), "Bollwerk zerbrochen!", Color("ffd24a"), true); thump(3, Vector2(0.9, -0.45)); hold = 0.12; Snd.play("platzen", 2); Snd.play("timestop", -4); a.knock(Vector2(0.9, -0.45), 2.0); spray(a.position - Vector2(0, 44), c, 34, 2.8); spray(a.position - Vector2(0, 44), Color.WHITE, 14, 2.2); spark("ring", a.position, 0.5, Color("ffe9c0"), 4.4)
		"doom": # nobody broke it
			var a := foe_at(0); var c := OMEN[Core.biome()]; var us := ActorSprite.iso(Vector2(3.0, 0.2 - goal))
			if a: a.play("swing", 1.0, true); a.hop(260); spray(a.position - Vector2(0, 44), c, 26, 2.6)
			thump(3, Vector2(-0.9, 0.45)); shake = 24; darken(c.lerp(Color(1.2, 0.8, 0.7), 0.5), 1.2); Snd.play("quake", 2); fx("quake", us, 2.2); for i in 3: spark("ring", us, 0.6 + i * 0.15, c, 3.0 + i * 1.6)
			spark("scorch", us, 3.0, c, 3.4)
		"guard": if heroes.has(e.h): spark("ring", heroes[e.h].position, 0.9, Color("ffe2b0"), 1.8); Snd.play("shield")
		"rank": if heroes.has(e.h): number(heroes[e.h].position - Vector2(0, 92), Db.t("%s Rang %d") % [Db.t(Core.SKILLS[e.h][e.j][0]), Core.skill_rank(e.h, e.j)], Color("9fe4ff"), true)
		"clear":
			if not e.boss: return
			later(1.7, leave)
			for i in Core.party.size(): for j in 3: later(0.5 + i * 0.12 + j * 0.5, func(): if i < Core.party.size() and heroes.has(Core.party[i]): heroes[Core.party[i]].hop(170))
		"level": if heroes.has(e.h): heroes[e.h].hop(150); spark("ring", heroes[e.h].position, 0.7, Color("ffd24a"), 1.8); pillar(heroes[e.h].position, Color("ffd24a")); number(heroes[e.h].position - Vector2(0, 74), Db.t("Stufe %d") % Core.lvl[e.h], Color("ffe27a"), true)
		"flee":
			if e.i < foes.size() and is_instance_valid(foes[e.i]): var a: ActorSprite = foes[e.i]; number(a.position - Vector2(0, 60), "Entwischt!", Color("d8c8b8"), true); spark("smoke", a.position, 0.8, Color("d8c8b8"), 1.4); a.set_meta("dead", true); a.queue_free()
		"loot": drop(e.it)

## Every blow: a flash, sparks away from the attacker, and the struck one gives way.
func hit_fx(a: ActorSprite, e: Dictionary) -> void:
	if top.get_child_count() > 60: return
	var c: Color = Core.EL[e.el]; var at := a.position - Vector2(randf_range(-6, 6), 22 * a.scale.y)
	spark("flare", at, 0.2 if not e.crit else 0.3, c, 0.7 if not e.crit else 1.6)
	if not Core.opts.eco: spray(at, c, 12 if e.crit else 5, 1.4 if e.crit else 0.9)
	if e.el in ["stahl", "licht"] or e.crit or e.dead: chips(at, STUFF.get(a.layers.body.get_slice("_", 0), Color("c9b89a")), (9 if e.dead else 7) if e.crit or e.dead else 3, Vector2(0.9, -0.45), 22 * a.scale.y)
	if not a.get_meta("foe").boss and not e.dead and a.get_meta("step_t", 0.0) <= 0: a.set_meta("step", Vector2(0.05, -0.42) * (1.6 if e.crit else 1.0)); a.set_meta("step_t", 0.22)

## What comes off somebody who is struck: bone, scales, shell, never blood.
const STUFF := {skeleton = Color("e6dcc2"), zombie = Color("8d8a62"), goblin = Color("a5855a"), hobgoblin = Color("a5855a"), antlion = Color("b49a4e"), fire = Color("ff9a4a"), ice = Color("c4ecff"), wyvern = Color("c78f62"), minotaur = Color("9a7452")}
func chips(at: Vector2, c: Color, n: int, to: Vector2, high: float) -> void:
	if Core.opts.eco or tight: return
	var s := Spark.make("chips", at, 1.5 if n > 4 else 0.9, c); s.r = high
	for i in n: s.pts.append((to * randf_range(30, 120)).rotated(randf_range(-0.7, 0.7)) * Vector2(1, 0.7))
	top.add_child(s)

func spray(at: Vector2, c: Color, n: int, r: float) -> void:
	var s := Spark.make("spray", at, 0.42, c); s.r = r
	for i in n: s.pts.append(Vector2.from_angle(randf_range(-1.9, 0.5)) * randf_range(18, 58))
	top.add_child(s)

func pillar(at: Vector2, c: Color) -> void: # light that rises around somebody
	var g := glow(at - Vector2(0, 26), Color(c, 0.8), 0.3); g.scale = Vector2(0.22, 0.75); top.add_child(g); spark("motes", at - Vector2(0, 10), 0.8, c, 1.1)
	var tw := g.create_tween(); tw.set_parallel(); tw.tween_property(g, "scale", Vector2(0.05, 1.3), 0.6); tw.tween_property(g, "modulate:a", 0.0, 0.6); tw.chain().tween_callback(g.queue_free)

func seen(p: Vector2) -> Vector2: # from the world to the screen
	return position + p * scale.x

func go_down(a: ActorSprite) -> void: # the last blow against a guardian: the world holds its breath
	fall = FALL if Core.opts.scenes else REWARD + 0.6; prey = a; hold = 0.2; drag = 1.0 if Core.opts.scenes else 0.3; thump(3); darken(Color(0.42, 0.4, 0.5), 1.3); Snd.duck(1.4)
	spark("flare", a.position - Vector2(0, 30 * a.scale.y), 0.35, Color("fff4dc"), 3.0); spark("ring", a.position, 0.5, Color("fff4dc"), 3.4)

func to_ash(a: ActorSprite) -> void: # what is left of him glows once more and drifts away
	if not is_instance_valid(a): return
	snd("burn", -9, a.position)
	var c: Color = OMEN[Core.biome(maxi(1, Core.stage - 1))].lerp(Color("ffb45a"), 0.6); var tw := a.create_tween()
	tw.tween_property(a, "modulate", Color(2.6, 1.7, 1.0), 0.35); tw.tween_property(a, "modulate", Color(0.5, 0.22, 0.1, 0), 1.0); tw.tween_callback(a.queue_free)
	for i in 5: later(0.15 + i * 0.2, func(): if is_instance_valid(a): spark("motes", a.position + Vector2(randf_range(-34, 34), randf_range(-16, 6)), 1.2, c, 1.8))
	later(0.3, func(): if is_instance_valid(a): spark("smoke", a.position, 1.3, Color("b8a08c"), 2.0 * a.scale.x))

func spoils(a: ActorSprite) -> void:
	if juice == null: return
	var boss: bool = a.get_meta("foe").boss; var p := seen(a.position - Vector2(0, 16)); var y: float = juice.get_parent().inset.y
	juice.send(p, Vector2(31, y + 33), Juice.COIN, 14 if boss or a.get_meta("foe").flee > 0 else (6 if a.get_meta("foe").elite != "" else 2))
	if a.get_meta("foe").flee > 0 or a.get_meta("foe").elite != "": juice.burst(p, Color("ffd24a"), 26, 360); spark("ring", a.position, 0.6, Color("ffd24a"), 2.6); thump(2)
	if boss:
		juice.send(p, Vector2(30, y + 70), Juice.SHARD, 6); juice.burst(p, Color("ffb45a"), 50, 520); juice.rain(Color("ffc860"), 70); thump(3, Vector2(0, 1)); mood_t = minf(mood_t, 0.15)
		spark("ring", a.position, 0.9, Color("ffe2a0"), 5.0); pillar(a.position, Color("ffb45a")); later(0.7, to_ash.bind(a))

## Real flames: a few soft lights that rise and cool.
func flame(at: Vector2, sc: float, hot: Color = B.torch) -> CPUParticles2D:
	var p := CPUParticles2D.new(); p.texture = light_tex; p.material = Spark.additive; p.position = at; p.amount = 9 if Core.opts.eco else 20; p.lifetime = 0.75; p.preprocess = 1.0; p.local_coords = true
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = 5 * sc; p.direction = Vector2(0, -1); p.spread = 12; p.gravity = Vector2(0, -30) * sc; p.initial_velocity_min = 16 * sc; p.initial_velocity_max = 36 * sc
	p.scale_amount_min = 0.065 * sc; p.scale_amount_max = 0.11 * sc; var c := Curve.new(); c.add_point(Vector2(0, 0.6)); c.add_point(Vector2(0.25, 1)); c.add_point(Vector2(1, 0.1)); p.scale_amount_curve = c
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0, 0.35, 0.75, 1]); g.colors = PackedColorArray([Color(hot.lerp(Color.WHITE, 0.55), 0.75), Color(hot, 0.7), Color(hot.darkened(0.45), 0.4), Color(0, 0, 0, 0)]); p.color_ramp = g
	return p

func a_tint(d: Dictionary) -> Color:
	return d.get("tint", d.get("hue", B.get("bt", Color.WHITE))) if d.boss else (Core.TRAITS[d.elite][2].lerp(Color.WHITE, 0.45) * 1.15 if d.elite != "" else (Color(1.7, 1.4, 0.5) if d.flee > 0 else Color.WHITE))

func foe_at(i: int) -> ActorSprite:
	return foes[i] if i >= 0 and i < foes.size() and is_instance_valid(foes[i]) and not foes[i].has_meta("dead") else null

## A hero is struck: what tore at him, and he has to give ground.
var foe_of := {} # hero -> who struck at him last
func wound(a: ActorSprite, h: int, part: float) -> void:
	var by = foe_of.get(h); foe_of.erase(h)
	if not is_instance_valid(by) or top.get_child_count() > 60: return
	var id: String = by.layers.body; var great: bool = by.get_meta("foe").boss; var at := a.position - Vector2(0, 24); var size := 1.5 if great else 0.8 + minf(0.4, part)
	if ["wyvern", "antlion", "zombie", "fire", "ice"].any(func(q): return id.begins_with(q)): var s := Spark.make("claws", at, 0.42, Color("ff3a26")); s.material = Spark.unshaded; s.r = size * 1.2; s.pts = [Vector2(-26, 34).rotated(randf_range(-0.3, 0.3))]; cling(s, a)
	elif not ("mage" in id or "archer" in id): var s := Spark.make("slash", at, 0.3, Color("ff3a26")); s.material = Spark.unshaded; s.pts = [Vector2(PI - 0.4 + randf_range(-0.4, 0.4), [-1, 1][randi() % 2])]; s.r = size; cling(s, a)
	else: spark("flare", at, 0.2, Color("ffb48a"), size)
	chips(at, Color("d9c9a8"), 6 if great else 3, Vector2(-0.9, 0.45), 24)
	if a.anim == "stance" and (great or part > 0.05): a.play("hit", 0.7, true)
	if a.get_meta("step_t", 0.0) <= 0: a.set_meta("step", Vector2(0, 0.55 if great else 0.25)); a.set_meta("step_t", 0.26)
	if great: spark("smoke", a.position, 0.6, Color("d8c8b8"), 1.3); spark("ring", a.position, 0.3, Color("ffd9b0"), 1.1); thump(1, Vector2(-0.9, 0.45)); snd("crit", -7, a.position)
func cling(s: Node2D, a: ActorSprite) -> void: # the mark stays on whoever bears it
	var off := s.position - a.position; top.add_child(s)
	s.create_tween().tween_method(func(_v): if is_instance_valid(a): s.position = a.position + off, 0.0, 1.0, 0.42)

func voice(a: ActorSprite, what: String, v := -7.0) -> void:
	if not Core.opts.voices: return
	snd("%s_%s" % [VOICE.get(a.layers.body.get_slice("_", 0), "skeleton"), what], v, a.position)

func snd(n: String, v: float, p: Vector2) -> void: # a sound where it happens
	Snd.play(n, v, clampf(seen(p).x / (center.x * 2), 0, 1))

const BITE := {stahl = "slash", licht = "mace", holz = "arrow_hit", feuer = "fire_hit", eis = "ice_hit", blitz = "zap"} # what a blow of each element sounds like when it lands

func act(h: int, anim: String, i: int) -> void:
	var a: ActorSprite = heroes.get(h)
	if a == null: return
	if anim == "": anim = LOOK[h][2]
	a.play(anim, a.ref[anim].ms / 1000.0 / 0.42, true)
	var t := foe_at(i)
	if t == null: return
	a.dir = ActorSprite.facing(t.pos - a.pos); var c: Color = Core.EL[Core.HEROES[h].el]; var from := a.position - Vector2(0, 30); var at := t.position - Vector2(0, 22); var foot := t.position
	if h == 0 or h == 2: lunge(a, t); later(0.06, func(): if is_instance_valid(a): snd("swing", -10 if h == 0 else -12, a.position))
	else: later(0.05, func(): loose(h, from, at, foot, c))

func loose(h: int, from: Vector2, at: Vector2, foot: Vector2, c: Color) -> void:
	match h:
		1: shot("fireball", from, at, func(): spark("ring", foot, 0.25, c, 0.8)); streak(from, at, c); snd("fireball", -12, from)
		3: shot("arrows", from, at, func(): pass); streak(from, at, c); snd("shoot", -9, from)
		4: shot("icicle", from, at, func(): spark("ring", foot, 0.25, c, 0.7)); streak(from, at, c); snd("ice_cast", -13, from)
		5: bolt(from, at, c); bolt(from, at, c); spark("flare", from, 0.2, c, 0.9)

func streak(p: Vector2, q: Vector2, c: Color) -> void:
	var s := Spark.make("streak", Vector2.ZERO, 0.34, c); s.pts = [p, q]; top.add_child(s)

func lunge(a: ActorSprite, t: ActorSprite) -> void: # fighters step up to their foe for the blow
	a.set_meta("step", (t.pos - a.pos).limit_length(maxf(0, t.pos.distance_to(a.pos) - 1.1))); a.set_meta("step_t", 0.5)
	later(0.11, func(): if is_instance_valid(a) and is_instance_valid(t): cut(a, t))

func cut(a: ActorSprite, t: ActorSprite) -> void:
	var s := Spark.make("slash", t.position - Vector2(0, 22) + (a.position - t.position).limit_length(14), 0.26, Color("ffe6c0")); s.pts = [Vector2((t.position - a.position).angle() + randf_range(-0.4, 0.4), [-1, 1][randi() % 2])]; s.r = 1.6 if heroes.get(0) == a else 1.25; top.add_child(s)

func mark_of(el: String, p: Vector2, c: Color) -> void: # what an element leaves where it strikes
	match el:
		"feuer": fx("blast", p, 1.2)
		"eis": fx("freeze", p, 1.4)
		"blitz": strike_down(p, c)
		"licht": spark("beam", p, 0.8, c, 1.6)
		"stahl": fx("cleave", p, 1.3)
		"holz": spark("cloud", p, 0.9, c, 1.3)

func unite(e: Dictionary) -> void: # two heroes strike as one
	var P: Dictionary = Pact.PAIRS[Pact.key(e.a, e.b)][1]; var two: Array = [e.a, e.b]; var C: Array = two.map(func(q): return Core.EL[Core.HEROES[q].el]); var up: Array = range(foes.size()).filter(func(i): return foe_at(i) != null)
	darken((C[0] as Color).lerp(C[1], 0.5).lerp(Color(0.35, 0.35, 0.45), 0.6), 2.0); Snd.duck(1.2); Snd.play("warcry", -2); Snd.play("level_up", -8)
	for i in 2:
		var a: ActorSprite = heroes.get(two[i]); if a == null: continue
		a.hop(230); a.sq_v -= 6.0; act(two[i], "", -1 if up.is_empty() else up[0]); spark("ring", a.position, 0.6, C[i], 2.6); spark("beam", a.position, 0.7, C[i], 1.5); spray(a.position - Vector2(0, 30), C[i], 16, 1.8)
		for q in up: streak(a.position - Vector2(0, 40), foes[q].position - Vector2(0, 24), C[i])
	var few: bool = Core.opts.eco or tight; var n := 0
	for q in up: # both elements meet in every foe
		var p: Vector2 = foes[q].position; n += 1; if few and n > 3: break
		later(0.16 + n * 0.05, func():
			spark("ring", p, 0.5, C[0], 2.2); spark("ring", p, 0.7, C[1], 3.2); spark("scorch", p, 1.8, C[n % 2], 1.6); spray(p - Vector2(0, 24), C[0], 10, 2.2); spray(p - Vector2(0, 24), C[1], 10, 2.2); spark("flare", p - Vector2(0, 24), 0.4, C[1], 3.0)
			for h in two: mark_of(Core.HEROES[h].el, p, C[two.find(h)]))
	later(0.2, func(): thump(3, Vector2(0.9, -0.45)); Snd.play("boom", 1); Snd.play("quake", -3); hold = 0.1)

func skill(e: Dictionary) -> void:
	var a: ActorSprite = heroes.get(e.h)
	if a == null: return
	var K: Array = Core.SKILLS[e.h][e.j]; var c: Color = Core.EL[Core.HEROES[e.h].el]; var el: String = Core.HEROES[e.h].el
	act(e.h, "", e.i); spark("ring", a.position, 0.35, c, 0.9); spark("flare", a.position - Vector2(0, 34), 0.3, c, 1.3); number(a.position - Vector2(0, 76), K[0], c.lightened(0.3), false)
	if K[3] in ["one", "wide"] and e.h == 0: a.hop(190); a.set_meta("echo", 0.45)
	else: a.sq_v -= 3.0; a.hop(70)
	later(0.12, func(): if is_instance_valid(a): burst(e, a, K, c, el))

var mood := Color.WHITE # the light of a great skill
var tone := Color.WHITE # of the place the party is in
var mood_t := 0.0
func darken(c: Color, t: float) -> void:
	mood = c; mood_t = t

func burst(e: Dictionary, a: ActorSprite, K: Array, c: Color, el: String) -> void:
	var up: Array = range(foes.size()).filter(func(i): return foe_at(i) != null)
	var t := foe_at(e.i); var mid := Vector2.ZERO; for i in up: mid += foes[i].position / up.size()
	var few: bool = Core.opts.eco or tight or top.get_child_count() > 70 # keeps it light when much is going on
	snd("skill_%d%d" % [e.h, e.j], 0, a.position.lerp(mid, 0.4) if up else a.position)
	match "%d%d" % [e.h, e.j]:
		"00": # Spalter: one wide cut and a crack in the ground
			if t:
				thump(2, Vector2(0.9, 0.3)); fx("cleave", t.position, 1.2); fx("quake", t.position, 0.9); spark("scorch", t.position, 1.3, Color("ffb87a"), 1.5); shake = maxf(shake, 6)
				var s := Spark.make("slash", t.position - Vector2(0, 20), 0.32, Color("ffd9a0")); s.pts = [Vector2(-0.4, 1)]; s.r = 2.0; top.add_child(s)
		"01": worn(a, "aegis", 2.6, Color("ffd890"), 1.0); spark("scorch", a.position, 1.2, Color("ffd890"), 1.0); spray(a.position, Color("ffe2b0"), 10, 1.0); thump(1, Vector2(0, 1))
		"02": # Richtspruch: a sword of light comes down on one
			if t: spark("beam", t.position, 0.45, Color("ffdf9a"), 1.5); spark("ring", t.position, 0.5, Color("ffdf9a"), 2.4); spark("scorch", t.position, 1.6, Color("ffc070"), 1.3); spray(t.position, Color("ffe2b0"), 14, 1.6); shake = maxf(shake, 8); hold = maxf(hold, 0.05)
		"10":
			for i in up: var p: Vector2 = foes[i].position; fx("blast", p, 0.8); spark("scorch", p, 1.2, c, 0.8); spray(p - Vector2(0, 14), c, 7, 1.2)
			shake = maxf(shake, 5)
		"11": # Entzünden: a pillar of fire
			if t:
				var f := flame(t.position, 2.3, Color("ff7a28")); f.one_shot = true; f.explosiveness = 0.4; f.amount = 20; f.preprocess = 0; f.initial_velocity_max *= 2.6; top.add_child(f); f.finished.connect(f.queue_free)
				spark("scorch", t.position, 1.6, c, 1.1); spark("ring", t.position, 0.4, c, 1.8); shake = maxf(shake, 4)
		"12": # Flammenregen
			darken(Color(1.0, 0.45, 0.28), 1.5)
			for i in up: comet(foes[i].position, 0.09, 1.2, c)
			for i in (3 if few else 8): var at := mid + ActorSprite.iso(Vector2(randf_range(-2.6, 2.6), randf_range(-2.2, 2.2))); later(0.12 + i * 0.09, func(): comet(at, 0.26, randf_range(0.6, 1.0), c))
		"20": for m in Core.team: if m.up and heroes.has(m.h) and m.hp / m.max == Core.team[Core.weakest()].hp / Core.team[Core.weakest()].max: spark("beam", heroes[m.h].position, 0.6, Color("9affa8"), 1.1); spark("motes", heroes[m.h].position - Vector2(0, 8), 0.9, Color("b8ffb0"), 1.2); break
		"21": # Segen: one sign under all of them, light rises from it
			var us := Vector2.ZERO; for h in heroes: us += heroes[h].position / heroes.size()
			var s := Spark.make("sigil", us, 2.0, c); s.r = 1.0; ground.add_child(s); for h in heroes: worn(heroes[h], "rays", 1.3, c, 0.8); spark("motes", heroes[h].position, 1.3, c, 1.1)
		"22":
			darken(Color(1.15, 1.05, 0.75), 1.0)
			for h in heroes: spark("beam", heroes[h].position, 0.9, c, 1.5); worn(heroes[h], "rays", 1.3, c, 1.3); spark("motes", heroes[h].position, 1.0, c, 1.4)
		"30":
			for i in up: shot("arrows", a.position - Vector2(0, 30), foes[i].position - Vector2(0, 20), func(): pass); streak(a.position - Vector2(0, 30), foes[i].position - Vector2(0, 20), c)
		"31": # Giftpfeil: it bursts on him and a pool stays that seethes
			if t:
				var to := t.position - Vector2(0, 24); streak(a.position - Vector2(0, 30), to, Color("9cf04a")); spark("flare", to, 0.3, Color("a8f050"), 1.6); spray(to, Color("8ee83a"), 16, 1.6); shake = maxf(shake, 3)
				var s := Spark.make("venom", t.position, 3.2, Color("6cc82e")); s.r = 1.0; ground.add_child(s); spark("cloud", t.position, 2.6, Color("7ae04a"), 1.1)
		"32": # Gezielter Schuss: goes right through
			if t:
				var from := a.position - Vector2(0, 30); var to := t.position - Vector2(0, 24); var far := to + (to - from).normalized() * 130
				for k in 3: streak(from, far, c.lerp(Color.WHITE, 0.3 * k))
				spark("flare", to, 0.35, Color("f4ffc0"), 2.6); spray(to, c, 14, 1.8); shake = maxf(shake, 6); hold = maxf(hold, 0.06)
		"40": # Frostnova: runs out from her over the ground
			spark("ring", a.position, 0.6, c, 5.0); spark("frost", a.position, 1.2, c, 1.6)
			for i in up: var p: Vector2 = foes[i].position; fx("freeze", p, 1.3); spark("frost", p, 1.8, c, 1.1); spray(p - Vector2(0, 14), Color("dff4ff"), 7, 1.0)
		"41": if t: shot("icicle", a.position - Vector2(0, 34), t.position - Vector2(0, 24), func(): pass); spark("flare", t.position - Vector2(0, 24), 0.4, c, 2.2); spark("frost", t.position, 1.4, c, 1.0); spray(t.position - Vector2(0, 22), Color("dff4ff"), 16, 1.5); shake = maxf(shake, 4)
		"42": # Blizzard
			darken(Color(0.6, 0.85, 1.35), 1.9); spark("flakes", mid + Vector2(0, 14), 1.9, Color("dff2ff"), 1.4); spark("frost", mid, 2.6, c, 2.9)
			for i in up: fx("icicle", foes[i].position, 1.0); spark("ring", foes[i].position, 0.45, c, 1.3)
			for i in (2 if few else 6): var at := mid + ActorSprite.iso(Vector2(randf_range(-2.2, 2.2), randf_range(-2, 2))); later(0.2 + i * 0.17, func(): fx("freeze", at, randf_range(0.8, 1.3)); spray(at, Color("dff4ff"), 5, 0.8))
		"50": # Kettenblitz: from one to the next
			var from := a.position - Vector2(0, 30); var n := 0
			for i in up:
				var to: Vector2 = foes[i].position - Vector2(0, 20); var p := from; later(n * 0.05, func(): bolt(p, to, c); bolt(p, to, Color.WHITE); spark("flare", to, 0.25, c, 1.3)); from = to; n += 1
		"51": # Sturmsegen: the lightning leaps from her into every hand and stays there
			darken(Color(0.7, 0.68, 1.1), 0.7); var from := a.position - Vector2(0, 40)
			for h in heroes:
				var to: Vector2 = heroes[h].position - Vector2(0, 30); if h != e.h: bolt(from, to, c); bolt(from, to, Color.WHITE)
				spark("flare", to, 0.3, c, 1.4); worn(heroes[h], "charge", 2.4, c, 1.0); worn(heroes[h], "swirl", 1.0, c, 0.9)
		"52": # Gewitter
			darken(Color(0.42, 0.42, 0.85), 1.7)
			for i in up: strike_down(foes[i].position, c)
			for i in (2 if few else 6): var at := mid + ActorSprite.iso(Vector2(randf_range(-2.6, 2.6), randf_range(-2.2, 2.2))); later(0.14 + i * 0.15, func(): strike_down(at, c))

## The weapons only one hero can carry show that they do more.
func heirloom(h: int, t: ActorSprite) -> void:
	if t == null or not heroes.has(h): return
	var a: ActorSprite = heroes[h]; var c: Color = Core.EL[Core.HEROES[h].el]; var p := t.position; var gold := Color("ffb04a"); worn(a, "rays", 0.8, gold, 1.0)
	match h:
		0: later(0.32, func(): thump(3, Vector2(0, 1)); Snd.play("quake", -2); for i in 3: spark("ring", p, 0.5 + i * 0.14, Color("ffc890"), 2.4 + i * 1.6); fx("quake", p, 1.7); spark("scorch", p, 2.0, Color("ff9a50"), 2.6))
		1: darken(Color(1.0, 0.5, 0.3), 1.2); comet(p, 0.3, 2.1, Color("ff8a38")); later(0.36, func(): thump(3, Vector2(0.4, 1)); Snd.play("boom", 2); Snd.play("quake", -4); spray(p, gold, 24, 2.2))
		2: spark("beam", p, 0.7, Color("ffe9a0"), 1.6); spark("ring", p, 0.5, Color("ffe9a0"), 2.0); spray(p - Vector2(0, 20), Color("ffe9a0"), 14, 1.5)
		3:
			var from := a.position - Vector2(0, 30)
			for i in 9: var to := p + ActorSprite.iso(Vector2.from_angle(i * 0.7) * randf_range(0.4, 2.2)) - Vector2(0, 16); later(i * 0.035, func(): streak(from, to, gold.lerp(c, 0.4)); spark("flare", to, 0.22, gold, 0.9))
		4:
			var from := a.position - Vector2(0, 30); var far := p + (p - from).normalized() * 190 - Vector2(0, 20)
			for k in 3: streak(from, far, c.lerp(Color.WHITE, k * 0.35))
			for i in foes.size(): var q := foe_at(i); if q: spark("frost", q.position, 1.5, c, 1.0); spray(q.position - Vector2(0, 20), Color("dff4ff"), 7, 1.2)
		5: for q in heroes: worn(heroes[q], "swirl", 1.6, Color("d8b0ff"), 1.0); bolt(a.position - Vector2(0, 34), heroes[q].position - Vector2(0, 30), c)

func worn(a: ActorSprite, m: String, life: float, c: Color, r: float) -> void: # light that goes along with somebody
	var s := Spark.make(m, Vector2(0, -30) if m == "rays" else Vector2.ZERO, life, c); s.r = r; s.show_behind_parent = m == "rays"; a.add_child(s)

func comet(at: Vector2, t: float, sc: float, c: Color, ice := false) -> void:
	var s := Spark.make("comet", Vector2.ZERO, t + 0.06, c); s.pts = [at + Vector2(-90, -300) * (Vector2(-1, 1) if ice else Vector2.ONE), at]; s.r = sc; top.add_child(s)
	later(t + 0.05, func(): fx("freeze" if ice else "blast", at, (1.3 if ice else 0.75) * sc); spark("frost" if ice else "scorch", at, 1.8, c, 0.9 * sc); spark("ring", at, 0.35, c, 1.7 * sc); spray(at, c, 8, 1.3); shake = maxf(shake, 5 * sc))

# --- the great blows of the guardians ------------------------------------------------------------
const OMEN: Array[Color] = [Color("ffa25a"), Color("a4ee3c"), Color("8dff7a"), Color("ff5a14"), Color("8fb8ff"), Color("9affb0"), Color("d4f0ff"), Color("b48cff")]
var omens := [] # what announces the blow; gone when he is interrupted
var omen_no := 0
var stride := 0.0 # how far they have loosened their ranks
var pace := 0.0 # until the next foot comes down

func step_on() -> void: # to the next fight; a guardian waits further on, in his own place
	if Core.lab: goal = roundf(goal) + 30; way = goal; last_biome = -1; return # through a door
	if Core.night and arena >= 0 and arena == goal and site.get("n") == "nacht": return # they do not leave the fire
	var own := site_of(); goal = ceilf((roundf(goal) + (11.0 if own else 5.0)) / 5.0) * 5.0 # every fight has one half of a stretch to itself
	if own:
		arena = goal; site = own; settle(); if Core.night: way = goal; last_biome = -1 # they are there at once
		for y in rows.keys(): if -y - arena >= -4: for m in rows[y]: m.queue_free(); rows.erase(y)

func leave() -> void: # the guardian has fallen: through the gate into the next region
	if Core.aside() or scene >= 0 or Core.stage % 10 != 1 or Core.biome() + (10 if Core.deep() else 0) == last_biome: return
	goal = roundf(goal) + 15; gate = roundf(goal - 7); settle(); Snd.play("erwachen", -6)
	for y in rows.keys(): if -y - gate >= 0: for m in rows[y]: m.queue_free(); rows.erase(y)

func hush_omen() -> void:
	omen_no += 1; mood_t = minf(mood_t, 0.3)
	for s in omens: if is_instance_valid(s): s.queue_free()
	omens = []

func sign_of(m: String, at: Vector2, c: Color, r: float, to: Array = [], up := false) -> void:
	var s := Spark.make(m, at, 1.8, c); s.r = r; for p in to: s.pts.append(p)
	(top if up else ground).add_child(s); omens.append(s)

func back_row() -> Array:
	var h := Core.party.filter(func(x): return heroes.has(x)); return h.slice(1) if h.size() > 1 else h

func omen() -> void:
	var a := foe_at(0); if a == null: return
	hush_omen(); var b := Core.move_no(); var c := OMEN[b]; var us := ActorSprite.iso(Vector2(3.0, 0.2 - goal)); var red := Color("ff4a2a"); var no := omen_no
	a.play("cast" if a.ref.has("cast") else "swing", 0.45, true); Snd.play("roar", -2); var g := Spark.make("gather", Vector2(0, -44) / a.scale.y, 1.8, c); g.r = 1.2 / a.scale.y; a.add_child(g); omens.append(g)
	match Core.MOVES[b][1]:
		"slam": sign_of("warn", us, red, 2.8); later(1.25, func(): if omen_no == no and is_instance_valid(a): a.hop(290))
		"breath": sign_of("cone", a.position, red, 1.4, [us - a.position])
		"adds": sign_of("warn", a.position, c, 1.7)
		"freeze": sign_of("warn", us, red, 2.8); darken(Color(0.55, 0.6, 0.95), 2.4)
		"drain": sign_of("thread", a.position - Vector2(0, 40), c, 0.7, heroes.values().map(func(h): return h.position - Vector2(0, 26) - a.position + Vector2(0, 40)), true); darken(Color(0.6, 0.85, 0.65), 2.4)
		"bury": for h in back_row(): sign_of("warn", heroes[h].position, red, 1.0)
		"chain": sign_of("warn", us, c, 2.2); darken(Color(0.6, 0.5, 0.85), 2.4)

const SIGN: Array[Color] = [Color("ffb060"), Color("ffd24a"), Color("c9b0ff"), Color("ffe2a8"), Color("9aff9a"), Color("ff8a4a")] # one colour for each rival
func menace(b: int) -> void: # a rival winds up: where it will fall, and that something can be done
	var a := foe_at(0); if a == null: return
	hush_omen(); var c := SIGN[b]; var red := Color("ff4a2a"); var us := ActorSprite.iso(Vector2(3.0, 0.2 - goal)); var W := Core.SIG_WIND; var no := omen_no
	a.play("cast" if a.ref.has("cast") else "swing", 0.32, true); voice(a, "war", 0); Snd.play(["schlag", "coin", "schwinge", "shield", "erwachen", "ruf"][b], -5); var g := Spark.make("gather", Vector2(0, -44) / a.scale.y, W, c); g.r = 1.2 / a.scale.y; a.add_child(g); omens.append(g)
	match b:
		0: sign_of("cone", a.position, red, 1.0, [us - a.position]); for i in 3: later(0.3 + i * 0.7, func(): if omen_no == no and is_instance_valid(a): a.hop(60); a.knock(Vector2(0.9, -0.45), 0.7); spark("smoke", a.position, 0.6, Color("c8b8a0"), 1.1); snd("schlag", -8, a.position))
		1: sign_of("thread", a.position - Vector2(0, 40), c, 0.6, heroes.values().map(func(h): return h.position - Vector2(0, 26) - a.position + Vector2(0, 40)), true)
		2: a.hop(420); later(0.5, func(): if omen_no == no and is_instance_valid(a): a.hop(420)); for h in back_row(): sign_of("warn", heroes[h].position, red, 1.0)
		3: sign_of("warn", a.position, c, 1.7); darken(Color(0.6, 0.55, 0.5), W); worn(a, "swirl", W, c, 1.6)
		4: sign_of("warn", us, red, 2.8); darken(Color(0.55, 0.8, 0.6), W)
		5: sign_of("warn", a.position, c, 1.7)
	for s in omens: s.life = W

func menaced(b: int) -> void: # nobody has stopped it
	hush_omen(); var a := foe_at(0); var c := SIGN[b]; var us := ActorSprite.iso(Vector2(3.0, 0.2 - goal)); if a == null: return
	Snd.play(["quake", "inventory_coins", "schwinge", "heilung", "freeze", "warcry"][b]); a.play("swing", 1.0, true); thump(3 if b in [0, 2] else 2, Vector2(-0.9, 0.45))
	match b:
		0: # runs them down
			a.set_meta("step", Vector2(-0.4, 2.6)); a.set_meta("step_t", 0.45); fx("quake", us, 1.3); spark("scorch", us, 2.0, c, 2.0); spark("ring", us, 0.5, c, 3.4); shake = 16
			for i in 5: var at := a.position.lerp(us, i / 4.0); later(i * 0.05, func(): spark("smoke", at, 0.8, Color("c8b8a0"), 1.5))
		1: for h in heroes: streak(heroes[h].position - Vector2(0, 30), a.position - Vector2(0, 40), c); spray(heroes[h].position - Vector2(0, 26), c, 8, 1.2)
		2: for h in back_row(): var p: Vector2 = heroes[h].position; spark("ring", p, 0.4, c, 1.8); spark("smoke", p, 0.7, Color("d8d0e8"), 1.3); streak(a.position - Vector2(0, 90), p, c)
		3: worn(a, "rays", 1.4, c, 2.0); spark("dome", a.position, 1.0, c, 2.0); spark("motes", a.position - Vector2(0, 20), 1.0, c, 1.6); number(a.position - Vector2(0, 58), "Er heilt sich!", c, true)
		4: spark("cloud", us, 2.2, c, 2.6); darken(Color(0.5, 0.95, 0.6), 1.2); for h in heroes: spark("cloud", heroes[h].position, 1.6, c, 1.0)
		5: spark("ring", a.position, 0.6, c, 3.0)

func unleash(e: Dictionary) -> void:
	hush_omen(); var a := foe_at(0); var c := OMEN[e.b]; var us := ActorSprite.iso(Vector2(3.0, 0.2 - goal)); var few: bool = Core.opts.eco or tight
	thump(3, Vector2(-0.9, 0.45)); Snd.play({slam = "quake", breath = "burn", adds = "warcry", freeze = "freeze", drain = "drain", bury = "quake", chain = "kette"}[e.m])
	if a: a.play("swing", 1.0, true); a.knock(Vector2(-0.9, 0.45), 1.6)
	match e.m:
		"slam": # the ground breaks open
			fx("quake", us, 1.6); spark("scorch", us, 2.2, c, 2.8); spark("ring", us, 0.5, c, 3.4); later(0.1, func(): spark("ring", us, 0.6, Color("ffe2b0"), 4.4))
			for i in (3 if few else 7): var at := us + ActorSprite.iso(Vector2.from_angle(i * TAU / 7) * 1.7); later(i * 0.02, func(): spark("smoke", at, 0.9, Color("c8b8a0"), 1.5); spray(at, c, 4, 1.2))
		"breath": # fire or acid sweeps over the party
			var fire: bool = e.b == 3
			if a: var s := Spark.make("jet", a.position - Vector2(0, 40), 0.9, c); s.pts = [us - Vector2(0, 14) - s.position]; s.r = 1.0; top.add_child(s)
			darken(Color(1.15, 0.6, 0.4) if fire else Color(0.75, 1.05, 0.5), 1.1)
			for h in heroes:
				var p: Vector2 = heroes[h].position
				later(0.16, func(): spark("scorch", p, 1.8, c, 1.0); spray(p - Vector2(0, 16), c, 8, 1.2); if fire: fx("blast", p, 0.6) else: spark("cloud", p, 2.0, c, 1.0))
		"freeze": # everything falls silent
			spark("ring", us, 0.6, c, 4.2); spark("frost", us, 2.4, c, 3.0); spark("flakes", us, 1.4, Color("dfe8ff"), 1.2); darken(Color(0.5, 0.65, 1.3), 1.6)
			for h in heroes: fx("freeze", heroes[h].position, 1.0); spray(heroes[h].position - Vector2(0, 14), Color("dff4ff"), 6, 1.0)
		"drain":
			for h in heroes: spark("motes", heroes[h].position - Vector2(0, 20), 0.9, c, 1.4); spark("ring", heroes[h].position, 0.4, c, 1.0)
			if a:
				var s := Spark.make("thread", a.position - Vector2(0, 40), 0.9, c); for h in heroes: s.pts.append(heroes[h].position - Vector2(0, 26) - s.position)
				s.r = 1.5; top.add_child(s); spark("ring", a.position, 0.8, c, 3.0); worn(a, "rays", 1.2, c, 1.6); number(a.position - Vector2(0, 58), "Er heilt sich!", c, true)
		"bury": # snow and rock from above
			for h in back_row(): comet(heroes[h].position, 0.1, 1.2, c, true)
			for i in (2 if few else 6): var at := us + ActorSprite.iso(Vector2(randf_range(-2.4, 1.2), randf_range(-1.6, 1.8))); later(0.06 + i * 0.07, func(): comet(at, 0.2, randf_range(0.5, 0.9), c, true))

func strike_down(at: Vector2, c: Color) -> void:
	fx("thunderstrike", at, 0.9); spark("ring", at, 0.3, c, 1.4); spark("scorch", at, 0.9, c, 0.7); spark("flare", at - Vector2(0, 6), 0.25, Color.WHITE, 1.6); shake = maxf(shake, 5)
	if Core.opts.glare: mood = Color(1.5, 1.5, 1.9)
	get_tree().create_timer(0.05).timeout.connect(func(): mood = Color(0.42, 0.42, 0.85)) # the flash

func last_blow(a: ActorSprite) -> void: # everybody holds their breath for a moment
	thump(2); hold = maxf(hold, 0.11); spark("ring", a.position, 0.55, Color("fff0d0"), 2.2); spark("flare", a.position - Vector2(0, 26), 0.3, Color("fff0d0"), 1.5)
	later(0.34, cheer.bind(a.position))
func cheer(at: Vector2) -> void: # the wave is beaten: whoever stands nearest raises the weapon, the others join in
	var up: Array = heroes.values().filter(func(q): return is_instance_valid(q) and q.anim != "die" and q.anim != "run"); up.sort_custom(func(p, q): return p.position.distance_to(at) < q.position.distance_to(at))
	for i in up.size(): later(0.01 + i * 0.09, func(): if is_instance_valid(up[i]) and up[i].anim == "stance": up[i].hop(150 if i == 0 else 90); if i == 0: up[i].play("cast", 0.62, true))
const WIND := 0.34 # a common foe draws back before it strikes
func wind_up(a: ActorSprite, d: Dictionary) -> void:
	if d.cd > WIND or d.froz > 0 or d.flee > 0 or a.anim != "stance": return
	if not a.has_meta("wind"): a.set_meta("wind", true); a.knock(Vector2(0.9, -0.45), 0.3 if d.boss else 0.62); a.sq = maxf(a.sq, 0.16)
	a.tint *= 1 + 0.55 * (1 - d.cd / WIND)
func foe_strikes(e: Dictionary) -> void:
	var a := foe_at(e.i)
	if a == null or not heroes.has(e.h): return
	a.remove_meta("wind")
	var id: String = a.layers.body; var ranged: bool = "mage" in id or "archer" in id or id == "wyvern"
	var anim := ("shoot" if "archer" in id else "cast") if ranged else "swing"
	if a.anim != "cast" or a.done(): a.play(anim if a.ref.has(anim) else "swing", 1.2, true); if a.ref[a.anim].ms > 700: a.rate = a.ref[a.anim].ms / 520.0 # great beasts strike as fast as the blow falls
	if randf() < 0.25: voice(a, "war", -11)
	if not ranged: snd("swing", -15, a.position)
	foe_of[e.h] = a; var t: ActorSprite = heroes[e.h]; a.dir = ActorSprite.facing(t.pos - a.pos)
	if ranged: shot("arrows" if "archer" in id else "fireball", a.position - Vector2(0, 28), t.position - Vector2(0, 24), func(): pass)
	else: a.set_meta("step", (t.pos - a.pos).limit_length(maxf(0, t.pos.distance_to(a.pos) - 1.2))); a.set_meta("step_t", 0.5)

func drop(it: Dictionary) -> void:
	var c: Color = Core.RARITY[it.r][1]; var at := ActorSprite.iso(Vector2(randf_range(2, 4.6), -goal - randf_range(2.2, 3.8)))
	var g := glow(at, Color(c, 0.5), 0.2 + it.r * 0.07); top.add_child(g)
	if it.r < 3: number(at - Vector2(0, 22), Db.item_name(it), c, false)
	if it.r < 3: Snd.play("flying_loot", -6)
	if it.r >= 3: pillar(at, c); spark("ring", at, 0.9, c, 2.4 if it.r == 4 else 1.5)
	var tw := g.create_tween(); tw.tween_interval(0.7); tw.tween_property(g, "position", ActorSprite.iso(Vector2(3, 0.5 - goal)), 0.45).set_trans(Tween.TRANS_QUAD); tw.tween_callback(g.queue_free)

# --- small effects -----------------------------------------------------------------------------
func fx(n: String, at: Vector2, sc: float) -> void:
	var a := ActorSprite.new(); a.set_body("fx_" + n); a.material = Spark.unshaded; a.scale = Vector2(sc, sc); a.dir = 3; a.tint = {blast = Color(2.0, 0.75, 0.25, 0.55), freeze = Color(0.5, 1.0, 1.9)}.get(n, Color.WHITE) # the art comes in other colours
	a.pos = ActorSprite.uniso(at); a.play("power"); a.rate = a.ref["power"].ms / 1000.0 / 0.4; ents.add_child(a); a.animate(0); extra.append(a)

func shot(n: String, from: Vector2, to: Vector2, then: Callable) -> void:
	var a := ActorSprite.new(); a.set_body("fx_" + n); a.material = Spark.unshaded; a.dir = ActorSprite.facing(ActorSprite.uniso(to - from)); a.play("power")
	a.pos = ActorSprite.uniso(from); top.add_child(a); a.animate(0)
	var tw := a.create_tween(); tw.tween_property(a, "position", to, 0.16); tw.tween_callback(func(): then.call(); a.queue_free())

func bolt(p: Vector2, q: Vector2, c: Color) -> void:
	var l := Line2D.new(); l.width = 3; l.default_color = c.lightened(0.4); l.material = Spark.additive
	for i in 8: l.add_point(p.lerp(q, i / 7.0) + (Vector2(randf_range(-9, 9), randf_range(-9, 9)) if i > 0 and i < 7 else Vector2.ZERO))
	top.add_child(l); var tw := l.create_tween(); tw.tween_property(l, "modulate:a", 0.0, 0.25); tw.tween_callback(l.queue_free)

## Two elements meet: six pairs, six pictures, six sounds. Several at once share one great picture, the others get a flash.
const MEET := {"Dampf": Color("e8f4ff"), "Überladung": Color("ffb050"), "Leitung": Color("a8dcff"), "Splittern": Color("d8f4ff"), "Brandpfeil": Color("ffa860"), "Entladung": Color("e0c0ff")}
func meeting(n: String, a: ActorSprite, great: bool) -> void:
	var p: Vector2 = a.position; var at := p - Vector2(0, 24); var c: Color = MEET[n]; var rich: bool = great and not (Core.opts.eco or tight)
	spark("flare", at, 0.3, c, (1.2 if n == "Dampf" else 2.0) if great else 1.0)
	if not great: spray(at, c, 6, 1.0); return
	thump(1); var others: Array = range(foes.size()).map(func(i): return foe_at(i)).filter(func(q): return q != null and q != a)
	match n:
		"Dampf": # hissing white clouds roll over all of them
			snd("ice_hit", -5, p); snd("burn", -4, p); spark("ring", p, 0.6, Color(c, 0.6), 3.6); spark("cloud", at, 1.3, Color(c, 0.6), 1.9)
			if rich: for q in others: spark("cloud", q.position - Vector2(0, 14), 1.0, Color(c, 0.7), 1.0)
			spray(at, c, 10, 1.6)
		"Überladung": # it bursts, and lightning leaps from one to the next
			snd("boom", -4, p); snd("zap", -5, p); fx("blast", p, 0.9); spark("ring", p, 0.45, c, 3.4); spray(at, c, 14, 1.7)
			for q in others.slice(0, 5 if rich else 2): bolt(at, q.position - Vector2(0, 22), Color("d0a8ff"))
		"Leitung": # the ice carries the current: it crawls all over the frozen one
			snd("zap", -3, p); snd("ice_hit", -8, p); spark("charge", at, 0.9, Color("b8a8ff"), 1.5); spark("ring", p, 0.4, c, 1.8)
			for i in (4 if rich else 2): var w := i * TAU / 4 + 0.5; bolt(at + Vector2(cos(w) * 30, sin(w) * 34), at - Vector2(cos(w) * 26, sin(w) * 30), c)
		"Splittern": # it breaks like glass
			snd("platzen", -3, p); snd("mace", -7, p); chips(at, c, 14, Vector2(0.9, -0.45), 46); spray(at, c, 18, 2.0); spark("ring", p, 0.35, c, 2.2)
			a.knock(Vector2(0.9, -0.45), 1.2); hold = maxf(hold, 0.06)
		"Brandpfeil": # the poison catches fire and burns up in a green and golden flame
			snd("fireball", -5, p); snd("burn", -6, p); pillar(p, Color("b8f060")); pillar(p, c); spark("motes", at, 1.0, Color("c8ff70"), 1.7); spark("ring", p, 0.55, c, 3.2)
			if rich: for q in others: spray(q.position - Vector2(0, 18), c, 6, 1.0)
		"Entladung": # the blade is a lightning rod
			snd("zap", -2, p); snd("mace", -8, p); for i in 2: bolt(at + Vector2(randf_range(-26, 26), -210), at, Color("e8d4ff"))
			spark("beam", p, 0.35, Color("cfa0ff"), 1.0); spray(at, Color("fff0c8"), 16, 1.8); spark("scorch", p, 1.4, Color("cfa0ff"), 0.9)

func spark(m: String, at: Vector2, life: float, c: Color, r := 1.0) -> void:
	var s := Spark.make(m, at, life, c); s.r = r; (ground if m in ["ring", "scorch", "frost"] else top).add_child(s)

var texts: Array = [] # words and numbers in the air: node, half size
func life_of(h: int) -> float:
	for m in Core.team: if m.h == h: return m.max
	return 1.0

var said := {} # word -> when it last stood there
func number(at: Vector2, tx: String, c: Color, big: bool, sz := 1.0) -> void:
	if tx[0] in "+0123456789" and (not Core.opts.numbers or Core.opts.crits and not big): return
	if not tx[0] in "+0123456789": # the same word once is enough, however many it is about
		if tm - said.get(tx, -9.0) < 0.7: return
		said[tx] = tm
	var half := Db.font_text.get_string_size(Db.t(tx), HORIZONTAL_ALIGNMENT_LEFT, -1, 26 if big else 18).x * 0.31 * 1.8 * sz * zoom + 6; var x := seen(at).x # stays within the picture
	at.x += (clampf(x, half, maxf(half, center.x * 2 - half)) - x) / zoom
	var roof: float = juice.get_parent().inset.y + 62 + (108 if Core.foes.is_empty() else (236 if Core.foes[0].has("rival") else (190 if Core.foes[0].boss else 108))) # the words at the top stay readable
	if juice.get_parent().ban[3] < 2.5 and Core.foes and not Core.foes[0].boss: roof = maxf(roof, juice.get_parent().inset.y + (280 if Core.opts.push or Core.aside() else 318)) # and so does a banner
	var low := seen(at).y < roof; if low: at.y += (roof - seen(at).y) / zoom
	var me := Vector2((half - 6) / 1.8 / zoom + 2, (9 if big else 6) * sz); texts = texts.filter(func(q): return is_instance_valid(q[0]) and q[0].age < 0.62) # a free place above what is still to be read
	var taken := texts.map(func(q): return [q[0].position, q[1]])
	for a in foes: # the names of champions keep their place
		if is_instance_valid(a) and not a.has_meta("dead") and a.get_meta("foe").elite != "" and not a.get_meta("foe").has("rival") and not a.get_meta("foe").boss: taken.append([a.position + Vector2(0, -69 - a.lift) * a.scale.y + Vector2(0, 13), Vector2(Db.font_title.get_string_size(Db.t(Core.TRAITS[a.get_meta("foe").elite][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * 0.3 * a.scale.x + 2, 6 * a.scale.y + 13)]) # words rise: what starts below would cross it
	if not tx[0] in "+0123456789": for h in heroes: # nor do words lie on the life of the heroes
		if heroes[h].visible: taken.append([heroes[h].position + Vector2(0, -47 - heroes[h].lift + 12) * heroes[h].scale.y, Vector2(22, 4 + 12)])
	var way_v := 1 if low else -1
	for i in 10:
		var hit := taken.filter(func(q): return absf(q[0].x - at.x) < q[1].x + me.x and absf(q[0].y - at.y) < q[1].y + me.y)
		if hit.is_empty(): break
		if i == 9: return
		at.y = hit[0][0].y + (hit[0][1].y + me.y + 1) * way_v
		if way_v < 0 and seen(at).y < roof: way_v = 1; at.y += (roof - seen(at).y) / zoom # no room above: look below
	var s := Spark.make("text", at, 0.8, c); s.text = tx if tx[0] in "+0123456789" else Db.t(tx); s.big = big; s.size = sz; s.wide = half; s.z_index = 6; top.add_child(s); texts.append([s, me])

## A fire near the foes, once on each floor: a touch, and it falls over them.
var pyres := [] # sprite, flame, light and glow, place, cell
var pyre := []
var pyre_t := 0.0
func pick_fire() -> void:
	pyre = []; pyres = pyres.filter(func(q): return is_instance_valid(q[0]) and not q[0].is_queued_for_deletion())
	if not Core.embers or scene >= 0: return
	var go := seen(ActorSprite.iso(Vector2(0, -goal))) - seen(ActorSprite.iso(Vector2(0, -way))); var near := 6.5; var top_y: float = juice.get_parent().inset.y + 190; var low_y: float = juice.get_parent().y0 - 120
	for q in pyres:
		var on := seen(q[3]) - go; var d: float = q[4].distance_to(Vector2(4.5, -goal - 3.0))
		if d < near and on.x > 50 and on.x < center.x * 2 - 50 and on.y > top_y and on.y < low_y: near = d; pyre = q
	pyre_t = 1.6
	if pyre and Core.done("spill") < 2: juice.get_parent().note("Das Feuer lässt sich umstoßen. Tippe darauf!", Color("ffb45a"))
func smoulder(dt: float) -> void:
	if pyre.is_empty() or not Core.embers or not is_instance_valid(pyre[0]) or Core.foes.is_empty(): return
	pyre_t -= dt; if pyre_t <= 0: pyre_t = 2.0; spark("ring", pyre[3], 0.8, Color("ffb45a", 0.8), 1.3); if not (Core.opts.eco or tight): spray(pyre[3] - Vector2(0, 18), Color("ffb45a"), 4, 0.8)
func tip() -> void:
	var H := pyre; pyre = []; var from: Vector2 = H[3] - Vector2(0, 16); var goals := []
	for i in mini(foes.size(), Core.foes.size()): var a := foe_at(i); if a and Core.foes[i].hp > 0: goals.append(a.position) # between two waves the picture may still hold more
	if not Core.spill(): return
	var s: Sprite2D = H[0]; s.create_tween().tween_property(s, "rotation", 0.9 if goals and goals[0].x > from.x else -0.9, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); if is_instance_valid(H[1]): H[1].emitting = false
	for q in H[2]: if is_instance_valid(q): var tw: Tween = q.create_tween(); tw.tween_property(q, "energy" if q is PointLight2D else "modulate:a", 0.0, 0.9)
	for p in goals: streak(from, p - Vector2(0, 8), Color("ffa040")); fx("blast", p, 0.68); spark("scorch", p, 2.4, Color("ff8a30"), 1.2); spray(p - Vector2(0, 14), Color("ffb060"), 10, 1.5)
	thump(2, Vector2(0.7, -0.4)); Snd.play("boom", -2); Snd.play("inventory_metal", -2); spray(from, Color("ffcf80"), 18, 1.8); juice.get_parent().game.buzz(50)

## Something glints beside the way: closed, opened.
const LURE := {gold = ["dungeon", 144, 160], xp = ["dungeon", 164, 148], shards = ["dungeon", 147, 163], stone = ["cave", 130, 128], favor = ["dungeon", 151, 151]}
const SHINE := {gold = Color("ffcf6a"), xp = Color("b8a0ff"), shards = Color("8fe0ff"), stone = Color("8dffb0"), favor = Color("ffa860")}
var lure := [] # the thing, its light, its glow
var lure_t := 0.0
func hide_find() -> void:
	var here: Dictionary = land.at(-floori(goal) - 2)[0]
	if not Core.aside() and scene < 0 and not here.has("round") and Core.visit(here.n): var H = juice.get_parent(); H.fresh = here.n; H.fresh_t = 14.0; H.placed = 0.0
	if Core.find.is_empty() and here.has("rare") and not here.has("taken") and not Core.aside() and scene < 0 and Core.stage >= Core.FIND_AT and Core.foes and not Core.foes[0].boss: here.taken = true; Core.find = {k = here.n, n = Core.stage}
	if Core.find.is_empty(): return
	for q in lure: if is_instance_valid(q): q.queue_free()
	lure = []; var go := seen(ActorSprite.iso(Vector2(0, -goal))) - seen(ActorSprite.iso(Vector2(0, -way))); var best := []; var top_y: float = juice.get_parent().inset.y + 200; var low_y: float = juice.get_parent().y0 - 110
	for y in range(-roundi(goal) - 6, -roundi(goal) + 3):
		var P: Array = land.at(y); if not Core.PLACES.has(P[0].n) or P[0].has("round"): continue
		for x in [-4, -3, -2, -1, 0, 6, 7, 8, 9]:
			if land.kind(x, y) != Land.FLOOR or land.level(x, y) < -1 or P[0].things.any(func(q): return q[1] == x and q[2] == P[1]) or P[0].fires.any(func(q): return q[0] == x and q[1] == P[1]): continue
			if x >= 6 and (land.kind(x, y + 1) == Land.WALL or land.kind(x + 1, y + 1) == Land.WALL or land.kind(x + 1, y) == Land.WALL): continue # hidden behind a wall
			var at := ActorSprite.iso(Vector2(x + 0.5, y + 0.5)) - Vector2(0, land.level(x, y) * Land.RISE); var on := seen(at) - go
			if on.x > 60 and on.x < center.x * 2 - 60 and on.y > top_y and on.y < low_y: best.append([on.distance_to(Vector2(center.x, center.y - 40)) + randf() * 60, x, y, at, P[0].n])
	if best.is_empty(): Core.find = {}; return # nowhere to put it
	best.sort_custom(func(a, b): return a[0] < b[0]); var q: Array = best[mini(randi() % 4, best.size() - 1)]; Core.find.k = q[4]; var what: String = Core.PLACES[q[4]]; var c: Color = SHINE[what]; var T: Array = LURE[what]
	var s := tile(T[1], q[1], q[2], ents, T[0]); s.offset.y -= land.level(q[1], q[2]) * Land.RISE; s.self_modulate = Color(1.35, 1.3, 1.25); s.set_meta("up", land.level(q[1], q[2]) * Land.RISE); s.set_meta("what", what)
	var l := light(c, 0.9, 1.0); l.position = q[3] - Vector2(0, 18); ents.add_child(l); var g := glow(q[3] - Vector2(0, 14), Color(c, 0.55), 0.55); top.add_child(g); lure = [s, l, g]; lure_t = 1.2
	if Core.done("find") < 3: juice.get_parent().note("Am Wegrand glänzt etwas. Tippe darauf!", Color("ffdf9a"))
func glint(dt: float) -> void: # it catches the eye, but does not shout
	if lure.is_empty() or Core.find.is_empty() or not is_instance_valid(lure[0]): return
	lure_t -= dt; lure[2].modulate.a = 0.42 + 0.16 * sin(tm * 3.4)
	if lure_t <= 0: lure_t = 1.7; var at: Vector2 = lure[0].position - Vector2(0, 20 + lure[0].get_meta("up")); var c: Color = SHINE[lure[0].get_meta("what")]; spark("flare", at, 0.5, c.lightened(0.4), 0.9); if not (Core.opts.eco or tight): spark("motes", at + Vector2(0, 10), 1.5, c, 0.9)
func lift_find(e: Dictionary) -> void:
	if lure.is_empty() or not is_instance_valid(lure[0]): lure = []; return
	var L := lure; lure = []; var s: Sprite2D = L[0]; var c: Color = SHINE[s.get_meta("what")]; var up: float = s.get_meta("up"); var at := s.position - Vector2(0, 14 + up)
	var T: Array = LURE[s.get_meta("what")]; var a: Array = Db.tiles[T[0]][str(T[2])]; s.region_rect = Rect2(a[0], a[1], a[2], a[3]); s.offset = Vector2(-a[4], -a[5] - up)
	if e.hand:
		spray(at, c, 22, 1.7); spark("rays", at, 0.9, c, 1.5); Snd.play("holz", -6); Snd.play({gold = "inventory_coins", xp = "page", shards = "inventory_gem", stone = "stein", favor = "heal"}[s.get_meta("what")], 1)
		s.scale = Vector2(1.18, 0.84); s.create_tween().tween_property(s, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	for q in [L[1], L[2]]: if is_instance_valid(q): var tw: Tween = q.create_tween(); tw.tween_property(q, "modulate:a" if q == L[2] else "energy", 0.0, 0.7); tw.tween_callback(q.queue_free)
	var out := s.create_tween(); out.tween_interval(7.0); out.tween_callback(s.queue_free)

const FIND := Vector2(4.9, -2.6) # where it stands, beside the way
const THING := {truhe = 288, schrein = 197, grab = 129, feuer = 151, buch = 164, siegel = 265}
func come_upon(k: String) -> void:
	gone_by(); var spot := (FIND if k != "feind" else Vector2(7.7, -0.2)) - Vector2(0, goal); var at := ActorSprite.iso(spot); var c: Color = {truhe = Color("ffcf6a"), schrein = Color("8fd8ff"), grab = Color("c8c0ff"), wanderer = Color("ffe0b0"), feuer = Color("ff9a48"), schmied = Color("7ad0ff"), spieler = Color("ffe08a"), buch = Color("ffd0a0"), siegel = Color("6a9aff"), weg = Color.WHITE, feind = Color("ff6a3a")}[k]
	if k == "weg": # two fires, one for each way
		for i in 2:
			var p := ActorSprite.iso(Vector2([4.6, 5.9][i], [-1.3, -2.3][i]) - Vector2(0, goal)); var col := Color("ff5a2a") if i else Color("6ab8ff"); var b := tile(THING.feuer, 0, 0, ents, "dungeon"); b.position = p; b.scale = Vector2(1.5, 1.5); stand.append(b)
			var fl := flame(p - Vector2(0, 14), 1.1, col); top.add_child(fl); var li := light(col, 0.8, 1.5); li.position = p - Vector2(0, 20); ents.add_child(li); var gl := glow(p - Vector2(0, 16), Color(col, 0.4), 0.6); top.add_child(gl); stand += [fl, li, gl]; spark("beam", p, 0.9, col, 1.5)
		Snd.play("ruf", -8); return
	if k == "feind":
		var R: Dictionary = Core.rival; var a := ActorSprite.new(); a.set_body(Core.RIVALS[R.k][1]); a.tint = Core.TRAITS[R.t][2].lerp(Color.WHITE, 0.45) * 1.15; a.scale = Vector2.ONE * (1.35 + 0.05 * R.n); a.dir = 7; a.play("stance"); a.pos = spot; a.animate(0); ents.add_child(a); stand.append(a); extra_still.append(a); voice(a, "war", 0); shake = 6; spark("smoke", at, 0.9, Color("c8b8a0"), 2.0)
	elif k == "spieler":
		var a := ActorSprite.new(); a.set_body("skeleton_mage"); a.tint = Color(1.0, 0.9, 0.7); a.dir = 7; a.play("stance"); a.pos = spot; a.animate(0); ents.add_child(a); stand.append(a); extra_still.append(a)
	elif k == "schmied":
		var a := ActorSprite.new(); var L: Array = LOOK[2]; a.layers = L[1].duplicate(); a.layers.erase("head"); a.ref = Db.anims[L[0] + "default_chest"]; a.tint = Color(0.65, 1.05, 1.7); a.modulate = Color(1, 1, 1, 0.88); a.dir = 7; a.play("stance"); a.pos = spot; a.animate(0); ents.add_child(a); stand.append(a); extra_still.append(a)
	elif k == "wanderer":
		var a := ActorSprite.new(); var L: Array = LOOK[2]; a.layers = L[1].duplicate(); a.layers.erase("main"); a.ref = Db.anims[L[0] + "default_chest"]; a.tint = Color(0.95, 0.8, 0.62); a.dir = 7; a.play("stance"); a.pos = spot; a.animate(0); ents.add_child(a); stand.append(a); extra_still.append(a)
	else:
		var s := tile(THING[k], spot.x - 0.5, spot.y - 0.5, ents, "dungeon"); s.scale = Vector2(1.35, 1.35) if k != "feuer" else Vector2(1.7, 1.7); if k == "siegel": s.reparent(ground); s.scale = Vector2(1.15, 1.15); s.offset = -s.region_rect.size / 2
		stand.append(s)
	var l := light(c, 1.2, 1.5); l.position = at - Vector2(0, 20); ents.add_child(l); var g := glow(at - Vector2(0, 16), Color(c, 0.35), 0.5); top.add_child(g); stand += [l, g]
	if k == "schrein": for x in [-34, 34]: var f := flame(at + Vector2(x, 2), 0.45, c); top.add_child(f); stand.append(f)
	if k == "feuer": var f := flame(at - Vector2(0, 16), 0.4, Color("c05020")); top.add_child(f); stand.append(f)
	Snd.play("neu", -10)

## They wait for an answer: one goes up to it, the others look about, and the thing itself does not lie still.
var scout := -1 # who went ahead, as a hero
var linger := 0.0 # how long they have been standing there
var stir := 0.0 # until the next small sign
func wait_here(dt: float) -> void:
	var k: String = Core.meet.get("k", "")
	if k == "" or stand.is_empty() or not is_instance_valid(stand[0]) or goal - way > 0.05: scout = -1; linger = 0; stir = 0.7; return
	linger += dt; stir -= dt
	if scout < 0 and linger > 0.25 and not k in ["weg", "feind"]:
		for i in [2, 0, 3, 1]: if i < Core.party.size() and Core.team[i].up: scout = Core.party[i]; break
	if stir > 0: return
	stir = randf_range(1.5, 2.3); var s: Node2D = stand[0]; var at: Vector2 = s.position; var rich: bool = not (Core.opts.eco or tight)
	match k:
		"truhe": # it rattles, and light comes through the gap
			var tw := s.create_tween(); for i in 5: tw.tween_property(s, "rotation", 0.045 * (1 - i * 0.2) * (1 if i % 2 else -1), 0.05)
			tw.tween_property(s, "rotation", 0.0, 0.05); Snd.play("holz", -17, 0.6); if rich: spray(at - Vector2(0, 26), Color("ffd98a"), 6, 0.8)
		"schrein": if rich: spark("rays", at - Vector2(0, 26), 1.2, Color("8fd8ff", 0.6), 1.1)
		"grab": if rich: spark("motes", at - Vector2(0, 10), 1.6, Color("c8c0ff"), 1.4)
		"feuer": if rich: spray(at - Vector2(0, 16), Color("ff9a48"), 5, 0.7)
		"schmied": s.play("swing"); later(0.45, func(): if not Core.meet.is_empty(): Snd.play("hammer", -12); spray(at + Vector2(-14, -14), Color("9ad8ff"), 7, 0.9))
		"spieler": s.play("cast"); if rich: spray(at - Vector2(10, 30), Color("ffe08a"), 4, 0.6)
		"wanderer": s.play("block")
		"buch": if rich: spark("motes", at - Vector2(0, 24), 1.4, Color("ffd0a0"), 0.9); Snd.play("page", -16)
		"siegel": if rich: spark("ring", at, 1.3, Color("6a9aff"), 1.7); shake = maxf(shake, 1.5)
		"feind": s.play("swing"); shake = maxf(shake, 2.5)
	var L: Array = heroes.keys().filter(func(h): return h != scout and heroes[h].anim == "stance") # and somebody looks over the shoulder
	if L: var a: ActorSprite = heroes[L.pick_random()]; a.dir = [2, 4, 5].pick_random(); later(randf_range(0.7, 1.1), func(): if is_instance_valid(a) and a.anim == "stance": a.dir = 3)

func gone_by() -> void:
	for q in stand: if is_instance_valid(q): q.queue_free()
	stand = []; extra_still = []

func answer(k: String, i: int) -> void:
	if stand.is_empty() or not is_instance_valid(stand[0]): return
	var at: Vector2 = stand[0].position; var c := Color("ffd98a")
	match k:
		"truhe":
			var a: Array = Db.tiles.dungeon["289"]; var s: Sprite2D = stand[0]; s.region_rect = Rect2(a[0], a[1], a[2], a[3]); s.offset = Vector2(-a[4], -a[5]); Snd.play("holz", -5); Snd.play("inventory_metal"); Snd.play("inventory_coins", 2); spray(at - Vector2(0, 26), c, 24, 1.8); spark("rays", at - Vector2(0, 20), 1.0, c, 1.6)
			if i: shake = 12; Snd.play("quake", -4)
		"schrein": c = Color("8fd8ff"); spark("beam", at, 1.0, c, 1.8); Snd.play("heal")
		"grab":
			c = Color("c8c0ff"); spark("rays", at - Vector2(0, 40), 1.2, c, 1.8); Snd.play("shield"); if i: shake = 10; Snd.play("erwachen")
		"wanderer": Snd.play("inventory_coins")
		"feind": c = Color("ff6a3a"); if i: spark("smoke", at, 1.0, Color("a89888"), 2.4)
		"schmied": c = Color("7ad0ff"); Snd.play("hammer", 1); shake = 7; spray(at - Vector2(0, 26), Color("ffb45a"), 26, 1.8); spark("rays", at - Vector2(0, 24), 1.0, c, 1.6)
		"spieler": Snd.play("inventory_coins"); spray(at - Vector2(0, 26), c, 16, 1.6)
		"buch": c = Color("ff7a6a") if i else Color("ffd0a0"); Snd.play("page"); spark("rays", at - Vector2(0, 30), 1.1, c, 1.4)
		"siegel": c = Color("6a9aff"); spark("beam", at, 1.0, c, 2.4); spray(at, c, 20, 1.6); Snd.play("quake" if i else "stein", -3); if i: shake = 14; Snd.play("erwachen", -2)
		"feuer": c = B.torch; spark("dome" if i == 0 else "beam", at, 1.0, c, 2.0); var f := flame(at - Vector2(0, 16), 1.7 if i else 1.0, c); top.add_child(f); stand.append(f); Snd.play("burn")
	spark("ring", at, 0.7, c, 2.6); spark("motes", at - Vector2(0, 14), 1.0, c, 1.6)
	if [k, i] in [["schrein", 0], ["feuer", 1], ["feuer", 0], ["grab", 0]]:
		for h in heroes: spark("motes", heroes[h].position - Vector2(0, 10), 0.9, c, 1.1); spark("ring", heroes[h].position, 0.6, c, 1.0)

const GROUND := """shader_type canvas_item;
uniform vec3 low; uniform vec3 high; uniform vec2 fade; uniform vec3 vein; uniform float sky = 0.0; uniform float heap = 1.0; uniform vec4 film = vec4(0.0); uniform vec4 pool = vec4(0.0); uniform float glint = 0.0;
varying vec2 w;
uniform sampler2D grain : repeat_enable, filter_linear;
float n(vec2 p) { return textureLod(grain, p / 32.0, 0.0).r; }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	float l = dot(COLOR.rgb, vec3(0.34, 0.5, 0.16));
	float green = clamp((COLOR.g - COLOR.b) * 6.0, 0.0, 1.0);
	// four readings of the noise serve everything that lies on the ground
	float wide = n(w * vec2(0.012, 0.024) + 13.0); float mid = n(w * vec2(0.05, 0.1) + 5.0); float fine = n(w * vec2(0.21, 0.42)); float other = n(w * vec2(0.013, 0.028) + 51.0);
	float drift = heap * smoothstep(0.35, 0.75, wide * 0.65 + mid * 0.35);
	COLOR.rgb = mix(COLOR.rgb, l * mix(low, high, drift), clamp(fade.x + fade.y * green + 0.5 * drift * (1.0 - fade.x), 0.0, 0.95));
	if (film.a > 0.0) { // moss, frost or ash: patches with a ragged edge
		float g = smoothstep(0.50, 0.62, wide * 0.6 + mid * 0.28 + fine * 0.12); COLOR.rgb = mix(COLOR.rgb, (l * 0.75 + 0.06) * film.rgb * COLOR.a * (0.8 + 0.5 * fine), g * film.a);
	}
	float p = other * 0.72 + mid * 0.28;
	if (pool.a > 0.0 && p > 0.735) { // puddles: dark, smooth, with a bright rim and a sheen that wanders
		float in_it = smoothstep(0.735, 0.785, p); float s = smoothstep(0.62, 0.8, n(w * vec2(0.03, 0.075) + vec2(TIME * 0.12, TIME * 0.05)));
		COLOR.rgb = mix(COLOR.rgb, pool.rgb * l * (0.55 + 0.9 * s), in_it * pool.a) + pool.rgb * l * 0.5 * pool.a * in_it * smoothstep(0.82, 0.77, p);
	}
	if (glint > 0.0) { // crystals of snow and ice catch the light
		float q = n(w * vec2(0.9, 1.7)) * n(w * vec2(0.61, 1.13) + 9.0); COLOR.rgb += glint * l * smoothstep(0.62, 0.75, q) * (0.5 + 0.5 * sin(TIME * 2.2 + 40.0 * mid));
	}
	if (sky > 0.0) { // the lights of the sky wander over the snow
		float a = sin(w.x * 0.011 + w.y * 0.02 + TIME * 0.35 + 3.0 * n(w * vec2(0.004, 0.008) + TIME * 0.05));
		COLOR.rgb *= mix(vec3(1.0), mix(vec3(1.1, 0.75, 1.3), vec3(0.5, 1.55, 0.95), smoothstep(-0.8, 0.8, a)), sky * smoothstep(0.0, 1.0, abs(a)));
	}
	if (vein.r + vein.g + vein.b > 0.0) {
		float d = abs(n(w * vec2(0.021, 0.042) + 7.0) + 0.35 * mid - 0.675);
		float here = smoothstep(0.42, 0.62, 1.0 - other);
		float beat = 0.8 + 0.2 * sin(TIME * 1.6 + w.x * 0.02);
		COLOR.rgb += vein * here * beat * (smoothstep(0.02, 0.0, d) + 0.22 * smoothstep(0.1, 0.0, d)) * COLOR.a;
	}
}"""
## What lies on the ground of a region: its tint where it is bare, its drifts, how much of the old colour is lost (all, green), veins of light
const SOIL := {0: [Vector3.ONE, Vector3(1.25, 1.2, 1.1), Vector2.ZERO, Vector3.ZERO], 1: [Vector3(1.05, 0.95, 1.15), Vector3(1.7, 1.45, 1.75), Vector2(0.25, 0.0), Vector3(0.10, 0.26, 0.50)],
	2: [Vector3.ONE, Vector3(1.1, 1.2, 0.8), Vector2.ZERO, Vector3(0.10, 0.34, 0.02)], 3: [Vector3(0.95, 0.85, 0.8), Vector3(1.5, 1.2, 1.1), Vector2(0.25, 0.0), Vector3(1.25, 0.36, 0.04)],
	4: [Vector3(0.95, 1.0, 1.1), Vector3(1.5, 1.7, 1.95), Vector2(0.1, 0.0), Vector3.ZERO], 6: [Vector3(0.80, 0.88, 1.06), Vector3(1.18, 1.18, 1.22), Vector2(0.45, 0.0), Vector3.ZERO], 5: [Vector3(0.92, 0.80, 0.76), Vector3(1.75, 1.62, 1.6), Vector2(0.35, 0.57), Vector3.ZERO], 10: [Vector3(0.9, 1.0, 1.0), Vector3(2.3, 2.25, 2.0), Vector2(0.25, 0.0), Vector3.ZERO],
	12: [Vector3(1.0, 0.7, 0.7), Vector3(0.7, 0.3, 0.3), Vector2(0.2, 0.0), Vector3(1.05, 0.05, 0.04)], 13: [Vector3(0.75, 0.8, 0.95), Vector3(0.6, 0.65, 0.8), Vector2(0.5, 0.0), Vector3(0.16, 0.75, 1.7)],
	11: [Vector3(1.0, 0.85, 0.98), Vector3(1.5, 1.05, 1.45), Vector2(0.3, 0.0), Vector3.ZERO], 14: [Vector3(1.05, 0.95, 0.72), Vector3(2.1, 1.7, 0.95), Vector2(0.3, 0.0), Vector3.ZERO], 16: [Vector3.ONE, Vector3.ONE, Vector2(0.0, 0.0), Vector3.ZERO],
	15: [Vector3(0.5, 0.52, 0.5), Vector3(0.8, 0.85, 0.75), Vector2(0.4, 0.5), Vector3(0.25, 1.35, 0.2)]}
## What grows, lies or stands on it: patches (colour, how much), puddles (colour, how much), glitter
const COVER := {0: [Color(0.72, 0.95, 0.52, 0.42), Color(0.6, 0.85, 1.0, 0.7), 0.0], 1: [Color(0.5, 1.2, 1.0, 0.6), Color(0.7, 0.85, 1.35, 0.8), 0.0], 2: [Color(0.75, 1.25, 0.3, 0.65), Color(0.65, 1.3, 0.25, 0.8), 0.0], 3: [Color(0.45, 0.38, 0.40, 0.6), Color(0, 0, 0, 0), 0.0],
	4: [Color(1.5, 1.9, 2.3, 0.6), Color(0.7, 1.1, 1.6, 0.7), 0.7], 5: [Color(0.42, 0.38, 0.40, 0.5), Color(0, 0, 0, 0), 0.0], 6: [Color(1.05, 1.15, 1.35, 0.35), Color(0.6, 0.85, 1.3, 0.55), 0.9], 11: [Color(1.5, 0.6, 1.2, 0.5), Color(1.6, 0.7, 1.2, 0.7), 0.0], 15: [Color(0.4, 1.0, 0.35, 0.5), Color(0, 0, 0, 0), 0.0], 16: [Color(1.1, 1.05, 1.35, 0.3), Color(0.8, 0.7, 1.5, 0.5), 0.9]}
static var soils := {}
static func grain() -> ImageTexture: # soft noise worked out once: a phone reads it far faster than it could compute it for every pixel
	const N := 32; const Q := 8; var R := RandomNumberGenerator.new(); R.seed = 77; var V := PackedFloat32Array(); for i in N * N: V.append(R.randf())
	var D := PackedFloat32Array(); D.resize(N * N * Q * Q); var F := PackedFloat32Array(); for i in Q: var f := (i + 0.5) / Q; F.append(f * f * (3 - 2 * f))
	for y in N:
		for x in N:
			var a := V[y * N + x]; var b := V[y * N + (x + 1) % N]; var c := V[(y + 1) % N * N + x]; var d := V[(y + 1) % N * N + (x + 1) % N]
			for v in Q: for u in Q: D[(y * Q + v) * N * Q + x * Q + u] = lerpf(lerpf(a, b, F[u]), lerpf(c, d, F[u]), F[v])
	var m := Image.create_from_data(N * Q, N * Q, false, Image.FORMAT_RF, D.to_byte_array()); m.convert(Image.FORMAT_RH); return ImageTexture.create_from_image(m)
## Veins, drifts and northern lights can be put out at any moment, while everybody walks on.
var thrifty := false
func plain(m: ShaderMaterial, on: bool) -> void:
	for k in ["vein", "sky", "heap", "film", "pool", "glint"]:
		if not m.has_meta(k): m.set_meta(k, m.get_shader_parameter(k))
		m.set_shader_parameter(k, m.get_meta(k) * (0.0 if on else 1.0))
func soil(ground_only := false) -> ShaderMaterial: # null: as it has been drawn
	if not SOIL.has(last_biome) or scene >= 0 or not ground_only and B.t != "grassland": return null
	var k := last_biome * 2 + int(ground_only)
	if not soils.has(k):
		var L: Array = SOIL[last_biome]; var m := ShaderMaterial.new(); m.shader = soils.get("sh", Shader.new()); soils.sh = m.shader; if m.shader.code == "": m.shader.code = GROUND
		m.set_shader_parameter("low", L[0]); m.set_shader_parameter("high", L[1]); m.set_shader_parameter("fade", L[2]); m.set_shader_parameter("vein", L[3] if ground_only else Vector3.ZERO); m.set_shader_parameter("sky", 0.42 if last_biome == 16 else 0.0); m.set_shader_parameter("heap", 0.0 if last_biome == 16 or not ground_only else 1.0)
		var O: Array = COVER.get(last_biome, [Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0.0]) if ground_only else [Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0.0]; for i in 2: m.set_shader_parameter(["film", "pool"][i], Vector4(O[i].r, O[i].g, O[i].b, O[i].a))
		m.set_shader_parameter("glint", O[2])
		if not soils.has("grain"): soils.grain = grain()
		m.set_shader_parameter("grain", soils.grain); soils[k] = m; plain(m, thrifty)
	return soils[k]
func tile(id: int, x: float, y: float, to: Node2D, set_of: String = B.t) -> Sprite2D:
	var a: Array = Db.tiles[set_of][str(id)]; var s := Sprite2D.new()
	s.texture = Db.tex("tiles_" + set_of); s.region_enabled = true; s.region_filter_clip_enabled = true
	s.region_rect = Rect2(a[0], a[1], a[2], a[3]); s.centered = false; s.offset = Vector2(-a[4], -a[5]); s.position = ActorSprite.iso(Vector2(x + 0.5, y + 0.5))
	s.material = soil(); to.add_child(s); return s

## Which place a row belongs to and how far into it the row lies.
func place_at(y: int) -> Array:
	return land.at(y)

## Every kind of place has its own light: it tints the darkness of the region and pulls its fires towards another colour.
func fire_of(P: Dictionary) -> Color:
	return B.torch.lerp(Rooms.TONE[P.n][1], 0.6 if last_biome == 0 else 0.3) if scene < 0 and Rooms.TONE.has(P.n) else B.torch
func dusk(dt: float) -> void: # the light follows the party from place to place
	var P: Dictionary = place_at(-floori(way) - 2)[0]; var to: Color = Color.WHITE.lerp(Rooms.TONE[P.n][0], [1.0, 0.8].get(last_biome) if last_biome in [0, 1] else 0.5) if Rooms.TONE.has(P.n) else Color.WHITE # later regions keep their own colour
	tone = to if fade > 0.95 else tone.lerp(to, 1 - exp(-dt * 2.0))
func build_row(y: int) -> void:
	var at := place_at(y); var R := RandomNumberGenerator.new(); R.seed = hash([y, land.seed_of]); rows[y] = land_row(y, at[0], at[1], R)

## A row of the rolled way: the ground, the walls with their corners, what stands there.
func land_row(y: int, P: Dictionary, r: int, R: RandomNumberGenerator) -> Array:
	if not soils.has("grain"): soils.grain = grain()
	var n := earth.row(y, R, soil(true), Ground.fluid(last_biome % 100 if last_biome < 200 else 0, soils.grain)); for m in n: base.add_child(m)
	var hall: bool = B.t in ["dungeon", "cave"]; var one := func(a: Array): return a[R.randi() % a.size()]
	var up := func(s: Node2D, x: int) -> void: # onto the level of the ground
		var l := land.level(x, y); if l > -5 and s is Sprite2D: s.offset.y -= l * Land.RISE
	if hall:
		var G: Array = Land.EDGE[B.t]
		for x in range(Land.X0, 11):
			if land.kind(x, y) != Land.WALL: continue
			var a: bool = land.kind(x + 1, y) != Land.WALL; var b: bool = land.kind(x, y + 1) != Land.WALL; var id := 0; var torch := false
			if a and b: id = one.call(G[0])
			elif a: torch = B.t == "dungeon" and posmod(y, 5) == 1 and x >= -4; id = 102 if torch else one.call(P.wx if R.randf() < 0.75 else G[2])
			elif b: torch = B.t == "dungeon" and x == -2 and P.n != "arena"; id = 103 if torch else one.call(P.wy if R.randf() < 0.75 else G[3])
			elif x < Land.X1 and land.kind(x + 1, y + 1) != Land.WALL: id = one.call(G[1])
			if id == 0: continue
			if b and P.has("face") and P.face.has(x): id = P.face[x]
			var s := tile(id, x, y, ents); var l := maxi(0, land.level(x + 1, y) if a else 0); s.offset.y -= l * Land.RISE; var k := earth.shine(x + 1); s.self_modulate = Color(k, k, k); n.append(s)
			if x >= 6: veils.append([s, y])
			if torch:
				var at := ActorSprite.iso(Vector2(x + 0.5, y + 0.5)) + Vector2(4 if a else -4, -48 - l * Land.RISE); n.append_array(lamp(at, at + Vector2(34 if a else -28, 34), P, x < 6, R))
	for q in P.things:
		if q[2] != r: continue
		var flat: bool = q[0] in [264, 265]; if not Db.tiles[B.t].has(str(q[0])): continue
		var s := tile(q[0], q[1], y, ground if flat else ents); up.call(s, q[1]); s.self_modulate = Color(q[3], q[3], q[3] * 1.03); n.append(s)
		if P.n == "pilze" and B.t == "cave" and q[0] in range(132, 136): # they shine by themselves
			var hue: Color = B.torch.lerp(Color("5ff0e0"), 0.55) if last_biome == 1 else B.torch; s.self_modulate = Color.WHITE.lerp(hue, 0.35) * 1.5; if not Core.opts.eco and (q[1] + y) % 2 == 0: var g := glow(s.position - Vector2(0, 12 + land.level(q[1], y) * Land.RISE), Color(hue, 0.42), 0.34); g.scale.y *= 0.7; top.add_child(g); n.append(g)
		if flat: ground.move_child(s, 1)
		elif q[1] in [6, 7]: veils.append([s, y])
		if BREAKS.has(B.t) and BREAKS[B.t].has(q[0]): frail.append([s, BREAKS[B.t][q[0]]])
	for q in P.fires:
		if q[1] != r: continue
		var l := land.level(q[0], y) * Land.RISE; var at := ActorSprite.iso(Vector2(q[0] + 0.5, y + 0.5)) - Vector2(0, l)
		var s := tile(151, q[0], y, ents) if B.t == "dungeon" else tile(102, q[0], y, ents, "grassland" if B.t == "cave" else B.t); s.offset.y -= l; n.append(s)
		var f := flame(at - Vector2(0, 14), 1.5 if P.n == "nacht" else 0.9); (top if l else ents).add_child(f); n.append(f)
		var glim := lamp(at - Vector2(0, 16), at - Vector2(0, 14), P, posmod(y, 2) == 0 or P.n == "arena" and q[0] < 6, R, false); n.append_array(glim); if q[0] >= -3 and l >= 0: pyres.append([s, f, glim, at, Vector2(q[0], y)])
	for q in P.get("over", []): if q[2] == r: n.append(tile(q[0], q[1], y, ents, "dungeon"))
	if last_biome == 11 and scene < 0 and not P.has("round"): # the brood
		for q in [[0, 0.45], [6, 0.4], [-1, 0.3], [-3, 0.3]]: if R.randf() < q[1] and land.kind(q[0], y) == Land.FLOOR and land.level(q[0], y) == 0: var o := egg(ActorSprite.iso(Vector2(q[0] + 0.15 + R.randf() * 0.5, y + 0.3 + R.randf() * 0.4)), R.randf_range(0.7, 1.15), R.randf() * 9); ents.add_child(o); n.append(o)
	if Core.opts.eco: return n # the thrifty picture does without light that only decorates
	for q in P.get("m", []):
		if floori(q[1]) == r - P.off: var g := glow(ActorSprite.iso(Vector2(q[0] + 0.5, y + 0.5)) - Vector2(0, q[4] if q.size() > 4 else 10), Color(q[2], 0.5), q[3]); g.scale.y *= 0.7 if q.size() < 5 else 1.6; top.add_child(g); n.append(g)
	for q in P.get("s", []):
		if q[1] != r - P.off: continue
		var at := ActorSprite.iso(Vector2(q[0] + 0.5, y + 0.5)); var ray := Polygon2D.new(); ray.material = Spark.additive; ray.position = at
		ray.polygon = RAY; ray.vertex_colors = PackedColorArray(range(9).map(func(i): return Color(q[2], 0.34 if i == 4 else 0.0))); ray.polygons = RAY_NET
		top.add_child(ray); n.append(ray); var g := glow(at, Color(q[2], 0.3), 0.42); g.scale.y *= 0.5; ground.add_child(g); n.append(g)
	if posmod(y, 4) == 1: # something always rises from what lies there
		var wet := range(-5, 12).filter(func(x): return land.kind(x, y) == Land.POOL)
		if wet.size() >= 2: n.append(rise(ActorSprite.iso(Vector2(wet[wet.size() / 2] + 0.5, y + 0.5)) + Vector2(0, 26), wet.size() * 14.0))
	var hot: float = Ground.FLUID.get(last_biome % 100, Ground.FLUID[0])[2]
	if hot > 0.2 and posmod(y, 3) == 0: # it lights the banks
		for x in [-3, 8, 11]:
			if land.kind(x, y) == Land.POOL: var g := glow(ActorSprite.iso(Vector2(x + 0.5, y + 0.5)) + Vector2(0, 14), Color(Ground.FLUID[last_biome % 100][1], 0.5 * hot), 1.0); g.scale.y *= 0.55; top.add_child(g); n.append(g)
	return n
func lamp(at: Vector2, low: Vector2, P: Dictionary, real_light: bool, R: RandomNumberGenerator, fire := true) -> Array: # a flame, its glow and its light
	var out := []; var g := glow(at, Color(fire_of(P), 0.6), 0.34); top.add_child(g); out.append(g)
	if fire: var f := flame(at + Vector2(0, 4), 0.62); top.add_child(f); out.append(f)
	if real_light: var l := light(fire_of(P), 1.35, 2.1); l.position = low; ents.add_child(l); out.append(l); flames.append([g, l, R.randf() * 9])
	return out

func rise(at: Vector2, half: float) -> CPUParticles2D: # bubbles, or embers over something molten
	var Q: Array = Ground.FLUID.get(last_biome % 100, Ground.FLUID[0]); var hot: float = Q[2]; var p := CPUParticles2D.new(); p.texture = light_tex; p.material = Spark.additive; p.position = at; p.amount = 9; p.lifetime = 2.6 if hot > 0.6 else 1.5; p.preprocess = 3.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; p.emission_rect_extents = Vector2(half, 26); p.direction = Vector2(0.15, -1); p.spread = 14; p.gravity = Vector2.ZERO; p.initial_velocity_min = 6 + 14 * hot; p.initial_velocity_max = 14 + 34 * hot
	p.scale_amount_min = 0.014; p.scale_amount_max = 0.034; var c: Color = Q[1]; var g := Gradient.new(); g.offsets = PackedFloat32Array([0, 0.3, 0.8, 1]); g.colors = PackedColorArray([Color(c, 0), Color(c.lerp(Color.WHITE, 0.4), 0.9), Color(c, 0.6), Color(c, 0)]); p.color_ramp = g; top.add_child(p); return p

## A picture without a fight: 0 the camp of the title, 1 to 5 the prologue.
func picture(n: int) -> void:
	clear_act(); scene = n; scene_t = 0; force = [5, 5, 5, 5, 0, 0][n]; last_biome = -1; goal = roundf(way); way = goal
	scenery(); fade = 1.0; amb.color = B.amb * [Color.WHITE, Color.WHITE, Color(0.42, 0.5, 0.95), Color(0.5, 0.6, 0.95), Color.WHITE, Color(1.0, 0.6, 0.6)][n]; amb.color.a = 1
	for h in heroes: heroes[h].hide()
	for a in foes: if is_instance_valid(a): a.hide()
	var add := func(a: ActorSprite, x: float, y: float, d: int, anim: String, go := Vector2.ZERO) -> ActorSprite:
		a.pos = Vector2(x, y - way); a.dir = d; a.play(anim); a.t = randf() * 0.4; a.animate(0); a.set_meta("go", go); ents.add_child(a); cast.append(a); return a
	var man := func(h: int) -> ActorSprite: var a := make_hero(h); a.get_child(1).hide(); return a
	var foe := func(id: String) -> ActorSprite: var a := ActorSprite.new(); a.set_body(id); return a
	if n < 3: # around the fire
		var who: Array = range(6).filter(Core.known) if n == 0 else [0, 2, 0, 2, 0]
		for i in who.size():
			var v := Vector2.from_angle(PI * 0.75 + TAU * (i + 0.5) / maxi(3, who.size())) * 1.75; add.call(man.call(who[i]), 3.2 + v.x, -1.8 + v.y, ActorSprite.facing(-v), "stance")
		var at := ActorSprite.iso(Vector2(3.2, -1.8 - way)); var c := tile(102, 2.7, -2.3 - way, ents); cast.append(c)
		var l := light(B.torch, 2.0, 3.0); l.position = at - Vector2(0, 16); ents.add_child(l); var g := glow(at - Vector2(0, 14), Color(B.torch, 0.8), 0.45); top.add_child(g); var f := flame(at - Vector2(0, 8), 1.5); f.z_index = 0; ents.add_child(f); cast += [l, g, f]; hearth = [l, g, f]
	elif n == 3:
		for i in 9:
			var x := 0.8 + (i % 3) * 2.1 + randf() * 0.7; var y := -5.2 + (i / 3) * 2.3 + randf() * 0.7; cast.append(tile([140, 141, 142, 143][i % 4], x - 0.9, y - 0.9 - way, ents))
			var a: ActorSprite = add.call(foe.call(["zombie", "zombie_dark"][i % 2]), x, y, 5, "spawn", Vector2(0.12, 0.42)); a.t = -0.25 * i
	elif n == 4: add.call(man.call(0), 3.2, -1.6, 3, "run")
	else:
		var b: ActorSprite = add.call(foe.call("skeleton_knight_boss"), 3.2, -2.6, 7, "stance"); b.scale = Vector2(1.5, 1.5)
		for i in 4: add.call(foe.call(["skeleton", "skeleton_archer"][i % 2]), [1.4, 5.0, 1.9, 4.4][i], [-2.2, -2.4, -4.2, -4.4][i], 7, "stance")
		var l := light(Color("ff4a26"), 1.6, 2.6); l.position = b.position - Vector2(0, 30); ents.add_child(l); cast.append(l)

func clear_act() -> void:
	for a in cast: if is_instance_valid(a): a.queue_free()
	cast = []; hearth = []; scene = -1

func end_act() -> void: # back to the fight
	late = []
	clear_act(); force = -1; last_biome = -1; goal = way; scenery(); line_up()
	for h in heroes: heroes[h].show(); heroes[h].pos = heroes[h].get_meta("place") + Vector2(0, -way)
	for a in foes: if is_instance_valid(a): a.queue_free()
	place_foes()

func play_act(dt: float) -> void:
	scene_t += dt
	if scene == 4: goal += dt * 1.6; way = goal
	for a in cast:
		if not is_instance_valid(a): continue
		if a is ActorSprite:
			if scene == 4: a.pos = Vector2(3.2, -1.6 - way)
			elif a.anim == "spawn" and a.done(): a.play("run", 0.55)
			elif a.anim == "run": a.pos += a.get_meta("go") * dt
			a.animate(maxf(0, dt) if a.t >= 0 else dt); if a.t < 0: a.hide()
			else: a.show()
	if hearth: # it burns, or it dies
		var k := (1 + 0.12 * sin(tm * 9) + 0.08 * sin(tm * 23)) * (1.0 if scene != 2 else clampf(1.0 - scene_t / 2.5, 0, 1)); hearth[0].energy = 2.0 * k; hearth[1].modulate.a = 0.8 * k; hearth[2].modulate.a = minf(1, k)

## Ash, embers or snow drifting through the picture.
func weather() -> void:
	if air: air.queue_free(); air = null
	if Core.opts.eco: return
	# how many, where to, how fast, how big, colour
	var like: String = {tiefe = "katakomben", glas = "bruthoehlen", sonne = "frostgruft", nordlicht = "schneepass"}.get(B.m, B.m) # the changed regions have music of their own, but the air of the old ones
	var A: Array = {aschefelder = [44, Vector2(0.6, -1), 34, 1.9, Color(1.0, 0.55, 0.2, 0.55)], glutminen = [26, Vector2(0.6, -1), 30, 1.7, Color(1.0, 0.55, 0.2, 0.55)], schneepass = [70, Vector2(0.5, 1), 42, 2.2, Color(0.9, 0.95, 1.0, 0.55)],
		katakomben = [22, Vector2(1, 0.3), 9, 1.3, Color(1.0, 0.86, 0.62, 0.32)], bruthoehlen = [26, Vector2(0.2, -1), 14, 1.8, Color(0.66, 0.5, 1.0, 0.45)], pestgewoelbe = [22, Vector2(0.1, -1), 16, 2.0, Color(0.6, 0.95, 0.3, 0.36)], frostgruft = [30, Vector2(0.2, 1), 14, 1.4, Color(0.7, 0.9, 1.0, 0.5)]}[like]
	air = CPUParticles2D.new(); air.material = Spark.unshaded if like == "schneepass" else Spark.additive; air.amount = A[0]; air.lifetime = 7.0; air.preprocess = 7.0; air.z_index = 20
	air.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; air.emission_rect_extents = Vector2(300, 190); air.direction = A[1]; air.spread = 18 if A[2] > 20 else 60; air.gravity = Vector2.ZERO
	air.initial_velocity_min = minf(18, A[2] * 0.4); air.initial_velocity_max = A[2]; air.scale_amount_min = 0.8; air.scale_amount_max = A[3]; air.color = Color(B.torch, A[4].a) if last_biome >= 10 and last_biome < 100 else A[4]
	add_child(air)

var tight := false # the device does not keep up: fewer extras, until the next start
var slow := 0.0
func _process(dt: float) -> void:
	if juice and juice.get_parent().ban[3] < 2.3: # an announcement comes: words already up there make room
		for q in texts: if is_instance_valid(q[0]) and seen(q[0].position).y < juice.get_parent().inset.y + 285: q[0].modulate.a = move_toward(q[0].modulate.a, 0.0, dt * 7)
	if not tight and not Core.opts.eco: slow = maxf(0, slow + (real if real > 0.027 and real < 0.2 else -real * 2)); tight = slow > 6
	if thrifty != (tight or Core.opts.eco):
		thrifty = not thrifty
		for m in soils.values(): if m is ShaderMaterial: plain(m, thrifty)
	if tight and ActorSprite.soft: ActorSprite.soft = false
	tm += dt
	if scene >= 0: play_act(dt)
	if mark_node.get_parent() == null: mark_node.draw.connect(draw_mark); mark_node.material = Spark.make("text", Vector2.ZERO, 1, Color.WHITE).material; ground.add_child(mark_node); mark_node.z_index = 1
	mark_node.queue_redraw()
	if mood_t > 0 and scene < 0: # great skills colour the whole scene
		mood_t -= dt
	if scene < 0: dusk(dt); amb.color = B.amb * tone * Color.WHITE.lerp(mood, clampf(mood_t * 3, 0, 1)); amb.color.a = 1
	while late and late[0][0] <= tm: show_now(late.pop_front()[1])
	mist(); if air: air.position = (Vector2(360, 280) - position) / zoom
	if haze: haze.position = (Vector2(360, 330) - position) / zoom
	fade = maxf(0, fade - dt * 1.6); shake = maxf(0, shake - real * (12 + shake * 3.2)); wob += real
	for i in 3: var h := minf(real, 0.05) / 3; cam_v += (-cam * 260 - cam_v * 17) * h; cam += cam_v * h; near_v += (-near * 200 - near_v * 16) * h; near += near_v * h
	if scene < 0 and not Core.opts.eco:
		bats -= dt; if bats <= 0: bats = randf_range(16, 34); fly()
	if gate >= 0: fade = maxf(fade, clampf(1.15 - (goal - way) / 3.0, 0, 1)) # into the dark behind it
	var run := goal - way > 0.02
	way = move_toward(way, goal, dt * clampf((goal - way) * 2.0, 4.0, 10.0))
	if run: # their steps, on whatever the ground is made of
		pace -= dt
		if pace <= 0:
			pace = randf_range(0.13, 0.2); Snd.play({grassland = "step_soft", snowplains = "step_snow"}.get(B.t, "step_stone"), randf_range(-17, -14), randf_range(0.3, 0.6))
			if not (Core.opts.eco or tight or heroes.is_empty()): # and what the steps stir up
				for who in heroes.values(): if who.anim == "run" and randf() < 0.6: var puff := Spark.make("puff", who.position + Vector2(-2, 2), 0.7, Color("ffffff", 1.0) if B.t == "snowplains" else Color("a8957c", 0.42)); puff.r = 1.0; ents.add_child(puff)
	stride = move_toward(stride, 1.0 if run else 0.0, real * 3)
	var y0 := int(floor(-way))
	for y in range(y0 - 13, y0 + 11): if not rows.has(y): build_row(y)
	for y in rows.keys(): if y > y0 + 13 or y < y0 - 15: for n in rows[y]: n.queue_free(); rows.erase(y)
	veils = veils.filter(func(v): return is_instance_valid(v[0]) and not v[0].is_queued_for_deletion())
	for v in veils: var ahead: float = -way - v[1]; v[0].modulate.a = move_toward(v[0].modulate.a, 0.12 if ahead < 5.6 else 1.0, dt * 3.5) # nothing stands between the player and the fight
	flames = flames.filter(func(f): return is_instance_valid(f[0]) and not f[0].is_queued_for_deletion())
	for f in flames:
		var k := 1 + 0.12 * sin(tm * 9 + f[2]) + 0.08 * sin(tm * 23 + f[2]); f[0].scale = Vector2(0.34, 0.34) * k; f[1].energy = 1.35 * k
	wait_here(dt); glint(dt); smoulder(dt)
	for h in heroes:
		var a: ActorSprite = heroes[h]; var home: Vector2 = a.get_meta("place") + Vector2(0, -way); var no: int = Core.party.find(h)
		if stride > 0: home += Vector2(sin(tm * 2.1 + h * 1.9) * 0.22, 0.16 * no - 0.2 + sin(tm * 1.5 + h * 2.7) * 0.3) * smoothstep(0, 1, stride) # nobody marches in step
		if h == scout and not run and a.anim != "die": # goes up to it, and stays there
			var to := FIND + (Vector2(-0.95, 1.7) if Core.meet.k == "schrein" else Vector2(-0.95, 0.75)) - Vector2(0, goal); var gone := a.pos.distance_to(to) > 0.05
			a.pos = a.pos.move_toward(to, dt * 3.6); a.dir = 3
			if gone and a.anim != "run": a.play("run", 1.05)
			elif not gone and (a.anim == "run" or a.anim != "stance" and a.done()): a.play("stance")
			a.animate(dt); a.get_child(1).queue_redraw(); continue
		if a.anim == "die": # the fallen stay behind until the others carry them on
			if run: a.play("run", 1.3)
			else: a.animate(dt); continue
		if a.pos.y > home.y + 5 or a.pos.y < home.y - 8: a.pos = home
		a.pos = a.pos.move_toward(home + step_of(a, dt), dt * (14.0 if a.get_meta("step_t", 0.0) > 0 else (9.0 if not run else 40.0)))
		if run and a.anim != "run": a.play("run", 1.22 + 0.05 * (h % 4)); a.t = h * 0.11; a.dir = 3
		elif not run and (a.anim == "run" or a.anim != "stance" and a.done()): a.play("stance")
		a.animate(dt); a.get_child(1).queue_redraw()
		var ec: float = a.get_meta("echo", 0.0)
		if ec > 0:
			a.set_meta("echo", ec - dt)
			if int(ec / 0.05) != int((ec - dt) / 0.05) and not Core.opts.eco and not tight:
				var g := a.echo(Color(Core.EL[Core.HEROES[h].el], 0.4)); top.add_child(g); var tw := g.create_tween(); tw.tween_property(g, "modulate:a", 0.0, 0.25); tw.tween_callback(g.queue_free)
	for a in foes:
		if not is_instance_valid(a) or a.has_meta("dead"): continue
		var d: Dictionary = a.get_meta("foe")
		if not a.has_meta("home"): a.set_meta("home", a.pos)
		a.pos = a.pos.move_toward(a.get_meta("home") + step_of(a, dt), dt * 12)
		if a.anim == "hit" and a.t > 0.18 or a.anim not in ["stance", "hit"] and a.done(): a.play("stance")
		a.tint = Color(0.6, 0.95, 1.7) if d.froz > 0 else (Color(1.5, 0.95, 0.7) if d.burn > 0 else (Color(0.8, 1.3, 0.7) if d.tox > 0 else (Color(1.7, 1.35, 0.7) if d.open > 0 and sin(tm * 14) > 0 else a_tint(d))))
		wind_up(a, d)
		if d.flee > 0 and a.anim != "run" and a.anim != "hit": a.play("run", 1.2); a.dir = 3 if fmod(tm, 1.6) < 0.8 else 7
		if d.flee > 0: a.set_meta("home", SPOTS[foes.find(a) % SPOTS.size()] + Vector2(sin(tm * 2.4) * 0.8, -goal))
		if d.froz <= 0: a.animate(dt)
		else: a.animate(0)
		a.get_child(0).queue_redraw()
	for a in ents.get_children():
		if a is ActorSprite and a.has_meta("dead"):
			var sl: Vector2 = a.get_meta("slide", Vector2.ZERO); a.pos += sl * dt; a.set_meta("slide", sl * exp(-5 * dt)); a.animate(dt)
			if a.pos.y > -way + 6: a.queue_free()
	for a in extra_still:
		if not is_instance_valid(a): continue
		a.animate(dt); if a.anim != "stance" and a.done(): a.play("stance")
	for a in extra.duplicate(): a.animate(dt); if a.progress() >= 1: extra.erase(a); a.queue_free()
	var z := zoom * (1 + clampf(near, -0.02, 0.06) * float(Core.opts.shake)); var mid := ActorSprite.iso(Vector2(3.3, -1.7 - way)); var set_down := center
	if look > 0 and late.is_empty():
		var was := look; look -= minf(real, 0.05); var him := foe_at(0)
		if him and look < SIGHT - 1.45 and was >= SIGHT - 1.45: # he has landed; now everybody shall know it
			him.play("cast"); voice(him, "war", 2); Snd.play("roar", -1, 0.5); thump(2, Vector2(0, 0.8)); Snd.duck(0.8); for i in 3: later(i * 0.12, func(): if is_instance_valid(him): spark("ring", him.position, 0.7, Color("ffcf9a"), 3.0 + i * 1.6))
		if him and Core.opts.shake: # whoever has switched off the shaking wants a calm picture
			var w := smoothstep(0, 1, clampf((SIGHT - look) / 0.55, 0, 1)) * smoothstep(0, 1, clampf(look / 0.55, 0, 1)); z *= 1 + 0.32 * w
			mid = mid.lerp(ActorSprite.iso(him.pos) - Vector2(0, 34 * him.scale.y), w); set_down += Vector2(0, center.y * -0.2 * w)
	if fall > 0:
		var had := fall; fall -= minf(real, 0.05); var ok := is_instance_valid(prey) and prey.is_inside_tree()
		if ok and had >= REWARD and fall < REWARD: spoils(prey)
		if ok and Core.opts.shake and Core.opts.scenes:
			var w2 := smoothstep(0, 1, clampf((FALL - fall) / 0.3, 0, 1)) * smoothstep(0, 1, clampf(fall / 0.7, 0, 1)); z *= 1 + 0.3 * w2
			mid = mid.lerp(ActorSprite.iso(prey.pos) - Vector2(0, 22 * prey.scale.y), w2); set_down += Vector2(0, center.y * -0.1 * w2)
	scale = Vector2(z, z)
	low = lerpf(low, (zoom * 88 if Core.lab and Core.lab.at != "fight" else (zoom * 34 if Core.night and Core.night.at != "fight" else 0.0)) if scene < 0 else 0.0, minf(1, real * 5))
	position = set_down + Vector2(-zoom * 14, zoom * 88) * (low / (zoom * 88)) - mid * z + (cam + Vector2(sin(wob * 71) + 0.5 * sin(wob * 113 + 1), cos(wob * 83) + 0.5 * sin(wob * 127 + 2)) * shake * 0.55) * float(Core.opts.shake)

func step_of(a: ActorSprite, dt: float) -> Vector2:
	var t: float = a.get_meta("step_t", 0.0) - dt; a.set_meta("step_t", t)
	return a.get_meta("step") if t > 0.12 and a.has_meta("step") else Vector2.ZERO
