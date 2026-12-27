class_name Pages extends RefCounted
## The quiet pages: feats, kinds of foes, hall of guardians, gate of ash, collection. Pictures to touch first, words below.
const FEAT_PIC := {kill = "stahl", boss = "fire_k", record = "rift", react = "nova", brk = "storm", skill = "t0", up = "fireball", salvage = "quake", legend = "bounty", trip = "jagd_n", task = "codex", gate = "whirl", maze = "wall_n", trek = "lance", lord = "echo", craft = "frost_k", hour = "fire_n", rune = "orb", duel = "slash", meet = "jagd_k"}
const BOON_PIC := {kraft = "stahl_n", herz = "wall_k", gold = "bounty", xp = "codex", fund = "guard", gut = "jagd_k", pfad = "rift", nacht = "blitz_k"}
const LEG_PIC := {keil = "lance", rache = "fire_k", quell = "wall_k", echo = "blitz_n", thorns = "quake", leech = "stahl", phoenix = "cry", giant = "slash", swift = "jagd_n", chill = "nova", greed = "bounty"}
const RIM := [Color("5c5868"), Color("b8763e"), Color("c8ccd8"), Color("ffca52"), Color("ff8a3a"), Color("d07aff")] # by rank
var h: Hud
var feat := 0
var kind := 0
var foe := 0
var leg := "echo"
var since := -9.0 # when the choice last changed
var home := Vector2.ZERO

func _init(hud: Hud) -> void:
	h = hud

## A soft light, wide and flat or round.
func shine(c: Vector2, s: Vector2, col: Color) -> void:
	h.draw_texture_rect(Ui.t("light"), Rect2(c - s / 2, s), false, col)

## A round picture in a metal rim; `v` fills the rim from below like a clock, below 0 the rim is whole.
func medal(c: Vector2, r: float, pic: String, on: bool, rim: Color, v := -1.0) -> void:
	Ui.spot(h, c + Vector2(0, 4), r + 6, Color(0, 0, 0, 0.5)); Ui.spot(h, c, r + 5, Color("1a1820"))
	if pic: Ui.disc(h, c, r - 1, pic, Color.WHITE if on else Color(0.34, 0.33, 0.4))
	Ui.rim(h, c, r + 2, rim if v >= 1 else (rim.darkened(0.62) if v >= 0 else rim.darkened(0.15)), 0.28 if on else 0.1)
	if v > 0 and v < 1: h.draw_arc(c, r + 2, PI / 2, PI / 2 + TAU * v, 48, rim, 5, true)

func chosen(c: Vector2, r: float) -> void: # what the words below talk about
	var k := maxf(0, 1 - (h.t - since) / 0.25); h.draw_arc(c, r + 9 + 16 * k * k, 0, TAU, 48, Color(1, 0.93, 0.78, 0.9), 2.5, true)

func pips(c: Vector2, r: float, n: int, of := 5) -> void: # ranks, hanging from the rim
	for k in of: var p := c + Vector2.from_angle(PI / 2 + (of - 1) * 0.17 - k * 0.34) * (r + 3); Ui.spot(h, p, 7, Color("0e0c12")); Ui.spot(h, p, 4.8, Hud.GOLD if k < n else Color("4a4656"))

## The words about a new choice slide in; `still()` puts the paper straight again.
func glide(from := 34.0) -> void:
	home = h.lay_o; var k := maxf(0, 1 - (h.t - since) / 0.22); h.lay(home + Vector2(from * k * k * k, 0) * h.lay_z, h.lay_z)
func still() -> void:
	h.lay(home, h.lay_z)

# --- places ------------------------------------------------------------------------------------
var place := "gruft"
const VIEW := {gruft = ["dungeon", 134], saeulen = ["dungeon", 129], bibliothek = ["dungeon", 164], kerker = ["dungeon", 182], ritual = ["dungeon", 197], einsturz = ["dungeon", 122], wachstube = ["dungeon", 146], schatz = ["dungeon", 288], stollen = ["cave", 130],
	pilze = ["cave", 132], nest = ["cave", 150], tropfstein = ["cave", 147], friedhof = ["grassland", 142], hain = ["grassland", 252], felsen = ["grassland", 133], ruine = ["grassland", 296], rastplatz = ["grassland", 103], eis = ["snowplains", 134],
	thron = ["dungeon", 133], kristall = ["cave", 148], steinkreis = ["grassland", 134]}
