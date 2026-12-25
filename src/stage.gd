class_name Stage
extends Node2D
## The fight above the menus: a hall that scrolls past, the party on the left, foes on the right.

const WIDE := 9
const LOOK := [
	["m_", {main = "m_greatsword", feet = "m_plate_boots", legs = "m_plate_greaves", hands = "m_plate_gauntlets", chest = "m_plate_cuirass", head = "m_plate_helm"}, "swing", Color.WHITE],
	["w_", {main = "w_greatstaff", feet = "w_mage_boots", legs = "w_mage_skirt", hands = "w_mage_sleeves", chest = "w_mage_vest", head = "w_head_long"}, "cast", Color(1.25, 0.95, 0.8)],
	["m_", {main = "m_maul", feet = "m_mage_boots_alt1", legs = "m_mage_skirt_alt1", hands = "m_mage_sleeves_alt1", chest = "m_mage_vest_alt1", head = "m_mage_hood_alt1"}, "swing", Color(1.15, 1.1, 0.95)],
	["w_", {main = "w_longbow", feet = "w_leather_boots", legs = "w_leather_pants", hands = "w_leather_gloves", chest = "w_leather_chest", head = "w_leather_hood"}, "shoot", Color.WHITE],
	["w_", {main = "w_staff", feet = "w_mage_boots", legs = "w_mage_skirt", hands = "w_mage_sleeves", chest = "w_mage_vest", head = "w_head_long"}, "cast", Color(0.75, 1.05, 1.45)],
	["w_", {main = "w_wand", feet = "w_chain_boots", legs = "w_chain_greaves", hands = "w_chain_gloves", chest = "w_chain_cuirass", head = "w_head_long"}, "cast", Color(1.1, 0.95, 1.35)]]
const PLACES := [Vector2(3.0, -0.8), Vector2(1.6, 0.4), Vector2(4.5, 0.4), Vector2(3.1, 1.6)] # by order in the party
const SPOTS := [Vector2(3.0, -3.3), Vector2(4.4, -4.0), Vector2(1.6, -4.3), Vector2(3.1, -5.1), Vector2(4.8, -5.5)]
const VOICE := {skeleton = "skeleton", zombie = "zombie", goblin = "goblin", hobgoblin = "goblin", antlion = "antlion", fire = "antlion", ice = "antlion", wyvern = "wyvern", minotaur = "minotaur"}

var B: Dictionary
var way := 0.0 # tiles walked
var goal := 0.0
var ents := Node2D.new()
var ground := Node2D.new()
var top := Node2D.new()
var amb := CanvasModulate.new()
var rows := {}
var heroes := {} # hero -> figure
var foes: Array = []
var extra: Array = [] # passing effects
var light_tex: GradientTexture2D
var flames: Array = []
var last_biome := -1
var fade := 0.0
var shake := 0.0
var center := Vector2(360, 330)
var zoom := 1.75
var tm := 0.0
var lane := 0
var react_t := 0.0

func _ready() -> void:
	light_tex = GradientTexture2D.new(); light_tex.width = 256; light_tex.height = 256; light_tex.fill = GradientTexture2D.FILL_RADIAL
	light_tex.fill_from = Vector2(0.5, 0.5); light_tex.fill_to = Vector2(1, 0.5)
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0, 0.25, 0.6, 1]); g.colors = PackedColorArray([Color.WHITE, Color(0.62, 0.62, 0.62), Color(0.17, 0.17, 0.17), Color.BLACK])
	light_tex.gradient = g
	Spark.make("text", Vector2.ZERO, 1, Color.WHITE).free()
	add_child(amb); add_child(ground); add_child(ents); add_child(top); ents.y_sort_enabled = true
	scenery(); line_up(); place_foes()

