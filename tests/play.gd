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
	Core.persist = false; Core.rng.seed = 7; seed(7); DirAccess.remove_absolute(Core.SAVE); Core.reset_all(); Upd.api = "http://127.0.0.1:9/"; Db.testing = true
	if A.state != "new": prepare(int(A.stage) if A.stage else {mid = 24, late = 47}[A.state])
	if A.has("way"): Land.salt = int(A.way); Core.tally.meet = 1 # nobody stands in the way
	for k in ["l", "r", "x", "rare"]: if A.has(k): Land.only[k] = A[k]
	for k in ["sfx", "music", "amb"]: if A.has(k): Core.opts[k] = float(A[k]) # one of them alone, for measuring
	game = load("res://src/main.tscn").instantiate(); add_child(game)
	if A.has("win"): var ws: PackedStringArray = A.win.split("x"); get_window().size = Vector2i(int(ws[0]), int(ws[1])); get_window().position = Vector2i.ZERO # pictures for the stores: win=1920x1080
	if A.has("art"): game.hud.modulate.a = 0.0; game.hud.juice.modulate.a = 0.0 # only the scene
	if A.state != "new" and not "title" in A.show and A.monkey != "1": game.enter()
func prepare(st: int) -> void:
	Core.record = st; Core.best = st; Core.stage = st; Core.heard = {1: true, 11: true, 21: true, 31: true, 41: true, 51: true, 61: true, 71: true}; Core.goals = Core.GOALS.filter(func(g): return g[0] < st - 5).size()
	for k in ["fight", "level", "goal", "claim", "edda", "tactic", "order", "talent", "forge", "focus", "trips", "gate", "hall", "trial", "open", "master", "trader", "camp", "build", "points"]: Core.seen[k] = 1
	Core.party = Array(A.party.split(",")).map(func(x): return int(x)) if A.has("party") else [0, 1, 2, 4] if st > 21 else [0, 1, 2].filter(func(q): return st >= Core.HEROES[q].at)
	for h in 6: Core.lvl[h] = maxi(1, int(st * 0.95) + 2); Core.spend(h)
	for i in 60: Core.take(Core.make(2.5))
	for i in 22: Core.bag.append(Core.make(5.0))
	print("Tasche vor dem Kuerzen: ", Core.bag.size()); Core.bag = Core.bag.slice(-Core.BAG)
	Core.gold = Core.foe_gold(st) * 900; Core.shards = 140; Core.ash = 60; Core.runs = 1; Core.boons = {kraft = 1}
	if st > 30: Core.trips = [{h = 5, k = 1, start = Time.get_unix_time_from_system() - 3000}]
	Core.tally = {kill = 4321, boss = 7, react = 380, skill = 2210, up = 12, salvage = 140, legend = 2, trip = 3, gate = 1, brk = 4, wipe = 9, time = 9000, beast_skeleton = 2100, beast_antlion = 900, beast_goblin = 610, beast_zombie = 420, beast_wyvern = 60}; Core.daily = {day = Core.today(), n = 4}
	Core.tasks[0].have = Core.tasks[0].n; Core.lvl[1] += 3; Core.begin()
## Lines shown on screen without an English text. Finished lines such as "Floor 47" come from a translated pattern.
func untranslated() -> Array:
	var forms: Array = []
	for v in Db.en.values(): if "%" in v:
		var x: String = v
		for c in ".()+*?[]^$|": x = x.replace(c, "\\" + c)
		x = RegEx.create_from_string("%[0-9]*d").sub(x, "[-0-9]+", true).replace("%s", ".*").replace("%%", "%"); forms.append(RegEx.create_from_string("^" + x + "$"))
	for x in ["^(Epic|Legendary): ", " (%s)$" % "|".join((Core.LEGEND.values() + Core.SETS.values()).map(func(a): return Db.en[a[0]])), "^(Attack|Health|Attack and health) ×.*$", "^\\+[0-9.]+%% (%s)$" % "|".join(Core.AFFIX.values().map(func(a): return Db.en[a[0]])), "^(%s) [IV]+$" % "|".join(Core.RUNES.values().map(func(a): return Db.en[a[0]])), "^[A-Z][a-z]+: (Foray|Scouting|Long Journey)$", "^Collect: [0-9]+ shards(, [0-9]+ ash)?$", "^(%s)!$" % "|".join(Core.MOVES.map(func(a): return Db.en[a[0]]))]: forms.append(RegEx.create_from_string(x))
	var plain := RegEx.create_from_string("[a-zäöü]{2,}"); var known := ["Bran", "Edda", "Tobin", "Runa", "Yrsa", "Tamsin", "Morvath", "Vyrkath", "Gorrak", "Zharuun", "Ossarius", "Malgrin", "Hrungar", "English", "Deutsch", "ASCHENWACHT"]
	return Db.missing.keys().filter(func(m): return plain.search(m) and not m in Db.en.values() and not m in known and not forms.any(func(f): return f.search(m)) and not Array(m.replace("  ·  ", ", ").split(", ")).all(func(q): return q in Db.en.values() or forms.any(func(f): return f.search(q))))