const HIDES := {gold = "Hier liegt Gold verborgen.", xp = "Hier wartet altes Wissen: Erfahrung für alle.", shards = "Hier liegen Splitter verborgen.", stone = "Hier findet ihr Steine.", favor = "Hier findet ihr Gunst: +20% Schaden für eine Weile."}
const WHERE := {dungeon = "Irgendwo in den Hallen", cave = "Irgendwo in den Höhlen", grassland = "Irgendwo unter freiem Himmel", snowplains = "Irgendwo im Schnee"}
func lands() -> void: # every kind of place, seen or not
	var K := Core.PLACES.keys(); var w := (h.room.x - 36) / 7; var rise := 129.0; var y := h.y0 + 72
	for i in K.size():
		var k: String = K[i]; var on: bool = Core.places.has(k); var n: int = Core.places.get(k, 0); var g := Core.place_rank(k); var c := Vector2(18 + w * (i % 7 + 0.5), y + 50 + rise * (i / 7)); var r := Rect2(c - Vector2(w / 2, 54), Vector2(w, rise)).grow(-2)
		h.dip(r); medal(c, 38, "", on, RIM[[0, 1, 2, 4][g]] if on else RIM[0], 1.0 if g == 3 or g == 0 else float(n) / Core.PLACE_RANK[g]); var V: Array = VIEW[k]; var a: Array = Db.tiles[V[0]][str(V[1])]; var f := minf(1.7, minf(58.0 / a[2], 58.0 / a[3])); var z := Vector2(a[2], a[3]) * f
		h.draw_texture_rect_region(Db.tex("tiles_" + V[0]), Rect2(c - z / 2, z), Rect2(a[0], a[1], a[2], a[3]), Color(1.5, 1.45, 1.4) if on else Color(0.1, 0.1, 0.13))
		if not on: h.label(c + Vector2(0, 11), "?", 32, Hud.DIM, Db.font_title, 1)
		if k == place: chosen(c, 38)
		for j in 3: var m := c + Vector2((j - 1) * 17, 54); Ui.spot(h, m, 6, Color("0e0c12")); Ui.spot(h, m, 4, Hud.GOLD if j < g else Color("4a4654"))
		h.lay(h.lay_o, h.lay_z); h.area(r, func(): turn(); place = k)
	var b := Rect2(18, y + 392, h.room.x - 36, 152); h.box(b, 0.5); glide(); var x := b.position.x + 20; var wide := b.size.x - 40; var on: bool = Core.places.has(place); var n: int = Core.places.get(place, 0); var g := Core.place_rank(place)
	h.label(Vector2(x, b.position.y + 36), (Db.t(Land.NOUN[place][0]) + "  ·  " + Db.t(Land.NOUN[place][1])) if on else "Noch nicht entdeckt", 25, Hud.GOLD if on else Hud.DIM, Db.font_title, 0, wide - 150)
	h.label(Vector2(x + wide, b.position.y + 36), "%d / %d" % [n, Core.PLACE_RANK[mini(g, 2)]], 21, Hud.GOOD if g == 3 else Hud.INK, Db.font_text, 2)
	h.label(Vector2(x, b.position.y + 68), ("Selten, und jeder Fund ist hier dreimal so viel wert." if place in Core.RARE else HIDES[Core.PLACES[place]]) if on else WHERE[VIEW[place][0]], 21, Hud.INK, Db.font_text, 0, wide); Ui.meter(h, Rect2(x, b.position.y + 82, wide, 12), minf(1, float(n) / Core.PLACE_RANK[mini(g, 2)]), Hud.GOLD); still()
	h.label(Vector2(b.position.x + 20, b.position.y + 130), Db.t("Je Rang +%s%% Gold und Erfahrung. Zusammen +%s%%.") % [str(Core.LORE * 100), str(snappedf(Core.lore() * 100, 0.1))], 20, Hud.DIM, Db.font_text, 0, b.size.x - 40)