func scenery() -> void:
	if last_biome == Core.biome(): return
	last_biome = Core.biome(); B = Core.BIOMES[last_biome]; amb.color = B.amb
	RenderingServer.set_default_clear_color(B.sky)
	for y in rows: for n in rows[y]: n.queue_free()
	rows = {}; flames = []; fade = 1.0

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
		if v > 0 and v < 0.999 or v > 0 and w > 36: b.draw_rect(Rect2(-w / 2, -50, w, 5), Color(0, 0, 0, 0.8)); b.draw_rect(Rect2(-w / 2 + 1, -49, (w - 2) * clampf(v, 0, 1), 3), c))
	return b

func light(c: Color, e: float, sc: float) -> PointLight2D:
	var l := PointLight2D.new(); l.texture = light_tex; l.color = c; l.energy = e; l.scale = Vector2(sc, sc * 0.68); return l

func glow(at: Vector2, c: Color, sc: float) -> Sprite2D:
	var g := Sprite2D.new(); g.texture = light_tex; g.modulate = c; g.scale = Vector2(sc, sc); g.position = at; g.material = Spark.additive; return g

func place_foes(from := 0) -> void:
	if from == 0: foes = []
	for f in range(from, Core.foes.size()):
		var d: Dictionary = Core.foes[f]
		var a := ActorSprite.new(); a.set_body(d.id); a.dir = 7; a.set_meta("foe", d)
		a.pos = (Vector2(3.2, -3.5) if d.boss else SPOTS[f % 5]) + Vector2(0, -goal)
		if d.boss: a.scale = Vector2(1.35, 1.35)
		a.play("spawn" if from > 0 and a.ref.has("spawn") else "stance"); a.t = randf() * 0.3; a.animate(0); ents.add_child(a); foes.append(a)
		a.add_child(bar(func(): return -1.0 if d.boss else d.hp / d.max, Color("e0301c"), 34))

func clear_foes() -> void:
	for a in foes: if is_instance_valid(a) and not a.has_meta("dead"): spark("motes", a.position, 0.6, Color("c69bff"), 1.6); a.queue_free()
	foes = []

