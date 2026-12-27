extends Node
## Clock and glue: every tenth of a second the core plays, the stage shows it, the sounds follow.

var stage: Stage
var hud: Hud
var clock := 0.0
var save_t := 0.0
var left_at := 0.0
const PACE := 0.78 # the world takes its time; menus do not
var speed := 1.0 # only tests change this
var flow := 1.0 # how fast the world went in this picture, 1 = real time
var queue: Array = [] # what happened and has not been shown yet
var pause := 0.0
var later: Array = [] # story that waits for a quiet moment
var waiting := {} # card that follows the title
var l: CanvasLayer
var after := 0.0 # victory music plays on

func _ready() -> void:
	var away := Core.load_save(); var back := {}
	if away > 60: back = welcome(away)
	stage = Stage.new(); add_child(stage)
	l = CanvasLayer.new(); add_child(l); hud = Hud.new(); hud.game = self; l.add_child(hud)
	if OS.has_feature("pc") and (OS.has_feature("template") or "--desk" in OS.get_cmdline_user_args()): desk()
	stage.juice = hud.juice; stage.buzz = buzz
	Core.said.connect(func(lines): later += lines); Core.found.connect(func(it): hud.reveal(it))
	waiting = back; title()
	if Core.broken: hud.note(Core.broken, Color("ff9a7a"))
	Core.events = []; tune(); comfort()

## On a computer: the fight on the left and the pages on the right; a narrow window looks like the phone.
var on_desk := false
func desk() -> void:
	on_desk = true; Db.say("click"); var w := get_window(); var free := DisplayServer.screen_get_usable_rect(w.current_screen); var high := minf(free.size.y * 0.85, free.size.x * 0.9 / 1.6)
	w.min_size = Vector2i(320, 480); w.size = Vector2i(roundi(high * 1.6), roundi(high)); w.position = free.position + (free.size - w.size) / 2
	recall(w, free)
	w.size_changed.connect(bars); bars(); set_process_unhandled_key_input(true)
const WIDE := 1.3 # from this shape on there is room for both
func bars() -> void:
	var w := get_window(); if w.size.x < 1 or w.size.y < 1: return
	var a := float(w.size.x) / w.size.y; hud.wide = a >= WIDE; var high := maxf(860, 1440 / a) # both halves are at least a phone wide
	w.content_scale_size = Vector2i(ceili(high * a), ceili(high)) if hud.wide else Vector2i(720, 1280)
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP if a > 0.5625 and not hud.wide else Window.CONTENT_SCALE_ASPECT_EXPAND
const FRAME := "user://window.cfg" # how the window was left
func recall(w: Window, free: Rect2i) -> void:
	var c := ConfigFile.new(); var deck := OS.get_environment("SteamDeck") == "1" or OS.get_environment("SteamGamepadUI") == "1"
	if c.load(FRAME) == OK and not deck:
		var s: Vector2i = c.get_value("w", "size", w.size); var p: Vector2i = c.get_value("w", "at", w.position); if s.x >= 320 and s.y >= 480 and s.x <= free.size.x and s.y <= free.size.y: w.size = s; w.position = p.clamp(free.position, free.end - s)
	if deck or c.get_value("w", "full", false): w.mode = Window.MODE_FULLSCREEN
func remember() -> void:
	if not on_desk or not Core.persist: return
	var w := get_window(); var c := ConfigFile.new(); c.load(FRAME); c.set_value("w", "full", full()); if w.mode == Window.MODE_WINDOWED: c.set_value("w", "size", w.size); c.set_value("w", "at", w.position)
	c.save(FRAME)
func leave() -> void: # out of the game, from its own button
	Core.save(); remember(); get_tree().quit()
func full() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
func toggle_full() -> void:
	get_window().mode = Window.MODE_WINDOWED if full() else Window.MODE_FULLSCREEN
	remember()
func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo: return
	idle = 0.0
	if e.keycode == KEY_F11 or e.keycode == KEY_ENTER and e.alt_pressed: toggle_full()
	elif e.keycode == KEY_ESCAPE:
		if not (hud.over.is_empty() and hud.tab == "group") and not (hud.over and hud.over.k == "title"): _notification(NOTIFICATION_WM_GO_BACK_REQUEST) # back, but never out of the game by accident
	else: hud.key(e.keycode)