# --- feats -------------------------------------------------------------------------------------
func feats() -> void:
	var y := h.y0 + 76; var w := (h.room.x - 36) / 5; var all := 0; var ash := 0; var rise := 100.0 # five in a row; the name stands below, for the chosen one
	for i in Core.FEATS.size():
		var F: Array = Core.FEATS[i]; var g: int = Core.feats.get(F[2], 0); var c := Vector2(18 + w * (i % 5 + 0.5), y + 42 + rise * (i / 5)); var ready := Core.feat_ready(i); var r := Rect2(c - Vector2(w / 2, 48), Vector2(w, rise)).grow(-1)
		if ready: var q := Core.feat_gift(i); all += q[0]; ash += q[1]; shine(c, Vector2(150, 150) * (1 + 0.08 * sin(h.t * 4 + i)), Color(1, 0.62, 0.2, 0.75))
		h.dip(r); medal(c, 34, "sp_" + FEAT_PIC[F[2]], ready or g > 0 or Core.done(F[2]) > 0, Hud.GOLD if ready else RIM[mini(5, g + 1)], 1.0 if ready or g == 5 else float(Core.done(F[2])) / F[3][g])
		if i == feat: chosen(c, 34)
		pips(c, 34, g); h.lay(h.lay_o, h.lay_z)
		h.area(r, func(): turn(); feat = i; if Core.claim_feat(i): got(6))
	var F: Array = Core.FEATS[feat]; var g: int = Core.feats.get(F[2], 0); var b := Rect2(18, y + 406, h.room.x - 36, 134); h.box(b, 0.62 if all else 0.4); glide(); var x := b.position.x + 20; var wide := b.size.x - (256 if all else 40)
	h.label(Vector2(x, b.position.y + 34), F[0], 25, Hud.GOLD, Db.font_title, 0, wide); h.label(Vector2(x, b.position.y + 63), F[1], 21, Hud.INK, Db.font_text, 0, wide - 150)
	h.label(Vector2(x + wide, b.position.y + 63), "%s / %s" % [Core.short(Core.done(F[2])), Core.short(F[3][mini(g, 4)])], 21, Hud.GOOD if g == 5 else Hud.INK, Db.font_text, 2)
	Ui.meter(h, Rect2(x, b.position.y + 74, wide, 14), 1.0 if g == 5 else float(Core.done(F[2])) / F[3][g], Hud.GOLD)
	var q := Core.feat_gift(feat); h.label(Vector2(x, b.position.y + 116), "Alles erreicht" if g == 5 else (Db.t("Belohnung: %d Splitter, %d Asche") % [q[0], q[1]] if q[1] else Db.t("Belohnung: %d Splitter") % q[0]), 20, Hud.GOOD if g == 5 else Hud.DIM, Db.font_text, 0, wide)
	still()
	if all: h.button(Rect2(b.end.x - 220, b.position.y + 26, 206, 82), "Alle abholen", true, func():
		var n := 0; for i in Core.FEATS.size(): while Core.claim_feat(i): n += 1
		if n: got(14), Db.t("+%d Splitter") % all)

func turn() -> void:
	since = h.t; Snd.play("tab", -5)

func got(n: int) -> void:
	Snd.play("inventory_gem"); h.cheer(Hud.GOLD, 20 + n); h.juice.send(h.tap_r.get_center(), Vector2(30, h.inset.y + 70), Juice.SHARD, n)