## Shows one thing the core just decided.
func show_event(e: Dictionary) -> void:
	match e.k:
		"wave": goal += 5.0; clear_foes(); scenery(); line_up(); place_foes()
		"party", "join": line_up()
		"adds": place_foes(foes.size()); for a in foes.slice(1): spark("ring", a.position, 0.5, Color("8dff7a"), 1.2)
		"atk": act(e.h, "", e.i)
		"skill": skill(e)
		"foe": foe_strikes(e)
		"hit":
			var a := foe_at(e.i)
			if a == null: return
			a.flash = 0.08
			if e.v > 0 and top.get_child_count() < 34: number(a.position + Vector2(randf_range(-18, 18), -56 * a.scale.y), Core.short(e.v), Color("ffd84a") if e.crit else Core.EL[e.el], e.crit)
			if e.dead:
				a.set_meta("dead", true); a.tint = Color.WHITE; a.get_child(0).hide(); a.play("critdie" if e.crit and a.ref.has("critdie") else "die", 1.2, true); voice(a, "die"); spark("motes", a.position - Vector2(0, 14), 0.5, Color("ffd24a"), 1.0)
			elif a.anim == "stance" and a.ref.has("hit") and not a.get_meta("foe").boss: a.play("hit", 1.4, true)
		"react":
			var a := foe_at(e.i)
			if a:
				spark("ring", a.position, 0.4, Core.EL[e.el], 2.8); shake = maxf(shake, 4)
				if tm - react_t > 0.5: react_t = tm; number(a.position - Vector2(0, 84), e.n, Color("fff0c0"), true)
		"hurt": if heroes.has(e.h): heroes[e.h].flash = 0.07; if randf() < 0.5: number(heroes[e.h].position - Vector2(randf_range(-10, 10), 58), Core.short(e.v), Color("ff7a6a"), false)
		"heal": if heroes.has(e.h): number(heroes[e.h].position - Vector2(0, 62), "+" + Core.short(e.v), Color("8affa0"), false); spark("motes", heroes[e.h].position - Vector2(0, 10), 0.6, Color("8affa0"), 0.9)
		"rise": if heroes.has(e.h): heroes[e.h].play("stance"); spark("ring", heroes[e.h].position, 0.6, Color("ffe27a"), 2.0); Snd.play("heal")
		"fall": if heroes.has(e.h): heroes[e.h].play("die", 1.0, true); Snd.play("male_die" if e.h in [0, 2] else "male_hit", -3)
		"froz": if heroes.has(e.h): spark("ring", heroes[e.h].position, 0.6, Color("7fd4ff"), 1.4); Snd.play("freeze")
		"windup":
			var a := foe_at(0)
			if a:
				a.play("cast" if a.ref.has("cast") else "swing", 0.45, true); var s := Spark.make("warn", ActorSprite.iso(Vector2(3.0, 0.2 - goal)), 1.8, Color("ff4a2a")); s.r = 2.8; ground.add_child(s); Snd.play("warcry", -6)
		"break":
			for s in ground.get_children(): if s is Spark and s.mode == "warn": s.queue_free()
			var a := foe_at(0)
			if a: number(a.position - Vector2(0, 110), "Unterbrochen!", Color("9fe4ff"), true); spark("ring", a.position, 0.5, Color("7fd4ff"), 3.0); Snd.play("timestop", -4)
		"move":
			shake = 14; Snd.play({slam = "quake", breath = "burn", adds = "warcry", freeze = "freeze"}[e.m]); var a := foe_at(0)
			if a: a.play("swing", 1.0, true)
			if e.m == "breath": for m in Core.party: if heroes.has(m): fx("blast", heroes[m].position, 0.7)
			elif e.m != "adds": spark("ring", ActorSprite.iso(Vector2(3, 0 - goal)), 0.5, Color("ff8a4a") if e.m == "slam" else Color("7fd4ff"), 3.4)
		"level": if heroes.has(e.h): spark("ring", heroes[e.h].position, 0.7, Color("ffd24a"), 1.8); number(heroes[e.h].position - Vector2(0, 74), Db.t("Stufe %d") % Core.lvl[e.h], Color("ffe27a"), true)
		"loot": drop(e.it)

func foe_at(i: int) -> ActorSprite:
	return foes[i] if i >= 0 and i < foes.size() and is_instance_valid(foes[i]) and not foes[i].has_meta("dead") else null

func voice(a: ActorSprite, what: String) -> void:
	Snd.play("%s_%s" % [VOICE.get(a.layers.body.get_slice("_", 0), "skeleton"), what], -7)

func act(h: int, anim: String, i: int) -> void:
	var a: ActorSprite = heroes.get(h)
	if a == null: return
	if anim == "": anim = LOOK[h][2]
	a.play(anim, a.ref[anim].ms / 1000.0 / 0.42, true)
	var t := foe_at(i)
	if t == null: return
	a.dir = ActorSprite.facing(t.pos - a.pos); var c: Color = Core.EL[Core.HEROES[h].el]; var from := a.position - Vector2(0, 30); var at := t.position - Vector2(0, 22); var foot := t.position
	match h:
		0: lunge(a, t); Snd.play("melee_attack", -7)
		2: lunge(a, t); Snd.play("melee_attack", -10)
		1: shot("fireball", from, at, func(): spark("motes", at, 0.3, c, 0.7)); Snd.play("fireball", -12)
		3: shot("arrows", from, at, func(): spark("motes", at, 0.2, c, 0.5)); Snd.play("shoot", -9)
		4: shot("icicle", from, at, func(): spark("motes", at, 0.3, c, 0.7))
		5: bolt(from, at, c)

func lunge(a: ActorSprite, t: ActorSprite) -> void: # fighters step up to their foe for the blow
	a.set_meta("step", (t.pos - a.pos).limit_length(maxf(0, t.pos.distance_to(a.pos) - 1.1))); a.set_meta("step_t", 0.5)