func title() -> void:
	hud.over = {k = "title", fresh = not Core.heard.has(1)}; hud.rise = 0; stage.picture(0)

## A touch on the title: the prologue for newcomers, everybody else goes on.
func enter() -> void:
	if not Core.heard.has(1): hud.guide.begin_prologue(); return
	hud.over = waiting; waiting = {}; stage.end_act()
	if not hud.over and Core.foes and Core.foes[0].boss: stage.clear_foes(); stage.place_foes(); announce({k = "wave"}) # the game was left in front of him
func leave_prologue() -> void:
	Core.heard[1] = true; hud.over = {}; stage.end_act(); tell(Core.STORY[1]); Core.save()

func comfort() -> void:
	ActorSprite.soft = not Core.opts.eco; Engine.max_fps = 30 if Core.opts.eco else Core.opts.fps
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, Core.opts.all))); AudioServer.set_bus_mute(0, Core.opts.mute or Core.opts.all < 0.01)
	if OS.has_feature("mobile"): DisplayServer.screen_set_keep_on(Core.opts.awake)

func buzz(ms: int) -> void:
	if Core.opts.buzz: Input.vibrate_handheld(ms, 0.5)

## After a save was brought in or everything was deleted.
func hush() -> void: # forgets what was still to be shown
	Core.events = []; stage.gone_by(); queue = []; pause = 0; stage.look = 0; stage.fall = 0; stage.late = []; later = []; hud.bans = []; hud.finds = []; hud.find_t = 0

func restart() -> void:
	hush(); hud.over = {}; hud.sel = 0; stage.goal = stage.way; stage.clear_foes(); stage.last_biome = -1; stage.scenery(); stage.line_up(); stage.place_foes(); comfort(); Core.save()

func forget() -> void: # the second yes deletes
	if hud.over.n == 0: hud.over.n = 1; return
	Core.reset_all(); restart(); hud.tab = "group"; hud.page = 0; title()

func tell(lines: Array) -> void:
	if hud.over and hud.over.k == "story": hud.over.lines += lines
	else: hud.over = {k = "story", lines = lines.duplicate(), i = 0}

## How dangerous it looks right now: somebody close to death, a champion, a horde, a thief who gets away.
func danger() -> float:
	if stage.scene >= 0 or Core.foes.is_empty(): return 0.0
	var d := 0.3 if Core.wave == 2 and not Core.aside() else 0.0
	for h in Core.team: d = maxf(d, 1.0 if h.hp <= 0 else clampf((0.6 - h.hp / h.max) * 4, 0, 1))
	for f in Core.foes: if f.hp > 0 and not f.boss: d = maxf(d, 1.0 if f.has("rival") else (0.8 if f.elite != "" or f.flee > 0 else 0.0))
	return maxf(d, 0.9) if Core.crowd() != "" else d

func tune() -> void:
	Snd.danger = danger()
	var title: bool = hud.over and hud.over.k == "title"; var deep: bool = Core.deep()
	if stage.scene >= 0: Snd.place(["ebene", "ebene", "sturm", "sturm", "keller"][mini(stage.scene, 4)]); Snd.music("titel" if title else ("aschefelder" if stage.scene < 2 else ("schneepass" if stage.scene < 4 else "katakomben"))); return
	Snd.place("nacht" if Core.night else ("uhrwerk" if Core.lab else Core.region().get("air", "hoehle"))); Snd.room(stage.B.t)
	if Core.trek and Core.trek.lord >= 0: Snd.music("herrscher"); return
	if Core.night: Snd.music("waechter" if Core.night.at == "fight" and Core.night.step == 2 and Core.boss_hour() else "lange_nacht"); return
	if Core.lab: Snd.music("koloss" if Core.lab_boss() else "labyrinth"); return
	if Core.trek.step == 4 if Core.trek else Core.stage % 10 == 0 or Core.trial: Snd.music("koloss" if deep else "waechter"); return
	Snd.music(Core.region().m)

func welcome(sec: float) -> Dictionary:
	var r := Core.catch_up(sec); Core.save(); var L: Array = [Db.t("Ihr habt %s weitergekämpft.") % hours(r.sec), Db.t("+%s Gold") % Core.short(maxf(0, r.gold))]
	if r.levels > 0: L.append(Db.t("%d Stufen gewonnen") % r.levels if r.levels > 1 else "Eine Stufe gewonnen")
	if r.stages > 0: L.append(Db.t("%d Ebenen tiefer") % r.stages if r.stages > 1 else "Eine Ebene tiefer")
	if r.items > 0: L.append(Db.t("%d Funde in der Tasche") % r.items if r.items > 1 else "Ein Fund in der Tasche")
	return {k = "back", lines = L}