# --- kinds of foes -----------------------------------------------------------------------------
func beasts(y: float) -> void:
	var X := 48.0; var W := h.room.x - 2 * X; var w := W / 3
	for i in 6:
		var B: Array = Core.BEASTS[i]; var n := Core.done("beast_" + B[0]); var k := Core.rank(B[0]); var r := Rect2(X + w * (i % 3), y + 208 * (i / 3), w, 208).grow(-4); h.dip(r); h.box(r, 0.6 if i == kind else 0.4)
		var f := Vector2(r.get_center().x, r.position.y + 128)
		if n: shine(f - Vector2(0, 34), Vector2(230, 170), Color(1, 0.5, 0.2, 0.3)); shine(f, Vector2(150, 40), Color(0, 0, 0, 0.8)); h.beast(B[2], f + Vector2(0, 8), 116, 2.3, h.t if i == kind else 0.0)
		else: h.label(f - Vector2(0, 14), "?", 60, Color("4a4656"), Db.font_title, 1)
		h.label(Vector2(f.x, r.position.y + 162), B[1] if n else "Unbekannt", 21, Color("fff0d0") if n else Hud.DIM, Db.font_title, 1, w - 24); h.lay(h.lay_o, h.lay_z)
		if k: h.label(Vector2(r.end.x - 12, r.position.y + 30), "+%d%%" % (k * 3), 22, Hud.GOLD, Db.font_text, 2)
		for j in 5: Ui.spot(h, Vector2(f.x + (j - 2) * 20, r.position.y + 180), 6, Color("0e0c12")); Ui.spot(h, Vector2(f.x + (j - 2) * 20, r.position.y + 180), 4.5, Hud.GOLD if j < k else Color("4a4656"))
		h.area(r, func(): turn(); kind = i)
	var B: Array = Core.BEASTS[kind]; var n := Core.done("beast_" + B[0]); var k := Core.rank(B[0]); var b := Rect2(X + 4, y + 420, W - 8, 118); h.box(b); glide(); var x := b.position.x + 20
	if n == 0: h.label(b.get_center() + Vector2(0, 8), "Diese Art ist euch noch nicht begegnet.", 21, Hud.DIM, Db.font_text, 1, b.size.x - 40); still(); return
	h.label(Vector2(x, b.position.y + 32), Core.HABITS[B[0]], 21, Hud.INK, Db.font_text, 0, b.size.x - 40)
	Ui.meter(h, Rect2(x, b.position.y + 48, b.size.x - 40, 15), 1.0 if k == 5 else float(n) / Core.RANKS[k], Color("d0502c"))
	h.label(Vector2(x, b.position.y + 95), "Jeder Rang: +3% Schaden gegen diese Art", 20, Hud.DIM, Db.font_text, 0, 440); h.label(Vector2(b.end.x - 20, b.position.y + 95), Core.short(n) + ("" if k == 5 else " / " + Core.short(Core.RANKS[k])), 21, Hud.INK, Db.font_text, 2); still()

# --- what is still closed ----------------------------------------------------------------------
## A look through the keyhole: a picture of what waits, how far it still is, what it is good for.
const FACTS := {hall = [["shield", "Drei Siegel jeden Tag"], ["slash", "Nur Siege kosten ein Siegel"], ["orb", "Reliquien, die immer stärker werden"]],
	night = [["fireball", "Jeden Tag eine Fackel"], ["bounty", "Mit jeder Stunde wächst der Topf"], ["blink", "Geht heim, wann ihr wollt"]],
	maze = [["rift", "Ein Schlüssel öffnet es"], ["quake", "Fallen, Altäre und Truhen"], ["codex", "Zwei Klassen für jeden Helden"]],
	maps = [["meteor", "Steine machen Karten schwerer und reicher"], ["orb", "Vier Fragmente rufen einen Herrscher"], ["map", "Atlaspunkte lenken die Beute"]]}