func skill(e: Dictionary) -> void:
	var a: ActorSprite = heroes.get(e.h)
	if a == null: return
	var K: Array = Core.SKILLS[e.h][e.j]; var c: Color = Core.EL[Core.HEROES[e.h].el]; var el: String = Core.HEROES[e.h].el
	act(e.h, "", e.i); number(a.position - Vector2(0, 76), K[0], c.lightened(0.3), false)
	var up: Array = range(foes.size()).filter(func(i): return foe_at(i) != null)
	match K[3]:
		"all", "freeze":
			for i in up:
				var p: Vector2 = foes[i].position
				if el == "feuer": fx("blast", p, 0.8); spark("ring", p, 0.35, c, 1.6)
				else: fx("icicle", p, 1.0); spark("ring", p, 0.45, c, 1.5)
			shake = maxf(shake, 5); Snd.play("burn" if el == "feuer" else "freeze", -2)
		"wide": if foe_at(e.i): fx("cleave", foes[e.i].position, 1.2); shake = maxf(shake, 4); Snd.play("quake", -8)
		"many":
			for i in up:
				if e.h == 5: fx("thunderstrike", foes[i].position, 0.9) if e.j == 2 else bolt(a.position - Vector2(0, 30), foes[i].position - Vector2(0, 20), c)
				else: shot("arrows", a.position - Vector2(0, 30), foes[i].position - Vector2(0, 20), func(): pass)
			Snd.play("thunder" if e.h == 5 else "shoot", -4)
		"one", "aim", "poison":
			if foe_at(e.i): spark("ring", foes[e.i].position, 0.4, Color("8adf4a") if K[3] == "poison" else c, 2.0); shake = maxf(shake, 4)
			Snd.play({stahl = "melee_attack", feuer = "fireball", eis = "freeze"}.get(el, "arrow_wall"), -2)
		"wall": spark("ring", a.position, 0.8, Color("ffe2b0"), 1.8); Snd.play("shield")
		"bless", "haste": for h in heroes: spark("ring", heroes[h].position, 0.7, c, 1.5); if h == e.h: Snd.play("warcry" if K[3] == "haste" else "heal", -5)
		"heal", "revive": Snd.play("heal", -4)

func foe_strikes(e: Dictionary) -> void:
	var a := foe_at(e.i)
	if a == null or not heroes.has(e.h): return
	var id: String = a.layers.body; var ranged: bool = "mage" in id or "archer" in id or id == "wyvern"
	var anim := ("shoot" if "archer" in id else "cast") if ranged else "swing"
	if a.anim != "cast" or a.done(): a.play(anim if a.ref.has(anim) else "swing", 1.2, true)
	var t: ActorSprite = heroes[e.h]; a.dir = ActorSprite.facing(t.pos - a.pos)
	if ranged: shot("arrows" if "archer" in id else "fireball", a.position - Vector2(0, 28), t.position - Vector2(0, 24), func(): pass)
	else: a.set_meta("step", (t.pos - a.pos).limit_length(maxf(0, t.pos.distance_to(a.pos) - 1.2))); a.set_meta("step_t", 0.5)

func drop(it: Dictionary) -> void:
	var c: Color = Core.RARITY[it.r][1]; var at := ActorSprite.iso(Vector2(randf_range(2, 4.6), -goal - randf_range(2.2, 3.8)))
	var g := glow(at, Color(c, 0.5), 0.2 + it.r * 0.07); top.add_child(g)
	number(at - Vector2(0, 22), Db.item_name(it), c, it.r >= 3); Snd.play("flying_loot" if it.r < 3 else "level_up", -6)
	var tw := g.create_tween(); tw.tween_interval(0.7); tw.tween_property(g, "position", ActorSprite.iso(Vector2(3, 0.5 - goal)), 0.45).set_trans(Tween.TRANS_QUAD); tw.tween_callback(g.queue_free)

