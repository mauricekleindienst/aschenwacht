class_name Journey extends RefCounted
## The crossroads: six places as pictures, and under each what waits there right now.
const PLACES := [["Unterwegs", 0], ["Erfolge", 0], ["Die lange Nacht", Core.NIGHT_AT], ["Halle der Wächter", Core.HALL_AT], ["Labyrinth", Core.LAB_AT], ["Karten", Core.MAP_AT]]
const SPOT := [0, 1, 4, 3, 2, 5] # where each place lies on the page: in the order in which they open
const GAP := 10.0
var h: Hud

func _init(hud: Hud) -> void:
	h = hud

func open(i: int) -> bool:
	return Core.record >= PLACES[i][1]
func ready_feats() -> int:
	return range(Core.FEATS.size()).filter(Core.feat_ready).size()
func waits(i: int) -> bool: # something can be fetched or begun there
	match i:
		0: return Core.tasks.any(func(q): return q.have >= q.n) or Core.trips.any(func(q): return Core.trip_left(q) <= 0) or idle()
		1: return ready_feats() > 0
		2: return h.night_waits()
		3: return h.hall_open() or h.trial.waits()
		4: return h.can_rise()
		5: return h.maps_wait()
	return false
func idle() -> bool:
	return h.free_heroes().size() > 0 and Core.trips.size() < Core.trip_slots()

## One line: the best news of the place.
func news(i: int) -> String:
	if not open(i): return Db.t("Öffnet auf Ebene %d") % PLACES[i][1]
	match i:
		0:
			for q in Core.trips: if Core.trip_left(q) <= 0: return Db.t("%s ist zurück") % Core.HEROES[q.h].n
			var n := Core.tasks.filter(func(q): return q.have >= q.n).size()
			if n > 0: return Db.t("%d Aufträge erfüllt") % n if n > 1 else Db.t("Ein Auftrag erfüllt")
			if idle(): return Db.t("Der Weg ist frei")
			if Core.trips: return Db.t("%s: noch %s") % [Core.HEROES[Core.trips[0].h].n, h.clock(Core.trips.map(Core.trip_left).min())] if Core.trips.size() == 1 else Db.t("Zwei unterwegs, noch %s") % h.clock(Core.trips.map(Core.trip_left).min())
			return Db.t("Alle Helden kämpfen")
		1: var n := ready_feats(); return Db.t("%d zum Abholen") % n if n else Db.t("%d von 100 erreicht") % Core.feats.values().reduce(func(a, b): return a + b, 0)
		2:
			if Core.night: return Db.t("Stunde %d") % Core.night.h
			var n := Core.torches_left(); return Db.t("Morgen wieder") if n < 1 else (Db.t("Eine Fackel liegt bereit") if n == 1 else Db.t("%d Fackeln liegen bereit") % n)
		3:
			if Core.trial: return Db.t("Prüfung, %d von 10") % (Core.trial.n + 1)
			if Core.record >= Core.TRIAL_AT and Core.prizes_due() > 0: return Db.t("Preise der Prüfung")
			if h.trial.waits(): return Db.t("Eine neue Wochenprüfung")
			var n := Core.seals_left(); return Db.t("Morgen wieder") if n < 1 else (Db.t("Ein Siegel übrig") if n == 1 else Db.t("%d Siegel übrig") % n)
		4: return Db.t("Eure Helden können aufsteigen") if h.can_rise() else (Db.t("Kein Schlüssel") if Core.keys < 1 else (Db.t("Ein Schlüssel") if Core.keys == 1 else Db.t("%d Schlüssel") % Core.keys))
		5: return Db.t("Atlaspunkte frei") if Core.atlas_points() > 0 else (Db.t("Keine Karte") if Core.maps.is_empty() else (Db.t("Eine Karte") if Core.maps.size() == 1 else Db.t("%d Karten") % Core.maps.size()))
	return ""