func locked(title: String, at: int, about: String, what: String) -> void:
	var r := Rect2(18, h.y0 + 80, h.room.x - 36, 218); var mid := r.get_center(); h.box(r, 0.7)
	match what:
		"hall":
			shine(mid + Vector2(0, 40), Vector2(620, 240), Color(1, 0.55, 0.25, 0.4))
			for i in [0, 1, 5, 6, 2, 4, 3]:
				var x: float = (i - 3) * 92.0; h.beast(Core.BIOMES[i].boss, Vector2(mid.x + x, r.end.y - 34 - absf(x) * 0.16), 150 - absf(x) * 0.26, 1.7)
		"night": h.night.sky(r.grow(-6), 0); h.night.fire(Vector2(mid.x, r.end.y - 26), [0, 1, 2, 4])
		"maze":
			shine(mid, Vector2(640, 260), Color(0.5, 0.65, 1, 0.3)); var P := PackedVector2Array()
			for i in 9: P.append(Vector2(r.position.x + 56 + i * (r.size.x - 112) / 8, mid.y + (34 if i % 2 else -30)))
			h.draw_polyline(P, Color("5a5468"), 6, true)
			for i in 9: medal(P[i], 27 if i % 3 < 2 else 36, "sp_" + ["guard", "wall_n", "whirl"][i % 3], i % 3 == 2, RIM[2] if i % 3 < 2 else RIM[4])
		"maps":
			h.draw_texture_rect(Ui.t("parchment"), r.grow(-8), false, Color(0.62, 0.54, 0.44)); var P := PackedVector2Array(); var q := r.grow_individual(-50, -34, -50, -34)
			for p in Trek.PLACES: P.append(q.position + Vector2(p[2], p[3]) * q.size)
			h.draw_polyline(P, Color("3a2618", 0.75), 4, true)
			for i in P.size(): Ui.spot(h, P[i], 13, Color("2a1a10")); Ui.spot(h, P[i], 9, Core.BIOMES[Trek.PLACES[i][1]].torch.darkened(0.15))
		_:
			h.road_book.land(r.grow(-6), 0 if what == "camp" else 2, 0); shine(mid + Vector2(0, 66), Vector2(300, 130), Color(1, 0.6, 0.2, 0.9)); if what == "shop": shine(mid + Vector2(0, 30), Vector2(460, 260), Color(1, 0.75, 0.4, 0.8))
			if what == "camp": for i in 4: h.road_book.figure([0, 1, 2, 4][i], Vector2(mid.x + [-130, -62, 66, 132][i], r.end.y - 26), 1.5, "stance", [5, 5, 6, 6][i], h.t)
			if what == "camp":
				var f := Vector2(mid.x + 2, r.end.y - 26); for s in [-1, 1]: h.draw_line(f + Vector2(-20 * s, 3), f + Vector2(18 * s, -7), Color("4a2c18"), 7, true)
				for i in 3: var k: float = 1 - i * 0.3; var u := sin(h.t * (7 + i * 2) + i) * 4 * k; h.draw_colored_polygon(PackedVector2Array([f + Vector2(-15 * k, -4), f + Vector2(-13 * k, -20 * k), f + Vector2(u, -58 * k + u), f + Vector2(12 * k, -22 * k), f + Vector2(15 * k, -4)]), [Color("e8541c"), Color("ff9a30"), Color("ffe48a")][i])
			else: h.beast("goblin_runner", Vector2(mid.x, r.end.y - 24), 130, 2.0)
	var fr := r.grow(-2); h.draw_polygon([fr.position, Vector2(fr.end.x, fr.position.y), fr.end, Vector2(fr.position.x, fr.end.y)], [Color(0.03, 0.02, 0.05, 0.25), Color(0.03, 0.02, 0.05, 0.25), Color(0.03, 0.02, 0.05, 0.45), Color(0.03, 0.02, 0.05, 0.45)])
	h.label(Vector2(mid.x, r.end.y + 48), title, 34, Color("fff0d0"), Db.font_title, 1)
	Ui.meter(h, Rect2(mid.x - 170, r.end.y + 68, 340, 16), float(Core.record) / at, Hud.GOLD); h.label(Vector2(mid.x, r.end.y + 114), Db.t("Öffnet sich auf Ebene %d. Ihr wart schon auf %d.") % [at, Core.record], 21, Hud.GOLD, Db.font_text, 1, h.room.x - 60)
	h.draw_multiline_string(Db.font_text, Vector2(60, r.end.y + 154), about, HORIZONTAL_ALIGNMENT_CENTER, h.room.x - 120, 23, 4, Hud.INK)
	var F: Array = FACTS.get(what, []); var w := (h.room.x - 36) / 3
	for i in F.size(): # what to look forward to
		var q := Rect2(18 + w * i, r.end.y + 206, w, 112).grow(-4); h.box(q, 0.5); var m := Vector2(q.get_center().x, q.position.y + 30); medal(m, 21, "sp_" + F[i][0], true, RIM[2])
		h.draw_multiline_string(Db.font_text, Vector2(q.position.x + 8, q.position.y + 72), Db.t(F[i][1]), HORIZONTAL_ALIGNMENT_CENTER, w - 24, 19, 2, Hud.INK)