# --- small effects -----------------------------------------------------------------------------
func fx(n: String, at: Vector2, sc: float) -> void:
	var a := ActorSprite.new(); a.set_body("fx_" + n); a.material = Spark.unshaded; a.scale = Vector2(sc, sc); a.dir = 3
	a.pos = ActorSprite.uniso(at); a.play("power"); a.rate = a.ref["power"].ms / 1000.0 / 0.4; ents.add_child(a); a.animate(0); extra.append(a)

func shot(n: String, from: Vector2, to: Vector2, then: Callable) -> void:
	var a := ActorSprite.new(); a.set_body("fx_" + n); a.material = Spark.unshaded; a.dir = ActorSprite.facing(ActorSprite.uniso(to - from)); a.play("power")
	a.pos = ActorSprite.uniso(from); top.add_child(a); a.animate(0)
	var tw := a.create_tween(); tw.tween_property(a, "position", to, 0.16); tw.tween_callback(func(): then.call(); a.queue_free())

func bolt(p: Vector2, q: Vector2, c: Color) -> void:
	var l := Line2D.new(); l.width = 3; l.default_color = c.lightened(0.4); l.material = Spark.additive
	for i in 8: l.add_point(p.lerp(q, i / 7.0) + (Vector2(randf_range(-9, 9), randf_range(-9, 9)) if i > 0 and i < 7 else Vector2.ZERO))
	top.add_child(l); var tw := l.create_tween(); tw.tween_property(l, "modulate:a", 0.0, 0.25); tw.tween_callback(l.queue_free)

func spark(m: String, at: Vector2, life: float, c: Color, r := 1.0) -> void:
	var s := Spark.make(m, at, life, c); s.r = r; (ground if m == "ring" else top).add_child(s)

func number(at: Vector2, tx: String, c: Color, big: bool) -> void:
	if not Core.opts.numbers and tx[0] in "+0123456789": return
	lane = (lane + 1) % 4; at += Vector2([0, 9, -9, 4][lane], -11 * lane) # keeps numbers of one moment apart
	var s := Spark.make("text", at, 0.8, c); s.text = tx if tx[0] in "+0123456789" else Db.t(tx); s.big = big; top.add_child(s)

func tile(id: int, x: float, y: float, to: Node2D) -> Sprite2D:
	var a: Array = Db.tiles[B.t][str(id)]; var s := Sprite2D.new()
	s.texture = Db.tex("tiles_" + B.t); s.region_enabled = true; s.region_filter_clip_enabled = true
	s.region_rect = Rect2(a[0], a[1], a[2], a[3]); s.centered = false; s.offset = Vector2(-a[4], -a[5]); s.position = ActorSprite.iso(Vector2(x + 0.5, y + 0.5))
	to.add_child(s); return s

func build_row(y: int) -> void:
	var D: bool = B.t == "dungeon"; var R := RandomNumberGenerator.new(); R.seed = y * 7919 + last_biome
	var one := func(a: Array): return a[R.randi() % a.size()]
	var n: Array = []
	for x in range(-1, WIDE + 2):
		var id: int = one.call([16, 17, 18, 19] if D else range(16, 32))
		if R.randf() < (0.2 if D else 0.05): id = R.randi_range(36, 47) if D else R.randi_range(48, 55)
		var s := tile(id, x, y, ground); var k := 1.0 - 0.28 * int(x <= 0) - 0.4 * int(x >= WIDE); s.self_modulate = Color(k, k, k); n.append(s)
	var torch := posmod(y, 5) == 0
	n.append(tile((102 if torch else (one.call([98, 104, 106, 100]) if R.randf() < 0.2 else one.call([64, 68]))) if D else one.call([64, 68, 96, 100, 112]), -1, y, ents))
	n.append(tile(82 if D else one.call([66, 70]), WIDE + 1, y, ents)); n[-1].self_modulate = Color(0.45, 0.42, 0.5)
	if torch:
		var l := light(B.torch, 1.35, 2.1); l.position = ActorSprite.iso(Vector2(0.9, y + 0.5)) - Vector2(0, 24); ents.add_child(l); n.append(l)
		var g := glow(ActorSprite.iso(Vector2(-0.5, y + 0.5)) + Vector2(4, -50), Color(B.torch, 0.6), 0.34); top.add_child(g); n.append(g)
		flames.append([g, l, R.randf() * 9])
	elif R.randf() < 0.3: n.append(tile(one.call([146, 147, 176, 178, 180] if D else [132, 133, 134, 135, 156, 158]), one.call([0, 0, 7, 8]), y, ents))
	rows[y] = n