func hub() -> void:
	var w := (h.room.x - 36 - GAP) / 2; var tall := 196.0
	var R := SPOT.map(func(i): return Rect2(18 + (w + GAP) * (i % 2), h.y0 + 16 + (tall + GAP) * (i / 2), w, tall)); var P := R.map(func(r): return Rect2(r.position + Vector2(5, 5), Vector2(w - 10, tall - 72)))
	var hot := range(6).map(func(i): return open(i) and waits(i)) # layer by layer: the same kind of thing in a row costs a single call
	for i in 6: h.dip(R[i]); h.box(R[i], 0.62 if hot[i] else 0.4); h.lay(h.lay_o, h.lay_z)
	for i in 6: h.dip(R[i]); picture(i, P[i], open(i)); h.lay(h.lay_o, h.lay_z)
	for i in 6: h.dip(R[i]); h.draw_texture_rect(dusk(), Rect2(P[i].position + Vector2(0, P[i].size.y - 34), Vector2(P[i].size.x, 34)), false); h.lay(h.lay_o, h.lay_z)
	for i in 6:
		var r: Rect2 = R[i]; var on := open(i); h.dip(r)
		if not on: Ui.fill(h, P[i], Color(0.03, 0.025, 0.05, 0.62)); padlock(P[i].get_center())
		h.label(Vector2(r.position.x + 16, r.end.y - 38), PLACES[i][0], 24, Color("fff0d0") if on else Hud.DIM, Db.font_title, 0, w - 30)
		h.label(Vector2(r.position.x + 16, r.end.y - 13), news(i), 19, Hud.GOLD if hot[i] else (Hud.INK if on else Hud.DIM), Db.font_text, 0, w - 30); h.lay(h.lay_o, h.lay_z)
		if hot[i]: h.dot(Vector2(r.end.x - 18, r.position.y + 18))
		h.area(r, func(): h.road = i); h.mark("road%d" % i, r)
static var veil: GradientTexture2D
static func dusk() -> GradientTexture2D:
	if not veil: var g := Gradient.new(); g.colors = PackedColorArray([Color(0.05, 0.045, 0.06, 0), Color(0.05, 0.045, 0.06, 0.9)]); veil = GradientTexture2D.new(); veil.gradient = g; veil.width = 4; veil.height = 34; veil.fill_from = Vector2.ZERO; veil.fill_to = Vector2(0, 1)
	return veil

## Above each place: the way back and its name.
func head() -> void:
	var r := Rect2(18, h.y0 + 14, h.room.x - 36, 50); Ui.skin(h, "trough", r); var b := Rect2(r.position, Vector2(150, 50)); var c := Vector2(b.position.x + 22, b.get_center().y)
	h.draw_polyline([c + Vector2(5, -9), c + Vector2(-4, 0), c + Vector2(5, 9)], Hud.GOLD, 3, true); h.label(c + Vector2(16, 8), "Reisen", 21, Hud.INK, Db.font_text)
	if h.road == 1 or h.road == 3 and Core.record >= Core.HALL_AT: # two halves of one place
		var hall: bool = h.road == 3
		var w := (r.size.x - 170) / 2
		for i in 2:
			var q := Rect2(r.position.x + 160 + w * i, r.position.y, w, 50); var on: bool = i == int(h.trials if hall else h.lands); if on: h.mark_tab(q)
			h.label(q.get_center() + Vector2(0, 8), (["Relikte", "Wochenprüfung"] if hall else ["Erfolge", "Orte"])[i], 22, Color("fff0d0") if on else Hud.DIM, Db.font_title, 1, w - 30); h.mark("half%d" % i, q)
			if not on and ((h.trial.waits() if i else h.hall_open()) if hall else i == 0 and ready_feats() > 0): h.dot(Vector2(q.end.x - 14, q.position.y + 14))
			h.area(q, func():
				if hall: h.trials = i == 1
				else: h.lands = i == 1)
	else: h.label(Vector2(r.get_center().x, r.get_center().y + 9), PLACES[h.road][0], 26, Color("fff0d0"), Db.font_title, 1, r.size.x - 320)
	if range(6).any(func(i): return i != h.road and open(i) and waits(i)): h.dot(Vector2(b.end.x - 28, r.position.y + 15))
	h.area(b.grow_individual(0, 6, 10, 6), func(): h.road = -1)
	for i in 6: h.mark("road%d" % i, b)