# --- hall of the guardians ---------------------------------------------------------------------
func hall() -> void:
	if Core.record < Core.HALL_AT:
		locked("Halle der Wächter", Core.HALL_AT, Db.t("Fordert besiegte Wächter erneut heraus. Jeder Sieg bringt Kraft, die für immer bleibt."), "hall"); return
	var y := h.y0 + 76; var w := (h.room.x - 36) / 7; var left := Core.seals_left()
	for b in 7:
		var r := Rect2(18 + w * b, y, w, 112).grow(-3); var open := Core.beaten(b); h.dip(r); Ui.skin(h, "slot4" if b == foe else "slot0", r)
		if open: h.beast(Core.BIOMES[b].boss, Vector2(r.get_center().x, r.end.y - 28), 66); h.label(Vector2(r.get_center().x, r.end.y - 9), "+%d%%" % roundi(Core.relic(b) * 100), 19, Hud.GOLD if Core.relics[b] else Hud.DIM, Db.font_text, 1)
		else: h.label(Vector2(r.get_center().x, r.get_center().y + 10), str(10 * (b + 1)), 28, Color("5a5666"), Db.font_title, 1)
		h.lay(h.lay_o, h.lay_z); h.area(r, func(): turn(); foe = b)
		if open and left > 0 and not Core.duel and Core.duel_floor(b, Core.relics[b] + 1) <= Core.best: h.dot(r.position + Vector2(r.size.x - 10, 10))
	var R: Array = Core.RELICS[foe]; var n: int = Core.relics[foe]; var q := Rect2(18, y + 120, h.room.x - 36, 420); h.box(q); h.mark("hall", q); var at := Vector2(q.position.x + 168, q.position.y + 290); var col: Color = Core.BIOMES[foe].torch
	shine(at - Vector2(0, 110), Vector2(400, 400), Color(col, 0.5)); shine(at + Vector2(0, 4), Vector2(290, 74), Color(0, 0, 0, 0.9))
	if not Core.beaten(foe): h.label(at - Vector2(0, 70), "?", 120, Color("4a4656"), Db.font_title, 1); h.para(Vector2(q.position.x + 340, q.position.y + 150), q.size.x - 370, Db.t("Wartet auf Ebene %d") % (10 * (foe + 1)), 25, Hud.DIM); return
	glide(-60); h.beast(Core.BIOMES[foe].boss, at + Vector2(0, 14), 250, 2.4, h.t - since + 1.3); still(); glide()
	var x := q.position.x + 340; var wide := q.end.x - x - 20; var deep := Core.duel_floor(foe, n + 1); var hard := Hud.GOOD if deep <= Core.best else (Color("ffb07a") if deep <= Core.best + 10 else Color("ff7a5a"))
	h.label(Vector2(x, q.position.y + 50), Core.BIOMES[foe].bn, 34, Color("fff0d0"), Db.font_title, 0, wide); h.label(Vector2(x, q.position.y + 82), Db.t("Rang %d, wie Ebene %d") % [n + 1, deep], 22, hard, Db.font_text, 0, wide)
	h.label(Vector2(x, q.position.y + 138), R[0], 25, Hud.GOLD, Db.font_title, 0, wide); h.label(Vector2(x, q.position.y + 170), Db.t("Jetzt: +%d%% %s") % [roundi(Core.relic(foe) * 100), Db.t(R[1])], 22, Hud.INK, Db.font_text, 0, wide)
	h.label(Vector2(x, q.position.y + 200), Db.t("Nach dem Sieg: +%d%%") % roundi(Core.relic(foe) * 100 + R[2] * 100), 22, Hud.GOOD, Db.font_text, 0, wide); h.label(Vector2(x, q.position.y + 230), "Bleibt für immer", 20, Hud.DIM, Db.font_text, 0, wide)
	still(); h.label(Vector2(x, q.position.y + 278), "Siegel", 21, Hud.DIM)
	for i in Core.SEALS * 2: var c := Vector2(x + 96 + i * 34, q.position.y + 271); Ui.spot(h, c, 13, Color("0e0c12")); Ui.spot(h, c, 11, Color("e04a2a") if i < left else Color("2c2934")); if i < left: h.draw_circle(c, 6, Color("ff9a6a"), false, 2, true)
	var br := Rect2(q.position.x + 20, q.end.y - 92, q.size.x - 40, 74)
	if Core.duel: h.label(br.get_center() + Vector2(0, 8), "Kampf läuft", 24, Hud.GOLD, Db.font_title, 1)
	else: h.button(br, "Fordern", left > 0, func():
		if Core.seals_left() < 1: h.note("Morgen gibt es neue Siegel.")
		elif Core.challenge(foe): Snd.play("warcry"), "Kostet ein Siegel" if left > 0 else "Morgen gibt es neue Siegel")

