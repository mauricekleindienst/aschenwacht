extends Node
## The game played by a sensible person, without pictures. args: hours=, seed=, loops=<look at the game every n seconds>
var klass := 0 # which class everybody takes

func work() -> void: # a player who uses every stone with some sense
	for k in Core.RUNES: Core.melt_rune(k)
	for it in Core.bag.duplicate():
		var h := Core.wearer(it)
		if h >= 0 and Core.worth(it) > Core.worth(Core.worn[h][it.s]) * 1.15: Core.wear(it, h)
	for h in Core.party: for it in Core.worn[h]:
		if it == null: continue
		if Core.best - it.il >= 6: Core.raise(it)
		for k in ["funke", "krone", "laeuter", "fuege"]: Core.use_stone(k, it)
		for n in 6:
			if it.af.values().size() and it.af.keys().filter(func(a): return Core.tier(a, it.af[a]) <= 3 and not a in ["gold", "xp", "heal"]).size() >= Core.ROOM[it.r] - 1: Core.use_stone("richt", it); break
			for k in ["wandel", "wirr", "kraft", "schaerfe", "eile", "leben"]: if Core.use_stone(k, it) != "": break
		Core.use_stone("bohr", it); for k in ["wucht", "hast", "gabel", "sturm", "hall", "bresche", "glut"]: if Core.best_rune(k): Core.set_rune(it, k + str(Core.best_rune(k)))
		if it.s == 0 and it.get("bench", "") == "": Core.bench(it, "atk")

func trade() -> void: # first the camp, then goods that are worth it, and luck with what is left over
	for i in 6: Core.build(i)
	if not Core.shop_open(): return
	for i in Core.shop.goods.size():
		var g: Dictionary = Core.shop.goods[i]
		if not g.sold and Core.good_cost(i) < Core.gold * 0.5 and (g.k != "gear" or Core.wearer(g.it) >= 0): Core.buy(i)
	while Core.gold > Core.luck_cost() * 8: Core.try_luck(Core.party[Core.rng.randi() % Core.party.size()], Core.rng.randi() % 3)

var nights: Array = []
var vigil := false
var entered := 0
var first := 1200.0 # seconds without a new floor before the first ash gate
var doors := "" # rooms of the labyrinth that are always taken: fluch, esse, fluch+esse
var stuck := false # only while the way down is blocked
var spare := true # still within the share of time for places off the way down
func deep() -> void: # classes, the labyrinth, maps and lords as soon as they are a fair fight
	if Core.lab:
		if Core.lab.at == "door":
			var D: Array = Core.lab.doors; if doors != "": for w in doors.split("+"): if w in D: Core.pick_door(D.find(w)); return
			var low := Core.team.any(func(m): return m.hp < m.max * 0.5); for w in (["rast", "altar", "falle", "truhe", "kampf", "elite", "boss"] if low else ["altar", "falle", "truhe", "rast", "elite", "kampf", "boss"]):
				if w in D: Core.pick_door(D.find(w)); return
		elif Core.lab.at == "blade": Core.blade(Core.rng.randf() < 0.7)
		elif Core.lab.at == "altar": Core.take_gift_of(0)
		return
	if Core.night: # stays while the party is well, goes home with a good pot
		if Core.night.at == "choice":
			var fit: float = Core.team.reduce(func(a, m): return a + (m.hp / m.max if m.up else 0.0), 0.0) / Core.team.size(); nights[-1][1] = Core.night.h; nights[-1][2] = Core.night.pot.duplicate()
			if fit > 0.55: Core.next_hour(0 if Core.rng.randf() < 0.5 else 1)
			elif Core.night.wood > 0 and fit > 0.2: Core.next_hour(2)
			else: Core.go_home(); nights[-1][3] = "heim"
		return
	if Core.trek or Core.duel: return
	if vigil and Core.night_why() == "" and Core.record >= Core.NIGHT_AT and Core.stage % 10 and Core.best >= Core.record - 10: # twice the torches of a day in one hour
		if Core.light(): nights.append([Core.night.h, 0, {}, "gefallen", Core.best]); return
	for h in 6:
		if Core.ascent[h][0] < 0: Core.choose_class(h, klass)
		for n in 6: Core.ascend(h, n)
	for k in Trek.GIFTS: Core.learn_gift(k)
	if Core.stage % 10 == 0 or not spare: return
	if Core.lab_why(Core.maze + 1) == "" and Core.best >= Core.lab_floor(Core.maze + 1): Core.enter(Core.maze + 1); entered += 1; return
	for k in 4: if Core.can_call(k) and Core.lord_floor(k) + 8 <= Core.best: Core.call_lord(k); return
	if not Core.opts.treks: for i in Core.maps.size(): if Core.map_floor(Core.maps[i].t) + Core.maps[i].af.size() <= Core.best: Core.open_map(i); return