func tap(p: Vector2) -> void:
	for d in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = p; get_viewport().push_input(e, true)
var heats := []
func _process(dt: float) -> void:
	if A.has("heat"): Snd.heat = float(A.heat)
	heats.append(Snd.heat)
	if A.has("rich"): game.stage.slow = 0.0 # a film is slow to make, the device is not
	t += dt; var H: Hud = game.hud
	if A.monkey == "1" and H.hot.size(): # touches anything that can be touched
		var at := range(3).map(func(_i): var r: Rect2 = H.hot[randi() % H.hot.size()][0]; return r.position + Vector2(randf(), randf()) * r.size)
		for q in at: tap(q); taps += 1
		if randf() < 0.25 and H.over.is_empty(): tap(Vector2(randf_range(60, H.size.x - 60), randf_range(200, H.y0 - 80))) # and into the fight
		if randf() < 0.002: game._notification(NOTIFICATION_WM_GO_BACK_REQUEST) if H.over or H.tab != "group" else null
		if randf() < 0.1 and Core.read(JSON.stringify(Core.pack(), "", false, true)).is_empty(): print("FEHLER Spielstand nicht lesbar ", Core.pack()); get_tree().quit(1); A.monkey = "0"
		if Core.team.is_empty() or Core.party.is_empty() or is_nan(Core.gold) or Core.gold < 0 or Core.shards < 0 or Core.ash < 0 or Core.bag.size() > Core.BAG or Core.party.size() > 4: print("FEHLER Zustand ", [Core.party, Core.team.size(), Core.gold, Core.shards, Core.ash, Core.bag.size()]); get_tree().quit(1)
	elif A.state == "new" and int(t) != int(t - dt) and H.hot.size():
		# plays like a newcomer: does only what the guide asks for
		if H.over and H.over.k in ["title", "intro"]: tap(H.hot[0][0].get_center())
		elif H.over and H.over.k == "stars": tap(H.spots["learn" if Core.points(H.stars.who) > 0 else "ready"].get_center())
		elif H.over and H.over.k == "fallen": tap(H.spots.aid.get_center())
		elif H.over and H.over.k == "craft": H.over = {}
		elif H.over and H.over.k == "path": tap(H.spots.reward.get_center())
		elif H.over: tap(H.hot[-1][0].get_center() if H.over.k in ["story", "gift"] or H.hot.size() < 3 else H.hot[2][0].get_center())
		elif H.guide.shown: tap(H.hot[0][0].get_center())
	if A.has("far") and t < 5 and t + dt >= 0.5 and game.stage.goal < 3000: game.stage.goal += 4000; game.stage.way = game.stage.goal; Core.begin() # as far out as after many hours
	if A.has("go") and int(t / 15) != int((t - dt) / 15): # somebody who looks in now and then
		if H.over: H.over = {}
		Core.forge_all(); if Core.goal_ready(): Core.claim_goals()
	if A.has("cards"): for q in A.cards.split(","): # cards=4/legends,4.5/quit: one card after another
		if t < float(q.get_slice("/", 0)) and t + dt >= float(q.get_slice("/", 0)): H.over = {k = q.get_slice("/", 1)} if q.get_slice("/", 1) else {}
	if A.has("taps"): for q in A.taps.split(","): # taps=1.5/360/235: when, and where below the fight
		var w3: PackedStringArray = q.split("/"); if t < float(w3[0]) and t + dt >= float(w3[0]): tap(Vector2(float(w3[1]), H.y0 + float(w3[2])))
	if A.has("look"): # only the place, from further away
		H.visible = false; game.stage.zoom = float(A.look); game.stage.top.modulate.a = 1.0; for a in game.stage.ents.get_children(): if a is ActorSprite: a.hide()
		for q in game.stage.texts: if is_instance_valid(q[0]): q[0].hide()
	if A.has("end") and t >= float(A.end) and not A.has("ended"): # the next blow fells them, to look at a victory
		if Core.stage != int(A.get("stage", Core.stage)) and not Core.aside(): A.ended = 1
		else:
			for f in Core.foes: f.hp = minf(f.hp, 1.0); f.ward = 0.0
	if A.has("omen") and t > 1.6: # the guardian strikes at once and nobody disturbs him
		if Core.next_move > 1.0: Core.next_move = 1.0
		for f in Core.foes: f.max = 1e15; f.hp = 7e14
		for m in Core.team: m.sk = [99.0, 99.0, 99.0]; m.hp = m.max
	if A.has("skill") and t > 1.5 and int(t / 1.6) != int((t - dt) / 1.6): # one skill after the other: skill=12,42,52
		var L := (A.skill as String).split(","); var w := L[int(t / 1.6) % L.size()]; for f in Core.foes: f.max = 1e15; f.hp = 1e15
		for m in Core.team: m.sk = [99.0, 99.0, 99.0]; m.hp = m.max
		if not Core.team.any(func(m): return m.h == int(w[0])): Core.party[-1] = int(w[0]); Core.begin(); game.stage.line_up()
		for m in Core.team: if m.h == int(w[0]): Core.cast(m, int(w[1]))
	if t >= next:
		next += float(A.every); var S := (A.show as String).split(",", false)
		if S.size() and not (S[n % S.size()] == "title"):
			var w := S[n % S.size()]; H.over = {}
			if A.has("eco"): Core.opts.eco = true; game.comfort()
			if A.has("calm"): # nobody explains, no fork in the way
				for q in H.guide.steps: Core.seen[q[0]] = 1
				if Core.meet: Core.choose(0)
			match w:
				"item": H.over = {k = "item", it = Core.bag.filter(func(i): return i.r >= 3)[0], h = -1}
				"worn": H.over = {k = "item", it = Core.worn[0][0], h = 0}
				"order": H.over = {k = "order", h = 4, j = 0}
				"gate": H.over = {k = "gate"}
				"burn", "reborn": Core.runs = maxi(Core.runs, 0); game.gate(); if w == "reborn": H.reborn.through(); H.reborn.t = 5.0
				"inside": Core.maze = maxi(Core.maze, 1); Core.keys = 2; H.tab = "trips"; H.road = 4; Core.enter(1); game.stage.show_now({k = "wave"}); Core.lab.gift = {atk = 0.35, dr = 0.12}; Core.lab.step = 4; Core.offer(); Core.team[0].hp *= 0.4; Core.team[1].up = false
				"horde", "koloss", "paar": H.tab = "group"; Core.stage = {horde = 54, koloss = 52, paar = 73}[w]; Core.wave = 2; Core.new_wave(); Core.walk = 0.5; if A.has("who"): Core.foes[0].elite = "teilung"; Core.foes[1].elite = "spiegel"; Core.foes[0].hp *= 0.12; Core.foes[0].rose = true
				"chain": H.tab = "group"; Core.stage = 120; Core.begin(); Core.walk = 0; Core.foes[0].wrath = true; Core.foes[0].max *= 6; Core.foes[0].hp = Core.foes[0].max * 0.7; get_tree().create_timer(3.0).timeout.connect(func(): Core.bind_soul(Core.foes[0]))
				"blocked": H.tab = "group"; Core.opts.treks = true; Core.maps = [Core.make_map(4), Core.make_map(1)]; Core.wiped(); Core.retry = 88.0
				"ward": H.tab = "group"; Core.stage = 60; Core.begin(); Core.walk = 0; Core.foes[0].hp = Core.foes[0].max * 0.19; Core.foes[0].wrath = true; Core.foes[0].max *= 4
				"stuck": H.over = {k = "back", lines = []}; Core.encounter("truhe")
				"fork": Core.way = {}; Core.begin()
				"choose": Core.choose(1)
				"safe": if Core.meet: Core.choose(0)
				"sign": Core.way = {b = (Core.stage - 1) / 10, o = A.sign, p = Core.PRIZE.keys()[0], hard = 0}; Core.begin(); if A.has("dead"): get_tree().create_timer(float(A.dead)).timeout.connect(func(): for i in 2: Core.hurt(i, Core.foes[i].hp * 20, Core.team[0], "stahl", true))
				"hardway": Core.way = {}; Core.begin(); Core.choose(1); H.over = {k = "omen", o = Core.omen()}
				"rest": Core.seen = {}; H.guide.age = 99.0; H.tab = "group"
				"back2": H.over = {}; game.idle = 200.0; game.left = {stage = Core.stage - 6, gold = Core.gold * 0.4, kill = Core.done("kill") - 340}; tap(Vector2(360, 300))
				"bag0", "bag2": H.tab = "loot"; H.mart = 0; Core.bag = Core.bag.slice(0, 5 if w == "bag2" else 0); for q in H.guide.steps: Core.seen[q[0]] = 1
				"bond": H.over = {k = "bond"}
				"unite", "united": H.tab = "group"; H.guide.rest = "bond"; Core.accord = 100.0; Core.walk = 0; if w == "united": Core.unite(true)
				"again": Core.gate(); H.over = {}; game.wake()
				"omen": H.over = {k = "omen", o = "sturm"}
				"update": Upd.info = {version = "0.4.0", notes = "- Two new regions\n- Faster fights\n- Bugs fixed", size = 9.6e7}; Upd.state = "new"; H.over = {k = "update"}
				"gear", "tact", "tal": H.tab = "group"; H.page = ["gear", "tact", "tal"].find(w); H.sel = [1, 4, 3][H.page]; if A.has("who"): H.sel = int(A.who)
				"hall": H.tab = "trips"; H.road = 3; Core.relics = [4, 3, 1, 1, 0, 0, 0]
				"shut0", "shut1", "shut2", "shut3", "shut4": Core.record = [24, 24, 24, 9, 6][int(w[4])]; H.tab = "trips" if int(w[4]) < 3 else "loot"; H.road = 3 + int(w[4]); H.mart = 2 if w[4] == "3" else 1
				"trialpage": H.tab = "trips"; H.road = 3; H.trials = true; Core.this_week(); Core.weekly.merge({floor = Core.trial_floor(0), best = 5, paid = 1, top = 7}, true)
				"trialnew": H.tab = "trips"; H.road = 3; H.trials = true
				"trial": H.tab = "trips"; H.road = 3; H.trials = true; Core.weekly.top = 7; Core.enter_trial(); if A.has("n"): Core.trial.n = int(A.n); Core.trial.b = Core.trial_biome(Core.trial.n); Core.stage = Core.trial_floor(Core.trial.n); Core.begin(); if A.has("weak"): Core.foes[0].hp *= float(A.weak)
				"duel": H.tab = "trips"; H.road = 3; Core.relics = [2, 3, 1, 1, 0, 0, 0]; Core.challenge(0)
				"hub": H.tab = "trips"; for q in H.guide.steps: Core.seen[q[0]] = 1
				"lands":
					for q in H.guide.steps: Core.seen[q[0]] = 1
					for q in Core.PLACES.keys().slice(0, 13): Core.places[q] = [0, 1, 3, 7, 24][Core.PLACES.keys().find(q) % 5]
					H.tab = "trips"; H.road = 1; H.lands = true
				"tip": # a fire falls over the foes
					for q in H.guide.steps: Core.seen[q[0]] = 1
					for f in Core.foes: f.hp *= 4; f.max *= 4
					Core.embers = true; game.stage.pick_fire(); get_tree().create_timer(3.0).timeout.connect(func():
						if game.stage.pyre.is_empty(): print("FEHLER kein Feuer in der Naehe"); return
						tap(game.stage.seen(game.stage.pyre[3] - Vector2(0, 14))); if Core.embers: print("FEHLER das Feuer laesst sich nicht umstossen"))
				"find", "lift": # something beside the way
					for q in H.guide.steps: Core.seen[q[0]] = 1
					for f in Core.foes: f.hp *= 4; f.max *= 4
					Core.find = {k = "gruft", n = Core.stage}; game.stage.hide_find()
					if A.show == "lift": get_tree().create_timer(2.5).timeout.connect(func():
						if game.stage.lure.is_empty() or H.over: print("FEHLER nichts zum Antippen da"); return
						tap(game.stage.seen(game.stage.lure[0].position - Vector2(0, 16))); if not Core.find.is_empty(): print("FEHLER der Fund laesst sich nicht antippen")
						var n_l := range(Core.foes.size()).filter(func(i): return Core.foes[i].hp > 0)
						if n_l: Core.focus = -1; var a_l = game.stage.foe_at(n_l[0]); tap(game.stage.seen(a_l.position - Vector2(0, 20 * a_l.scale.y))); print("Ziel gewaehlt: ", Core.focus); if Core.focus < 0: print("FEHLER kein Ziel gewaehlt"))
				"feats":
					for q in H.guide.steps: Core.seen[q[0]] = 1
					H.tab = "trips"; H.road = 1
				"beasts": H.over = {k = "beasts"}
				"credits":
					for q in H.guide.steps: Core.seen[q[0]] = 1
					H.tab = "more"; H.more = 3
				"won":
					for q in H.guide.steps: Core.seen[q[0]] = 1
					Core.trek = {m = {t = 6, r = 3, af = {}}, step = 4, back = Core.stage, lord = -1}; Core.win_map()
				"spoil": H.guide.look = -1; Core.open_haul(); Core.find_stone(9); Core.find_rune(3); Core.ash += 34; Core.shards += 212; Core.frags[1] += 1; Core.take(Core.make_rare(3)); Core.take(Core.make_rare(4)); H.banner("Karte bezwungen!", ""); Core.close_haul()
				"rec": H.tab = "more"; H.more = 1
				"shut5": Core.record = 40; H.tab = "trips"; H.road = 2
				"night", "vigil", "stay", "watch", "nboss", "ndawn", "nfall": # the page, inside, the choice, the fight, a guardian, the end
					Core.stage = Core.best; H.tab = "trips" if w in ["night", "vigil"] else "group"; H.road = 2; Core.longest = 7; Core.torches = {day = Core.today(), n = 2}; Core.night = {}; for q in H.guide.steps: Core.seen[q[0]] = 1
					if w != "night":
						Core.light(); Core.night.h = {nboss = 9, ndawn = 20}.get(w, 8); Core.night.pot = {ash = 23, shards = 87, stone = 5, rune = 1}; Core.night.af = {wut = 25, horde = 1}; Core.stage = Core.hour_floor(3)
						if w == "nboss": Core.events = []; game.queue = []; Core.night.step = 2
						Core.new_wave(); Core.walk = 0.4
						if w in ["stay", "ndawn"]: Core.night.step = 2; Core.foes = []; Core.team[0].hp *= 0.4; Core.night_on()
						if w == "nfall": Core.lose_night()
				"gift", "gifted": Core.daily = {day = 0, n = int(A.day) if A.has("day") else 4}; H.over = {k = "gift"}; if w == "gifted": get_tree().create_timer(1.6).timeout.connect(func(): tap(H.hot[-1][0].get_center()))
				"gateway": var st_t: int = Core.stage; Core.stage = st_t / 10 * 10 + 11; game.stage.leave(); Core.stage = st_t; Core.walk = 9.0 # in front of the gate
				"hold": Core.opts.push = false; Core.retry = 60; H.banner("Inzwischen", "")
				"wipe": H.over = {k = "wipe", n = 0}
				"bring": H.over = {k = "bring", d = Core.from_code(Core.to_code())}
				"save": H.tab = "more"; H.more = 1
				"set", "set1", "set2", "set3": H.tab = "more"; H.more = 0; H.desk.part = int(w.right(1)) if w != "set" else 0
				"plain": H.tab = "more"; H.over = {k = "plain"}
				"slide": H.press(Vector2(H.size.x * 0.5, H.y0 + 236)); var mv := InputEventMouseMotion.new(); mv.position = Vector2(H.size.x * 0.74, H.y0 + 236); H._input(mv); print("SLIDE ", Core.opts.music); var up2 := InputEventMouseButton.new(); up2.button_index = MOUSE_BUTTON_LEFT; H._input(up2); H._input(mv); print("SLIDE los ", H.slide.is_valid())
				"fullest", "fullcard": # the longest piece there can be, in the workshop or from the bag
					var fu := Core.make(9.0); fu.r = 4; fu.s = 2; fu.h = -1; fu.leg = "swift"; fu.set = "nacht"; Core.title(fu); fu.up = 15; fu.af = {}; fu.so = 2; fu.ru = ["wucht3"]
					for k in Core.AFFIX: if fu.af.size() < Core.ROOM[4] and (fu.af.is_empty() or Core.fits(fu, k)): fu.af[k] = Core.AFFIX[k][2] * [0.6, 1.0, 1.3, 1.7][fu.af.size() % 4]
					fu.bench = fu.af.keys()[0]; if w == "fullcard": Core.bag = Core.bag.slice(0, Core.BAG - 1); Core.bag.append(fu); H.over = {k = "item", it = fu, h = -1}
					else: Core.worn[0][2] = fu; H.craft.open(fu, 0); H.craft.glow = 1.5
				"mute": for q in H.guide.steps: Core.seen[q[0]] = 1
				"help", "src": H.tab = "more"; H.more = 2 if w == "help" else 3
				"title": if n == 0: pass
				"intro": game.hud.guide.begin_prologue(); game.hud.guide.scene = n - 1; game.hud.guide.scene_t = 4.0; game.stage.picture(n)
				"path": H.over = {k = "path"}; H.guide.first = maxi(0, Core.goals - 2)
				"story2": Core.runs = 3; Core.tally.since = Core.tally.get("time", 0.0) - 2900; Core.tally.mastered = 4; Core.annals = [{f = 62, a = 50, t = 5400}, {f = 84, a = 97, t = 7300}, {f = 101, a = 144, t = 0}]; for i in 14: Core.tally["fell%d" % i] = maxi(0, 5 - i); H.over = {k = "path", p = 1}
				"open": H.tab = "group"; H.page = 1; H.sel = 1; Core.seen.erase("open"); Core.grudge = 2; Core.stage = 60; Core.begin(); Core.walk = 0; Core.windup = 1.0; Core.chill(Core.foes[0], 1.0)
				"order8": H.over = {k = "order", h = 1, j = 2}
				"explain3": H.tab = "trips"; H.road = 3; H.over = {k = "explain", p = "trips3"}
				"skill": H.tab = "group"; H.page = 1; H.sel = int(A.who) if A.has("who") else 4; H.over = {k = "skill", h = H.sel, j = int(A.j) if A.has("j") else 0}
				"explain": H.over = {k = "explain", p = "group1"}
				"xreact", "xguard", "xomen", "xmeet", "xcraft": H.tab = "more"; H.more = 2; H.over = {k = "explain", p = w.substr(1)}
				"elite":
					Core.foes[0].flee = 0.0; for f in Core.foes: f.elite = ""
					Core.crown(Core.foes[mini(1, Core.foes.size() - 1)], A.get("who", "")); game.stage.clear_foes(); game.stage.place_foes(); Core.aim(mini(1, Core.foes.size() - 1))
				"reacts": # the six of them, one after the other
					Core.walk = 0; for f in Core.foes: f.max = 1e15; f.hp = 1e15
					for i in 6: get_tree().create_timer(1.5 + 1.6 * i).timeout.connect(func(): Core.say({k = "react", i = 0, n = Core.REACT.values()[i][0], el = "feuer"}))
				"cast": for f in Core.foes: f.max = 1e15; f.hp = 1e15
				"up": Core.shards = 99999; H.over = {}; H.tab = "group"; H.page = 0; H.sel = 0; H.tap_r = Rect2(18, H.y0 + 266, 424, 106); H.tap_t = Hud.TAP; for i in 3: Core.upgrade(Core.worn[0][0])
				"claim": H.press(Vector2(180, H.y0 + 140))
				"new": var it: Dictionary = Core.worn[0][1].duplicate(true); it.up = 0; it.il += 6; Core.worn[0][1] = it
				"find4", "find3": H.over = {}; var it := Core.make_rare(int(w[4])); Core.say({k = "loot", it = it}); Core.take(it)
				"wrath": Core.walk = 0; for f in Core.foes: f.max = 1e15; f.hp = 4.9e14
				"pack": # the third guardian with one last helper
					Core.walk = 0; Core.foes[0].max = 1e15; Core.foes[0].hp = 4e14; Core.foes[0].wrath = true; Core.next_move = 9.0; var z := Core.foe("zombie", 0.4, 1.0, 1.9, false); z.rose = true; Core.foes.append(z); Core.focus = 1; game.stage.place_foes(1)
				"rival", "rguide", "rfight", "rgrown", "rtop", "rdead": # the choice, the fight, grown, no way round, his fall
					for q in H.guide.steps: Core.seen[q[0]] = 1
					Core.stage = maxi(33, Core.stage - Core.stage % 10 + 3); Core.wave = 1; if Core.forks(): Core.new_wave(); Core.choose(0)
					if w == "rguide": Core.seen.erase("rival")
					Core.new_rival(); Core.rival.k = {rgrown = 1, rtop = 3}.get(w, 0); Core.rival.t = {rgrown = "blut", rtop = "glut"}.get(w, "panzer"); Core.rival.n = {rgrown = 2, rtop = 5}.get(w, 0); Core.rival.hp = 0.55 if w == "rgrown" else 1.0; Core.encounter("feind")
					if w in ["rfight", "rdead"]: if A.has("who"): Core.rival.k = int(A.who)
					if w in ["rfight", "rdead"]: Core.choose(0); Core.walk = 0.5
					if w == "rfight": Core.foes[0].hp *= 40; Core.foes[0].max *= 40; Core.foes[0].sig = 1.0
					if w == "rdead": get_tree().create_timer(4.0).timeout.connect(func(): if Core.foes and Core.foes[0].has("rival"): Core.foes[0].hp = 1.0)
				"truhe", "schrein", "grab", "wanderer", "feuer", "schmied", "spieler", "buch", "siegel": Core.gold += 1e6; Core.encounter(w)
				"nimm": Core.choose(1)
				"gut": Core.choose(0)
				"legends": H.over = {k = "legends"}; for k in ["echo", "leech", "beben", "komet", "sturm"]: Core.tally["leg_" + k] = 1 + k.length() % 3
				"labpage", "doors", "altar", "blades", "saw", "pact", "embers", "labboss", "labboss3", "ascend", "ascended":
					Core.maze = 2 if w.begins_with("asc") or w == "labpage" else maxi(Core.maze, 0); Core.keys = 3; Core.record = maxi(Core.record, 60); Core.best = Core.record
					if w == "labpage": H.tab = "trips"; H.road = 4
					elif w.begins_with("asc"):
						H.maze.open(1); if w == "ascended": Core.choose_class(1, 0); Core.ascend(1, 0); Core.ascend(1, 1)
					else:
						if not Core.lab: Core.enter(1)
						if w == "altar": Core.offer(); Core.lab.doors = ["altar", "rast", "truhe"]; Core.pick_door(0)
						if w == "blades": Core.offer(); Core.lab.doors = ["falle"]; Core.pick_door(0)
						if w == "labboss": Core.lab.step = 5; Core.offer(); Core.pick_door(0)
						if w == "labboss3": Core.lab.step = 8; Core.offer(); Core.pick_door(0); Core.next_move = 1.0
						if w == "saw": Core.offer(); Core.lab.doors = ["falle"]; Core.pick_door(0); get_tree().create_timer(1.5).timeout.connect(func(): Core.blade(true)); get_tree().create_timer(3.5).timeout.connect(func(): Core.blade(false))
						if w == "pact": Core.offer(); Core.lab.doors = ["esse", "fluch", "rast"]; get_tree().create_timer(2.5).timeout.connect(func(): Core.pick_door(1))
						if w == "embers": Core.offer(); Core.worn[0][0].il = 40; Core.lab.doors = ["esse", "fluch", "rast"]; get_tree().create_timer(2.5).timeout.connect(func(): Core.pick_door(0))
				"maps", "onemap", "atlas", "lord", "trek", "trekboss", "lordfight":
					Core.record = maxi(Core.record, 72); Core.best = Core.record; H.tab = "trips"; H.road = 5
					if Core.maps.size() < 9: Core.rng.seed = 7; Core.atlas[0] = 2; Core.atlas[1] = 2; Core.atlas[2] = 1; Core.gifts = {fund = 2}; Core.frags = [5, 2, 1, 1, 0, 0]; for k_z in 14: Core.find_map(1 + k_z % 6)
					if w == "onemap": Core.stones.merge({laeuter = 3, herz = 2}); H.atlas.at = range(Core.maps.size()).filter(func(q): return Core.maps[q].r > 1)[0]; H.over = {k = "map"}
					if w == "atlas": H.over = {k = "atlas"}
					if w == "lord": H.over = {k = "lord", i = 0}
					if w.begins_with("trek") or w == "lordfight": Core.leave_trek(true)
					if w.begins_with("trek"): Core.open_map(0)
					if w == "trekboss": Core.trek.step = 4; Core.new_wave()
					if w == "lordfight": Core.frags = [4, 4, 4, 1, 1, 1]; Core.call_lord(1)
				"drag": # a finger pulls the map, two bring it closer, a pull never picks a node
					H.stars.open(1); var a0: Vector2 = H.stars.at; var z0: float = H.stars.zoom; var c0: Vector2 = H.stars.view().get_center()
					var press := InputEventMouseButton.new(); press.button_index = MOUSE_BUTTON_LEFT; press.pressed = true; press.position = c0; H.stars.input(press)
					var pull := InputEventMouseMotion.new(); pull.position = c0 + Vector2(120, 60); H.stars.input(pull)
					var off := InputEventMouseButton.new(); off.button_index = MOUSE_BUTTON_LEFT; off.position = pull.position; H.stars.input(off)
					if H.stars.at.distance_to(a0) < 0.5 or H.stars.pick >= 0: print("FEHLER Karte laesst sich nicht ziehen: ", a0, H.stars.at, H.stars.pick)
					for i in 2: var f1 := InputEventScreenTouch.new(); f1.index = i; f1.pressed = true; f1.position = c0 + Vector2(60 * (i * 2 - 1), 0); H.stars.input(f1)
					for q in [60, 90]: for i in 2: var f2 := InputEventScreenDrag.new(); f2.index = i; f2.position = c0 + Vector2(q * (i * 2 - 1), 0); H.stars.input(f2)
					for i in 2: var f3 := InputEventScreenTouch.new(); f3.index = i; H.stars.input(f3)
					if H.stars.zoom < z0 * 1.2: print("FEHLER Zoom mit zwei Fingern: ", z0, " ", H.stars.zoom)
				"stars", "far", "turn", "learn": # the tree of talents
					if w != "learn": H.stars.open(1); if w == "far": H.stars.zoom = 0.42; H.stars.at = Vector2.ZERO
					if w == "turn": H.stars.look(range(97).filter(func(q): return Stars.N[q].k == Stars.TURN and Stars.N[q].s == 1)[0]); H.stars.at = Stars.N[H.stars.pick].p * 0.8
					if w == "learn": H.over = {k = "stars"}; Core.lvl[1] = 90; var was := Core.learned(1); Core.learn_node(1, H.stars.pick); H.stars.celebrate(was); H.stars.look(H.stars.pick)
				"craft", "bench", "smith", "herz", "ring", "runes", "until": # the workshop with some of every stone
					for k in Core.STONES: Core.stones[k] = 7 + k.length()
					H.craft.open(Core.worn[0][2 if w == "ring" else 0], 0); H.craft.tab = {ring = 1, craft = 0, bench = 1, smith = 3, herz = 0, runes = 2, until = 0}[w]
					if w == "runes": Core.runes = {wucht1 = 4, wucht2 = 1, glut1 = 2, hall3 = 1, gabel1 = 3, frost1 = 1}; var o: Dictionary = Core.worn[0][0]; o.so = 2; o.ru = ["gabel2"]; Core.refresh()
					if w == "until": H.craft.before = {}; H.craft.said = Db.t("Treffer nach %d Steinen!") % 7
					if w == "herz": H.craft.pick = "herz"; H.craft.sure = true
				"apply": H.over = {k = "craft"}; H.craft.before = H.craft.it.af.duplicate(); H.craft.done(Core.use_stone(H.craft.pick, H.craft.it))
				"carved": # runes in every weapon, among foes that do not fall
					for h in 6: var it: Dictionary = Core.worn[h][0]; it.so = 2; it.ru = [["gabel3", "glut3"], ["gabel3", "hall3"], ["blut3", "sturm3"], ["gabel3", "frost3"], ["gabel3", "gift3"], ["gabel3", "hast3"]][h]
					Core.refresh(); for f in Core.foes: f.max = 1e15; f.hp = 1e15
				"heirs": # everybody carries his own, among foes that do not fall
					for h in 6: var it: Dictionary = Core.worn[h][0]; it.r = 4; it.leg = Core.HEIR[h]; it.set = ""; it.n = Core.WARES[0][h][2] + " " + Core.LEGEND[it.leg][0]
					for f in Core.foes: f.max = 1e15; f.hp = 1e15
				"zoo": # one of each kind
					Core.foes = []; for id in ["zombie", "antlion", "goblin", "wyvern_fire", "skeleton_mage"]: Core.foes.append(Core.foe(id, 1.2, 1.0, 1.6, false))
					Core.foes[0].hp *= 0.4; Core.foes[4].blows = 1; Core.foes[3].blows = 2; Core.walk = 0; game.stage.clear_foes(); game.stage.place_foes()
				"slay": for f in Core.foes: f.hp = 1.0
				"bats": game.stage.fly()
				"crash": game.stage.thump(3)
				"sworn": game.gate(); H.reborn.through(); H.reborn.t = 5.0; Core.swear("wut")
				"bests":
					Core.runs = 3; Core.tally.since = Core.tally.get("time", 0.0) - 2900; Core.tally.mastered = 4; Core.annals = [{f = 62, a = 50, t = 5400}, {f = 84, a = 97, t = 7300}, {f = 101, a = 144, t = 0}]; for i in 14: Core.tally["fell%d" % i] = maxi(0, 5 - i); H.over = {k = "path", p = 1}; H.guide.look = 4
					for i in 10: Core.tally["par%d" % (i * 10 + 10)] = 70.0 + 95 * i
				"faster": game.announce({k = "clear", boss = true, clean = false, t = 185.0, saved = 372.0})
				"stall": Core.tally.time = 9000.0; Core.tally.fresh = 7600.0; H.over = {k = "gate"}
				"fallgate": Core.grudge = 3; Core.claim_goals(); Core.gold = 0; Core.ash = 0; H.guide.offer_aid()
				"fallen": Core.seen.erase("treks"); Core.maps = [Core.make_map(1), Core.make_map(3)]; Core.goals = 0; Core.lvl[0] += 4; Core.gold += 1e5; H.guide.offer_aid()
				"last": Core.wave = 2; for f in Core.foes: f.hp = 1.0
				"bearer": var g: Dictionary = Core.foe("goblin_runner", 2.6, 0.0, 9.0, false); g.flee = 12.0; Core.foes[-1] = g; game.stage.clear_foes(); game.stage.place_foes()
				"trip": H.over = {k = "trip", h = 3}
				"away": H.tab = "trips"; H.road = 0; Core.trips = []; for q in H.free_heroes().slice(0, 2): Core.trips.append({h = q, k = q % 3, start = Time.get_unix_time_from_system() - 900})
				"home", "homes": Core.trips = [{h = 3 if w == "home" else 1, k = 2, start = 0.0}]; H.tab = "trips"; H.road = 0; game.home(Core.trips[0]); H.road_book.back_t -= 2.4
				"trader", "good1", "good3": H.tab = "loot"; H.mart = 1; Core.shop_open(); if w != "trader": H.over = {k = "good", i = int(w[4]) - 1}
				"camp": H.tab = "loot"; H.mart = 2; Core.gold += 1e5; Core.camp = [1, 2, 0, 5, 0, 1] if A.state == "late" else Core.camp
				"camps": H.tab = "loot"; H.mart = 2; Core.gold = 5e3; Core.party = [0, 1]; Core.trips = []; Core.camp = range(6).map(func(i): return Core.CAMP[i][2]); H.camp.sel = 0
				"raise": H.tab = "loot"; H.mart = 2; Core.gold = 1e9; Core.party = [0, 1]; H.camp.sel = Core.done("camp") % 6; if Core.camp[H.camp.sel] < 4: Core.build(H.camp.sel); H.camp.built = H.camp.sel; H.camp.built_t = H.t
				"story": game.tell(Core.STORY[41])
				"back": H.over = {k = "back", lines = game.welcome(7200).lines}
				_: H.tab = w; H.sel = 1 if n else 0
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if A.out: get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [A.out, A.state, n])
		n += 1
	if t > float(A.time):
		for m in untranslated(): print("FEHLER ohne Englisch: ", m)
		if A.state == "new" and A.time.to_float() >= 100 and not ["fight", "level", "goal", "claim", "edda", "tactic", "order", "talent"].all(func(k): return Core.seen.has(k)): print("FEHLER Anleitung haengt: ", Core.seen)
		print("PLAY ok: %d Beruehrungen," % taps, " Ebene %d, Gold %s, Stufen %s, Anleitung %d, Gruppe %s, Knoten %d, FPS %d, Musik %s" % [Core.stage, Core.short(Core.gold), Core.lvl, Core.seen.size(), Core.party, get_tree().get_node_count(), Engine.get_frames_per_second(), Snd.track]); get_tree().quit(); print("TOENE ", Snd.count); print("SPANNUNG im Mittel %.2f, ganz ruhig %d%%, hoch %d%%" % [heats.reduce(func(q, w): return q + w, 0.0) / heats.size(), 100 * heats.filter(func(q): return q < 0.05).size() / heats.size(), 100 * heats.filter(func(q): return q > 0.7).size() / heats.size()])