# --- the gate of ash ---------------------------------------------------------------------------
func ash() -> void:
	var W := h.room.x; var g := Core.reward(); var top := Rect2(18, h.y0 + 14, W - 36, 190); h.box(top); var c := Vector2(110, h.y0 + 112)
	if g > 0: shine(c, Vector2(230, 230) * (1 + 0.05 * sin(h.t * 2.4)), Color(1, 0.4, 0.12, 0.8))
	medal(c, 66, "sp_whirl", g > 0, Color("ff8a3a") if g else RIM[0])
	h.label(Vector2(210, h.y0 + 52), "Aschetor", 30, Color("fff0d0"), Db.font_title); h.label(Vector2(W - 36, h.y0 + 50), Db.t("Asche: %s") % Core.short(Core.ash), 24, Color("ffb07a"), Db.font_text, 2)
	h.para(Vector2(210, h.y0 + 80), W - 246, "Beginne von vorn und werde mit Asche für immer stärker. Ausrüstung kühlt ab.", 20, Hud.DIM, 2)
	h.button(Rect2(208, h.y0 + 122, W - 244, 72), "Durch das Tor gehen", g > 0, func(): if Core.reward() > 0: h.over = {k = "gate"}, Db.t("+%s Asche") % Core.short(g) if g else "ab Ebene 30 in diesem Durchgang")
	var i := 0; var w := (W - 36) / 2
	for k in Core.BOONS:
		var P: Array = Core.BOONS[k]; var r := Rect2(18 + w * (i % 2), h.y0 + 210 + 95 * (i / 2), w, 95).grow(-4); i += 1; h.dip(r); var n := Core.boon(k)
		var full: bool = n >= P[4]; var can: bool = not full and Core.ash >= Core.boon_cost(k); h.box(r, 0.62 if can else 0.42); var m := r.position + Vector2(47, 43)
		if can: shine(m, Vector2(120, 120), Color(1, 0.5, 0.2, 0.5))
		medal(m, 30, "sp_" + BOON_PIC[k], can or n > 0, Color("ff8a3a") if can else RIM[3 if full else 0]); Ui.spot(h, m + Vector2(24, 24), 14, Color("0e0c12")); h.label(m + Vector2(24, 31), str(n), 19, Hud.GOLD if n else Hud.DIM, Db.font_text, 1, 24)
		h.label(r.position + Vector2(92, 36), P[0], 21, Color("fff0d0") if can or full else Hud.DIM, Db.font_title, 0, r.size.x - 158); h.label(r.position + Vector2(92, 64), P[1], 20, Hud.INK if can or full else Hud.DIM, Db.font_text, 0, r.size.x - 104)
		if not full: h.draw_texture_rect(Ui.t("nav_ash"), Rect2(r.end.x - 42, r.position.y + 11, 32, 32), false, Color("ff9a50") if can else Color("8a7060"))
		h.label(Vector2(r.end.x - (14 if full else 42), r.position.y + 36), "voll" if full else Core.short(Core.boon_cost(k)), 24, Hud.GOOD if full else (Color("ffb07a") if can else Color("8a7060")), Db.font_text, 2)
		h.lay(h.lay_o, h.lay_z); h.area(r, func(): if Core.buy_boon(k): Snd.play("inventory_gem"); h.cheer(Color("ff8a4a"), 28))
	h.label(Vector2(W / 2, h.y0 + 612), Db.t("Rekord: Ebene %d   ·   Durchgänge: %d") % [Core.record, Core.runs] if not Core.oath else Db.t("%s: +%d%% Asche in diesem Abstieg") % [Db.t(Core.OATHS[Core.oath][0]), roundi(Core.OATHS[Core.oath][3] * 100)], 20, Hud.DIM, Db.font_text, 1)

