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
	Core.begin(); var game: Node = load("res://src/main.tscn").instantiate(); add_child(game); var w := get_window(); var hud = game.hud; await wait(20)
	var room := DisplayServer.screen_get_usable_rect(); check("Fenster passt nicht auf den Schirm", w.size.y <= room.size.y and w.size.x < w.size.y)
	check("Titel fehlt", hud.over and hud.over.k == "title"); await press(KEY_ESCAPE); check("Esc schliesst das Titelbild", hud.over and hud.over.k == "title")
	await click(hud.size / 2); await wait(30); check("Klick beginnt das Spiel nicht", not (hud.over and hud.over.k == "title"))
	for size: Vector2i in [Vector2i(500, 950), Vector2i(1600, 900)]:
		w.size = size; await wait(40); hud.tab = "group"
		for i in 20:
			if hud.over and hud.hot: await click(hud.hot[-1][0].get_center()) # gifts and stories, taken with the mouse
			await wait(8)
		check("Fenster bleibt offen: %s" % hud.over.get("k", ""), hud.over.is_empty())
		var wide := size.x > size.y; check("Bild fuellt die Breite falsch: %s" % hud.size, absf(hud.size.x - 720) < 2 and hud.size.y >= 1279)
		await click(Vector2(hud.size.x * 0.3, hud.size.y - 40)); await wait(8); check("Maus trifft den Reiter Beute nicht (%s)" % size, hud.tab != "group"); await shot("breit" if wide else "hoch")
		await press(KEY_ESCAPE); await wait(6); check("Esc fuehrt nicht zurueck", hud.tab == "group")
	await press(KEY_F11); await wait(20); print("Vollbild: ", w.mode == Window.MODE_FULLSCREEN); await press(KEY_F11); await wait(20); check("F11 zurueck", w.mode == Window.MODE_WINDOWED)
	print("PC ok" if bad == 0 else "PC mit Fehlern"); get_tree().quit(bad)
