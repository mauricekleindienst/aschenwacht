extends Node
## The game on a computer: window, bars, real mouse clicks, Esc, F11. args: out=<folder> for pictures
var bad := 0
func check(what: String, ok: bool) -> void:
	if not ok: bad += 1; print("FEHLER: ", what)
func wait(n := 12) -> void:
	for i in n: await get_tree().process_frame
func click(p: Vector2) -> void: # in the picture of the game; the window makes screen points of it
	for on in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = on; e.position = get_window().get_final_transform() * p; e.global_position = e.position; Input.parse_input_event(e); await wait(3)
func press(k: Key) -> void:
	for on in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.pressed = on; Input.parse_input_event(e); await wait(3)
func shot(n: String) -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("out="): await RenderingServer.frame_post_draw; get_window().get_texture().get_image().save_png(a.substr(4) + "/" + n + ".png")
func _ready() -> void:
	Core.persist = false; seed(7); Core.reset_all(); Upd.api = "http://127.0.0.1:9/"
	Core.record = 24; Core.stage = 24; Core.heard = {1: true, 11: true, 21: true}; Core.party = [0, 1, 2]; for h in 3: Core.lvl[h] = 25
	for k in ["fight", "level", "goal", "claim", "edda", "tactic", "order", "talent", "forge", "focus", "trips", "gate", "hall", "trial", "open", "master", "trader", "camp", "build"]: Core.seen[k] = 1
	Core.begin(); var game: Node = load("res://src/main.tscn").instantiate(); add_child(game); var w := get_window(); var hud = game.hud; hud.guide.skip(); await wait(20)
	var free := DisplayServer.screen_get_usable_rect(); check("Fenster passt nicht auf den Schirm: %s" % w.size, w.size.y <= free.size.y and w.size.x <= free.size.x and w.size.x > w.size.y and hud.wide)
	check("Titel fehlt", hud.over and hud.over.k == "title"); await press(KEY_ESCAPE); check("Esc schliesst das Titelbild", hud.over and hud.over.k == "title"); await shot("titel")
	await press(KEY_SPACE); await wait(30); check("Leertaste beginnt das Spiel nicht", not (hud.over and hud.over.k == "title"))
	for size: Vector2i in [Vector2i(500, 950), Vector2i(900, 900), Vector2i(1280, 960), Vector2i(1600, 900), Vector2i(1900, 800)]:
		w.size = size; await wait(40); hud.tab = "group"
		for i in 20:
			if hud.over and hud.hot: await click(hud.hot[-1][0].get_center()) # gifts and stories, taken with the mouse
			await wait(8)
		check("Fenster bleibt offen: %s" % hud.over.get("k", ""), hud.over.is_empty())
		var wide := size.x >= size.y * 1.3; check("Breites Bild falsch: %s %s" % [size, hud.size], hud.wide == wide)
		if wide: check("Kein Platz fuer den Kampf: %s" % hud.edge, hud.edge >= 700 and hud.size.y >= 859 and absf(hud.size.x - hud.edge - 720) < 1 and absf(game.stage.center.x - hud.edge / 2) < 1)
		else: check("Bild fuellt die Breite falsch: %s" % hud.size, absf(hud.size.x - 720) < 2 and hud.size.y >= 1279)
		hud.zone("page"); var at: Vector2 = hud.real(Vector2(hud.room.x * 0.3, hud.room.y - 40)); hud.zone("field")
		await click(at); await wait(8); check("Maus trifft den Reiter Beute nicht (%s): Hinweis %s, Karte %s, Szene %s" % [size, hud.guide.shown, hud.over.get("k", ""), hud.game.stage.look], hud.tab == "loot"); await shot("%dx%d" % [size.x, size.y])
		await press(KEY_ESCAPE); await wait(6); check("Esc fuehrt nicht zurueck", hud.tab == "group")
		await press(KEY_5); await wait(6); check("Taste 5 oeffnet Mehr nicht", hud.tab == "more")
		await press(KEY_1); await wait(6); check("Taste 1 oeffnet die Gruppe nicht", hud.tab == "group")
		hud.over = {k = "quit"}; await wait(20); await press(KEY_SPACE); await wait(6); check("Leertaste bestaetigt nicht", hud.over.is_empty())
		hud.over = {k = "wipe", n = 0}; await wait(20); await press(KEY_SPACE); await wait(6); check("Leertaste loescht den Spielstand", hud.over.is_empty() and Core.record >= 24)
	check("Es heisst noch Tippen", not Db.t("Tippen zum Beginnen").contains("Tap") and Db.t("Tippen zum Beginnen").contains("lick"))
	if "gallery" in OS.get_cmdline_user_args(): await gallery(w, hud)
	await press(KEY_F11); await wait(20); print("Vollbild: ", w.mode == Window.MODE_FULLSCREEN); await press(KEY_F11); await wait(20); check("F11 zurueck", w.mode == Window.MODE_WINDOWED)
	print("PC ok" if bad == 0 else "PC mit Fehlern"); get_tree().quit(bad)

func gallery(w: Window, hud) -> void: # every page and many cards in the wide picture
	w.size = Vector2i(1600, 900); await wait(30); Core.record = 80; Core.runs = 2; Core.ash = 500; Core.gold = 1e6; Core.shards = 9000
	for q in [["group", "page", 4], ["loot", "mart", 4], ["trips", "road", 6], ["ash", "page", 1], ["more", "more", 7]]:
		for i in q[2]:
			hud.over = {}; hud.tab = q[0]; hud.set(q[1], i - (1 if q[0] == "trips" else 0)); await wait(26); await shot("p_%s%d" % [q[0], i])
	hud.tab = "group"; hud.page = 0; hud.road = -1; hud.more = 0; hud.mart = 0
	for k in ["path", "legends", "gate", "quit", "wipe", "plain", "atlas", "beasts", "update", "ascend", "omen"]:
		hud.over = {k = k, n = 0, o = Core.OMENS.keys()[0]}; Upd.state = "new"; Upd.info = {version = "9.9.9", notes = "Test", page = "x", size = 1e8}; await wait(26); await shot("k_" + k)
	hud.over = {k = "item", it = Core.bag[0], h = -1} if Core.bag else {k = "path"}; await wait(26); await shot("k_item"); hud.over = {k = "story", lines = Core.STORY[1], i = 0}; await wait(26); await shot("k_story")
	hud.stars.open(0); await wait(26); await shot("k_stars"); var z: float = hud.stars.zoom; var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_WHEEL_UP; e.pressed = true; e.position = w.size / 2; Input.parse_input_event(e); await wait(5); check("Rad vergroessert die Karte nicht", hud.stars.zoom > z)
	hud.over = {}; hud.reborn.begin(); await wait(30); await shot("k_reborn")