# --- collection --------------------------------------------------------------------------------
func legends() -> void: # every kind of legendary, found or not
	var r := h.card(900, "Sammlung"); var x := r.position.x + 20; var W := r.size.x - 40; var y := r.position.y + 84; var mid := r.get_center().x
	h.label(Vector2(mid, y), Db.t("Jede gefundene Art: +%d%% Schaden für alle, für immer. Zusammen +%d%%.") % [roundi(Core.COLLECT * 100), roundi(Core.COLLECT * 100 * Core.legends())], 20, Hud.DIM, Db.font_text, 1, W); y += 40
	var L := Core.LEGEND.keys()
	for row in [["Überall zu finden", 4, L.slice(0, 4)], ["", 4, L.slice(4, 8)], ["Waffen der Helden", 6, Core.HEIR], ["Kronen der Herrscher", 7, Core.CROWNS + Core.DEEP_LEG]]:
		if row[0]: h.label(Vector2(x, y), row[0], 21, Hud.GOLD, Db.font_title); y += 16
		if row[1] == 7: h.label(Vector2(x + W / 7 * 4 + 8, y - 16), "Unter Ebene 100", 21, Hud.GOLD, Db.font_title)
		var w: float = W / row[1]; var s := 40.0 if row[1] < 7 else 36.0
		for i in row[2].size():
			var k: String = row[2][i]; var n := Core.done("leg_" + k); var c := Vector2(x + w * (i + 0.5), y + s + 6); var q := Rect2(c - Vector2(w / 2, s + 8), Vector2(w, s * 2 + 16))
			if n: shine(c, Vector2(150, 150), Color(1, 0.55, 0.15, 0.55))
			h.dip(q); medal(c, s, "" if k in Core.CROWNS or not k in LEG_PIC else "sp_" + LEG_PIC[k], n > 0, Core.RARITY[4][1] if n else RIM[0])
			if k in Core.CROWNS: h.atlas.glyph(12, Rect2(c - Vector2(24, 24), Vector2(48, 48)), Color(Trek.LORDS[i].tint * Core.RARITY[4][1] if n else Color("5a5666")))
			elif k in Core.HEIR: portrait(c, s - 1, i, n > 0)
			if k == leg: chosen(c, s)
			if n > 1: Ui.spot(h, c + Vector2(30, 28), 15, Color("0e0c12")); h.label(c + Vector2(30, 35), str(n), 19, Hud.GOLD, Db.font_text, 1, 26)
			h.lay(h.lay_o, h.lay_z); h.area(q, func(): turn(); leg = k)
		y += s * 2 + (24 if row[0] == "Überall zu finden" else 46)
	var n := Core.done("leg_" + leg); var b := Rect2(x, y - 20, W, 142); h.box(b, 0.62 if n else 0.4); glide(); var T: String = Core.LEGEND[leg][0]
	h.label(b.position + Vector2(20, 38), T, 25, Core.RARITY[4][1] if n else Hud.DIM, Db.font_title, 0, W - 250); h.label(Vector2(b.end.x - 20, b.position.y + 37), Db.t("%d× gefunden") % n if n else "Noch nicht gefunden", 20, Hud.INK if n else Hud.DIM, Db.font_text, 2)
	h.para(b.position + Vector2(20, 74), W - 40, Core.LEGEND[leg][1], 22, Hud.INK, 2)
	if leg in Core.CROWNS: h.label(b.position + Vector2(20, 128), Db.t("Trägt nur: %s") % Db.t(Trek.LORDS[Core.CROWNS.find(leg)].n), 20, Hud.GOLD)
	elif leg in Core.DEEP_LEG: h.label(b.position + Vector2(20, 128), "Liegt nur unter Ebene 100", 20, Hud.GOLD)
	elif leg in Core.HEIR: h.label(b.position + Vector2(20, 128), Db.t("Nur für %s") % Core.HEROES[Core.HEIR.find(leg)].n, 20, Hud.GOLD)
	still(); h.button(Rect2(r.position.x + 150, r.end.y - 86, r.size.x - 300, 64), "Weiter", true, func(): h.over = {})

func portrait(c: Vector2, r: float, i: int, on: bool) -> void:
	Ui.disc(h, c, r, "face_" + Hud.FACE[i], Color.WHITE if on else Color(0.3, 0.29, 0.34))