func _ready() -> void:
	var hours := 6.0; var look := 45.0; var lazy := false; var craft := false; var buys := false; var far := false; var vow := ""; var side := 0.0; var share := 1.0; var own := false; Core.rng.seed = 5
	for s in OS.get_cmdline_user_args():
		var v := float(s.get_slice("=", 1))
		match s.get_slice("=", 0):
			"hours": hours = v
			"seed": Core.rng.seed = int(v)
			"look": look = v
			"lazy": lazy = v > 0
			"craft": craft = v > 0
			"deep": far = v > 0
			"trade": buys = v > 0
			"night": vigil = v > 0; Core.torches = {day = Core.today(), n = 3}
			"class": klass = int(v)
			"auto": Core.opts.treks = v > 0; own = v > 0 # the game opens the maps itself
			"stuck": stuck = v > 0
			"share": share = v # of the time at most goes to labyrinth, maps and lords
			"first": first = v
			"doors": doors = s.get_slice("=", 1)
			"rival": Core.tune.wait = int(v); if v < 0: Core.tune.rival = 0.0
			"oath": vow = s.get_slice("=", 1)
			"hp", "atk", "boss", "early", "bite": Core.tune[s.get_slice("=", 0)] = v
	Core.persist = false; Core.quiet = true; Core.reset_all(); Core.opts.treks = own
	var t := 0.0; var next := 0.0; var last := 1; var last_t := 0.0; var run_t := 0.0; var mark := {}; var wipes := 0; var was := true; var leg := 0; var walls := {}
	while t < hours * 3600:
		Core.tick(); t += Core.TICK
		if vigil and int(t * 10) % 36000 == 0: Core.torches.n = mini(3, Core.torches.n + 1)
		if Core.aside(): side += Core.TICK
		spare = side <= t * share and (not stuck or not Core.opts.push)
		if far and (int(t * 10) % 50 == 0 or Core.lab and Core.lab.at != "fight" or Core.night and Core.night.at != "fight"): deep()
		if was and not Core.opts.push: wipes += 1
		was = Core.opts.push
		if Core.stage % 10 == 0 and Core.stage == Core.best and Core.runs == 0: walls[Core.stage] = 0 + wipes
		if t >= next:
			next = t + look
			if Core.read(JSON.stringify(Core.pack(), "", false, true)).is_empty(): print("FEHLER Spielstand nicht lesbar nach %.0f s: " % t, Core.pack()); get_tree().quit(1); return
			if not lazy: # the lazy player only watches
				for h in 6: Core.spend(h)
				if craft: work()
				Core.forge_all(); Core.claim_goals()
				if buys: trade()
			for i in 3: if i < Core.tasks.size(): Core.claim(i)
			if Core.best > last: last = Core.best; last_t = t
			for m in [10, 25, 50, 75, 100]: if Core.runs and Core.best >= m and not mark.has("%d/%d" % [Core.runs, m]): mark["%d/%d" % [Core.runs, m]] = 1; print("   Durchgang %d: Ebene %d nach %.0f min" % [Core.runs + 1, m, (t - run_t) / 60])
			for m in [2, 5, 10, 11, 20, 21, 30, 31, 40, 50, 60, 70, 80, 100, 120, 150, 200]:
				if Core.record >= m and not mark.has(m): mark[m] = 1; print("%6.1f min  Ebene %-3d Stufe %d, Gold %s, Splitter %d, Niederlagen %d" % [t / 60, m, Core.lvl[0], Core.short(Core.gold), Core.shards, wipes])
			if t - last_t > (1500 if Core.runs else first) and Core.reward() > 0:
				var r := Core.reward(); Core.gate(); if vow: Core.swear(vow)
				print("%6.1f min  Aschetor %d nach %.0f min bei Rekord %d: +%d Asche" % [t / 60, Core.runs, (t - run_t) / 60, Core.record, r]); run_t = t; last = Core.best; last_t = t
				var got := true
				while got:
					got = false
					for k in ["kraft", "herz", "xp", "pfad", "gold", "fund", "gut"]: if Core.buy_boon(k): got = true
	for h in 6: for it in Core.worn[h]: if it != null and it.leg != "": leg += 1
	print("Niederlagen bis zum Waechter: ", walls); if far: print("Nebenher %.0f min, Labyrinth %d in %d Versuchen, Karten %d von %d gefunden, Atlas %s, Herrscher %s, Fragmente %s" % [side / 60, Core.maze, entered, Core.done("trek"), Core.done("map"), Core.atlas, Core.trophies, Core.frags])
	for q in nights: print("   Nacht von Stunde %d bis %d (%s) bei Ebene %d: %s" % [q[0], q[1], q[3], q[4], q[2]])
	print("Rivale: %d gefallen, %d Schritte, %d entkommen, %d verloren, jetzt %s" % [Core.done("rival"), Core.heads, Core.done("rival_gone"), Core.done("rival_won"), Core.rival]); print("Grosse Hiebe: %d gebrochen, %d getroffen" % [Core.done("sigbrk"), Core.done("sighit")])
	print("Lager %s, gekauft %d, Glueck %d" % [Core.camp, Core.done("buy"), Core.done("luck")])
	if Core.record >= Core.TRIAL_AT: trials()
	print("BALANCE ok: Rekord %d, Neuanfaenge %d, Niederlagen %d, Legendaere getragen %d, Steine %d, bearbeitet %d, nachgezogen %d" % [Core.record, Core.runs, wipes, leg, Core.done("stone"), Core.done("craft"), Core.done("raise")]); get_tree().quit()

func trials() -> void: # how far this party comes in the trial, in six different weeks
	Core.quiet = true; Core.leave_hall(false); Core.leave_lab(); Core.leave_trek(true); Core.break_night(); var L: Array = []
	for w in 6:
		Core.weekly = {w = Core.week(), floor = 0, best = 0, paid = 0, top = 0}; Core.enter_trial(); Core.weekly.w = 3000 + w * 7; Core.trial.b = Core.trial_biome(0); Core.begin(); var t := 0
		while Core.trial and t < 9000: Core.tick(); t += 1
		L.append(Core.weekly.best)
	print("PRUEFUNG Ebene %d, Rekord %d: %s" % [Core.best, Core.record, L])
