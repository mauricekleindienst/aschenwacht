extends Node
## Clock and glue: every tenth of a second the core plays, the stage shows it, the sounds follow.

var stage: Stage
var hud: Hud
var clock := 0.0
var save_t := 0.0
var left_at := 0.0
var speed := 1.0 # only tests change this
var after := 0.0 # victory music plays on

func _ready() -> void:
	var away := Core.load_save(); var back := {}
	if away > 60: back = welcome(away)
	stage = Stage.new(); add_child(stage)
	var l := CanvasLayer.new(); add_child(l); hud = Hud.new(); hud.game = self; l.add_child(hud)
	Core.said.connect(tell); Core.found.connect(func(it): hud.note("%s: %s" % [Core.RARITY[it.r][0], it.n], Core.RARITY[it.r][1]))
	if back: hud.over = back
	elif not Core.heard.has(1): Core.heard[1] = true; tell(Core.STORY[1])
	Core.events = []; tune()

func tell(lines: Array) -> void:
	if hud.over and hud.over.k == "story": hud.over.lines += lines
	else: hud.over = {k = "story", lines = lines.duplicate(), i = 0}

func tune() -> void:
	Snd.music("waechter" if Core.stage % 10 == 0 else Core.BIOMES[Core.biome()].m)

func welcome(sec: float) -> Dictionary:
	var r := Core.catch_up(sec); Core.save(); var L: Array = ["Ihr habt %s weitergekämpft." % hours(r.sec), "+%s Gold" % Core.short(maxf(0, r.gold))]
	if r.levels > 0: L.append("%d Stufen gewonnen" % r.levels if r.levels > 1 else "Eine Stufe gewonnen")
	if r.stages > 0: L.append("%d Ebenen tiefer" % r.stages if r.stages > 1 else "Eine Ebene tiefer")
	if r.items > 0: L.append("%d Funde in der Tasche" % r.items if r.items > 1 else "Ein Fund in der Tasche")
	return {k = "back", lines = L}

func hours(s: float) -> String:
	var m := maxi(1, int(s / 60)); return "%d Std %d Min" % [m / 60, m % 60] if m >= 60 else "%d Minuten" % m

func _process(dt: float) -> void:
	clock += minf(dt, 0.5) * speed; after -= dt
	if hud.over and hud.over.k == "story": clock = 0 # the world listens
	while clock >= Core.TICK: clock -= Core.TICK; Core.tick()
	var ev := Core.events; Core.events = []
	for e in ev: stage.show_event(e); announce(e)
	if after <= 0: tune()
	stage.center = Vector2(hud.size.x / 2, hud.y0 * 0.64); stage.zoom = clampf(hud.y0 / 330.0, 1.4, 2.3)
	save_t += dt
	if save_t > 10: save_t = 0; Core.save()

func announce(e: Dictionary) -> void:
	match e.k:
		"join": hud.banner("%s schließt sich an" % Core.HEROES[e.h].n, Core.HEROES[e.h].role, Core.EL[Core.HEROES[e.h].el]); Snd.play("level_up"); hud.note("%s wartet unter Gruppe" % Core.HEROES[e.h].n) if not e.h in Core.party else null
		"level": Snd.play("level_up", -12)
		"clear":
			if e.boss: hud.banner("Sieg!", "%s ist gefallen" % Core.BIOMES[Core.biome(Core.stage - 1)].bn); Snd.music("sieg", false); after = 7.0
		"wipe": hud.banner("Zurückgeschlagen", "Schmiedet, lernt, ändert eure Taktik.", Color("ff7a5a"))
		"wave":
			if Core.stage % 10 == 0 and Core.wave == 0: hud.banner(Core.BIOMES[Core.biome()].bn, "„%s“" % Core.BIOMES[Core.biome()].say, Color("ffb08a"))
			elif Core.stage % 10 == 1 and Core.wave == 0 and Core.stage > 1 and hud.ban[3] > 2: hud.banner(Core.BIOMES[Core.biome()].n, "Ebene %d" % Core.stage)

func home(q: Dictionary) -> void:
	var r := Core.come_home(q)
	if r: Snd.play("inventory_coins"); hud.note("%s bringt %s Gold%s" % [Core.HEROES[q.h].n, Core.short(r.gold), " und %d Funde" % r.items.size() if r.items.size() > 1 else (" und einen Fund" if r.items.size() else "")], Hud.GOLD)

func gate() -> void:
	var g := Core.reward(); Core.gate(); Core.events = []; hud.flash = 1.0; hud.tab = "ash"; Snd.play("teleport", 3)
	stage.goal = stage.way; stage.clear_foes(); stage.last_biome = -1; stage.scenery(); stage.line_up(); stage.place_foes(); stage.shake = 14; hud.banner("Aus der Asche", "+%s Asche" % Core.short(g), Color("ffb07a"))

func _notification(what: int) -> void:
	if hud == null: return
	match what:
		NOTIFICATION_APPLICATION_PAUSED: Core.save(); left_at = Time.get_unix_time_from_system()
		NOTIFICATION_APPLICATION_RESUMED:
			var s := Time.get_unix_time_from_system() - left_at
			if left_at > 0 and s > 20:
				var b := welcome(s); if s > 60: hud.over = b
				stage.goal = stage.way; stage.clear_foes(); stage.scenery(); stage.line_up(); stage.place_foes()
			left_at = 0; clock = 0
		NOTIFICATION_WM_CLOSE_REQUEST: Core.save()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if hud.over: hud.over = {}
			elif hud.tab != "group": hud.tab = "group"
			else: Core.save(); get_tree().quit()