func padlock(c: Vector2) -> void:
	Ui.spot(h, c, 27, Color(0, 0, 0, 0.55)); var k := Color("9a94a8"); h.draw_arc(c + Vector2(0, -4), 8, PI, TAU, 14, k, 3.5, true); Ui.fill(h, Rect2(c + Vector2(-12, -4), Vector2(24, 17)), k); Ui.spot(h, c + Vector2(0, 4), 3, Color("1a1920"))

func picture(i: int, p: Rect2, on: bool) -> void:
	var m := p.get_center()
	match i:
		0:
			var L: Array = Core.trips.map(func(q): return q.h) if Core.trips else h.free_heroes().slice(0, 1); var go: bool = Core.trips.any(func(q): return Core.trip_left(q) > 0)
			h.road_book.land(p, Core.trips[0].k if Core.trips else 0, h.t * 26 if go else 200.0)
			for j in L.size(): h.road_book.figure(L[j], Vector2(m.x - 30 + j * 70, p.end.y - 14), 1.5, "run" if go else "stance", 5, h.t * 0.8 + j * 0.3)
		1:
			h.pages.shine(m, Vector2(p.size.x, 170), Color(1, 0.6, 0.25, 0.4)); var L: Array = range(Core.FEATS.size()); L.sort_custom(func(a, b): return near(a) > near(b))
			for j in [3, 4, 1, 2, 0]:
				var F: Array = Core.FEATS[L[j]]; var g: int = Core.feats.get(F[2], 0); var side: int = (j + 1) / 2 * (1 if j % 2 else -1); var ready := Core.feat_ready(L[j])
				h.pages.medal(m + Vector2(side * 61, absi(side) * 7), 35.0 - absi(side) * 7, "sp_" + Pages.FEAT_PIC[F[2]], true, Hud.GOLD if ready else Pages.RIM[mini(5, g + 1)], minf(1, near(L[j])))
		2: h.night.dusk(p); h.night.fire(Vector2(m.x, p.end.y - 14), Core.party)
		3:
			h.pages.shine(m + Vector2(0, 20), Vector2(p.size.x, 160), Color(1, 0.5, 0.22, 0.45))
			for q in [[1, -106, 74], [6, 106, 74], [4, -54, 92], [2, 56, 92], [3, 0, 112]]: h.beast(Core.BIOMES[q[0]].boss, Vector2(m.x + q[1], p.end.y - 6 - absf(q[1]) * 0.1), q[2], 1.3)
		4:
			h.pages.shine(m, Vector2(p.size.x, 170), Color(0.5, 0.65, 1, 0.35)); var P := PackedVector2Array(); for j in 5: P.append(m + Vector2((j - 2) * 62, 20 if j % 2 else -14))
			h.draw_polyline(P, Color("5a5468"), 5, true); for j in 5: h.pages.medal(P[j], 23 if j != 2 else 31, "sp_" + ["guard", "wall_n", "whirl", "wall_n", "guard"][j], true, Pages.RIM[4] if j == 2 else Pages.RIM[2])
		5:
			h.draw_texture_rect(Ui.t("parchment"), p, false, Color(0.66, 0.57, 0.46)); var P := PackedVector2Array(); var q := p.grow_individual(-26, -20, -26, -26)
			for a in Trek.PLACES: P.append(q.position + Vector2(a[2], a[3]) * q.size)
			h.draw_polyline(P, Color("3a2618", 0.7), 3, true)
			for j in P.size(): var won: bool = Core.atlas[j] > 0 if on else false; Ui.spot(h, P[j], 9.5, Color("2a1a10")); Ui.spot(h, P[j], 6.4, Hud.GOLD if won else Core.BIOMES[Trek.PLACES[j][1]].torch.darkened(0.3))
func near(i: int) -> float: # how close the next aim of a feat is, 1 and more = it can be fetched
	var g: int = Core.feats.get(Core.FEATS[i][2], 0); return 0.0 if g > 4 else float(Core.done(Core.FEATS[i][2])) / Core.FEATS[i][3][g]
