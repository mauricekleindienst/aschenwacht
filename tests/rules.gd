extends Node
## Rules, save, time away, and whether tactics decide fights.
var bad := 0
func ok(c: bool, n: String) -> void:
	if not c: bad += 1; print("FEHLER: ", n)
func near(a: String, b: String) -> String: # where two texts part
	for i in a.length(): if i >= b.length() or a[i] != b[i]: return a.substr(maxi(0, i - 60), 90) + "\n" + b.substr(maxi(0, i - 60), 90)
	return "Laenge"
func setup(st: int, l: int, party := [0, 1, 2, 4]) -> void:
	Core.reset_all(); Core.quiet = true; Core.record = st; Core.best = st; Core.stage = st; Core.party = party.duplicate(); Core.lvl = [l, l, l, l, l, l]; Core.begin(); Core.walk = 0
## Lowest level at which most of nine fights against the guardian are won.
func needed(st: int, change: Callable) -> int:
	for l in range(6, 140, 2):
		var won := 0
		for i in 9:
			setup(st, l); Core.rng.seed = i; for h in 6: for s in 3: Core.worn[h][s] = {s = s, h = h, il = st - 5, r = 1, up = 0, af = {}, leg = "", n = "", id = 0}
			change.call(); Core.begin()
			for t in 1500:
				Core.tick()
				if Core.stage != st: won += int(Core.stage > st); break
		if won >= 5: return l
	return 999