func hours(s: float) -> String:
	var m := maxi(1, int(s / 60)); return Db.t("%d Std %d Min") % [m / 60, m % 60] if m >= 60 else Db.t("%d Minuten") % m

func _process(dt: float) -> void:
	idle += dt / Engine.time_scale; clock += minf(dt, 0.5) * speed; flow = Engine.time_scale; Juice.flow = flow; dt /= flow; stage.real = dt; Engine.time_scale = stage.tempo(dt) * (PACE * (2 if Core.opts.fast and Core.runs > 0 else 1) if stage.scene < 0 else 1.0)
	Core.tally["time"] = Core.tally.get("time", 0.0) + dt; after -= dt
	l.offset = stage.cam * -0.22 * float(Core.opts.shake) if stage.cam.length() > 4 else Vector2.ZERO # a heavy blow is felt down here too
	if hud.over and hud.over.k in ["story", "title", "intro", "reborn"] or hud.over and hud.busy() and idle < PATIENCE or pause > 0 or Core.meet and stage.goal - stage.way >= 0.5: clock = 0 # the world listens
	while clock >= Core.TICK: clock -= Core.TICK; Core.tick()
	queue += Core.events; Core.events = []; pause -= dt
	if stage.look > 0 or stage.fall > stage.REWARD - 0.2: pause = maxf(pause, 0.05)
	if pause <= 0: hud.fallen = []
	while queue and pause <= 0:
		var e: Dictionary = queue.pop_front(); stage.show_event(e); announce(e)
		if e.k == "hit" and e.dead and stage.foes.size() > e.i and is_instance_valid(stage.foes[e.i]) and stage.foes[e.i].get_meta("foe").boss: # first he falls, then comes everything else
			pause = 0.5; hud.ban[3] = 99.0; hud.bans.clear()
			hud.fallen = hud.heads
		if e.k == "clear" and e.boss: hud.fallen = hud.heads
		if e.k == "clear" and e.boss: pause = 2.4 if Core.aside() or Core.stage % 10 != 1 else 5.0 # the victory has the stage to itself, then they walk on
		if e.k == "wave" and hud.land[4] == 0: pause = 1.6 # a look around
	if Core.meet:
		if idle > PATIENCE: Core.meet.t = minf(Core.meet.t, 5.0) # nobody is there to answer
		if stage.stand.is_empty() and stage.scene < 0 and queue.is_empty() and stage.late.is_empty() and pause <= 0: stage.come_upon(Core.meet.k) # the game was opened in front of it
	if later and pause <= 0 and hud.ban[3] > 2.2 and hud.bans.is_empty(): tell(later); later = []
	if after <= 0: tune()
	stage.center = Vector2(hud.room.x / 2, hud.y0 * lerpf(0.54, 0.64, hud.rise)); stage.zoom = clampf(minf(hud.y0 / 330.0, hud.room.x / 313.0) if hud.wide else hud.y0 / 330.0, 1.4, 2.8 if hud.wide else 2.3)
	save_t += dt
	if hud.over.is_empty() and Core.gift_ready() and hud.ban[3] > 3 and hud.rise == 1 and hud.guide.shown == "": hud.over = {k = "gift"}
	if fell and hud.over.is_empty() and hud.ban[3] > 2.6 and hud.rise == 1 and not hud.busy(): fell = false; hud.guide.offer_aid()
	if save_t > 10: save_t = 0; Core.save()

## A choice waits while somebody reads a card. Without a touch for so long nobody is there, and the watch goes on by itself.
const PATIENCE := 45.0
var idle := 0.0
const AWHILE := 120.0
var left := {stage = 1e9, gold = 0.0, kill = 0} # as it was at the last touch
func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton or e is InputEventScreenTouch or e is InputEventScreenDrag:
		if idle > AWHILE and hud.over.is_empty() and Core.stage >= left.stage and stage.gate < 0: # what happened while nobody touched it
			hud.banner("Inzwischen", "%s  ·  %s  ·  %s" % [Db.t("Ebene %d") % Core.stage if Core.stage == left.stage else Db.t("Ebene %d bis %d") % [left.stage, Core.stage], Db.t("+%s Gold") % Core.short(maxf(0, Core.gold - left.gold)), Db.t("%d Gegner besiegt") % (Core.done("kill") - left.kill)], Hud.GOLD)
		idle = 0.0; left = {stage = Core.stage, gold = Core.gold, kill = Core.done("kill")}