func _process(dt: float) -> void:
	tm += dt
	fade = maxf(0, fade - dt * 1.6); shake = maxf(0, shake - dt * 30)
	var run := goal - way > 0.02
	way = move_toward(way, goal, dt * maxf(4.0, (goal - way) * 2.0))
	var y0 := int(floor(-way))
	for y in range(y0 - 13, y0 + 11): if not rows.has(y): build_row(y)
	for y in rows.keys(): if y > y0 + 13 or y < y0 - 15: for n in rows[y]: n.queue_free(); rows.erase(y)
	flames = flames.filter(func(f): return is_instance_valid(f[0]) and not f[0].is_queued_for_deletion())
	for f in flames:
		var k := 1 + 0.12 * sin(tm * 9 + f[2]) + 0.08 * sin(tm * 23 + f[2]); f[0].scale = Vector2(0.34, 0.34) * k; f[1].energy = 1.35 * k
	for h in heroes:
		var a: ActorSprite = heroes[h]; var home: Vector2 = a.get_meta("place") + Vector2(0, -way)
		if a.anim == "die": # the fallen stay behind until the others carry them on
			if run: a.play("run", 1.3)
			else: a.animate(dt); continue
		if a.pos.y > home.y + 5 or a.pos.y < home.y - 8: a.pos = home
		a.pos = a.pos.move_toward(home + step_of(a, dt), dt * (14.0 if a.get_meta("step_t", 0.0) > 0 else (9.0 if not run else 40.0)))
		if run and a.anim != "run": a.play("run", 1.3); a.dir = 3
		elif not run and (a.anim == "run" or a.anim != "stance" and a.done()): a.play("stance")
		a.animate(dt); a.get_child(1).queue_redraw()
	for a in foes:
		if not is_instance_valid(a) or a.has_meta("dead"): continue
		var d: Dictionary = a.get_meta("foe")
		if not a.has_meta("home"): a.set_meta("home", a.pos)
		a.pos = a.pos.move_toward(a.get_meta("home") + step_of(a, dt), dt * 12)
		if a.anim == "hit" and a.t > 0.18 or a.anim not in ["stance", "hit"] and a.done(): a.play("stance")
		a.tint = Color(0.6, 0.95, 1.7) if d.froz > 0 else (Color(1.5, 0.95, 0.7) if d.burn > 0 else (Color(0.8, 1.3, 0.7) if d.tox > 0 else Color.WHITE))
		if d.froz <= 0: a.animate(dt)
		else: a.animate(0)
		a.get_child(0).queue_redraw()
	for a in ents.get_children():
		if a is ActorSprite and a.has_meta("dead"):
			a.animate(dt)
			if a.pos.y > -way + 6: a.queue_free()
	for a in extra.duplicate(): a.animate(dt); if a.progress() >= 1: extra.erase(a); a.queue_free()
	scale = Vector2(zoom, zoom)
	position = center - ActorSprite.iso(Vector2(3.3, -1.7 - way)) * zoom + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * float(Core.opts.shake)

func step_of(a: ActorSprite, dt: float) -> Vector2:
	var t: float = a.get_meta("step_t", 0.0) - dt; a.set_meta("step_t", t)
	return a.get_meta("step") if t > 0.12 and a.has_meta("step") else Vector2.ZERO