func _ready() -> void:
	Core.persist = false; var chance := 3 # tools/run.sh rules seed=7: nothing here may hang on a lucky number
	for a_s in OS.get_cmdline_user_args(): if a_s.begins_with("seed="): chance = int(a_s.substr(5))
	Core.rng.seed = chance; seed(chance)
	setup(5, 3, [0]); var hp: float = Core.foes[0].hp; for i in 40: Core.tick()
	ok(Core.foes[0].hp < hp or Core.wave > 0, "Bran kaempft"); ok(Core.team[0].hp < Core.team[0].max, "Gegner schlagen zurueck")
	# orders
	setup(5, 30); var f: Dictionary = Core.foes[0]
	ok(Core.may(0, f) and Core.may(1, f) and not Core.may(3, f) and not Core.may(4, f) and not Core.may(6, f), "Befehle"); f.burn = 3.0; ok(Core.may(4, f), "geschwaecht"); f.hp = f.max * 0.2; ok(Core.may(5, f), "unter 35"); Core.team[1].hp = 1.0; ok(Core.may(2, f), "in Not")
	Core.orders[0] = [6, 6, 6]; Core.team[0].sk = [0.0, 0.0, 0.0]; Core.tick(); ok(Core.team[0].sk[0] <= 0, "Nie heisst nie")
	# reactions and interrupts
	setup(24, 30); Core.foes[0].hp = 1e9; Core.foes[0].max = 1e9; Core.foes[0].froz = 2.0; Core.tasks = [{k = "react", n = 5, have = 0}]; Core.hurt(0, 1.0, Core.team[0], "stahl", true); ok(Core.tasks[0].have == 1 and Core.foes[0].froz == 0, "Splittern")
	setup(20, 30); Core.windup = 1.0; Core.chill(Core.foes[0], 1.6); ok(Core.windup < 0, "Unterbrechen")
	setup(20, 1); for i in 3000: Core.tick(); if Core.stage < 20: break
	ok(Core.stage == 19 and not Core.opts.push and Core.retry > 0, "Niederlage wirft zurueck"); Core.retry = 0.05; Core.tick(); ok(Core.opts.push, "neuer Versuch")
	# a device that cannot keep up: the glow of the ground goes out at once and comes back
	var stg := Stage.new(); stg.last_biome = 13; stg.B = Core.BIOMES[3]; var gm: ShaderMaterial = stg.soil(true); var full = gm.get_shader_parameter("vein"); stg.plain(gm, true)
	ok(full != Vector3.ZERO and gm.get_shader_parameter("vein") == Vector3.ZERO and gm.get_shader_parameter("heap") == 0.0, "sparsamer Boden"); stg.plain(gm, false); ok(gm.get_shader_parameter("vein") == full, "Boden wieder voll"); stg.free()
	setup(105, 90); Core.way = {b = 10, o = "gold", p = Core.PRIZE.keys()[0], hard = 0}; var legs_l := {}; for i_l in 400: legs_l[Core.any_leg(120)] = 1; ok(not Core.any_leg(100) in Core.DEEP_LEG, "oben gibt es sie nicht")
	ok(Core.DEEP_LEG.all(func(q): return legs_l.has(q)) and legs_l.size() == Core.COMMON + 3, "tiefe Legenden fallen"); var with_l := func(leg: String, fallen_l: int) -> float:
		Core.worn[0][2] = {s = 2, h = -1, il = 100, r = 4, up = 0, af = {}, leg = leg, set = "", n = "", id = 0}; Core.refresh(); Core.foes = range(5).map(func(_i): return Core.foe("skeleton", 1e6, 1.0, 1.0, false)); var sum_l := 0.0
		for i_l in fallen_l: Core.foes[4 - i_l].hp = 0.0
		for i_l in 600: var was_l: float = Core.foes[0].hp; Core.hurt(0, 1000.0, Core.team[0], "stahl"); sum_l += was_l - Core.foes[0].hp
		return sum_l
	var none_l: float = with_l.call("", 0); ok(absf(with_l.call("keil", 0) / none_l - 1.35) < 0.08 and absf(with_l.call("keil", 3) / none_l - 1) < 0.08, "Keil"); ok(absf(with_l.call("rache", 2) / none_l - 1.3) < 0.08 and absf(with_l.call("rache", 4) / none_l - 1.45) < 0.08, "Vergeltung")
	with_l.call("quell", 0); Core.way.o = "dunst"; var bran_l: Dictionary = Core.team[0]; bran_l.hp = bran_l.max * 0.5; Core.act(bran_l, 0); ok(bran_l.hp >= bran_l.max * 0.579, "Quelle trotz Dunst"); Core.worn[0][2] = null; Core.refresh()
	setup(105, 90); Core.way = {}; var deep_o := {}; for i_o in 9: deep_o[Core.usual(101 + i_o * 10)] = 1
	ok(deep_o.size() == Core.OMENS.size() and Core.OMENS.keys().all(func(q): return Hud.OMEN_PIC.has(q)), "unter 100 gibt es jedes Zeichen")
	for i_o in 40: Core.stage = 101 + i_o * 10; var W_o: Array = Core.ways(); ok(W_o[0].o != W_o[1].o, "zwei verschiedene Zeichen")
	var sworn_o := func(o: String): Core.stage = 105; Core.way = {b = 10, o = o, p = Core.PRIZE.keys()[0], hard = 0}; Core.foes = range(3).map(func(_i): return Core.foe("skeleton", 1.0, 1.0, 1.0, false))
	sworn_o.call("blut"); var atk_o: float = Core.foes[1].atk; Core.foes[0].hp = 0.0; Core.slain(Core.foes[0], null); ok(is_equal_approx(Core.foes[1].atk, atk_o * 1.15), "Blutschwur")
	sworn_o.call("reihe"); var hit_o := func() -> float: var was_o: float = Core.foes[0].hp; Core.hurt(0, was_o * 0.1, null, "stahl"); return (was_o - Core.foes[0].hp) / was_o
	var all_o: float = hit_o.call(); Core.foes[1].hp = 0.0; ok(is_equal_approx(hit_o.call() / all_o, 1.69), "Dichte Reihen")
	sworn_o.call("dunst"); var m_o: Dictionary = Core.team[0]; m_o.hp = 1.0; Core.mend(m_o, 10.0); var mist_o: float = m_o.hp - 1; Core.way.o = "gold"; m_o.hp = 1.0; Core.mend(m_o, 10.0); ok(is_equal_approx(mist_o / (m_o.hp - 1), 0.65), "Grabdunst"); Core.way = {}
	# omens: each one changes what it says and nothing before stage 31
	ok(Core.omen(30) == "" and Core.omen(31) == Core.omen(40) and Core.omen(31) != Core.omen(41), "Omen je Region"); var all := {}
	for i in 6: all[Core.omen(31 + i * 10)] = true
	ok(all.size() == 6, "alle Omen kommen vor")
	var dealt := func(o: String, el: String, sk: bool) -> float:
		for st in range(31, 91, 10): if Core.omen(st) == o: setup(st, 40)
		Core.rng.seed = 5; var x: Dictionary = Core.foes[0]; x.hp = 1e12; Core.hurt(0, 1e6, Core.team[0], el, sk, true); return (1e12 - x.hp) / Core.team[0].st.critd
	var plain: float = dealt.call("gold", "holz", true)
	ok(absf(dealt.call("haut", "holz", false) / plain - 0.5) < 0.01 and absf(dealt.call("haut", "holz", true) / plain - 1) < 0.01, "Dicke Haut"); ok(absf(dealt.call("glut", "feuer", true) / plain - 0.5) < 0.01 and absf(dealt.call("glut", "eis", true) / plain - 1) < 0.01, "Glutfest"); ok(absf(dealt.call("frost", "eis", true) / plain - 0.5) < 0.01, "Tauwetter"); ok(absf(dealt.call("sturm", "holz", true) / plain - 0.85) < 0.01, "Sturm")
	# things
	setup(30, 30); var seen := {}
	for i in 4000:
		var it := Core.make(1.0); seen[it.r] = seen.get(it.r, 0) + 1
		if it.af.size() != it.r or (it.leg != "") != (it.r == 4): ok(false, "Gegenstand %s" % it); break
	print("REGELN Beute von 4000: ", seen); ok(seen.size() == 5 and seen[4] < seen[3] and seen[3] < seen[2], "Seltenheit")
	var a := {s = 0, h = 0, il = 10, r = 0, up = 0, af = {}, leg = "", n = "A", id = 1}; var b := a.duplicate(true); b.il = 20; b.n = "B"
	Core.worn[0][0] = null; Core.bag = []; Core.shards = 0; Core.take(a); ok(Core.worn[0][0] == a, "legt an"); Core.take(b); ok(Core.worn[0][0] == b and Core.shards == 1, "tauscht und zerlegt")
	Core.opts.auto = false; Core.opts.scrap = 0
	for i in 50: Core.take(Core.make(1.0))
	ok(Core.bag.size() == Core.BAG, "Tasche laeuft nicht ueber")
	Core.gold = 1e9; Core.shards = 999; var v := Core.main(b); ok(Core.upgrade(b) and Core.main(b) > v, "Schmieden"); Core.gold = 0; ok(not Core.upgrade(b), "ohne Gold")
	var c1: Dictionary = Core.bag[0]; var sh := Core.shards; ok(Core.salvage(c1) and not Core.salvage(c1) and not Core.wear(c1, maxi(0, c1.h)) and Core.shards > sh, "nichts doppelt")
	Core.opts.auto = true; Core.opts.scrap = 1
	# party, talents, journeys, tasks, gate
	setup(35, 12); ok(Core.toggle_party(3) != "", "Gruppe voll"); Core.toggle_party(4); ok(Core.toggle_party(3) == "" and 3 in Core.party, "Wechsel"); Core.lead(3); ok(Core.party[0] == 3 and Core.team[0].h == 3, "nach vorn")
	Core.spend(0); ok(Core.points(0) == 0 and not Core.learn_node(0, 0) or Core.tree[0].has(0), "Talente")
	var reach := {}; var qs: Array = [0]
	while qs: for mn in Stars.L[qs.pop_back()]: if not reach.has(mn): reach[mn] = 1; qs.append(mn)
	ok(Stars.N.size() == 97 and reach.size() == 97, "Baum haengt zusammen: %d von %d" % [reach.size(), Stars.N.size()])
	for h_t in 6:
		Core.lvl[h_t] = 60; Core.tree[h_t] = []; Core.grown[h_t] = null; Core.spend(h_t); var ln: Array = Core.tree[h_t].duplicate()
		ok(ln.size() == 30 and Core.points(h_t) == 0 and ln.all(func(n): return ln.count(n) == 1), "Selbst verteilt %d: %s" % [h_t, ln])
		Core.shards = 1000; for n_t in ln: Core.forget(h_t, n_t)
		var hv := Core.learned(h_t); for n_t in Core.tree[h_t]: ok(Stars.way({}, h_t, n_t).size() > 0 and Stars.L[n_t].any(func(m): return hv.has(m) or m == Stars.starts[h_t]), "kein loser Knoten")
		ok(Core.forget_all(h_t) and Core.points(h_t) == 30, "alles vergessen"); var turn: int = range(97).filter(func(n): return Stars.N[n].k == Stars.TURN and Stars.N[n].s == h_t)[0]
		var b4 := Core.stats(h_t); ok(Core.learn_node(h_t, turn) and Core.stats(h_t) != b4 and Core.tree[h_t].size() == Stars.way({}, h_t, turn).size(), "Wendepunkt %d" % h_t)
	var old_t: Dictionary = Core.pack().duplicate(true); old_t.erase("tree"); old_t.talent = [[3, 2, 1, 4], [0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]]
	old_t = Core.read(JSON.stringify(old_t, "", false, true)); ok(not old_t.is_empty(), "alter Stand gilt"); Core.apply(old_t); ok(Core.tree[0].size() == Core.lvl[0] / 2, "alte Talente werden zum Baum: %s" % [Core.tree[0]])
	var bad_t: Dictionary = Core.pack().duplicate(true); bad_t.tree[2] = [999]; ok(not Core.read(JSON.stringify(Core.pack(), "", false, true)).is_empty() and Core.read(JSON.stringify(bad_t, "", false, true)).is_empty(), "falscher Knoten faellt auf")
	Core.lvl[0] = 300; Core.spend(0); ok(Core.points(0) == 0 and Core.tree[0].count(0) > 1, "Herz nimmt den Rest"); Core.lvl[0] = 9; Core.tree = [[], [], [], [], [], []]; Core.grown = [null, null, null, null, null, null]; Core.spend(0)
	ok(not Core.send_off(0, 0) and Core.send_off(4, 0) and not Core.send_off(4, 1), "Reise"); ok(Core.toggle_party(4) != "", "unterwegs"); ok(Core.come_home(Core.trips[0]).is_empty(), "noch nicht da"); Core.trips[0].start -= 1801; var g := Core.gold; var tr: Dictionary = Core.trips[0]; ok(Core.come_home(tr).gold > 0 and Core.come_home(tr).is_empty() and Core.gold > g and Core.trips.is_empty(), "Heimkehr")
	Core.tasks[0].have = Core.tasks[0].n; ok(Core.claim(0) and Core.tasks.size() == 3 and not Core.claim(2), "Auftrag")
	Core.best = 60; Core.worn[0][0] = b; b.il = 60; var r := Core.reward(); Core.gate(); ok(Core.ash == r and r > 0 and Core.stage == 1 and Core.lvl[0] == 1 and Core.worn[0][0].il < 10 and Core.record == 35, "Aschetor"); ok(Core.buy_boon("kraft") and Core.stats(0).atk > 0, "Gabe")
	# what comes home is counted once and shown together
	setup(70, 60); var quiet_h := Core.quiet; Core.quiet = false; Core.events = []; Core.open_haul(); var sh_h := Core.shards; Core.shards += 12; Core.find_stone(3); Core.find_rune(2); var it_h := Core.make_rare(3); Core.take(it_h); Core.close_haul()
	var ev_h: Array = Core.events.filter(func(q): return q.k == "spoils"); ok(ev_h.size() == 1 and Core.haul.is_empty(), "eine Ausbeute")
	ok(ev_h[0].shards == Core.shards - sh_h and ev_h[0].stones.values().reduce(func(p, q): return p + q, 0) >= 3 and ev_h[0].runes.values().reduce(func(p, q): return p + q, 0) == 2 and ev_h[0].items == [it_h], "Ausbeute stimmt")
	ok(not Core.events.any(func(q): return q.k in ["stone", "runefound"]), "keine doppelte Meldung"); Core.events = []; Core.find_rune(); ok(Core.events.any(func(q): return q.k == "runefound"), "einzeln wie immer")
	Core.events = []; Core.open_haul(); Core.close_haul(); ok(Core.events.is_empty(), "nichts gefunden, nichts gezeigt"); Core.quiet = quiet_h
	ok(Core.FEATS.all(func(q): return q[3].size() == 5 and Pages.FEAT_PIC.has(q[2])), "Erfolge vollstaendig")
	# feats, bestiary, gifts
	setup(35, 20); Core.tally = {kill = 99}; Core.feats = {}; ok(not Core.claim_feat(0), "zu frueh"); Core.did("kill"); var sh2 := Core.shards; ok(Core.claim_feat(0) and Core.shards == sh2 + 10 and not Core.claim_feat(0), "Erfolg nur einmal")
	Core.tally["beast_goblin"] = 499; ok(Core.kind("hobgoblin") == "goblin" and Core.kind("fire_ant") == "antlion" and Core.rank("goblin") == 1, "Bestiarium"); for B in Core.BIOMES + range(7).map(func(q_b): return Core.region(q_b * 10 + 71)): for id in B.foes + [B.boss]: if not Core.BEASTS.any(func(x): return x[0] == Core.kind(id)): ok(false, "unbekannte Art " + id)
	Core.daily = {day = 0, n = 0}; Core.bag = []; Core.opts.auto = false
	for i in 7: Core.daily.day = 0; var gift = Core.take_gift(); if gift == null or (gift is int) != (Core.GIFTS[i][0] == "shards") or not gift is int and gift.r != Core.GIFTS[i][1]: ok(false, "Gabe %d" % i)
	ok(Core.take_gift() == null, "eine Gabe am Tag"); Core.daily.day = Core.today() + 5; ok(not Core.gift_ready(), "Uhr zurueckgestellt"); Core.opts.auto = true
	# the code for another device
	Core.gold = 777.5; var code := Core.to_code(); var best_was := Core.record; Core.reset_all(); var back := Core.from_code("  " + code + "\n"); ok(not back.is_empty() and Core.apply(back) >= 0 and Core.gold == 777.5 and Core.record == best_was, "Code hin und zurueck")
	for j in ["", "AW1:x:y", code.left(-9), code.replace("AW1", "AW2"), "AW1:00000000:" + code.get_slice(":", 2)]: ok(Core.from_code(j).is_empty(), "falscher Code")
	for change in [["party", []], ["party", [0, 0]], ["party", [9]], ["lvl", [1]], ["gold", -5], ["gold", "viel"], ["worn", 3], ["bag", [{}]], ["boons", {gott = 5}], ["tasks", [{k = "x", n = 1, have = 0}]], ["stage", 1e9], ["orders", [[9, 9, 9], [0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0]]], ["trips", [7]], ["opts", {shake = []}]]:
		var evil := Core.pack(); evil[change[0]] = change[1]; ok(Core.read(JSON.stringify(evil, "", false, true)).is_empty(), "faelschen: %s" % change[0])
	print("REGELN Code: %d Zeichen" % code.length())
	# a genuine save written by 0.3.0 keeps everything
	var o3: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/data/save_0.3.0.json")); var d3 := Core.read(JSON.stringify(o3, "", false, true)); Core.reset_all()
	ok(not d3.is_empty() and Core.apply(d3) >= 0 and Core.record == int(o3.record) and is_equal_approx(Core.gold, o3.gold) and Core.shards == int(o3.shards) and Core.ash == int(o3.ash) and Core.bag.size() == o3.bag.size() and Core.bag.size() > 5 and Core.lvl[0] == int(o3.lvl[0]) and Core.runs == int(o3.runs), "Spielstand aus 0.3.0")
	ok(Core.done("gate") == int(o3.runs) and Core.gift_ready() and Core.opts.numbers == true, "0.3.0: neue Werte")
	# sets, masteries, skills that grow, lessons, the end of bad luck, the way
	setup(60, 60); Core.rng.seed = 3; var piece := func(s: int, k: String) -> Dictionary: return {s = s, h = 1 if s < 2 else -1, il = 60, r = 3, up = 0, af = {}, leg = "", set = k, n = "Probe", id = s}
	for k in Core.SETS:
		Core.worn[1] = [null, null, null]; for s in 3: Core.worn[1][s] = piece.call(s, k)
		ok(Core.suit(1, k) == 3 and Core.stats(1).set[k] == 3, "Set " + k)
	Core.worn[1] = [piece.call(0, "x1"), piece.call(1, "x1"), piece.call(2, "x1")]; var bare := Core.stats(1); Core.worn[1] = [piece.call(0, "eid"), piece.call(1, "eid"), piece.call(2, "x1")]; ok(is_equal_approx(Core.stats(1).hp, bare.hp * 1.2) and Core.stats(1).dr > bare.dr, "Eid zu zweit")
	var fresh: Dictionary = piece.call(0, ""); fresh.il = 62; ok(Core.breaks(fresh, 1) and Core.wearer(fresh) != 1, "Set wird nicht zerrissen"); fresh.il = 90; ok(not Core.breaks(fresh, 1), "viel Besseres schon")
	var sets := 0; for i in 1500: var it := Core.make(3.0, 40); if it.set != "": sets += 1; if it.r < 2 or it.leg != "": ok(false, "Set-Stufe")
	ok(sets > 40 and range(300).all(func(_i): return Core.make(3.0, 20).set == ""), "Sets ab 25")
	setup(45, 39); ok(not Core.choose_mastery(0, 1) and Core.mastery(0) == -1, "Meisterschaft zu frueh"); Core.lvl[0] = 40; ok(Core.choose_mastery(0, 1) and Core.stats(0).mas == 1 and Core.choose_mastery(0, 0), "Meisterschaft frei"); Core.lvl[0] = 5; ok(Core.mastery(0) == -1, "ruht unter 40")
	setup(45, 60); Core.party = [3]; Core.begin(); while Core.foes.size() < 3 or Core.walk > 0: Core.new_wave(); Core.walk = 0
	Core.master[3] = 0; Core.refresh(); Core.cast(Core.team[0], 1); ok(Core.foes.all(func(f): return f.tox > 0 or f.hp <= 0), "Seuche")
	setup(50, 1); ok(Core.skill_rank(0, 0) == 1 and is_equal_approx(Core.skill_power(0, 0), 1), "Rang 1"); Core.lvl[0] = 25; ok(Core.skill_rank(0, 0) == 3 and Core.skill_rank(0, 2) == 1, "Rang 3")
	setup(10, 1); Core.stage = 10; Core.record = 30; Core.begin(); Core.grudge = 0; ok(Core.lesson() == 1.0, "noch keine Lehre"); Core.wiped(); ok(Core.grudge == 1 and Core.stage == 9 and Core.lesson() == 1.0, "Lehre gemerkt"); Core.stage = 10; ok(is_equal_approx(Core.lesson(), 1.08), "Lehre wirkt"); Core.grudge = 99; ok(is_equal_approx(Core.lesson(), 1.4), "Lehre begrenzt")
	setup(30, 30); Core.pity = [24, 5]; Core.opts.auto = false; Core.opts.scrap = 0; Core.bag = []; Core.drop(0.0001); ok(Core.bag[0].r == 3 and Core.pity == [0, 6], "sicher episch"); Core.pity = [3, 99]; Core.drop(0.0001); ok(Core.bag[1].r == 4 and Core.pity == [0, 0], "sicher legendaer"); Core.opts.auto = true; Core.opts.scrap = 1
	Core.goals = 0; Core.record = 5; ok(Core.claim_goals() == 3 and Core.goals == 3 and Core.claim_goals() == 0, "Meilensteine einmal"); for i in range(1, Core.GOALS.size()): if Core.GOALS[i][0] <= Core.GOALS[i - 1][0] or not Core.GOALS[i][3][0] in ["stone", "rune", "key", "shards", "ash", "item"]: ok(false, "Weg %d" % i)
	Core.goals = 0; Core.record = 300; ok(Core.claim_goals() == Core.GOALS.size() and not Core.goal_ready(), "ganzer Weg")
	ok(Core.MOVES.size() == Core.BIOMES.size() + 1 and Core.MOVES.all(func(q): return q.size() == 2) and Core.BIOMES.all(func(q): return ([q.boss] + q.foes).all(func(id): return Db.anims.has(id)) and Db.tiles.has(q.t) and ResourceLoader.exists("res://assets/music/%s.ogg" % q.m)), "Regionen vollstaendig")
	setup(90, 60); Core.best = 90; Core.stage = 90; Core.grudge = 2; Core.wiped(); ok(Core.grudge == 3 and Core.reward() > 0 and Core.boon_reach("kraft", Core.ash + Core.reward()) > 0, "Aschetor lohnt sich nach drei Niederlagen")
	setup(90, 60); Core.best = 90; var a33 := Core.reward(); Core.gate(); ok(Core.can_swear() and Core.oath == "" and Core.tally.fight == 0.0, "Eid erst nach dem Tor")
	Core.swear("wut"); ok(Core.oath == "wut" and Core.sworn("wut") == 0.5 and Core.sworn("arm") == 0.0, "Eid gilt"); Core.best = 90; ok(Core.reward() > a33 * 1.15 and Core.reward() <= a33 * 1.2 + 1, "Eid bringt Asche")
	ok(Core.read(JSON.stringify(Core.pack(), "", false, true)).oath == "wut", "Eid im Spielstand"); Core.swear("wut"); ok(Core.oath == "", "Eid zurueckgenommen"); Core.tally.fight = 90.0; Core.swear("arm"); ok(Core.oath == "", "Eid nur am Anfang")
	Core.stage = 90; Core.best = 90; Core.tally.par90 = 200.0; var c33 := Core.timed(); ok(c33.saved == 110.0 and Core.tally.par90 == 90.0, "Bestzeit")
	setup(71, 60); ok(Core.AGAIN.size() == 7 and Core.deep() and Core.region().n == Core.AGAIN[0].n and Core.region().boss == Core.BIOMES[0].boss and Core.region(70).n == Core.BIOMES[6].n and Core.region(141).n == Core.BIOMES[0].n, "Zweiter Abstieg")
	for q_a in 7: ok(Core.AGAIN[q_a].foes.all(func(id): return Db.anims.has(id)) and not Core.far(Core.AGAIN[q_a].foes[0]) and Core.AGAIN[q_a].foes != Core.BIOMES[q_a].foes, "Region %d" % (q_a + 7))
	Core.stage = 80; Core.best = 80; Core.wave = 2; Core.tally = {time = 500.0}; Core.cleared(); ok(Core.done("fell7") == 1, "Chronik zaehlt den Waechter"); Core.best = 81; Core.annals = []; Core.runs = 0; Core.gate(); ok(Core.annals.size() == 1 and Core.annals[0].f == 81 and Core.annals[0].t == 500 and Core.annals[0].a > 0, "Chronik merkt den Abstieg")
	for q_c in 25: Core.best = 40; Core.gate()
	ok(Core.annals.size() == Core.ANNALS and Core.annals[-1].t == 0, "Chronik begrenzt"); var bad_c := Core.pack(); ok(Core.sound(JSON.parse_string(JSON.stringify(bad_c))), "Chronik im Spielstand"); bad_c.annals = [{f = 3.0}]; ok(not Core.sound(bad_c), "kaputte Chronik")
	for st in [60, 70]: # the new guardians do what they announce
		setup(st, 60); Core.begin(); Core.walk = 0; var b0: Dictionary = Core.foes[0]; b0.hp = b0.max * 0.5; Core.windup = 0.05; var life: Array = Core.team.map(func(q): return q.hp); Core.guardian()
		ok((b0.hp > b0.max * 0.55 and Core.team.all(func(q): return q.hp < life[Core.team.find(q)])) if st == 60 else (Core.team[0].hp == life[0] and Core.team[-1].froz > 0), "Schlag %d" % st)
	for reg in Core.BIOMES.size(): # below half his life every guardian changes, but not the very first one
		setup(10 * (reg + 1), 60); Core.begin(); Core.walk = 0; var gu: Dictionary = Core.foes[0]; gu.hp = gu.max * 0.49; Core.guardian(); ok(gu.wrath == (reg > 0), "zweite Phase %d" % reg)
	setup(30, 60); Core.begin(); var g3: Dictionary = Core.foes[0]; g3.wrath = true; g3.hp = 1e6; Core.hurt(0, 1000.0, null, "stahl")
	var alone: float = 1e6 - g3.hp; g3.hp = 1e6; Core.foes.append(Core.foe("zombie", 1.0, 1.0, 1.9, false)); Core.hurt(0, 1000.0, null, "stahl"); ok(absf((1e6 - g3.hp) / alone - 0.33) < 0.01, "Helfer schuetzen ihn")
	Core.foes[1].rose = true; g3.open = 0.0; Core.hurt(1, 1e15, null, "stahl"); ok(g3.open > 4, "ohne Rudel offen")
	Core.reset_all(); Core.begin(); Core.walk = 0; Core.rng.seed = 3 # the first foe leaves a blade, the fifth something to wear
	for i in 5: Core.foes = [Core.foe("skeleton", 1.0, 1.0, 1.9, false)]; Core.hurt(0, 1e9, null, "stahl"); if i == 0: ok(Core.worn[0][0] != null and Core.worn[0][0].r == 1, "erste Klinge")
	ok(Core.worn[0][1] != null, "erste Ruestung")
	# the workshop: no stone may break the rules of a_w piece, whatever the order
	setup(60, 60); Core.record = 60; Core.best = 60; var bad_w := ""; var outs_w := {}
	for n_w in 400:
		var it_w := Core.make([1.0, 30.0][n_w % 2], 1 + n_w % 80); Core.bag = [it_w]
		for q_w in 25:
			for k_w in Core.STONES: Core.stones[k_w] = 9
			var k_w: String = Core.STONES.keys()[Core.rng.randi() % Core.STONES.size()]; var was_w := it_w.duplicate(true); var why_w := Core.refuses(k_w, it_w)
			if k_w == "herz" and q_w < 22: continue
			if q_w % 6 == 5: Core.hold_side(it_w, ["pre", "suf"][Core.rng.randi() % 2]); was_w = it_w.duplicate(true); why_w = Core.refuses(k_w, it_w)
			if q_w % 7 == 6: Core.bench(it_w, Core.AFFIX.keys()[Core.rng.randi() % Core.AFFIX.size()]); was_w = it_w.duplicate(true); why_w = Core.refuses(k_w, it_w)
			var out_w := Core.use_stone(k_w, it_w); outs_w[k_w + out_w] = 1
			if (out_w == "") != (why_w != "") or out_w == "" and it_w != was_w: bad_w = "%s abgelehnt %s" % [k_w, why_w]
			if not it_w.get("sealed", false) and (it_w.af.size() > Core.ROOM[it_w.r] or maxi(Core.side(it_w, 0), Core.side(it_w, 1)) > ceili(Core.ROOM[it_w.r] / 2.0)): bad_w = "%s zu voll %s" % [k_w, it_w]
			for a_w in it_w.af: if not Core.fits(it_w, a_w) or it_w.af[a_w] <= 0: bad_w = "%s passt nicht %s" % [k_w, it_w]
			if out_w != "" and was_w.get("hold", "") != "" and k_w in ["wirr", "tilg", "kraft", "leben", "eile", "schaerfe"]: for a_w in was_w.af: if Core.held(was_w, a_w) and it_w.af.get(a_w) != was_w.af[a_w]: bad_w = "%s nahm Geschuetztes %s" % [k_w, a_w]
			if out_w != "" and k_w == "richt": for a_w in it_w.af: if Core.tier(a_w, it_w.af[a_w]) != Core.tier(a_w, was_w.af[a_w]): bad_w = "Richtstein aenderte den Rang"
		if Core.read(JSON.stringify(Core.pack(), "", false, true)).is_empty(): bad_w = "Spielstand %s" % it_w
		if bad_w: break
	ok(bad_w == "", "Werkstatt: " + bad_w); ok(outs_w.has("herzmehr") and outs_w.has("herzstark") and outs_w.has("herzmacht") and outs_w.has("herzwirr") and outs_w.has("herznichts"), "Aschenherz kennt fuenf Ausgaenge: %s" % [outs_w.keys()])
	var pet_w := Core.make_rare(2); pet_w.s = 0; pet_w.h = 0; pet_w.il = 20; pet_w.up = 3; Core.bag = [pet_w]; Core.gold = 1e30; Core.shards = 100000; var w0_w := Core.worth(pet_w); ok(Core.raise(pet_w) and pet_w.il == Core.best and pet_w.up == 3 and Core.worth(pet_w) > w0_w * 2 and not Core.raise(pet_w), "Stueck auf Ebene bringen")
	pet_w.s = 0; pet_w.h = 0; pet_w.set = ""; Core.worn[0][0] = pet_w; Core.bag = []; Core.opts.auto = true; var rich_w := Core.make_rare(4); rich_w.s = 0; rich_w.h = 0; rich_w.il = 90; Core.take(rich_w); ok(Core.worn[0][0] == pet_w and rich_w in Core.bag, "Bearbeitetes bleibt angelegt")
	rich_w = Core.make_rare(2); rich_w.s = 0; rich_w.h = 0; rich_w.il = 95; Core.take(rich_w); ok(Core.worn[0][0] == pet_w and pet_w.il == 95 and not rich_w in Core.bag, "tiefere Funde lassen Bearbeitetes wachsen")
	Core.stones = {}; ok(Core.use_stone("wirr", pet_w) == "" and not Core.bench(pet_w, "gold"), "ohne Steine nichts")
	# runes: each does what it says, on its own skill only
	var carve := func(h: int, j: int, r: String) -> Array:
		setup(25, 60, [h]); Core.walk = 0; Core.rng.seed = 5; Core.foes = []; for i in 5: Core.foes.append(Core.foe("skeleton", 1e6, 1.0, 1.9, false))
		Core.worn[h][j] = {s = j, h = h if j < 2 else -1, il = 20, r = 2, up = 0, af = {}, leg = "", set = "", n = "", id = 1, so = 1, ru = [r] if r else []}; Core.refresh(); var me: Dictionary = Core.team[0]; me.st.crit = 0.0; me.hp = me.max * 0.5; me.wall = 0.0; me.sk[j] = 0.0; Core.cast(me, j)
		return [Core.foes.reduce(func(p, f): return p + f.max - f.hp, 0.0), me.sk[j], me.hp / me.max, me.wall, Core.foes[0]]
	var r0: Array = carve.call(3, 1, ""); var rw: Array = carve.call(3, 1, "wucht1"); var rw5: Array = carve.call(3, 1, "wucht5"); ok(absf(rw[0] / r0[0] - 1.15) < 0.01 and absf(rw5[0] / r0[0] - 1.45) < 0.01, "Rune Wucht %.2f %.2f" % [rw[0] / r0[0], rw5[0] / r0[0]])
	ok(absf(carve.call(3, 1, "hast1")[1] / r0[1] - 0.9) < 0.01 and carve.call(3, 1, "blut1")[2] > r0[2] + 0.03 and carve.call(3, 1, "wall1")[3] >= 1.0 and carve.call(3, 1, "gabel1")[0] > r0[0] * 1.5, "Runen Hast, Blut, Bollwerk, Gabelung")
	ok(carve.call(3, 1, "glut1")[4].burn > 0 and carve.call(3, 1, "frost1")[4].slow > 0 and carve.call(3, 1, "sturm1")[4].shock > 0 and carve.call(0, 0, "gift1")[4].tox > 0 and r0[4].burn <= 0, "Runen setzen Zeichen")
	setup(60, 60); Core.record = 60; var host := Core.make_rare(3); host.so = 0; host.erase("ru"); Core.bag = [host]; Core.stones = {bohr = 5}; Core.runes = {wucht1 = 9, hast1 = 1}
	ok(not Core.set_rune(host, "wucht1") and Core.use_stone("bohr", host) != "" and Core.use_stone("bohr", host) != "" and Core.use_stone("bohr", host) == "" and Core.set_rune(host, "wucht1") and not Core.set_rune(host, "wucht1") and Core.set_rune(host, "hast1") and host.ru.size() == 2, "Fassungen")
	ok(Core.melt_rune("wucht") == 2 and Core.melt_rune("wucht") == 2 and Core.melt_rune("wucht") == 0 and Core.runes.wucht2 == 2 and Core.best_rune("wucht") == 2, "Runen verschmelzen"); ok(not Core.read(JSON.stringify(Core.pack(), "", false, true)).is_empty(), "Runen im Spielstand")
	ok(Core.free_rune(host, 1) and Core.runes.hast1 == 1, "Rune herausnehmen"); Core.salvage(host); ok(Core.runes.wucht1 == 3, "Zerlegen gibt Runen zurueck")
	Core.stones = {wirr = 400, tilg = 3}; host = Core.make_rare(3); host.s = 2; host.h = -1; host.il = 70; Core.bag = [host]; var until := Core.roll_until("wirr", host, "atk", 2, 400); ok(until[1] and Core.tier("atk", host.af.atk) <= 2 and Core.stones.wirr == 400 - until[0], "Wuerfeln bis zum Ziel %s" % [until])
	ok(Core.swap_stones("tilg") != "" and Core.stones.tilg == 0 and Core.swap_stones("tilg") == "", "Steine tauschen")
	# heirlooms change a skill, and what was found counts for ever
	var blow := func(h: int, j: int, on: bool, times := 1) -> Array:
		setup(25, 60, [h, 0 if h else 1]); Core.walk = 0; Core.rng.seed = 5; Core.foes = []; for i in 5: Core.foes.append(Core.foe("skeleton", 1e6, 1.0, 1.9, false))
		Core.worn[h][0] = {s = 0, h = h, il = 20, r = 4, up = 0, af = {}, leg = Core.HEIR[h] if on else "", set = "", n = "", id = 1}; Core.refresh(); Core.team[0].st.crit = 0.0; Core.haste = 0; for q in times: Core.cast(Core.team[0], j)
		return Core.foes.map(func(f): return f.max - f.hp)
	var sum := func(L: Array) -> float: return L.reduce(func(p, q): return p + q, 0.0)
	for c in [[0, 0, 1, 2.4, 2.9], [1, 0, 3, 1.5, 1.8], [2, 0, 1, 1e3, 1e30], [3, 0, 1, 1.6, 2.0], [4, 1, 1, 2.7, 3.3]]:
		var on: float = sum.call(blow.call(c[0], c[1], true, c[2])); var off: float = sum.call(blow.call(c[0], c[1], false, c[2])); ok(on > off * c[3] and (off == 0 or on < off * c[4]), "Erbstueck %d: %.2f" % [c[0], on / maxf(1, off)])
	blow.call(5, 0, true); ok(Core.haste > 1.5, "Erbstueck Sturm"); blow.call(5, 0, false); ok(Core.haste <= 0, "ohne Erbstueck kein Sturm")
	setup(25, 60); var bare_n: float = Core.stats(0).atk; var lg := Core.make_rare(4); var had_leg: String = lg.leg; Core.bag = []; Core.opts.auto = false; Core.take(lg); ok(Core.legends() == 1 and absf(Core.stats(0).atk / bare_n - 1.02) < 0.001, "Sammlung zaehlt"); Core.opts.auto = true
	var olds := Core.pack(); olds.tally = {}; var od2 := Core.read(JSON.stringify(olds, "", false, true)); ok(Core.apply(od2) >= 0 and Core.tally.has("leg_" + had_leg), "Sammlung aus altem Stand")
	# things met on the way: both answers do something, silence takes the first, and time away never waits
	for k in Core.MEETS: for i in 2:
		setup(24, 60); Core.quiet = false; Core.gold = 1e9; Core.team[0].hp = Core.team[0].max * 0.6; Core.team[1].up = false; Core.encounter(k); ok(Core.meet.k == k and Core.foes.is_empty(), "Begegnung %s" % k)
		var had := [Core.gold, Core.shards, Core.bag.size() + Core.worn[0].count(null), Core.xp.duplicate(), Core.lvl.duplicate(), Core.favor, Core.team[0].hp]; Core.events = []
		if i: Core.choose(1)
		else: for q in 201: Core.tick()
		ok(Core.meet.is_empty() and Core.foes.size() > 0, "Es geht weiter %s" % k)
		ok(had != [Core.gold, Core.shards, Core.bag.size() + Core.worn[0].count(null), Core.xp, Core.lvl, Core.favor, Core.team[0].hp] or Core.foes.any(func(f): return f.flee > 0) or Core.events.any(func(e): return e.k in ["loot", "stone", "forged", "rune", "champion"]), "Antwort %s %d wirkt" % [k, i])
	setup(24, 60); Core.quiet = false; Core.encounter("schrein"); Core.gold = 0.0; Core.choose(1); ok(not Core.meet.is_empty(), "ohne Gold kein Opfer"); Core.toggle_party(3); ok(Core.meet.is_empty() == (Core.foes.size() > 0), "Gruppe wechseln")
	setup(24, 60); Core.encounter("schrein"); ok(Core.meet.is_empty() and Core.favor > 0, "in Abwesenheit sofort"); var fav := Core.read(JSON.stringify(Core.pack(), "", false, true)); ok(not fav.is_empty() and Core.apply(fav) >= 0 and Core.favor > 100, "Segen gesichert"); fav.erase("favor"); ok(Core.sound(fav) and Core.apply(fav) >= 0 and Core.favor == 0, "alter Stand ohne Segen"); Core.events = []
	# every kind has its own way
	var wave := func(id: String, n: int) -> void:
		setup(25, 60); Core.walk = 0; Core.foes = []; for i in n: Core.foes.append(Core.foe(id, 1.0, 1.0, 1.9, false))
	wave.call("zombie", 1); Core.hurt(0, 1e15, null, "stahl"); ok(Core.foes[0].hp > 0 and Core.foes[0].rose, "steht wieder auf"); Core.hurt(0, 1e15, null, "stahl"); ok(Core.foes[0].hp <= 0, "nur einmal")
	wave.call("zombie", 1); Core.foes[0].burn = 3.0; Core.hurt(0, 1e15, null, "stahl"); ok(Core.foes[0].hp <= 0, "Feuer haelt ihn unten")
	wave.call("skeleton_mage", 2); Core.foes[0].hp = Core.foes[0].max * 0.4; Core.foes[1].blows = 1; Core.strike(1); ok(Core.foes[0].hp > Core.foes[0].max * 0.55, "Magier heilt")
	wave.call("antlion", 1); var before: float = Core.team[0].hp; Core.hurt(0, 1e15, null, "stahl"); ok(Core.team[0].hp < before, "platzt")
	wave.call("wyvern", 1); Core.foes[0].blows = 2; Core.strike(0); ok(Core.team.all(func(q): return q.hp < q.max), "Ueberflug")
	ok(Core.BEASTS.all(func(q): return Core.HABITS.has(q[0])), "jede Art beschrieben")
	for change in [["master", [5, 0, 0, 0, 0, 0]], ["master", 3], ["goals", 999], ["seen", []], ["pity", [1]], ["grudge", -4], ["bag", [{s = 2.0, h = -1.0, il = 5.0, r = 2.0, up = 0.0, af = {}, leg = "", set = "falsch", n = "x", id = 1.0}]]]:
		var evil := Core.pack(); evil[change[0]] = change[1]; ok(Core.read(JSON.stringify(evil, "", false, true)).is_empty(), "faelschen: %s" % change[0])
	setup(65, 60); var older := Core.pack(); for k in ["master", "goals", "seen", "pity", "grudge"]: older.erase(k)
	var od := Core.read(JSON.stringify(older, "", false, true)); ok(not od.is_empty() and Core.apply(od) >= 0 and Core.master == [-1, -1, -1, -1, -1, -1] and Core.seen.has("fight") and not Core.seen.has("goal") and Core.goal_ready() and Core.heard.has(61), "Spielstand vor 0.6.0")
	# champions, treasure bearers and the chosen target
	setup(20, 60); Core.stage = 21; var many := func(n: int) -> void:
		Core.walk = 0; Core.new_wave(); while Core.foes.size() < n or Core.foes.any(func(f): return f.elite != "" or f.flee > 0): Core.new_wave()
		Core.walk = 0
	many.call(3); Core.aim(2); ok(Core.front() == 2, "Ziel gewaehlt"); Core.aim(2); ok(Core.front() == 0, "Ziel frei"); Core.aim(1); Core.foes[1].hp = 0; ok(Core.front() == 0, "totes Ziel"); Core.aim(99); Core.aim(-3); ok(Core.focus == -1, "falsches Ziel")
	for k in Core.TRAITS: # each does what its text says
		many.call(3); var e: Dictionary = Core.foes[1]; Core.crown(e, k); e.max = Core.foe_hp(21) * 3; e.hp = e.max
		for q in Core.team: q.hp = q.max # whole again before each one
		var life: Array = Core.team.map(func(q): return q.hp)
		match k:
			"panzer": e.hp = 1e12; Core.rng.seed = 9; Core.hurt(1, 1e6, Core.team[0], "holz"); var soft: float = 1e12 - e.hp; e.hp = 1e12; Core.rng.seed = 9; Core.hurt(1, 1e6, Core.team[0], "holz", true); ok(absf(soft / (1e12 - e.hp) - 0.4) < 0.01, "Panzerung")
			"blut": e.hp = e.max * 0.5; Core.strike(1); ok(e.hp > e.max * 0.54, "Blutsauger")
			"glut":
				for _k in 2: Core.hurt(1, 1e15, Core.team[0], "holz") # the undead one gets up once
				ok(e.gone and Core.team.all(func(q): return q.hp < q.max * 0.999), "Glutträger") # as a share: what he drops may be put on at once
			"ruf": Core.team = Core.team.slice(0, 1); Core.rng.seed = 4; Core.strike(0); var hard: float = life[0] - Core.team[0].hp; Core.foes[1].hp = 0; Core.team[0].hp = life[0]; Core.rng.seed = 4; Core.strike(0); ok(absf(hard / (life[0] - Core.team[0].hp) - 1.6) < 0.01, "Anführer")
			"spiegel":
				Core.hurt(1, 1.0, Core.team[0], "holz"); ok(Core.team[0].hp == Core.team[0].max, "Angriffe wirft er nicht zurueck"); Core.hurt(1, 1.0, Core.team[0], "holz", true); ok(Core.team[0].hp < Core.team[0].max, "Spiegelhaut")
			"teilung": var n_v := Core.foes.size(); e.rose = true; Core.hurt(1, 1e15, Core.team[0], "holz"); ok(e.gone and Core.foes.size() == n_v + 2 and Core.foes[-1].elite == "" and Core.foes[-1].hp > 0, "Gespaltener")
			"hirte": Core.foes[0].hp = 1e12; Core.rng.seed = 9; Core.hurt(0, 1e6, Core.team[0], "holz"); var kept: float = 1e12 - Core.foes[0].hp; e.hp = 0; Core.foes[0].hp = 1e12; Core.rng.seed = 9; Core.hurt(0, 1e6, Core.team[0], "holz"); ok(absf(kept / (1e12 - Core.foes[0].hp) - 0.35) < 0.01, "Seelenhirte")
			"zeit":
				for q in Core.team: q.sk = [2.0, 0.0, 40.0]
				Core.strike(1); ok(Core.team.any(func(q): return q.sk[0] > 2.9) and Core.team.all(func(q): return q.sk[1] == 0.0 and q.sk[2] == 40.0), "Stundendieb")
			"raserei": ok(e.spd < Core.foes[0].spd * 0.7, "Raserei")
		Core.begin()
	many.call(3); var run: Dictionary = Core.foe("goblin_runner", 2.6, 0.0, 9.0, false); run.flee = 0.3; run.hp = 1e15; Core.foes = [run, Core.foes[0]]; Core.foes[1].hp = 1e15; var g0 := Core.gold; for i in 6: Core.tick()
	ok(run.gone and run.hp <= 0 and Core.gold == g0 and Core.front() == 1, "entwischt ohne Lohn"); run = Core.foe("goblin_runner", 1.0, 0.0, 9.0, false); run.flee = 9.0; Core.foes[0] = run; var s0 := Core.shards; Core.hurt(0, 1e18, Core.team[0], "holz"); ok(Core.gold > g0 and Core.shards >= s0 + 4, "Schatz geholt")
	setup(6, 3); ok(range(200).all(func(_i): Core.new_wave(); return Core.foes.all(func(f): return f.elite == "")), "Elite erst ab 7")
	# the hall of the guardians
	setup(45, 200); Core.relics = [0, 0, 0, 0, 0, 0, 0]; Core.seals = {day = 0, n = 0}; Core.record = 40; ok(not Core.challenge(0), "Halle erst ab 41"); Core.record = 45; Core.best = 45; Core.stage = 45; Core.duel = {}; Core.begin()
	ok(Core.seals_left() == 3 and Core.beaten(3) and not Core.beaten(4) and not Core.challenge(4), "nur besiegte Waechter"); Core.seals.n = 5; Core.seals.day -= 1; ok(Core.seals_left() == 6, "hoechstens sechs Siegel"); Core.seals.day += 9; ok(Core.seals_left() == 6, "Uhr zurueck bringt nichts"); Core.seals = {day = Core.today(), n = 2}
	var a0: float = Core.stats(0).atk; var gold0 := Core.gold; Core.grudge = 3
	ok(Core.challenge(0) and Core.stage == 20 and Core.biome() == 0 and Core.foes[0].boss and Core.omen() == "" and Core.lesson() == 1.0 and not Core.challenge(1), "Forderung"); ok(Core.pack().stage == 45 and Core.make(1.0).il <= 46 and Core.make(1.0).il >= 44, "Speichern im Duell")
	for i in 3000: if Core.duel: Core.tick()
	ok(Core.duel.is_empty() and Core.relics[0] == 1 and Core.seals.n == 1 and Core.stage == 45 and Core.best == 45 and Core.grudge == 3, "Sieg in der Halle"); ok(absf(Core.stats(0).atk / a0 - 1.03) < 1e-6 and Core.gold >= gold0, "Relikt wirkt")
	Core.relics[1] = 30; ok(Core.challenge(1), "schwere Forderung"); ok(Core.foes[0].elite != "", "Eigenart ab Rang 3"); for i in 3000: if Core.duel: Core.tick()
	ok(Core.duel.is_empty() and Core.relics[1] == 30 and Core.seals.n == 1 and Core.stage == 45 and Core.opts.push, "Niederlage kostet nichts"); Core.challenge(2); Core.gate(); ok(Core.duel.is_empty() and Core.relics[0] == 1 and Core.stage < 30, "Tor beendet die Forderung")
	var hall := Core.pack(); hall = JSON.parse_string(JSON.stringify(hall, "", false, true)); ok(Core.sound(hall), "Halle im Spielstand"); hall.relics = [1.0]; ok(not Core.sound(hall), "falsche Relikte"); hall.erase("relics"); hall.erase("seals"); ok(Core.sound(hall), "alter Stand ohne Halle"); Core.apply(hall); ok(Core.relics == [0, 0, 0, 0, 0, 0, 0], "Halle leer")
	# save and load
	setup(33, 21); Core.persist = true; for i in 9: Core.bag.append(Core.make(4.0)); Core.trips = [{h = 5, k = 2, start = 1000.5}]; Core.heard = {1: true, 11: true}; Core.gold = 12.25; Core.worn[2][1] = Core.make(9.0); Core.opts.music = 0.4
	var keys: Array = Core.KEYS; var was: Array = keys.map(func(k): return JSON.stringify(Core.get(k), "", true)); Core.save(); Core.reset_all(); ok(Core.load_save() >= 0, "laden")
	for i in keys.size(): if JSON.stringify(Core.get(keys[i]), "", true) != was[i]: ok(false, "Speichern: %s\n%s\n%s" % [keys[i], near(was[i], JSON.stringify(Core.get(keys[i]), "", true)), ""])
	ok(Core.heard.has(11), "Geschichte gemerkt")
	DirAccess.remove_absolute(Core.SAVE + ".bak")
	for junk in ["{kaputt", "[]", "", "{\"v\":1}"]: var F := FileAccess.open(Core.SAVE, FileAccess.WRITE); F.store_string(junk); F.close(); ok(Core.load_save() == -1, "kaputter Spielstand")
	Core.reset_all(); Core.gold = 5; Core.save(); Core.gold = 6; Core.save(); var W := FileAccess.open(Core.SAVE, FileAccess.WRITE); W.store_string("{halb"); W.close(); ok(Core.load_save() >= 0 and Core.gold == 5 and Core.broken != "", "Sicherung greift")
	# a damaged save loses only what is damaged
	setup(33, 21); Core.persist = true; Core.shards = 77; Core.relics = [2, 1, 0, 0, 0, 0, 0]; Core.bag = []; for i in 6: Core.bag.append(Core.make(4.0))
	for c in [["party", [0.0, 2.0, 2.0]], ["bag", 1], ["worn", 2], ["tree", 3], ["stones", {funke = 4.0, unsinn = 3.0}], ["gold", null], ["maps", "x"], ["opts", {music = [], sfx = 0.3}], ["shop", {t = "x"}]]:
		var dm: Dictionary = JSON.parse_string(JSON.stringify(Core.pack(), "", false, true)); var clean: Dictionary = dm.duplicate(true); if c[0] in ["bag", "worn", "tree"]: pass
		match c[1]:
			1: dm.bag[2].af.unsinn = 0.1; dm.bag[4] = 7.0
			2: dm.worn[0] = [null, {"s": 99.0}, null]
			3: dm.tree[2].append(9999.0)
			_: dm[c[0]] = c[1]
		var F2 := FileAccess.open(Core.SAVE, FileAccess.WRITE); F2.store_string(JSON.stringify(dm, "", false, true)); F2.close(); DirAccess.remove_absolute(Core.SAVE + ".bak")
		var re: Dictionary = Core.rescue(JSON.stringify(dm, "", false, true)); ok(Core.read(JSON.stringify(dm, "", false, true)).is_empty() and not re.is_empty(), "Reparatur: %s" % c[0]); if re.is_empty(): continue
		for k_r in ["stage", "record", "shards", "lvl", "xp", "relics", "tree", "bag", "worn", "opts", "party"]: if k_r != c[0]: ok(JSON.stringify(re[k_r], "", true) == JSON.stringify(clean[k_r], "", true), "Reparatur von %s laesst %s in Ruhe" % [c[0], k_r])
		if c[0] == "party": ok(re.party == [0.0, 2.0], "doppelter Held: %s" % [re.party])
		if c[0] == "bag": ok(re.bag.size() == 5, "nur das kaputte Stueck faellt weg: %d" % re.bag.size())
		if c[0] == "tree": ok(JSON.stringify(re.tree) == JSON.stringify(clean.tree), "Talente bleiben")
		if c[0] == "opts": ok(re.opts.sfx == 0.3, "Einstellungen bleiben")
	ok(Core.load_save() >= 0 and Core.shards == 77 and Core.broken == "Der Spielstand war beschädigt und wurde repariert.", "reparierter Stand geladen: %s" % Core.broken); Core.persist = true
	for x in ["", ".bak", ".kaputt"]: DirAccess.remove_absolute(Core.SAVE + x)
	Core.persist = false
	# eight hours in one go must resemble the measured pace, not exceed it wildly
	setup(30, 30); for i in 30: Core.take(Core.make(1.0))
	var t0 := Time.get_ticks_msec(); var c := Core.catch_up(20 * 3600); print("REGELN 8 h weg: +%s Gold, %d Ebenen, %d Stufen, %d ms" % [Core.short(c.gold), c.stages, c.levels, Time.get_ticks_msec() - t0]); ok(c.sec == 8 * 3600 and c.gold > 0 and Core.events.is_empty(), "Zeit ohne dich")
	# do orders matter?
	for st in ([] if "quick=1" in OS.get_cmdline_user_args() else [20, 30, 50]):
		var base := needed(st, func(): pass); var never := needed(st, func(): for h in 6: Core.orders[h] = [6, 6, 6]); var now := needed(st, func(): for h in 6: Core.orders[h] = [0, 0, 0]); var clever := needed(st, func(): Core.orders[0] = [0, 7, 8]; Core.orders[1] = [0, 8, 8]; Core.orders[4] = [7, 8, 8])
		print("REGELN Waechter %d, noetige Stufe: nie %d, alles sofort %d, voreingestellt %d, mit Taktik %d" % [st, never, now, base, clever]); ok(clever <= now and clever < never, "Taktik lohnt nicht")
	for h_a in 6: for c_a in 2: for n_a in 6: var g_a := Ascend.node(h_a, c_a, n_a); ok(Core.AFFIX.has(g_a[0]) if n_a % 2 == 0 else Ascend.WHAT.has(g_a[0]) and Ascend.text(g_a).length() > 10, "Aufstieg %d %d %d" % [h_a, c_a, n_a])
	Core.reset_all(); Core.quiet = true; Core.record = 60; Core.best = 60; Core.stage = 58; Core.party = [0, 1, 2, 4]; for h_l in 6: Core.lvl[h_l] = 60; Core.spend(h_l)
	for h_l in 6: for s_l in 3: Core.worn[h_l][s_l] = {s = s_l, h = h_l, il = 55, r = 2, up = 3, af = {}, leg = "", n = "", id = 0, set = ""}
	Core.begin(); ok(not Core.enter(1), "ohne Schluessel zu"); Core.keys = 2; ok(not Core.enter(2) and Core.enter(1) and Core.lab.doors.size() == 3 and Core.pack().stage == 58, "Labyrinth offen")
	ok(Core.toggle_party(3) != "" and not Core.challenge(0), "drinnen kein Wechsel"); var seen_rooms := {}
	for k_l in 60000:
		if not Core.lab: break
		Core.tick(); if Core.lab and Core.lab.has("room"): seen_rooms[Core.lab.room] = 1
	var party_k: Array = Core.party.duplicate(); var lvl_k: Array = Core.lvl.duplicate(); Core.join(Core.party[1]); ok(Core.party == party_k, "Niemand ist zweimal in der Gruppe"); Core.lvl = lvl_k
	for st_g in [4, 5, 6, 7, 8, 9, 14, 15, 36, 49]: # somebody from further down shows himself in the last wave
		var kept: int = Core.stage; var lab_k: Dictionary = Core.lab; Core.lab = {}; Core.stage = st_g; Core.wave = 2; Core.way = {}; Core.meet = {}; Core.new_wave(); if Core.foes and Core.crowd() == "": ok(Core.foes.any(func(f): return f.id in Core.BIOMES[st_g / 10 + 1].foes) and Core.foes.any(func(f): return f.id in Core.BIOMES[st_g / 10].foes), "Besuch auf Ebene %d" % st_g)
		Core.stage = kept; Core.lab = lab_k
	ok(Core.lab.is_empty() and Core.maze == 1 and Core.keys == 1 and Core.stage == 58 and seen_rooms.has("boss"), "Labyrinth gewonnen: %s %d %s" % [Core.lab, Core.maze, seen_rooms])
	ok(Core.ascent_points(0) == 2 and Core.choose_class(0, 1) and not Core.ascend(0, 1) and Core.ascend(0, 0) and Core.ascend(0, 1) and not Core.ascend(0, 2) and Core.gain(0, "henk") > 0.3, "Aufstieg")
	ok(not Core.read(JSON.stringify(Core.pack(), "", false, true)).is_empty(), "Aufstieg im Spielstand"); Core.lvl = [1, 1, 1, 1, 1, 1]; Core.tree = [[], [], [], [], [], []]; Core.grown = [null, null, null, null, null, null]; Core.begin(); Core.enter(1)
	for k_l in 60000:
		if not Core.lab: break
		Core.tick()
	ok(Core.lab.is_empty() and Core.keys <= 0 and Core.stage == 58, "Labyrinth verloren: %d" % Core.keys); Core.reset_all(); Core.quiet = false
	Core.reset_all(); Core.quiet = true; Core.record = 60; Core.best = 60; Core.stage = 58; Core.keys = 1; Core.lvl[0] = 60; Core.enter(1); var dup := 0
	for k_g in 200:
		Core.lab.at = "door"; Core.lab.doors = ["altar"]; Core.pick_door(0); var G_g: Array = Core.lab.doors
		if G_g[0] == G_g[1] or G_g[1] == G_g[2] or G_g[0] == G_g[2]: dup += 1; if dup == 1: print("DOPPELT ", G_g)
		Core.lab.at = "door"; Core.lab.step = 0; Core.offer(); G_g = Core.lab.doors
		if G_g[0] == G_g[1] or G_g[1] == G_g[2] or G_g[0] == G_g[2]: dup += 1000
	ok(dup == 0, "Tueren und Gaben doppelt: %d" % dup); var no_p := true; var had_p := 0
	for k_g in 200:
		Core.lab.n = 1 + k_g % 2; Core.lab.step = 0; Core.lab.pact = 0; Core.offer(); if "fluch" in Core.lab.doors: had_p += 1; no_p = no_p and Core.lab.n == 2 and Core.lab.doors[0] != "fluch"
	ok(no_p and had_p > 10, "Blutpakt erst ab dem zweiten Labyrinth und nie an erster Stelle"); Core.lab.n = 2; Core.lab.room = "kampf"; Core.lab.step = 0; Core.foes = []; Core.rng.seed = 4; Core.lab_foes(Core.region()); var at_p: float = Core.foes[0].atk; Core.lab.at = "door"; Core.lab.doors = ["fluch"]; Core.pick_door(0); ok(Core.lab.pact == 1 and Core.lab.step == 1, "Pakt geschlossen")
	Core.lab.room = "kampf"; Core.lab.step = 0; Core.foes = []; Core.rng.seed = 4; Core.lab_foes(Core.region()); ok(is_equal_approx(Core.foes[0].atk, at_p * 1.25), "Pakt macht Gegner haerter")
	Core.worn[0] = [null, null, null]; Core.worn[0][1] = {s = 1, h = 0, il = 30, r = 2, up = 3, af = {}, leg = "", n = "", id = 0, set = ""}; Core.lab.at = "door"; Core.lab.doors = ["esse"]; Core.pick_door(0); ok(Core.worn[0][1].il == Core.best and Core.worn[0][1].up == 3, "Geisteresse")
	var bl: Array = []; for p_b in 3: Core.lab.step = p_b * 3 + 2; Core.lab.room = "boss"; Core.foes = []; Core.lab_foes(Core.region()); bl.append(Core.move_no())
	ok(bl == [0, 5, 7], "Der Baumeister schlaegt jedes Mal anders: %s" % [bl])
	Core.reset_all(); Core.quiet = false
	for k_q in 200: Core.reset_all(); Core.quiet = true; Core.tasks = []; Core.fill_tasks(); ok(not Core.tasks.any(func(q): return q.k in ["boss", "react", "craft", "brk", "heal"]), "Auftrag zu frueh: %s" % str(Core.tasks.map(func(q): return q.k)))
	Core.reset_all(); Core.quiet = false
	Core.reset_all(); Core.quiet = true; Core.record = 70; Core.best = 70; Core.stage = 68; Core.party = [0, 1, 2, 4]; for h_m in 6: Core.lvl[h_m] = 90; Core.spend(h_m)
	for h_m in 6: for s_m in 3: Core.worn[h_m][s_m] = {s = s_m, h = h_m, il = 80, r = 2, up = 5, af = {}, leg = "", n = "", id = 0, set = ""}
	Core.first_maps(); Core.first_maps(); ok(Core.maps.size() == 3 and Core.maps[0].t == 2 and Trek.PLACES.size() == 16, "erste Karten")
	for k_m in Trek.RISKS: ok(Trek.text(k_m, 7).contains("7"), "Gefahr " + k_m)
	ok(Trek.LORDS.all(func(L): return Core.BIOMES.size() > L.b and L.moves.all(func(v): return v < Core.MOVES.size())), "Herrscher")
	Core.stones = {funke = 9, krone = 9, wirr = 9, fuege = 9, tilg = 9, richt = 9, laeuter = 9, wandel = 9, herz = 9}; Core.maps = [{t = 3, r = 0, af = {}}]
	ok(not Core.stone_on_map("krone", 0) and Core.stone_on_map("funke", 0) and Core.maps[0].af.size() > 0 and Core.stone_on_map("krone", 0) and Core.maps[0].r == 2 and Core.stone_on_map("laeuter", 0) and Core.stone_on_map("wirr", 0) and Core.maps[0].af.size() >= 5, "Steine auf Karten: %s" % str(Core.maps))
	ok(Core.stone_on_map("tilg", 0) and Core.stone_on_map("fuege", 0) and Core.stone_on_map("richt", 0) and Core.map_loot(Core.maps[0]) > 1.3 and not Core.stone_on_map("bohr", 0), "Steine auf Karten 2")
	ok(Core.stone_on_map("herz", 0) and Core.maps[0].sealed and not Core.stone_on_map("wirr", 0), "Karte verdorben")
	Core.maps = [{t = 1, r = 0, af = {}}, {t = 1, r = 2, af = {}}, {t = 1, r = 0, af = {}}]; ok(Core.melt_maps(1) and Core.maps.size() == 1 and Core.maps[0].t == 2, "verschmelzen")
	Core.maps = [{t = 1, r = 2, af = {zaeh = 20, horde = 1}}]; Core.begin(); ok(Core.open_map(0) and Core.maps.is_empty() and Core.stage == 62 and not Core.challenge(0) and Core.toggle_party(3) != "", "Karte offen")
	var d_m := Core.read(JSON.stringify(Core.pack(), "", false, true)); ok(not d_m.is_empty() and d_m.maps.size() == 1 and d_m.stage == 68, "Karte im Spielstand sicher")
	for k_m in 60000:
		if not Core.trek: break
		Core.tick()
	ok(Core.trek.is_empty() and Core.stage == 68 and Core.atlas[0] == 2 and Core.maps.size() > 0 and Core.atlas_points() == 2, "Karte gewonnen: %s %s" % [str(Core.atlas), str(Core.maps)])
	ok(Core.learn_gift("fund") and Core.learn_gift("karten") and not Core.learn_gift("glut"), "Atlaspunkte")
	Core.frags = [4, 0, 0, 0, 0, 0]; ok(not Core.call_lord(1) and Core.call_lord(0) and Core.frags[0] == 0 and Core.foes[0].boss, "Herrscher gerufen"); d_m = Core.read(JSON.stringify(Core.pack(), "", false, true)); ok(d_m.frags[0] == 4, "Fragmente sicher")
	for h_m in 6: Core.lvl[h_m] = 200
	Core.refresh(); var rages := 0
	for k_m in 60000:
		if not Core.trek: break
		Core.tick(); if Core.foes: rages = maxi(rages, Core.foes[0].phase)
	ok(Core.trophies[0] == 1 and Core.frags[3] == 1 and rages >= 1 and Core.trophy(0) > 0, "Herrscher besiegt: %s %s" % [str(Core.trophies), str(Core.frags)])
	ok(Core.done("leg_knochen") == 1 and (Core.bag + Core.worn[0] + Core.worn[1] + Core.worn[2] + Core.worn[3] + Core.worn[4] + Core.worn[5]).any(func(q): return q != null and q.leg == "knochen"), "Stueck des Herrschers"); ok(Core.CROWNS.all(func(q): return Core.LEGEND.keys().find(q) >= Core.COMMON), "Herrscherstuecke nur bei Herrschern")
	for c_m in Core.CROWNS: # each of them does something in a fight
		Core.stage = 61; for h_m in 6: Core.lvl[h_m] = 110; Core.worn[h_m][2] = {s = 2, h = -1, il = 60, r = 4, up = 0, af = {}, leg = c_m, n = "", id = 0, set = ""}
		Core.begin(); var cold_m := false; var wall_m := false; var burn_m := false
		Core.walk = 0; Core.meet = {}; for f_m in Core.foes: f_m.hp = 1e15; f_m.max = 1e15; f_m.atk = 0.0 # foes that stand, so that it is no matter of luck
		for k_m in 400:
			Core.tick(); cold_m = cold_m or Core.foes.any(func(f): return f.froz > 0); wall_m = wall_m or Core.team.any(func(q): return q.wall > 0 and q.wall <= 1.2); burn_m = burn_m or Core.foes.any(func(f): return f.burn > 0)
		ok({"knochen": wall_m, "glutherz": burn_m, "schweigen": cold_m, "erster": Core.stats(0).dr > 0.05}[c_m], "Wirkung " + c_m)
	var blow_w := func(h: int, j: int, k: String, field: String, n: int) -> float: # what one skill takes from the first of n foes that stand
		setup(61, 60, [h]); Core.walk = 0; Core.foes = []; Core.events = []
		for i in n: Core.foes.append(Core.foe("skeleton", 1e6, 1.0, 1.9, false))
		for s_w in 3: Core.worn[h][s_w] = {s = s_w, h = h, il = 60, r = 1, up = 0, af = {}, leg = k if field == "leg" and s_w == 0 else "", n = "", id = 0, set = k if field == "set" else ""}
		Core.refresh(); var sum_w := 0.0
		for i in 40: Core.team[0].st.crit = 1.0 if k in ["nacht", "-"] else 0.0; Core.foes[0].burn = 0; Core.foes[0].froz = 0; Core.foes[0].shock = 0; var was_w: float = Core.foes[0].hp; Core.act(Core.team[0], j); sum_w += was_w - Core.foes[0].hp
		return sum_w
	var ice_w: float = blow_w.call(4, 1, "gletscher", "leg", 1) / blow_w.call(4, 1, "", "leg", 1); ok(absf(ice_w - 1.6) < 0.06, "Gletscher allein %.2f" % ice_w)
	var fire_w: float = blow_w.call(1, 0, "komet", "leg", 3) / blow_w.call(1, 0, "", "leg", 3); ok(absf(fire_w - 2.0) < 0.08, "jeder zweite ein Komet %.2f" % fire_w); var burn_w: float = Core.foes[0].burn_v; Core.team[0].h = 1; Core.worn[1][0].leg = "komet"; Core.foes[0].burn_v = 0.0; Core.ignite(Core.foes[0], Core.team[0]); ok(absf(Core.foes[0].burn_v / burn_w - 2) < 0.01, "Brand doppelt")
	var bolt_w: float = blow_w.call(5, 0, "sturm", "leg", 1) / blow_w.call(5, 0, "", "leg", 1); ok(absf(bolt_w - 1.75) < 0.1, "sieben Spruenge %.2f" % bolt_w)
	var night_w: float = blow_w.call(3, 2, "nacht", "set", 1) / blow_w.call(3, 2, "-", "set", 1); ok(night_w > 1.6 and night_w < 1.95, "Nachtjagd trifft noch einmal %.2f" % night_w)
	setup(61, 60, [0]); Core.walk = 0; Core.worn[0][2] = {s = 2, h = -1, il = 60, r = 4, up = 0, af = {}, leg = "swift", n = "", id = 0, set = ""}; Core.refresh(); Core.foes = [Core.foe("skeleton", 1e6, 0.0, 1.9, false)]; Core.team[0].sk = [9.0, 9.0, 9.0]; Core.team[0].cd = 0.0; Core.tick(); ok(absf(Core.team[0].sk[0] - 8.6) < 0.01, "der Jagd: ein Angriff %.2f" % Core.team[0].sk[0])
	var three := func(h: int, i: int) -> void: # one hero with this mastery before three foes that stand
		setup(61, 60, [h]); Core.master[h] = i; Core.begin(); Core.walk = 0; Core.foes = []; Core.events = []
		for q in 3: Core.foes.append(Core.foe("skeleton", 1e6, 0.0, 1.9, false))
	three.call(1, 0); var atk_v: float = Core.team[0].st.atk; Core.foes[0].burn = 3.0; Core.foes[0].hp = 1.0; var was_v: float = Core.foes[1].hp; Core.hurt(0, 10.0, null, "stahl"); ok(Core.foes[1].burn > 0 and absf((was_v - Core.foes[1].hp) / atk_v - 4) < 0.01, "Brennende explodieren %.2f" % ((was_v - Core.foes[1].hp) / atk_v))
	Core.duel = {}; three.call(1, 1); Core.foes[0].burn = 3.0; Core.foes[0].hp = 1.0; was_v = Core.foes[1].hp; Core.hurt(0, 10.0, null, "stahl"); ok(Core.foes[1].hp == was_v and Core.foes[1].burn <= 0, "nur mit dieser Meisterschaft")
	for i_v in 2: three.call(4, i_v); Core.act(Core.team[0], 0); ok(Core.foes[1].froz > (2.5 if i_v == 0 else 1.5) and (i_v == 0 or Core.foes[1].froz < 2.5), "Frostnova haelt %d" % i_v)
	ok(Core.team[0].sk[1] <= 0 and Core.team[0].cd <= 0.4, "die Lanze folgt sofort"); was_v = Core.foes[2].hp; for t_v in 5: Core.tick()
	ok(Core.foes[2].hp < was_v and Core.foes[2].froz > 0, "und trifft alle Gefrorenen")
	three.call(4, 0); Core.team[0].st.crit = 0.0; Core.foes[0].slow = 0.0; var cold_v := [0.0, 0.0]; for i_v in 400: for q_v in 2: Core.foes[0].slow = 9.0 * q_v; was_v = Core.foes[0].hp; Core.hurt(0, 100.0, Core.team[0], "eis"); cold_v[q_v] += was_v - Core.foes[0].hp
	ok(absf(cold_v[1] / cold_v[0] - 1.35) < 0.03, "Tiefkalt %.2f" % (cold_v[1] / cold_v[0]))
	setup(61, 60, [5]); Core.tree[5] = []; Core.grown[5] = null; Core.begin(); var spd_v: float = Core.team[0].st.spd; Core.tree[5] = range(Stars.N.size()).filter(func(n): return Stars.N[n].get("key", "") == "rast"); Core.grown[5] = null; Core.begin(); ok(absf(spd_v / Core.team[0].st.spd - 1.5) < 0.01, "Rastlos %.2f" % (spd_v / Core.team[0].st.spd))
	setup(61, 60, [1]); Core.tree[1] = []; Core.grown[1] = null; Core.begin(); var rea_v: float = 1 + Core.team[0].st.fx.react; Core.tree[1] = range(Stars.N.size()).filter(func(n): return Stars.N[n].get("key", "") == "funke"); Core.grown[1] = null; Core.begin(); ok(absf((1 + Core.team[0].st.fx.react) / rea_v - 3) < 0.01, "Entfesselung")
	setup(61, 110)
	Core.team[0].quiet = 3; Core.team[1].shots = 2; Core.begin(); ok(Core.team[0].quiet == 3 and Core.team[1].shots == 2, "gezaehlte Faehigkeiten gelten ueber die Ebene hinaus")
	Core.stage = 68
	Core.frags = [0, 0, 4, 0, 0, 0]; for h_m in 6: Core.lvl[h_m] = 1; Core.tree[h_m] = []; Core.grown[h_m] = null
	Core.begin(); Core.call_lord(2)
	for k_m in 60000:
		if not Core.trek: break
		Core.tick()
	ok(Core.trophies[2] == 0 and Core.frags[2] == 2 and Core.stage == 68, "Herrscher verloren: %s" % str(Core.frags)); Core.reset_all(); Core.quiet = false
	# gold: the trader and the camp
	Core.reset_all(); Core.quiet = true; Core.gold = 1e30; ok(not Core.shop_open() and not Core.build(0) and Core.try_luck(0, 0).is_empty(), "Haendler und Lager erst spaeter")
	setup(65, 60); Core.shards = 0; ok(Core.shop_open() and Core.shop.goods.size() == 6, "sechs Waren")
	for n_g in 60: # every kind of good, bought once and only once
		Core.stock(); Core.keys = 0; Core.gold = 0.0; ok(not Core.buy(0), "ohne Gold nichts"); Core.gold = 1e30
		var sh_g := Core.read(JSON.stringify(Core.pack(), "", false, true)); if n_g < 8: ok(not sh_g.is_empty() and Core.apply(sh_g) >= 0 and Core.shop.goods.size() == 6, "Haendler gespeichert"); Core.gold = 1e30
		for i_g in 6:
			var g0_g: Dictionary = Core.shop.goods[i_g].duplicate(); var h0_g := [Core.stones.duplicate(), Core.shards, Core.runes.duplicate(), Core.keys, Core.maps.size()]; ok(Core.buy(i_g) and not Core.buy(i_g), "einmal kaufen " + g0_g.k)
			ok(g0_g.k == "gear" or h0_g != [Core.stones, Core.shards, Core.runes, Core.keys, Core.maps.size()], "Ware kommt an: " + g0_g.k)
		Core.maps = []
	var again1 := Core.again_cost(); Core.gold = 1e30; ok(Core.restock() and Core.again_cost() > again1 * 1.6 and not Core.shop.goods[0].sold, "neue Ware wird teurer")
	for s_g in 3: var l_g := Core.try_luck(2, s_g); ok(l_g.s == s_g and (s_g == 2 or l_g.h == 2), "Glueck wie gewuenscht")
	for i_g in 6:
		Core.gold = 1e30; var n_b := 0; while Core.build(i_g): n_b += 1
		ok(n_b == Core.CAMP[i_g][2], "Lager %d hat ein Ende" % i_g)
	ok(Core.top_up() == 15 and is_equal_approx(Core.yard_share(), 1.0) and Core.away_limit() == 12 * 3600.0 and Core.trip_len(0) < 1200, "Lager wirkt")
	Core.stones = {}; for n_g in 1000: Core.find_stone(); ok(true, ""); var many_g: int = Core.stones.values().reduce(func(p, q): return p + q, 0) if n_g == 999 else 1300; ok(many_g > 1250 and many_g < 1550, "Steinbruch: %d" % many_g)
	Core.worn[0][0] = {s = 0, h = 0, il = 60, r = 1, up = 10, af = {}, leg = "", n = "", id = 1}; Core.gold = 1e30; Core.shards = 1000000; ok(Core.upgrade(Core.worn[0][0]) and Core.worn[0][0].up == 11, "Schmieden ueber zehn")
	var cs_g := Core.read(JSON.stringify(Core.pack(), "", false, true)); ok(not cs_g.is_empty(), "Lager gespeichert"); cs_g.camp[0] = 9.0; ok(not Core.sound(cs_g), "Lager zu hoch"); cs_g.erase("camp"); cs_g.erase("shop"); ok(Core.sound(cs_g) and Core.apply(cs_g) >= 0 and Core.camp[0] == 0, "alter Stand ohne Lager")
	Core.camp = [2, 1, 0, 0, 0, 0]; Core.gate(); ok(Core.camp[0] == 2 and Core.gold == 0 and Core.shop.is_empty(), "Lager uebersteht das Tor"); Core.reset_all(); Core.quiet = false
	# Places: every piece exists, the way stays free, no place twice in a row, every place comes up
	for h_r in 2: Core.lvl[h_r] = 9; var tip_r: Array = Core.advise(h_r); ok(tip_r.size() > 0 and tip_r.size() <= Core.points(h_r) and not tip_r.any(func(q): return Core.learned(h_r).has(q)), "Vorschlag im Talentbaum fuer %d" % h_r)
	setup(10, 1); Core.record = 10; Core.stage = 10; Core.grudge = 1; ok(absf(Core.lesson() - 1.2) < 1e-6, "der erste Waechter lehrt schneller"); Core.record = 11; ok(absf(Core.lesson() - 1.08) < 1e-6, "danach wie sonst"); Core.grudge = 0
	setup(30, 30); Core.party = [0]; for i_v in 3: Core.worn[0][i_v] = Core.make(1.0, 30); Core.worn[0][i_v].r = 0; Core.worn[0][i_v].up = 0
	Core.worn[0][0].r = 4; Core.worn[0][0].il = 5; Core.shards = 2; Core.gold = 1e12; ok(Core.upgrade_shards(Core.worn[0][0]) > 2 and Core.forge_all() > 0, "Schmiede nimmt, was bezahlbar ist"); ok(range(3).all(func(i): return Core.upgrade_shards(Core.worn[0][i]) > Core.shards), "danach geht nichts mehr")
	for n_v in 60: # whatever the forge offers, it also does, and then it stops offering
		setup(30, 30); for i_w in 3: for m_w in Core.party: if Core.worn[m_w][i_w] != null: Core.worn[m_w][i_w].up = randi() % 9; Core.worn[m_w][i_w].il = 5 + randi() % 25
		Core.gold = pow(10, randf_range(1, 6)); Core.shards = randi() % 60; var can_v: bool = Core.party.any(func(m): return Core.worn[m].any(func(it): return it != null and it.up < Core.top_up() and Core.gold >= Core.upgrade_gold(it) and Core.shards >= Core.upgrade_shards(it)))
		ok((Core.forge_all() > 0) == can_v, "Schmiede haelt ihr Wort"); ok(Core.forge_all() == 0, "Schmiede ist fertig, wenn sie fertig ist")
	setup(45, 45); Core.best = 45; Core.ash = 30; var n_a := Core.boon_reach("kraft", Core.ash); var m_a := 0 # the promise on the card of the gate
	while Core.buy_boon("kraft"): m_a += 1
	ok(n_a == m_a and n_a > 1, "Asche reicht so weit wie versprochen"); ok(Core.reward() == Core.ash_at(45) and Core.ash_at(50) > Core.ash_at(45) and Core.ash_at(29) == 0, "Asche nach Tiefe")
	Core.boons = {}; Core.refresh(); var atk_a: float = Core.stats(Core.party[0]).atk; Core.boons = {kraft = 5}; Core.refresh(); ok(absf(Core.stats(Core.party[0]).atk / atk_a - pow(1.2, 5)) < 0.01, "Glutkern vervielfacht")
	Core.boons = {}; Core.gold = 500; var keep_a := [Core.shards, Core.stones.duplicate(), Core.camp.duplicate(), Core.relics.duplicate(), Core.record]; Core.gate()
	ok(Core.gold == 0 and Core.stage == 1 and keep_a == [Core.shards, Core.stones, Core.camp, Core.relics, Core.record], "Tor nimmt und laesst, was die Karte sagt")
	setup(40, 40); Core.runs = 0; ok(Core.known_to() == 0 and not Core.known_way(), "Beim ersten Mal kennt keiner den Weg")
	Core.gate(); ok(Core.known_way() and Core.known_to() == 20, "Danach kennen sie ihn"); Core.cleared(); ok(Core.stage == 2, "Eine Welle reicht")
	Core.stage = 10; Core.best = 10; ok(not Core.known_way(), "Waechter bleiben Waechter"); Core.stage = 21; Core.best = 21; Core.begin(); Core.cleared(); ok(Core.stage == 21, "Dahinter wieder drei Wellen")
	Core.stage = 5; Core.best = 9; ok(not Core.known_way(), "Zurueck in die Tiefe gibt es nichts dreifach")
	setup(54, 60); Core.begin(); ok(Core.crowd() == "" and Core.foes.size() < 6, "erste Welle wie immer"); Core.wave = 2; Core.new_wave(); ok(Core.foes.size() == 9, "Horde"); Core.stage = 52; Core.new_wave(); ok(Core.foes.size() == 1 and Core.foes[0].worth > 4 and not Core.foes[0].boss, "Koloss")
	Core.stage = 58; ok(Core.crowd() == "" and Core.traits().size() == 5, "Paare und neue Arten erst tiefer"); Core.stage = 73; Core.new_wave(); ok(Core.foes.size() == 2 and Core.foes[0].elite != Core.foes[1].elite and Core.foes[1].elite != "" and Core.traits().size() == 7 and Core.traits(false).size() == 5, "Paar")
	for f_v in Core.foes: f_v.elite = "blut"; f_v.rose = true
	var rage_v: float = Core.foes[1].atk; Core.hurt(0, 1e18, Core.team[0], "holz"); ok(absf(Core.foes[1].atk / rage_v - 1.5) < 0.01, "der andere tobt")
	Core.stage = 12; Core.new_wave(); ok(Core.crowd() == "", "Am Anfang keine Horden")
	setup(60, 60); Core.begin(); Core.walk = 0; var wb: Dictionary = Core.foes[0]; wb.wrath = true; wb.hp = wb.max * 0.19; Core.guardian(); var hp_w: float = wb.hp; ok(wb.ward > 0 and Core.windup < 0, "Bollwerk steht")
	Core.hurt(0, wb.ward_max * 0.5, null, "stahl"); ok(wb.hp == hp_w and is_equal_approx(wb.ward, wb.ward_max * 0.5), "Bollwerk faengt alles ab"); for i_t in 12: Core.tap_ward()
	ok(is_equal_approx(wb.ward, wb.ward_max * 0.1) and Core.taps == 10, "Zehn Tipper helfen"); Core.hurt(0, wb.ward_max, null, "stahl"); ok(wb.ward <= 0 and wb.open == 5.0 and wb.hp == hp_w, "Zerbrochen steht er offen"); Core.guardian(); ok(wb.ward <= 0, "Nur ein Bollwerk")
	setup(60, 60); Core.begin(); Core.walk = 0; wb = Core.foes[0]; wb.wrath = true; wb.hp = wb.max * 0.19; Core.guardian(); var hp_t: float = Core.team[0].hp; wb.ward_t = 0.01; Core.guardian(); ok(Core.team[0].hp < hp_t and wb.ward <= 0 and wb.open <= 0, "Sonst trifft der Schlag")
	setup(30, 60); Core.begin(); Core.walk = 0; Core.foes[0].wrath = true; Core.foes[0].hp = Core.foes[0].max * 0.1; Core.guardian(); ok(Core.foes[0].ward <= 0, "Vor Ebene 40 kein Bollwerk")
	setup(120, 120); Core.begin(); Core.walk = 0; var cb: Dictionary = Core.foes[0]; cb.wrath = true; cb.struck = 1; ok(Core.MOVES[Core.move_no()][1] == "chain", "Seelenketten ab Ebene 101"); cb.hp = cb.max * 0.6; Core.bind_soul(cb); var cm: Dictionary = Core.team[cb.chain]; var hp_c: float = cm.hp; var bh_c: float = cb.hp
	for i_c in 12: Core.guardian()
	ok(cm.hp < hp_c and cb.hp > bh_c and cm.froz > 0, "er zehrt vom Gebundenen"); for i_c in 9: Core.tap_chain()
	ok(Core.taps == 5 and cb.chain >= 0, "Tippen hilft, reicht aber nicht"); Core.hurt(0, cb.chain_max * 4, Core.team[0], "holz"); ok(cb.chain < 0 and cm.froz == 0 and cb.open >= 3, "Kette gesprengt"); Core.bind_soul(cb); cb.chain_t = 0.01; cb.open = 0.0; Core.guardian(); ok(cb.chain < 0 and cb.open == 0, "Kette laeuft ab")
	setup(80, 80); Core.record = 80; Core.best = 80; Core.maps = []; ok(not Core.can_map(), "ohne Karte keine Karten"); Core.maps = [{t = 9, r = 0, af = {}}]; ok(not Core.can_map(), "zu tief"); Core.maps = [{t = 2, r = 0, af = {}}]; ok(Core.can_map(), "passt"); Core.maps = []
	setup(90, 90); Core.begin(); Core.foes[0].struck = 1; ok(Core.MOVES[Core.move_no()][1] != "chain", "vorher keine Ketten"); Core.record = 126; ok(Core.map_floor(16) == 122, "Karten bis 126 wie immer"); Core.record = 206; ok(Core.map_floor(16) == 202 and Core.map_floor(1) == 67, "tiefe Karten wachsen mit")
	setup(80, 80); Core.begin(); var mv_a := Core.move_no(); Core.foes[0].struck = 1; ok(Core.move_no() != mv_a, "Zurueckgekehrte kennen einen zweiten Schlag")
	setup(40, 40); Core.bag = []; Core.opts.auto = false; for i_b in 25: Core.bag.append(Core.make(3.0))
	var sum_b := 0.0; for h_b in 6: for q_b in Core.worn[h_b]: sum_b += Core.worth(q_b)
	var want_b := Core.better().size(); var ring_b: Dictionary = Core.bag[0]; var h_c: int = ring_b.h if ring_b.s < 2 else 0; var old_b = Core.worn[h_c][ring_b.s]; Core.compare(ring_b, h_c); ok(is_same(Core.worn[h_c][ring_b.s], old_b) if old_b != null else Core.worn[h_c][ring_b.s] == null, "Vergleichen aendert nichts")
	var n_b := Core.wear_best(); var sum_c := 0.0; for h_b in 6: for q_b in Core.worn[h_b]: sum_c += Core.worth(q_b)
	ok(want_b == 0 or n_b > 0 and sum_c > sum_b, "Bestes anlegen macht staerker"); ok(Core.better().is_empty() and Core.wear_best() == 0, "Danach ist nichts Besseres uebrig"); Core.opts.auto = true
	ok(Pact.PAIRS.size() == 15 and range(6).all(func(p): return range(p + 1, 6).all(func(q): return Pact.PAIRS.has(Pact.key(p, q)))), "Fuenfzehn Buendnisse")
	setup(10, 10); Core.warm(50); ok(Core.accord == 0 and Core.bonded().is_empty(), "Vor Ebene 15 kein Buendnis")
	for k_p in Pact.PAIRS:
		setup(41, 60); Core.party = [int(k_p[0]), int(k_p[1])]; Core.bond = []; Core.begin(); Core.walk = 0; ok(not Core.unite(true), "Erst muss es voll sein"); Core.warm(500); ok(Core.accord == 100.0, "Nicht mehr als voll")
		for t_p in Core.foes: t_p.max = 1e15; t_p.hp = 1e15
		ok(Core.unite(true) and Core.accord < 50 and Core.foes.any(func(t): return t.hp < 1e15), "Buendnis %s" % k_p)
	setup(41, 60); Core.party = [0, 1, 4]; Core.bond = [1, 4]; ok(Core.bonded() == [1, 4], "gewaehltes Paar"); Core.party = [0, 1]; ok(Core.bonded() == [0, 1], "fehlt einer, dann die ersten zwei")
	Core.begin(); Core.walk = 0; Core.accord = 100.0; Core.ready_for = 0.0; for t_p in Core.foes: t_p.max = 1e15; t_p.hp = 1e15
	for i_p in 120: Core.tick(); for m_p in Core.team: m_p.hp = m_p.max; m_p.up = true
	ok(Core.done("bond") > 0 and Core.accord < 100, "Von selbst, wenn niemand tippt"); Core.party = [0, 1, 2]
	setup(29, 60); ok(not Core.forks() and Core.way.is_empty(), "Vor Ebene 31 kein Scheideweg")
	setup(33, 60); ok(Core.way.b == 3 and Core.way.hard == 0 and Core.omen() == Core.usual(33), "Ohne Spieler der sichere Weg")
	for st_f in range(31, 131, 10):
		setup(st_f, 60); Core.way = {}; Core.quiet = false; Core.begin(); ok(Core.meet.get("k") == "weg" and Core.foes.is_empty(), "Scheideweg %d" % st_f); var W_f: Array = Core.meet.ways
		ok(W_f[0].o != W_f[1].o and W_f[0].p != W_f[1].p, "Zwei verschiedene Wege"); Core.choose(1); ok(Core.meet.is_empty() and Core.foes.size() > 0 and Core.hard() and Core.omen() == W_f[1].o and not Core.forks(), "Gefaehrlicher Weg gilt")
		ok(absf(Core.prize(W_f[1].p) - Core.HARD_PAY * Core.PRIZE[W_f[1].p][1]) < 0.001 and Core.prize(W_f[0].p) == 0, "Lohn"); var sv_f := Core.read(JSON.stringify(Core.pack(), "", false, true)); ok(not sv_f.is_empty() and Core.apply(sv_f) >= 0 and Core.hard(), "Weg gesichert")
	setup(33, 60); Core.way = {}; Core.quiet = false; Core.begin(); for q_f in 301: Core.tick()
	ok(Core.meet.is_empty() and Core.way.hard == 0, "Schweigen waehlt den sicheren Weg"); var bad_f := Core.pack(); bad_f.way = {b = 3.0, o = "nichts", p = "gold", hard = 0.0}; ok(not Core.sound(bad_f), "falscher Weg abgelehnt")
	setup(40, 90); Core.way = {b = 3, o = "gold", p = "xp", hard = 1}; var sh_f := Core.shards; Core.wave = 2; Core.cleared(); ok(Core.shards >= sh_f + 20, "Lohn am Ende des gefaehrlichen Wegs"); Core.quiet = true
	for h_t in 6: # everybody brings something else home
		setup(40, 40); Core.party = [0] if h_t != 0 else [1]; Core.party.append(5 if h_t != 5 else 4); Core.trips = []; Core.stones = {}; Core.runes = {}; var sh_t := Core.shards; ok(Core.send_off(h_t, 1), "Reise von %d" % h_t); Core.trips[0].start -= Core.trip_len(1, h_t) + 1; var q_t := Core.come_home(Core.trips[0])
		ok(q_t.gold > 0 and q_t.items.size() == (2 if h_t == 3 else 1) and (q_t.shards > 0) == (h_t == 0) and Core.shards >= sh_t + q_t.shards and q_t.stones.values().reduce(func(p, v): return p + v, 0) >= (5 if h_t == 1 else 3) and q_t.runes.values().reduce(func(p, v): return p + v, 0) == (2 if h_t == 4 else 1), "Mitbringsel von %d" % h_t)
	for n_t in 30: Core.trips = [{h = 2, k = 2, start = 0.0}]; ok(Core.come_home(Core.trips[0]).items.any(func(it): return it.r >= 2), "weite Reise bringt Seltenes"); Core.bag = []
	ok(is_equal_approx(Core.trip_len(1, 5), Core.trip_len(1) * 0.75), "Tamsin ist schneller")
	for set_q in Land.THEMES: # the rolled ways: always passable, never the same
		var looks_q := {}; var kinds_q := {}
		for seed_q in 24: # the second half lies below floor 60
			var land_q := Land.new(set_q, seed_q); var twin_q := Land.new(set_q, seed_q); land_q.below = seed_q > 11; twin_q.below = land_q.below; land_q.arena = 100.0; twin_q.arena = 100.0
			for y_q in range(-130, 12):
				for x_q in range(1, 6): ok(land_q.kind(x_q, y_q) in [Land.FLOOR, Land.BRIDGE] and land_q.level(x_q, y_q) == 0, "Weg frei in %s, Zeile %d" % [set_q, y_q])
				ok(land_q.at(y_q)[0].k[land_q.at(y_q)[1]] == twin_q.at(y_q)[0].k[twin_q.at(y_q)[1]], "gleiche Saat, gleicher Weg")
			for c_q in land_q.kept:
				var P_q: Dictionary = land_q.kept[c_q]; looks_q[hash([P_q.k, P_q.h, P_q.things])] = 1; for i_q in 3: kinds_q[str(i_q) + P_q.parts[i_q]] = 1
				ok(P_q.things.all(func(q): return Db.tiles[set_q].has(str(q[0])) and (q[1] < 1 or q[1] > 5) and (q[1] < -1 or not q[0] in [296, 744])), "Dinge neben dem Weg in %s/%s" % [set_q, P_q.n]); ok(Rooms.TONE.has(P_q.n), "Licht fuer %s" % P_q.n)
			ok(land_q.ring.things.all(func(q): return Db.tiles[set_q].has(str(q[0])) or q[0] == 264), "Arena in %s" % set_q)
		ok(["0abyss", "0well", "0pyramid", "1piers", "1descent", "2slant"].all(func(k): return kinds_q.has(k)), "tiefe Bauteile in %s" % set_q); ok(looks_q.size() >= 300, "%d verschiedene Orte in %s" % [looks_q.size(), set_q]); ok(kinds_q.size() >= 10, "%d Bauteile in %s" % [kinds_q.size(), set_q])
		for id_q in Land.THEMES[set_q].reduce(func(a, t): return a + t.big + t.small + t.way + t.get("tree", []) + t.get("wx", []) + t.get("wy", []), []): ok(Db.tiles[set_q].has(str(id_q)), "Kachel %s in %s" % [id_q, set_q])
	for set_r in Land.THEMES: # places of their own: the way through stays free, every piece exists
		for what_r in ["arena", "nacht", "lager", "tuer", "falle", "altar", "truhe", "elite", "tor"]:
			if set_r != "dungeon" and what_r in Rooms.LAB: continue
			for seed_r in 6:
				var land_r := Land.new(set_r, seed_r); land_r.what = what_r; if what_r == "tor": land_r.gate = 40.0
				else: land_r.arena = 40.0
				for y_r in range(-50, -36): for x_r in range(1, 6): ok(land_r.kind(x_r, y_r) in [Land.FLOOR, Land.BRIDGE] and land_r.level(x_r, y_r) == 0 or what_r in ["tuer", "altar", "elite", "lager", "nacht"] and y_r < -44, "Weg frei in %s/%s" % [set_r, what_r])
				var P_r: Dictionary = land_r.at(-42)[0]; ok(P_r.n == what_r or P_r.has("round"), "Ort %s" % what_r)
				ok(P_r.things.all(func(q): return Db.tiles[set_r].has(str(q[0])) or q[0] in [264, 104, 140, 141, 142, 143, 133, 134]) and P_r.get("over", []).all(func(q): return Db.tiles.dungeon.has(str(q[0]))) and P_r.get("face", {}).values().all(func(i): return Db.tiles.dungeon.has(str(i))), "Teile von %s/%s" % [set_r, what_r])
	for set_n in Core.SETS: # a set piece that gains a power still has a name without German rests
		for leg_n in Core.LEGEND:
			var it_n := Core.make(9.0); it_n.s = 1; it_n.h = 2; it_n.leg = ""; it_n.set = set_n; Core.title(it_n); it_n.leg = leg_n
			ok(Db.item_name(it_n) == Db.t(Core.WARES[1][2][mini(2, it_n.il / 20)]) + " " + Db.t(Core.LEGEND[leg_n][0]), "Name %s %s" % [set_n, leg_n])
	for w_t in 40: # the laws of the weeks
		Core.weekly = {w = 3000 + w_t, floor = 0, best = 0, paid = 0, top = 0}; var pair_t := [Core.LAWS[Core.law()][0], Core.GRACES[Core.grace()][0]]
		ok(Trek.RISKS.has(pair_t[0]) and not pair_t in [["stumpf", "funken"], ["schwer", "lehre"]], "Gesetz und Gunst heben sich nicht auf"); ok(range(9).all(func(i): return Core.trial_biome(i) != Core.trial_biome(i + 1)), "nie zweimal derselbe Waechter")
	setup(50, 80); Core.record = 44; ok(not Core.enter_trial(), "Pruefung vor Ebene 45 zu"); Core.record = 80; Core.best = 80; Core.stage = 77; Core.weekly = {w = 0, floor = 0, best = 0, paid = 0, top = 3}
	ok(Core.enter_trial() and Core.stage == 60 and Core.base() == 77 and Core.pack().stage == 77 and Core.foes.size() == 1 and Core.foes[0].boss, "Pruefung beginnt"); ok(not Core.challenge(0) and not Core.light() and not Core.enter_trial() and Core.toggle_party(0) != "", "nichts anderes neben der Pruefung")
	Core.team[1].up = false; Core.team[1].hp = 0; Core.trial_on(); Core.trial_on(); ok(Core.stage == 68 and Core.trial.n == 2 and Core.team[1].up and Core.prizes_due() == 1, "sie stehen wieder auf"); Core.wiped()
	ok(Core.trial.is_empty() and Core.stage == 77 and Core.weekly.best == 2 and Core.weekly.top == 3, "was gewonnen ist, bleibt"); var sh_t: int = Core.shards; Core.fetch_prizes(); Core.fetch_prizes(); ok(Core.shards == sh_t + 40 and Core.prizes_due() == 0, "jeder Preis einmal")
	Core.best = 95; Core.record = 95; ok(Core.enter_trial() and Core.stage == 60, "die Tiefe der Woche steht fest"); for i_t in 10: Core.trial_on()
	ok(Core.trial.is_empty() and Core.stage == 77 and Core.weekly.best == 10 and Core.prizes_due() == 4, "alle zehn"); var tx_t := JSON.stringify(Core.pack()); ok(not Core.read(tx_t).is_empty(), "der Spielstand kennt die Pruefung")
	Core.weekly.w -= 1; sh_t = int(Core.done("stone")); Core.bag = []; Core.this_week(); ok(Core.weekly.best == 0 and Core.weekly.top == 10 and Core.weekly.w == Core.week() and Core.done("stone") >= sh_t + 5 and Core.bag.size() + Core.shards > 0, "eine neue Woche zahlt aus, was liegen blieb"); ok(Core.week_left() in range(1, 8), "Tage der Woche")
	for T_t in [[["w"], -1], [["best"], 11], [["paid"], 6]]: var p_t := Core.pack(); p_t.weekly = Core.weekly.duplicate(); p_t.weekly[T_t[0][0]] = T_t[1]; ok(not Core.sound(p_t), "falsche Pruefung faellt auf")
	setup(50, 80); Core.record = 50; ok(not Core.light(), "Nacht vor Ebene 51 zu"); Core.record = 80; Core.best = 80; Core.stage = 50; Core.longest = 0; Core.torches = {day = 0, n = 2}; Core.night = {}
	ok(Core.torches_left() == 3 and Core.first_hour() == 4 and Core.light() and Core.stage == Core.hour_floor(4) and Core.torches.n == 2 and Core.base() == 50, "Nacht beginnt"); ok(not Core.challenge(0) and Core.omen() == "", "nichts anderes neben der Nacht")
	var pk_n := Core.pack(); ok(pk_n.stage == 50 and pk_n.torches.n == 3 and not pk_n.has("night"), "mitten in der Stunde kommt die Fackel zurueck"); var hp_n: float = Core.stats(0).hp
	for w_n in 3: ok(Core.night.at == "fight" and Core.foes.size() > 0, "Welle %d" % w_n); Core.night_on()
	ok(Core.night.at == "choice" and Core.longest == 4 and Core.night.pot.ash == 3 and Core.night.pot.shards == 10 and Core.night.offers.size() == 2 and Core.night.offers[0].k != Core.night.offers[1].k, "erste Stunde gehalten"); ok(absf(Core.stats(0).hp / hp_n - 1.08) < 0.001, "Stunden machen fuer immer staerker")
	pk_n = JSON.parse_string(JSON.stringify(Core.pack(), "", false, true)); ok(Core.sound(pk_n) and pk_n.owed.ash == 3.0, "zwischen den Stunden gehoert ihnen der Topf")
	var pr_n := Core.promise(0); var of_n: Dictionary = Core.night.offers[0].duplicate(); ok(Core.night.af.is_empty() and Core.night.h == 4, "Versprechen aendert nichts"); Core.team[0].hp = 1.0; Core.next_hour(0); ok(Core.night.h == 5 and Core.night.af[of_n.k] == of_n.v and Core.hour_pay() == pr_n and Core.team[0].hp < Core.team[0].max * 0.5, "Last genommen, Wunden bleiben")
	ok(of_n.k in ["horde", "banner"] or is_equal_approx(Core.risk(of_n.k), of_n.v / 100.0), "Last wirkt"); for w_n in 3: Core.night_on()
	Core.team[1].up = false; Core.next_hour(2); ok(Core.team.all(func(q): return q.up and is_equal_approx(q.hp, q.max)) and Core.night.wood == 0 and Core.night.half and Core.boss_hour(), "Holz heilt alle"); Core.night.step = 2; Core.new_wave(); ok(Core.foes[0].boss and Core.foes.size() == 1, "Waechter in der dritten Stunde"); Core.night_on()
	Core.next_hour(2); ok(Core.night.at == "choice", "Holz nur einmal"); var ash_n := Core.ash; var pot_n: Dictionary = Core.night.pot.duplicate(); Core.go_home(); ok(Core.night.is_empty() and Core.stage == 50 and Core.ash == ash_n + pot_n.ash, "heim mit allem")
	Core.light(); for w_n in 3: Core.night_on()
	Core.next_hour(1); ash_n = Core.ash; pot_n = Core.night.pot.duplicate(); Core.wiped(); ok(Core.night.is_empty() and Core.ash == ash_n + pot_n.ash / 3 and Core.opts.push, "wer faellt, behaelt ein Drittel")
	Core.apply(pk_n); ok(Core.owed.is_empty() and Core.ash >= int(pk_n.ash) + 3 and Core.night.is_empty(), "Topf nach dem Laden"); pk_n.owed = {gold = 1.0}; ok(not Core.sound(pk_n), "falscher Topf abgelehnt"); pk_n.owed = {}; pk_n.longest = 21.0; ok(not Core.sound(pk_n), "zu lange Nacht abgelehnt")
	setup(50, 80); Core.record = 80; Core.best = 80; Core.torches = {day = Core.today(), n = 1}; Core.light(); Core.night.at = "choice"; Core.night.t = 0.05; Core.night.offers = Core.burdens(); Core.tick(); ok(Core.night.is_empty(), "wer nicht antwortet, geht heim"); ok(not Core.light(), "ohne Fackel keine Nacht")
	Core.torches = {day = Core.today() - 9, n = 0}; ok(Core.torches_left() == 3, "Fackeln sammeln sich"); Core.light(); Core.night.h = 20; Core.stage = Core.hour_floor(20); Core.bag = []; Core.longest = 19; Core.tally.vigil = 15; for w_n in 3: Core.night_on()
	ok(Core.night.is_empty() and Core.longest == 20 and Core.done("dawn") == 1 and Core.done("legend") > 0, "Morgen nach zwanzig Stunden")
	setup(34, 60); Core.record = 34; Core.best = 34; Core.way = {b = 3, o = "gold", p = "gold", hard = 0}; Core.rival = {}; Core.rival_in = 1; Core.heads = 0; Core.record = 32; ok(not Core.rival_due(), "Rivale erst ab 33"); Core.record = 34
	Core.quiet = false; ok(Core.rival_due() and Core.rival.met == 1 and Core.rival_in == Core.RIVAL_GAP and not Core.rival_due(), "er kommt, dann lange nicht"); Core.rival.k = 0; Core.rival.t = "panzer"; Core.encounter("feind"); ok(Core.meet.k == "feind" and Core.foes.is_empty() and Core.price(0) == 0.0, "er steht im Weg")
	Core.choose(1); ok(Core.meet.is_empty() and Core.rival.n == 1 and Core.foes.all(func(q): return not q.has("rival")), "ziehen lassen: er waechst"); Core.encounter("feind"); Core.choose(0); var rv: Dictionary = Core.foes[0]; ok(rv.has("rival") and rv.elite == "panzer" and Core.focus == 0 and Core.foes.size() <= 3, "gestellt")
	rv.hp = rv.max * 0.5; Core.rival_gone(rv); ok(is_equal_approx(Core.rival.hp, 0.6) and Core.rival.t != "panzer" and Core.rival.n == 1 and Core.heads == 0, "Wunden bleiben, neue Eigenart"); Core.encounter("feind"); Core.choose(0); rv = Core.foes[0]; ok(is_equal_approx(rv.hp / rv.max, 0.6), "er kommt verwundet")
	var sh_v := Core.shards; var hp_v: float = Core.stats(0).hp; Core.slain(rv, null); ok(Core.heads == 3 and Core.done("rival") == 1 and Core.shards >= sh_v + Core.rival_pay(1).shards and Core.rival.n == 0 and Core.rival.k != 0 and Core.stats(0).hp > hp_v and Core.haul.is_empty(), "gefallen: Preis und Ruhm"); Core.quiet = true
	Core.rival.n = 5; Core.quiet = false; Core.encounter("feind"); Core.choose(1); ok(not Core.meet.is_empty() and Core.rival.n == 5, "am Ende weicht er nicht mehr"); Core.choose(0); Core.wiped(); ok(Core.rival.n == 3 and Core.rival.hp == 1.0, "Niederlage senkt den Preis"); Core.quiet = true
	for n_v in 5: ok(Core.HEADS[n_v + 1] > Core.HEADS[n_v] and Core.rival_pay(n_v + 1).shards > Core.rival_pay(n_v).shards, "Preis waechst %d" % n_v)
	Core.heads = 1000000; ok(Core.fame() < 0.5, "Ruhm hat ein Ende"); Core.heads = 7; var pk_v = JSON.parse_string(JSON.stringify(Core.pack(), "", false, true)); ok(Core.sound(pk_v), "Rivale im Spielstand"); Core.apply(pk_v); ok(Core.heads == 7 and Core.rival.n is int and Core.rival.n == 3, "geladen"); pk_v.rival.t = "x"; ok(not Core.sound(pk_v), "falscher Rivale abgelehnt")
	setup(4, 4); Core.runs = 0; Core.party = [0, 1, 2]; for s_e in 3: for h_e in [0, 1]: Core.worn[h_e][s_e] = {s = s_e, h = h_e, il = 1, r = 1, up = 0, af = {}, leg = "", n = "", id = 0, set = ""}
	Core.tally.kill = 15; Core.slain(Core.foe("skeleton", 1.0, 1.0, 1.9, false), null); ok(Core.worn[2][0] == null, "nichts fuer einen Helden, den noch keiner kennt")
	setup(10, 1); Core.opts.spread = false; Core.tree[0] = []; Core.learn(0, 4000.0); ok(Core.points(0) > 2, "Punkte bleiben liegen"); Core.opts.spread = true; Core.spread(0); ok(Core.points(0) == 0 and Core.tree[0].size() > 2, "Talente von selbst"); Core.lvl[0] = Core.MASTER_AT + 4; Core.master[0] = -1; Core.spread(0); ok(Core.master[0] == -1 and Core.points(0) > 0, "die Meisterschaft waehlt der Spieler"); Core.opts.spread = false
	setup(80, 80); Core.record = 80; Core.best = 80; Core.stage = 77; Core.opts.treks = true; Core.maps = [{t = 9, r = 0, af = {}}, {t = 4, r = 0, af = {}}, {t = 1, r = 0, af = {}}]; Core.begin(); Core.tick(); ok(not Core.trek, "solange es vorangeht, keine Karten von selbst")
	Core.wiped(); Core.retry = 80.0; Core.meet = {}; Core.tick(); ok(Core.trek and Core.trek.m.t == 4, "versperrt: die tiefste passende Karte"); Core.wiped(); Core.tick(); ok(not Core.trek and Core.opts.treks and Core.maps.size() == 2, "verlorene Karte: genug fuer jetzt")
	Core.opts.push = true; Core.wiped(); Core.retry = 80.0; Core.meet = {}; Core.tick(); ok(Core.trek and Core.trek.m.t == 1, "naechster Fall, naechste Karte"); Core.leave_trek(true); Core.opts.push = true; Core.tick(); ok(not Core.trek, "Weg frei: hinab"); Core.opts.treks = false; Core.maps = []
	setup(8, 4); Core.runs = 0; Core.party = [0, 1, 2]; Core.bag = []; Core.opts.auto = true; for h_e in 6: Core.worn[h_e] = [null, null, null]
	for n_e in Core.EARLY: Core.tally.kill = n_e - 1; Core.slain(Core.foe("skeleton", 1.0, 1.0, 1.9, false), null)
	ok([0, 1, 2].all(func(h): return Core.worn[h][0] != null and Core.worn[h][1] != null), "die erste Gruppe steht nicht mit leeren Haenden da"); Core.runs = 1; Core.worn[0][0] = null; Core.tally.kill = 15; Core.bag = []; Core.rng.seed = 3; Core.slain(Core.foe("skeleton", 1.0, 1.0, 1.9, false), null); ok(Core.worn[0][0] == null, "nur im ersten Durchgang")
	for k_s in 6: # each great blow falls, each can be broken, and his weakness breaks it soonest
		setup(34, 90); Core.record = 34; Core.best = 34; Core.way = {b = 3, o = "gold", p = "gold", hard = 0}; Core.gold = 1e6; Core.new_rival(); Core.rival.k = k_s; Core.rival.t = "panzer"; Core.face(0); var f_s: Dictionary = Core.foes[0]; f_s.max = 1e12; f_s.hp = 5e11
		f_s.sig = 0.05; ok(Core.signature(f_s) and f_s.wind == Core.SIG_WIND, "holt aus %d" % k_s); var hp_s: float = Core.team.reduce(func(p, q): return p + q.hp, 0.0); var n_s := Core.foes.size(); var g_s := Core.gold; var h_s: float = f_s.hp; var sk_s: float = Core.team[0].sk[0]
		f_s.wind = 0.05; Core.signature(f_s); ok(f_s.wind <= 0 and f_s.sig == Core.SIG_GAP and [Core.team.reduce(func(p, q): return p + q.hp, 0.0) < hp_s, Core.gold < g_s and Core.rival.purse > 0, Core.team[0].hp == Core.team[0].max and Core.team.reduce(func(p, q): return p + q.hp, 0.0) < hp_s, f_s.hp > h_s, Core.team[0].sk[0] >= sk_s + 1.9, Core.foes.size() > n_s][k_s], "Hieb %d wirkt" % k_s)
		var weak_s: String = Core.RIVALS[k_s][6]; f_s.wind = 2.0; f_s.crack = 0.0; Core.crack(f_s, weak_s, 0.2); var c_s: float = f_s.crack; f_s.crack = 0.0; Core.crack(f_s, "tap", 0.2); ok(c_s > f_s.crack * 2, "Schwaeche %d zaehlt" % k_s)
		for t_s in 40: if f_s.wind > 0: Core.tap_rival()
		ok(f_s.wind <= 0 and f_s.open > 0 and Core.done("sigbrk") == 1 and not Core.tap_rival(), "gebrochen %d" % k_s)
		if k_s == 1: var gp_s: float = Core.gold; var pu_s: float = Core.rival.purse; f_s.hp = 0.0; Core.slain(f_s, null); ok(Core.gold >= gp_s + pu_s * 1.5, "Gestohlenes kommt zurueck")
	for r_v in Core.RIVALS: ok(r_v.size() == 7 and Core.WEAK.has(r_v[6]) and Db.t(r_v[5]) != "" and Db.t(r_v[2]) != r_v[2] and Db.t(r_v[3]) != r_v[3] and Db.t(r_v[4]) != r_v[4], "Worte von %s" % r_v[0])
	for f_v in Core.FEATS.size(): Core.tally[Core.FEATS[f_v][2]] = Core.FEATS[f_v][3][0]; ok(Core.feat_ready(f_v) and Core.claim_feat(f_v), "Heldentat %d laesst sich abholen" % f_v)
	Core.rival_in = 1; Core.asleep = true; ok(not Core.rival_due() and Core.rival_in == 1, "nicht waehrend das Spiel zu ist"); Core.asleep = false
	setup(60, 60); Core.runs = 0; Core.ash = 0; Core.record = 60; Core.best = 60; Core.tally.time = 5000.0; Core.tally.erase("fresh"); ok(Core.stalled() == 0.0 and not Core.gate_time(), "alter Spielstand: die Uhr beginnt jetzt")
	Core.tally.time = 5000.0 + Core.STALL + 1; ok(Core.gate_time(), "lange keine neue Ebene: das Tor lohnt sich"); Core.gate(); ok(Core.stalled() == 0.0 and not Core.gate_time(), "nach dem Tor beginnt die Uhr neu")
	setup(20, 20); Core.runs = 0; Core.best = 20; Core.tally.fresh = 0.0; Core.tally.time = 9999.0; ok(not Core.gate_time(), "ohne Asche kein Rat zum Tor")
	setup(130, 130); Core.record = 130; Core.ash = 0; Core.goals = 0; var no_g := Core.GOALS.size() - Core.ADDED.size(); var pk_g = JSON.parse_string(JSON.stringify(Core.pack(), "", false, true)); pk_g.erase("trail"); pk_g.goals = 19.0; pk_g.keys = 0.0; Core.apply(pk_g) # 85 and 100 taken, 125 not yet
	ok(Core.GOALS[Core.goals][0] == 111 and Core.keys == 2 and Core.goal_ready(), "aeltere Spielstaende: neue Meilensteine werden nachgezahlt"); pk_g = JSON.parse_string(JSON.stringify(Core.pack(), "", false, true)); var gl_g := Core.goals; Core.apply(pk_g); ok(Core.goals == gl_g and Core.keys == 2 and no_g > 19, "aber nur einmal")
	# every sound, piece and place the game asks for is there, and every voice has its takes
	var re_t := RegEx.new(); re_t.compile("(?:Snd\\.play|snd)\\(\"([a-z_]+)\"[,)]")
	for f_t in DirAccess.get_files_at("res://src"):
		if f_t.ends_with(".gd"): for m_t in re_t.search_all(FileAccess.get_file_as_string("res://src/" + f_t)): ok(Snd.takes.has(m_t.get_string(1)), "%s: Ton %s fehlt" % [f_t, m_t.get_string(1)])
	for w_t in ["hit", "die", "war"]: for v_t in load("res://src/stage.gd").VOICE.values(): ok(Snd.takes.get("%s_%s" % [v_t, w_t], []).size() >= 3, "Stimme %s_%s" % [v_t, w_t])
	for h_t in 6: for j_t in Core.SKILLS[h_t].size(): ok(Snd.takes.get("skill_%d%d" % [h_t, j_t], []).size() >= 2, "Klang der Faehigkeit %d%d" % [h_t, j_t])
	for n_t in range(1, 141, 10): var g_t := Core.region(n_t); ok(ResourceLoader.exists("res://assets/music/%s.ogg" % g_t.m) and ResourceLoader.exists("res://assets/amb/%s.ogg" % g_t.air), "Musik und Umgebung auf %d" % n_t)
	for n_l in DirAccess.get_files_at("res://assets/music"): # the battle layer is exactly as long as its piece, or the two would drift apart
		if n_l.ends_with("_kampf.ogg"): var w_l: AudioStream = load("res://assets/music/" + n_l); var m_l: AudioStream = load("res://assets/music/" + n_l.replace("_kampf", "")); ok(absf(w_l.get_length() - m_l.get_length()) < 0.0005, "Schichten von %s" % n_l)
	for n_l in range(1, 141, 10): ok(ResourceLoader.exists("res://assets/music/%s_kampf.ogg" % Core.region(n_l).m), "Kampfschicht auf %d" % n_l)
	for n_p in Db.anims: # every picture of every creature lies inside its sheet
		var z_p: Vector2 = Db.tex(n_p).get_size(); var far_p := 0
		for k_p in Db.anims[n_p]: for F_p in Db.anims[n_p][k_p].f: for r_p in F_p: far_p += int(r_p[0] < 0 or r_p[1] < 0 or r_p[0] + r_p[2] > z_p.x or r_p[1] + r_p[3] > z_p.y)
		ok(far_p == 0, "%d Bilder von %s liegen ausserhalb" % [far_p, n_p])
	var re_p := RegEx.new(); re_p.compile("\"((?:sp|por|nav|o)_[a-z0-9_]+)\"") # and every sign the interface names is on its sheet
	for f_p in DirAccess.get_files_at("res://src"): if f_p.ends_with(".gd"): for m_p in re_p.search_all(FileAccess.get_file_as_string("res://src/" + f_p)): if not m_p.get_string(1).ends_with("_"): ok(Ui.sheet.has(m_p.get_string(1)), "%s: Bild %s fehlt" % [f_p, m_p.get_string(1)])
	for h_p in 6: ok(Ui.sheet.has("o_face_" + Hud.FACE[h_p]), "Gesicht %d" % h_p); for j_p in 3: ok(Ui.sheet.has("o_sp_" + Core.SKILLS[h_p][j_p][7]), "Zeichen der Faehigkeit %d%d" % [h_p, j_p])
	var was_o := Core.opts.duplicate(); var d_o: Dictionary = JSON.parse_string(JSON.stringify(Core.pack())); d_o.opts = {sfx = 0.3, music = 0.0, shake = true, numbers = false, fps = 87.0, eco = true} # settings from before there were so many
	ok(Core.sound(d_o), "alte Einstellungen gelten"); Core.opts = Core.PLAIN.duplicate(); Core.apply(d_o)
	ok(is_equal_approx(float(Core.opts.shake), 1.0) and Core.opts.fps == 60 and Core.opts.eco == true and Core.opts.numbers == false and Core.opts.sfx == 0.3 and Core.opts.all == 1.0 and Core.opts.hints == true, "alte Einstellungen uebernommen: %s" % Core.opts)
	d_o.opts = {shake = 0.5, all = 0.35, fps = 120.0}; Core.apply(d_o); ok(Core.opts.shake == 0.5 and Core.opts.all == 0.35 and Core.opts.fps == 120, "neue Einstellungen uebernommen")
	var K_o: Array = Desk.PARTS.reduce(func(a, b): return a + b[2], []); ok(K_o.all(func(k): return Core.PLAIN.has(k)) and Core.PLAIN.keys().all(func(k): return k in K_o or k == "push"), "jede Einstellung hat ihren Platz")
	var un_o := Core.reset_opts(K_o); ok(un_o.shake == 0.5 and un_o.sfx == 0.3 and K_o.all(func(k): return Core.opts[k] == Core.PLAIN[k]), "alles zurueckgesetzt, und man weiss, was war"); Core.opts = was_o
	for h_l in 6: for j_l in 3: # what the page says a skill leaves behind is what the fight leaves behind
		setup(30, 40, [h_l]); Core.team[0].up = true; for f_l in Core.foes: f_l.max = 1e15; f_l.hp = 1e15; f_l.burn = 0.0; f_l.froz = 0.0; f_l.slow = 0.0; f_l.shock = 0.0; f_l.tox = 0.0
		Core.cast(Core.team[0], j_l); var on_l := Core.marked(Core.foes[0]); ok(Core.leaves(h_l, j_l) == ([on_l] if on_l != "" else []), "%d/%d hinterlaesst %s" % [h_l, j_l, on_l])
	setup(30, 40, [1, 4]); var P_l := Core.partners(4, 0); ok(P_l.size() == 1 and P_l[0] == ["eis+feuer", "feuer", [1]], "Edda und Yrsa: Dampf"); ok(Core.partners(1, 1).size() == 1, "Entzuenden trifft auf Eis")
	setup(30, 40, [0, 2]); ok(Core.partners(0, 0).is_empty() and Core.partners(2, 0).is_empty(), "Stahl und Licht allein: nichts"); setup(30, 40, [0, 4]); ok(Core.partners(0, 1).is_empty() and Core.partners(4, 1).is_empty() and Core.partners(4, 0).size() == 1, "Stahl trifft auf Eis, der Schildwall nicht")
	ok(Core.REACT.values().all(func(q): return Stage.MEET.has(q[0])) and Stage.MEET.size() == 6, "jede Reaktion hat ihr Bild")
	for d_g in 7: # the gift of each day is what the card shows, and there is one a day
		setup(20, 20); Core.daily = {day = 0, n = d_g}; var sh_g: int = Core.shards; var g_g = Core.take_gift(); var G_g: Array = Core.GIFTS[d_g]
		ok(g_g is Dictionary and g_g.r == G_g[1] if G_g[0] == "item" else g_g == G_g[1] + Core.record / 4 and Core.shards == sh_g + g_g, "Gabe %d" % d_g); ok(Core.take_gift() == null, "nur eine am Tag")
	var T_h: Array = Desk.TOPICS.map(func(q): return q[0]) # the book of help knows every page, and nothing that is not there
	ok(T_h.all(func(k): return Guide.EXPLAIN.has(k)) and Guide.EXPLAIN.keys().all(func(k): return k in T_h or k == "trips-1"), "die Hilfe kennt jede Seite")
	ok(Desk.TOPICS.all(func(q): return not Ui.t("o_sp_" + q[2]) == null) and Core.REACT.size() == 6, "jedes Thema hat ein Bild")
	# an "else" after a line with two "if" belongs to the inner one: such lines hide mistakes
	var str_e := RegEx.create_from_string("\"[^\"]*\""); var two_e := RegEx.create_from_string("^\\t*(if|elif|else)\\b.*[:;]\\s*if\\b[^;]*:")
	for f_e in DirAccess.get_files_at("res://src"): if f_e.ends_with(".gd"):
		var L_e := FileAccess.get_file_as_string("res://src/" + f_e).split("\n")
		for i_e in L_e.size() - 1:
			var n_e := L_e[i_e + 1].lstrip("\t"); if not (n_e.begins_with("else") or n_e.begins_with("elif")) or L_e[i_e].length() - L_e[i_e].lstrip("\t").length() != L_e[i_e + 1].length() - n_e.length() or "func(" in L_e[i_e]: continue
			ok(two_e.search(str_e.sub(L_e[i_e], "", true)) == null, "doppeltes if vor else: %s:%d" % [f_e, i_e + 1])
	# what glints beside the way, and the kinds of place
	var K_p: Array = []; for q in Land.THEMES.values(): for t_p in q: if not t_p.n in K_p: K_p.append(t_p.n)
	for r_p in Land.RARE.values(): if not r_p in K_p: K_p.append(r_p)
	ok(K_p.size() == Core.PLACES.size() and K_p.all(func(k): return Core.PLACES.has(k) and Land.NOUN.has(k) and Pages.VIEW.has(k) and Db.tiles[Pages.VIEW[k][0]].has(str(Pages.VIEW[k][1]))), "jeder Ort steht im Verzeichnis")
	for k_p in Core.PLACES:
		var got_p := []
		for hand_p in [true, false]:
			setup(40, 40); Core.places = {}; Core.stones = {}; Core.favor = 0; Core.find = {k = k_p, n = 40}; var was_p := [Core.gold, Core.shards, Core.lvl[0] * 1e12 + Core.xp[0], Core.favor, Core.stones.values().reduce(func(p, v): return p + v, 0)]
			Core.take_find(hand_p); var now_p := [Core.gold, Core.shards, Core.lvl[0] * 1e12 + Core.xp[0], Core.favor, Core.stones.values().reduce(func(p, v): return p + v, 0)]
			var i_p: int = ["gold", "shards", "xp", "favor", "stone"].find(Core.PLACES[k_p]); got_p.append(now_p[i_p] - was_p[i_p]); ok(Core.find.is_empty() and Core.places[k_p] == 1 and Core.place_rank(k_p) == 1 and is_equal_approx(Core.lore(), Core.LORE), "Fund gezaehlt: %s" % k_p)
		ok(got_p[0] > 0 and got_p[1] <= got_p[0] * 0.67 + (1 if Core.PLACES[k_p] == "stone" else 0), "Fund %s: von Hand mehr %s" % [k_p, got_p])
	var before_p: int = Core.places.values()[0]; Core.take_find(true); ok(Core.places.values()[0] == before_p, "ohne Fund kein Lohn"); Core.places = {gruft = 20, hain = 5, eis = 4}; ok(is_equal_approx(Core.lore(), Core.LORE * 6), "Raenge zaehlen zusammen")
	ok(not Core.visit("hain") and Core.visit("nest") and not Core.visit("arena") and Core.places.nest == 0, "entdeckt wird nur einmal")
	var P_p: Dictionary = Core.read(JSON.stringify(Core.pack(), "", false, true)); ok(not P_p.is_empty() and P_p.places.gruft == 20.0, "Orte im Spielstand"); P_p.places = {unsinn = 3.0}; ok(not Core.sound(P_p), "unbekannter Ort wird abgelehnt"); P_p.erase("places"); ok(Core.sound(P_p), "alter Spielstand ohne Orte")
	setup(44, 44); Core.wave = 0; Core.new_wave(); ok(Core.embers, "ein Feuer je Ebene"); var hp_s: Array = Core.foes.map(func(f): return f.hp); ok(Core.spill() and not Core.spill(), "nur einmal umstossen")
	ok(range(hp_s.size()).all(func(i): return Core.foes[i].hp < hp_s[i] and Core.foes[i].hp >= 0 or Core.foes[i].ward > 0), "das Feuer trifft alle"); Core.wave = 1; Core.new_wave(); ok(not Core.embers, "erst auf der naechsten Ebene wieder")
	var rare_n := 0; for i in 400: var l_s := Land.new("dungeon", 5); var P_s := l_s.part(i); rare_n += int(P_s.has("rare"))
	ok(rare_n > 12 and rare_n < 50, "Wahrzeichen bleiben selten: %d" % rare_n); for set_s in Land.RARE: for i in 60: var P_s := Land.new(set_s, 9).part(i); if P_s.has("rare"): ok(P_s.things.all(func(q): return q.size() == 4) and Land.NOUN.has(P_s.n), "Wahrzeichen %s" % set_s)
	var n_p := 0; setup(44, 44); for i in 4000: Core.find = {}; Core.wave = 0; Core.new_wave(); n_p += int(not Core.find.is_empty())
	ok(n_p > 160 and n_p < 330, "Funde bleiben selten: %d" % n_p); Core.find = {}
	print("REGELN ok" if bad == 0 else "REGELN %d Fehler" % bad); get_tree().quit(bad)