var fell := false # a guardian has beaten them back: show what could help
var greeted := {}
## A guardian steps in: the first time the world stands still for it, afterwards a line is enough.
func entrance(n: String, over_it: String, line: String, hard := 12.0) -> void:
	stage.shake = hard; buzz(40 if hard < 16 else 90); Snd.play("waechter", 0 if hard < 16 else 1); var k := "%s %d" % [n, Core.stage]
	if greeted.has(k) or hud.over or not Core.opts.scenes: hud.banner(n, line, Color("ffb08a")); return
	greeted[k] = true; Core.walk = minf(Core.walk, 0.1); stage.look = stage.SIGHT; pause = 0.3; hud.guest = [n, over_it, line, Color("ffb08a")]; hud.ban[3] = 99.0
func announce(e: Dictionary) -> void:
	match e.k:
		"join": hud.banner(Db.t("%s schließt sich an") % Core.HEROES[e.h].n, Core.HEROES[e.h].role, Core.EL[Core.HEROES[e.h].el]); Snd.play("level_up"); hud.note(Db.t("%s wartet unter Gruppe") % Core.HEROES[e.h].n) if not e.h in Core.party else null
		"champion": hud.note(Db.t("%s in Sicht") % Db.t(Core.TRAITS[e.t][0]), Core.TRAITS[e.t][2]); Snd.play("ruf", -5)
		"wrath": var W: Array = Core.WRATHS[Core.wrath_no()]; hud.banner(W[0], W[1], Color("ff8a5a")); buzz(60)
		"stone": hud.note(Db.t("Gefunden: %s") % Db.t(Core.STONES[e.n][0]), Core.STONES[e.n][4] if Core.STONES[e.n][4] != Color.WHITE else Hud.GOLD); Snd.play("stein", -7)
		"runefound": hud.note(Db.t("Rune gefunden: %s") % Db.t(Core.RUNES[e.n.left(-1)][0]), Core.RUNES[e.n.left(-1)][3]); Snd.play("rune", -4)
		"relict": hud.note(Db.t("Neu in der Sammlung: +%d%% Schaden für alle") % roundi(Core.COLLECT * 100), Core.RARITY[4][1])
		"meet": buzz(30)
		"fate" when e.m == "feind": hud.banner(Core.RIVALS[Core.rival.k][0], "Er stellt sich euch." if e.i == 0 else "Er geht. Beim nächsten Mal ist er stärker.", Color("ff9a6a") if e.i == 0 else Color("d8c8b8")); buzz(70 if e.i == 0 else 20); Snd.play("warcry" if e.i == 0 else "schwinge", -2)
		"sig": buzz(50)
		"sigbrk": buzz(90); hud.flash = 0.2
		"sighit": buzz(110); if e.gold > 0: hud.note(Db.t("Er hat %s Gold gestohlen. Holt es euch zurück!") % Core.short(e.gold), Color("ff9a6a"))
		"found":
			var W: String = {gold = Db.t("+%s Gold") % Core.short(e.v), xp = Db.t("Erfahrung für alle"), shards = Db.t("+%d Splitter") % int(e.v), stone = Db.t("ein Stein"), favor = Db.t("Gunst: +20% Schaden")}[e.what]
			hud.note(Db.t("Fund: %s") % W if e.hand else Db.t("Im Vorbeigehen: %s") % W, Color("ffdf9a") if e.hand else Hud.INK); if e.hand: buzz(35)
			if e.up: hud.note(Db.t("%s, Rang %d: +%s%% Gold und Erfahrung für immer") % [Db.t(Land.NOUN[e.n][0]), Core.place_rank(e.n), str(Core.LORE * 100)], Hud.GOLD); Snd.play("neu", -5)
		"purse": hud.note(Db.t("Zurückgeholt: %s Gold") % Core.short(e.v), Hud.GOLD)
		"rival" when e.what == "dead": buzz(150); hud.flash = 0.4; Snd.music("sieg", false); after = 6.0; hud.banner(Db.t("%s ist gefallen") % e.name, Db.t("Für immer: +%s%% Angriff und Leben") % e.up, Color("ffcf80")); hud.note(Core.RIVALS[e.who][4], Color("ffd9a8"))
		"rival": hud.note("Er zieht sich zurück. Seine Wunden bleiben." if e.what == "gone" else "Er hat gewonnen. Sein Preis sinkt.", Color("ff9a6a"))
		"fate": var W: Array = Core.MEETS[e.m][2][e.i]; hud.banner(W[0], W[1], Color("ffdf9a"))
		"way" when Core.way: var O: Array = Core.OMENS[Core.way.o]; hud.banner(O[0], hud.prize_text(Core.way), Color("ff9a6a") if e.i else Color("ffdf9a")); buzz(50)
		"mastered": hud.note(Db.t("Gefährlicher Weg gemeistert: +%d Splitter") % e.n, Color("ffb45a"))
		"forged": hud.note(Db.t("%s ist jetzt +%d") % [Db.item_name(e.it), e.it.up], Hud.GOLD); Snd.play("hammer", -3)
		"dice": hud.note("Gewonnen! Das Dreifache zurück." if e.won else "Verloren. Er grinst, wie nur Knochen grinsen.", Hud.GOOD if e.won else Color("ff9a7a")); Snd.play("inventory_coins" if e.won else "inventory_metal", 0)
		"crowd": hud.note(Db.t("Ein Koloss versperrt den Weg") if e.n == "koloss" else Db.t("Zwei Anführer: Fällt einer, tobt der andere" if e.n == "paar" else "Eine Horde stürmt heran"), Color("ff9a6a")); buzz(40); Snd.play("ruf", -2)
		"bond": hud.pact.step_up(e); buzz(80 if e.touched else 40); stage.hold = 0.12
		"bulwark", "doom", "unward", "chain", "unchain": buzz(70)
		"bearer": Snd.play("inventory_coins", 2); buzz(30)
		"key": hud.note("Ein Schlüssel zum Labyrinth!", Color("ffdf9a")); Snd.play("inventory_metal"); Snd.play("neu", -5)
		"lab": Snd.play("teleport", -8)
		"mapfound": hud.note(Db.t("Karte gefunden: %s") % Db.t(Trek.PLACES[e.t - 1][0]), Core.RARITY[e.r][1]); Snd.play("page", 2)
		"mapwon": buzz(90); hud.flash = 0.35; Snd.music("sieg", false); after = 5.0; hud.banner("Karte bezwungen!", (Db.t("Gefunden: %s") % Db.t(Trek.SHARDS[e.frag])) if e.frag >= 0 else ("Der Atlas wächst." if e.fresh else Trek.PLACES[e.t - 1][0]))
		"lordwon": hud.ban[3] = 99.0; hud.bans.clear(); var L: Dictionary = Trek.LORDS[e.n]; buzz(200); hud.flash = 0.6; Snd.music("sieg", false); after = 7.0; hud.banner(Db.t("%s ist gefallen") % Db.t(L.n), Db.t("Für immer: %s") % (Db.t(L.tx) % roundi(Core.trophy(e.n) * 100)), Color("ffcf80"))
		"room": if e.n == "boss": entrance("Der Baumeister", Db.t("Labyrinth %d") % Core.lab.n, ["„Ihr seid weit gekommen. Zu weit.“", "„Meine Mauern halten. Haltet ihr?“", "„Dann sterbt in meinem Werk.“"][Core.lab.step / 3], 10)
		"blade": buzz(20 if e.ok else 70); stage.shake = 0.0 if e.ok else 9.0; Snd.play("swing" if e.ok else "crit", -2)
		"pact": buzz(90); hud.maze.tell(Db.t("Gegner schlagen %d%% härter zu. Dafür wartet am Ende ein Stück mehr, oft legendär.") % roundi(Core.PACT * e.n * 100), Color("ff8a6a"))
		"embers": buzz(50); hud.maze.tell(Db.t("%s ist jetzt auf Stufe %d.") % [Db.item_name(e.it), e.il] if e.n else Db.t("Alles ist auf dem neuesten Stand. Drei Steine für euch."), Color("ffb870"))
		"blessed": hud.banner(Core.BLESS[e.n][0], Core.BLESS[e.n][1], Color("ffdf9a"))
		"night": hud.banner("Die lange Nacht", "Haltet das Feuer.", Color("ffb45a")); Snd.play("erwachen"); buzz(60)
		"hour": hud.flash = 0.2; buzz(60); Snd.play("erfolg"); if e.fresh: hud.banner(Db.t("Stunde %d gehalten!") % e.h, Db.t("Für immer: +%d%% Angriff und Leben") % roundi(Core.WATCH * 100 * Core.longest), Color("ffcf80"))
		"burden": hud.banner(Db.t("Stunde %d") % Core.night.h if Core.night else "Die lange Nacht", "Das Feuer brennt wieder hoch." if e.i == 2 else Trek.text(Core.night.af.keys()[-1], Core.night.af.values()[-1]) if Core.night else "", Color("ffd890") if e.i == 2 else Color("ff9a6a")); buzz(40)
		"home": buzz(150); hud.flash = 0.6 if e.dawn else 0.35; Snd.music("sieg", false); after = 7.0; hud.banner("Der Morgen graut!" if e.dawn else "Heimgekehrt", "Ein heller Streifen, einen Atemzug lang. Ihr habt ihn gesehen." if e.dawn else spoils(e.pot), Color("ffe6a8"))
		"labwon": hud.ban[3] = 99.0; hud.bans.clear(); buzz(150); hud.flash = 0.5; Snd.music("sieg", false); after = 7.0; hud.banner(Db.t("Labyrinth %d besiegt!") % e.n, "Eure Helden können aufsteigen." if e.first and e.n < 3 else "Der Baumeister beugt das Haupt.")
		"spoils": hud.spoils.open(e)
		"goal": hud.note(Db.t("Meilenstein erreicht: %s") % Db.t(e.n), Hud.GOLD); Snd.play("erfolg", -4)
		"level": Snd.play("level_up", -12)
		"clear":
			if e.boss: hud.ban[3] = 99.0; hud.bans.clear() # whatever he still had to say
			if e.has("duel"): var R: Array = Core.RELICS[e.duel]; hud.banner(Db.t("%s, Rang %d") % [Db.t(R[0]), Core.relics[e.duel]], Db.t("Für immer: +%d%% %s") % [roundi(Core.relic(e.duel) * 100), Db.t(R[1])], Color("ffcf80")); hud.flash = 0.35; Snd.music("sieg", false); after = 7.0; buzz(60)
			elif e.has("trial"): # the next one waits already
				if e.trial >= Core.TRIAL_N: hud.banner("Prüfung bestanden!", "Zehn Wächter in einem Zug. Holt eure Preise.", Color("ffe08a")); hud.flash = 0.5; Snd.music("sieg", false); after = 7.0; buzz(150)
				else: hud.banner(Db.t("%d von 10") % e.trial, "Ein Preis liegt in der Halle bereit." if e.fresh and e.trial % 2 == 0 else "Kurz durchatmen: alle heilen um 30%.", Color("ffcf80")); buzz(60)
			elif e.boss: # his name, and what was special about it
				var best_v: bool = e.get("saved", 0.0) >= 5
				hud.banner(Db.t("%s ist gefallen") % Core.BIOMES[Core.biome(Core.stage - 1)].bn, Db.t("Makelloser Sieg: doppelte Splitter.") if e.clean and not best_v else (Db.t("Ebene %d in %s, %s schneller als je zuvor") % [Core.stage - 1, hud.mins(e.t), hud.mins(e.saved)] if best_v else Db.t("Der Weg in die Tiefe ist frei."))); hud.flash = 0.35; Snd.music("sieg", false); after = 7.0; buzz(60)
		"wipe" when e.has("trek"): buzz(120); lament(); hud.banner("Die Karte ist verloren" if e.lord < 0 else "Er steht noch", "Weniger Gefahren oder eine niedrigere Stufe helfen." if e.lord < 0 else "Ein Teil der Fragmente bleibt euch.", Color("ff7a5a"))
		"wipe" when e.has("night"): buzz(120); lament(); hud.banner("Das Feuer ist aus", Db.t("Gerettet: %s") % spoils(e.pot), Color("ff7a5a"))
		"wipe" when e.has("lab"): buzz(120); lament(); hud.banner("Im Labyrinth gefallen", Db.t("Raum %d von 9. Der Schlüssel ist zerbrochen.") % (e.lab + 1), Color("ff7a5a"))
		"wipe" when e.has("trial"): buzz(120); lament(); hud.banner(Db.t("%d von 10") % e.trial, "Eure Preise bleiben euch. Versucht es, so oft ihr wollt.", Color("ff7a5a"))
		"wipe" when e.has("duel"): buzz(120); lament(); hud.banner("Noch zu stark", "Euer Siegel behaltet ihr. Kommt stärker zurück.", Color("ff7a5a"))
		"wipe": fell = e.boss and (Core.record <= Guide.AID_TO or Core.grudge % 3 == 0); buzz(120); lament(); hud.banner("Zurückgeschlagen", Db.t("Ihr kennt ihn jetzt besser: +%d%% Schaden gegen den Wächter.") % e.n if e.boss else ("Bis zum nächsten Versuch geht ihr auf Karten." if Core.opts.treks and Core.can_map() else "Schmiedet, lernt, ändert eure Taktik."), Color("ff7a5a"))
		"wave":
			if Core.lab: pass
			elif Core.night:
				if Core.foes and Core.foes[0].boss: entrance(Core.BIOMES[Core.night.b].bn, Db.t("Stunde %d") % Core.night.h, "Er kommt ans Feuer.")
			elif Core.trial: entrance(Core.BIOMES[Core.trial.b].bn, Db.t("Prüfung, %d von 10") % (Core.trial.n + 1), Db.t("„%s“") % Db.t(Core.BIOMES[Core.trial.b].say))
			elif Core.trek:
				if Core.trek.lord >= 0: var L: Dictionary = Trek.LORDS[Core.trek.lord]; entrance(L.n, "Thronsaal", Db.t("„%s“") % Db.t(L.say), 16)
				elif Core.trek.step == 4: entrance(Core.BIOMES[Core.biome()].bn, Db.t("Karte %d") % Core.trek.m.t, "Er bewacht das Ende der Karte.")
				elif Core.trek.step == 0: hud.banner(Trek.PLACES[Core.trek.m.t - 1][0], Db.t("Karte %d") % Core.trek.m.t)
			elif Core.stage % 10 == 0 and Core.wave == 0: entrance(Core.BIOMES[Core.biome()].bn, Db.t("Ebene %d") % Core.stage, Db.t("„%s“") % Db.t(Core.region().say))
			elif Core.stage % 10 == 1 and Core.wave == 0 and Core.stage > 1: hud.arrive()

