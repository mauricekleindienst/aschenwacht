extends Node
## Starts the real game and takes pictures. args: out= state=<new|mid|late> stage= time= every= show=<tab,...|item,order,trip,back,gate>
var A := {out = "", state = "new", time = "20", every = "4", show = "", stage = "", monkey = "0"}
var game: Node
var t := 0.0
var next := 1.0
var n := 0
var taps := 0
func _ready() -> void:
	for s in OS.get_cmdline_user_args(): A[s.get_slice("=", 0)] = s.get_slice("=", 1)
	Core.persist = false; Core.rng.seed = 7; seed(7); DirAccess.remove_absolute(Core.SAVE); Core.reset_all()
	if A.state != "new": prepare(int(A.stage) if A.stage else {mid = 24, late = 47}[A.state])
	game = load("res://src/main.tscn").instantiate(); add_child(game)
func prepare(st: int) -> void:
	Core.record = st; Core.best = st; Core.stage = st; Core.heard = {1: true, 11: true, 21: true, 31: true, 41: true, 51: true}; Core.opts.tut = 7
	Core.party = [0, 1, 2, 4] if st > 21 else [0, 1, 2]
	for h in 6: Core.lvl[h] = maxi(1, int(st * 0.95) + 2); Core.spend(h)
	for i in 60: Core.take(Core.make(2.5))
	for i in 22: Core.bag.append(Core.make(5.0))
	print("Tasche vor dem Kuerzen: ", Core.bag.size()); Core.bag = Core.bag.slice(-Core.BAG)
	Core.gold = Core.foe_gold(st) * 900; Core.shards = 140; Core.ash = 60; Core.runs = 1; Core.boons = {kraft = 1}
	if st > 30: Core.trips = [{h = 5, k = 1, start = Time.get_unix_time_from_system() - 3000}]
	Core.tasks[0].have = Core.tasks[0].n; Core.lvl[1] += 3; Core.begin()
func tap(p: Vector2) -> void:
	for d in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = p; get_viewport().push_input(e, true)
func _process(dt: float) -> void:
	t += dt; var H: Hud = game.hud
	if A.monkey == "1" and H.hot.size(): # touches anything that can be touched
		var at := range(3).map(func(_i): var r: Rect2 = H.hot[randi() % H.hot.size()][0]; return r.position + Vector2(randf(), randf()) * r.size)
		for q in at: tap(q); taps += 1
		if randf() < 0.002: game._notification(NOTIFICATION_WM_GO_BACK_REQUEST) if H.over or H.tab != "group" else null
		if Core.team.is_empty() or Core.party.is_empty() or is_nan(Core.gold) or Core.gold < 0 or Core.shards < 0 or Core.ash < 0 or Core.bag.size() > Core.BAG or Core.party.size() > 4: print("FEHLER Zustand ", [Core.party, Core.team.size(), Core.gold, Core.shards, Core.ash, Core.bag.size()]); get_tree().quit(1)
	elif A.state == "new" and int(t) != int(t - dt) and H.hot.size():
		if H.over: tap(H.hot[-1][0].get_center() if H.over.k == "story" else H.hot[2][0].get_center())
		elif int(Core.opts.tut) == 1: tap(Vector2(15 + 115 * 1.5, H.y0 + 60))
		elif int(Core.opts.tut) == 2: tap(Vector2(720 - 110, H.y0 + 266 + 66))
		else: H.page = 2 if int(t) % 2 else 1; tap(Vector2(720 - 120, H.y0 + 266 + 304)); if Core.shards > 2: Core.forge_all()
	if t >= next:
		next += float(A.every); var S := (A.show as String).split(",", false)
		if S.size():
			var w := S[n % S.size()]; H.over = {}
			match w:
				"item": H.over = {k = "item", it = Core.bag.filter(func(i): return i.r >= 3)[0], h = -1}
				"worn": H.over = {k = "item", it = Core.worn[0][0], h = 0}
				"order": H.over = {k = "order", h = 4, j = 0}
				"gate": H.over = {k = "gate"}
				"omen": H.over = {k = "omen", o = "sturm"}
				"update": Upd.info = {version = "0.4.0", notes = "Neu:\n- Zwei weitere Regionen\n- Schnellere Kämpfe\n- Fehler behoben", size = 9.6e7}; Upd.state = "new"; H.over = {k = "update"}
				"gear", "tact", "tal": H.tab = "group"; H.page = ["gear", "tact", "tal"].find(w); H.sel = [1, 4, 3][H.page]
				"help", "src": H.tab = "more"; H.more = 1 if w == "help" else 2
				"trip": H.over = {k = "trip", h = 3}
				"story": game.tell(Core.STORY[41])
				"back": H.over = {k = "back", lines = game.welcome(7200).lines}
				_: H.tab = w; H.sel = 1 if n else 0
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if A.out: get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [A.out, A.state, n])
		n += 1
	if t > float(A.time):
		print("PLAY ok: %d Beruehrungen," % taps, " Ebene %d, Gold %s, Stufen %s, Hinweis %d, Gruppe %s, Knoten %d, FPS %d, Musik %s" % [Core.stage, Core.short(Core.gold), Core.lvl, Core.opts.tut, Core.party, get_tree().get_node_count(), Engine.get_frames_per_second(), Snd.track]); get_tree().quit()