func lament() -> void: # they are carried back
	Snd.music("niederlage", false); after = 6.5

func spoils(P: Dictionary) -> String:
	var L: Array = Core.POT.filter(func(k): return P[k] > 0).map(func(k): return Db.t(Night.SAVED[k]) % Core.short(P[k])); return ", ".join(L) if L else Db.t("nichts")
func home(q: Dictionary) -> void:
	var r := Core.come_home(q)
	if r: hud.road_book.welcome(q, r)

func gate() -> void:
	hud.reborn.begin()

func burn() -> void: # the moment the fire takes them
	Core.gate(); hush(); hud.flash = 1.0; Snd.play("skill_12", 1); buzz(120); Snd.music("sieg", false); after = 7.0
	stage.goal = stage.way; stage.clear_foes(); stage.last_biome = -1; stage.scenery(); stage.line_up(); stage.place_foes()

func wake() -> void:
	clock = 0; hud.arrive(); pause = 1.6; Snd.play("page")

func _notification(what: int) -> void:
	if hud == null: return
	match what:
		NOTIFICATION_APPLICATION_PAUSED: Core.save(); left_at = Time.get_unix_time_from_system()
		NOTIFICATION_APPLICATION_RESUMED:
			var s := Time.get_unix_time_from_system() - left_at
			if left_at > 0 and s > 20 and stage.scene < 0:
				hush(); var b := welcome(s); if s > 60: hud.over = b
				stage.goal = stage.way; stage.clear_foes(); stage.scenery(); stage.line_up(); stage.place_foes()
			left_at = 0; clock = 0
		NOTIFICATION_WM_CLOSE_REQUEST: Core.save(); remember()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if hud.over and hud.over.k == "title": Core.save(); get_tree().quit()
			elif hud.over and hud.over.k == "intro": leave_prologue()
			elif hud.over and hud.over.k == "reborn": pass
			elif hud.over: hud.over = {}
			elif hud.tab != "group": hud.tab = "group"
			else: Core.save(); get_tree().quit()
