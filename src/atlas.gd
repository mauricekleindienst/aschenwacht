class_name Atlas extends RefCounted
## Everything on screen about the endgame: the maps in the bag, one map with the stones for it, the atlas and the lords.
const FRAG_C := [Color("e8d8b0"), Color("ff8a4a"), Color("8ad0ff"), Color("ffe08a"), Color("ff6a3a"), Color("b8e0ff")]
const FRAG_I := [12, 18, 24, 12, 18, 24]
var h: Hud
var at := 0 # the map that is being looked at
var pick := "funke"
var said := ""
var glow := 0.0
var spot := 0 # place on the atlas that is being looked at

func _init(hud: Hud) -> void:
	h = hud

func glyph(i: int, r: Rect2, c := Color.WHITE) -> void:
	if Starmap.signs == null: Starmap.paint()
	h.draw_texture_rect_region(Starmap.signs, r, Rect2(i % 8 * 32, i / 8 * 32, 32, 32), c)

func sheet(r: Rect2, m: Dictionary, big := false) -> void: # a map as it lies in the bag
	var P: Array = Trek.PLACES[m.t - 1]; var c: Color = Core.BIOMES[P[1]].torch; Ui.skin(h, "slot%d" % m.r, r)
	var q := r.grow(-r.size.x * 0.17); h.draw_texture_rect(Ui.t("parchment"), q, false, c.lerp(Color.WHITE, 0.45)); h.draw_rect(q, Color(0.15, 0.08, 0.03, 0.7), false, 2)
	for i in 3: h.draw_line(q.position + Vector2(q.size.x * (i + 1) / 4, 2), q.position + Vector2(q.size.x * (i + 1) / 4, q.size.y - 2), Color(0.2, 0.1, 0.03, 0.22), 2)
	h.label(q.get_center() + Vector2(0, 13 if not big else 20), str(m.t), 32 if not big else 50, Color("2a1508"), Db.font_title, 1)
	if m.get("sealed", false): Ui.spot(h, r.position + Vector2(r.size.x - 13, 13), 5, Color("ff4a2a"))

func frag(c: Vector2, k: int, s: float, on: bool) -> void:
	Ui.spot(h, c, s, Color("0e0c11")); h.draw_circle(c, s, Color(FRAG_C[k], 0.9 if on else 0.25), false, 2.5 if k < 3 else 4.0, true); glyph(FRAG_I[k], Rect2(c - Vector2(s, s) * 0.62, Vector2(s, s) * 1.24), Color(FRAG_C[k], 1.0 if on else 0.3))

# --- the page ----------------------------------------------------------------------------------
func page() -> void:
	var W := h.room.x; var y := h.y0 + 74
	if Core.record < Core.MAP_AT:
		h.pages.locked("Der Atlas", Core.MAP_AT, Db.t("Karten führen an Orte jenseits des Abstiegs. Dort liegen die Fragmente, mit denen ihr die alten Herrscher ruft."), "maps"); return
	var pts := Core.atlas_points(); h.label(Vector2(24, y + 28), Db.t("Karten %d/%d") % [Core.maps.size(), Core.MAPS_MAX], 24, Hud.INK, Db.font_title)
	h.chip(Rect2(W - 292, y, 156, 42), "Von selbst", Core.opts.treks, func(): Core.opts.treks = not Core.opts.treks; h.note("Ist der Weg nach unten versperrt, öffnet die Gruppe Karten." if Core.opts.treks else "Karten öffnet nur ihr."))
	h.chip(Rect2(W - 128, y, 110, 42), "Atlas", pts > 0, func(): h.over = {k = "atlas"}); if pts > 0: h.dot(Vector2(W - 24, y + 5))
	h.mark("atlas", Rect2(W - 128, y, 110, 42)); y += 52; var w := (W - 36) / 8
	for i in 24:
		var r := Rect2(18 + i % 8 * w, y + i / 8 * w, w, w).grow(-2)
		if i >= Core.maps.size(): Ui.skin(h, "slot0", r, Color(1, 1, 1, 0.35)); continue
		sheet(r, Core.maps[i]); h.area(r, func(): at = i; said = ""; h.over = {k = "map"}); if i == 0: h.mark("map0", r)
	if Core.maps.is_empty(): h.label(Vector2(W / 2, y + w * 1.5), "Wächter ab Ebene 60 tragen Karten bei sich.", 22, Hud.DIM, Db.font_text, 1)
	y += w * 3 + 34; h.label(Vector2(24, y), "Die Herrscher", 24, Hud.INK, Db.font_title); h.label(Vector2(W - 24, y), "Nur Fragmente aus Karten rufen sie.", 18, Hud.DIM, Db.font_text, 2); y += 10; var hh := minf(84, (h.room.y - h.inset.w - 118 - y) / 2 - 4)
	for k in 4:
		var L: Dictionary = Trek.LORDS[k]; var r := Rect2(18 + k % 2 * (W - 36) / 2, y + k / 2 * (hh + 4), (W - 36) / 2, hh).grow_individual(-2, 0, -2, 0); var can: bool = Core.can_call(k) and not Core.trek; Ui.skin(h, "lit" if can else "card", r)
		h.label(r.position + Vector2(14, 28), L.n, 21, Color("fff0d0") if can else Hud.INK, Db.font_title, 0, r.size.x - 70); if Core.trophies[k]: h.label(Vector2(r.end.x - 12, r.position.y + 27), Db.t("Rang %d") % Core.trophies[k], 17, Hud.GOLD, Db.font_text, 2)
		var C := Trek.cost(k); var x := r.position.x + 27
		if k < 3: for j in Trek.NEED: frag(Vector2(x + j * 32, r.position.y + hh - 23), k, 14, j < Core.frags[k])
		else: for q in C: frag(Vector2(x, r.position.y + hh - 23), q, 14, Core.frags[q] > 0); x += 32
		if k < 3 and Core.frags[k] > Trek.NEED: h.label(Vector2(x + 128, r.position.y + hh - 16), str(Core.frags[k]), 18, Hud.INK)
		h.label(Vector2(r.end.x - 12, r.position.y + hh - 16), "Rufen" if can else Db.t("wie Ebene %d") % (Core.lord_floor(k) + 8), 18, Hud.GOLD if can else Hud.DIM, Db.font_text, 2); h.area(r, func(): h.over = {k = "lord", i = k})

func pips(y: float) -> void:
	if Core.trek.lord >= 0: return
	var W := h.room.x
	for i in 5:
		var c := Vector2(W / 2 - 60 + i * 30, y); var r := 9.0 if i == 4 else 6.0; Ui.spot(h, c, r + 2, Color(0, 0, 0, 0.75)); Ui.spot(h, c, r, Hud.GOLD if i < Core.trek.step else (Color("ff6a3a") if i == 4 else Color("6a6678")))
		if i == Core.trek.step: h.draw_circle(c, r + 5 + sin(h.t * 5), Color("fff0c8"), false, 2.5, true)

# --- one map -----------------------------------------------------------------------------------
func card_map() -> void:
	if at >= Core.maps.size(): h.over = {}; return
	var m: Dictionary = Core.maps[at]; var P: Array = Trek.PLACES[m.t - 1]; var W := h.room.x; var r := Rect2(20, maxf(h.inset.y + 8, (h.room.y - 806) / 2), W - 40, 798); Ui.panel(h, r); h.area(h.everywhere(), func(): h.over = {}); h.area(r, func(): pass); glow = maxf(0, glow - h.step * 1.6)
	var x := r.position.x + 22; var w := r.size.x - 44; var y := r.position.y + 22; sheet(Rect2(x, y, 116, 116), m, true); var c: Color = Core.RARITY[m.r][1]; var fl := Core.map_floor(m.t)
	h.label(Vector2(x + 134, y + 34), P[0], 29, c, Db.font_title, 0, w - 140); h.label(Vector2(x + 134, y + 64), Db.t("%s, Stufe %d") % [Db.t(Core.RARITY[m.r][0]), m.t], 20, Hud.DIM); h.label(Vector2(x + w, y + 64), Db.t("wie Ebene %d") % fl, 20, Hud.GOOD if Core.best >= fl else Color("ffb07a"), Db.font_text, 2)
	h.label(Vector2(x + 134, y + 102), Db.t("+%d%% Beute") % roundi((Core.map_loot(m) - 1) * 100), 26, Hud.GOLD, Db.font_title)
	h.label(Vector2(x + w, y + 100), "auf dem Atlas neu" if Core.atlas[m.t - 1] == 0 else ("selten noch neu" if Core.atlas[m.t - 1] == 1 and m.r > 1 else ""), 18, Hud.GOOD, Db.font_text, 2); y += 130
	var b := Rect2(x, y, w, 222); Ui.skin(h, "trough", b); if glow > 0: Ui.fill(h, b.grow(-3), Color(c, 0.2 * glow))
	if m.af.is_empty(): h.label(b.get_center() + Vector2(0, -4), "Keine Gefahren", 24, Hud.DIM, Db.font_title, 1); h.label(b.get_center() + Vector2(0, 26), "Steine fügen welche hinzu. Mehr Gefahr, mehr Beute.", 19, Hud.DIM, Db.font_text, 1)
	var i := 0
	for k in m.af: h.label(Vector2(x + 18, y + 34 + i * 33), Trek.text(k, m.af[k]), 21, Color("ffb89a"), Db.font_text, 0, w - 120); h.label(Vector2(x + w - 16, y + 34 + i * 33), "+%d%%" % roundi(m.af[k] * Trek.RISKS[k][3] * (1 + Core.atl("wagnis") * 0.1)), 21, Hud.GOLD, Db.font_text, 2); i += 1
	if m.get("sealed", false): h.label(Vector2(x + w - 16, b.end.y - 10), "Verdorben", 20, Color("ff5a3a"), Db.font_title, 2)
	y += 236; var s := (w - 8 * 5) / 9; i = 0
	for k in Core.FOR_MAPS:
		var n: int = Core.stones.get(k, 0); var q := Rect2(x + i * (s + 5), y, s, 78); var fits := Core.map_no(k, m) == ""; Ui.skin(h, "lit" if pick == k else ("card" if fits else "off"), q); h.craft.gem(q.get_center() - Vector2(0, 7), k, 42, fits); if pick == k: Ui.skin(h, "pick", q)
		h.label(Vector2(q.end.x - 6, q.end.y - 7), str(n) if n < 1000 else Core.short(n), 18, Hud.INK if n else Hud.DIM, Db.font_text, 2); h.area(q, func(): pick = k; said = ""); i += 1
	y += 106; var no := Core.map_no(pick, m); h.label(Vector2(x, y), Core.STONES[pick][0], 24, Color("fff0d0"), Db.font_title); h.para(Vector2(x, y + 28), w - 190, TELL[pick], 20, Hud.INK, 3)
	h.button(Rect2(x + w - 176, y - 20, 176, 72), "Anwenden", no == "", func(): use())
	if no: h.label(Vector2(x, y + 98), no, 19, Color("ff8a7a"), Db.font_text, 0, w)
	y += 118; var same: int = Core.maps.filter(func(q): return q.t == m.t).size(); var half := w / 2 - 5
	h.button(Rect2(x, y, half, 66), "Verschmelzen", same >= 3 and m.t < Trek.PLACES.size(), func(): if Core.melt_maps(at): Snd.play("rune", -2); h.note("Aus drei Karten wurde eine höhere."); h.over = {}, Db.t("%d von 3 dieser Stufe") % mini(same, 3))
	h.button(Rect2(x + half + 10, y, half, 66), "Zerreißen", true, func(): Core.tear_map(at); Snd.play("inventory_cloth"); h.over = {}, Db.t("+%d Splitter") % (2 + m.r * 2 + m.t / 3))
	var busy: bool = not Core.trek.is_empty() or not Core.lab.is_empty() or not Core.duel.is_empty(); h.mark("open", Rect2(x, y + 80, w, 84))
	h.button(Rect2(x, y + 80, w, 84), "Karte öffnen", not busy, func(): if Core.open_map(at): Snd.play("page"); Snd.play("teleport"); h.over = {}, "Die Karte wird dabei verbraucht." if not busy else "Erst endet der jetzige Kampf.")
const TELL := {funke = "Macht eine gewöhnliche Karte magisch.", wandel = "Würfelt die Gefahren einer magischen Karte neu.", krone = "Macht eine magische Karte selten. Eine Gefahr kommt hinzu.", wirr = "Würfelt alle Gefahren neu. Ab Selten.", fuege = "Fügt eine Gefahr hinzu.", tilg = "Entfernt eine zufällige Gefahr.",
	richt = "Würfelt nur die Stärke der Gefahren neu.", laeuter = "Macht eine seltene Karte episch: Platz für sechs Gefahren.", herz = "Verdirbt die Karte: höhere Stufe, stärkere Gefahren, sechs neue oder gar nichts."}
func use() -> void:
	if Core.stone_on_map(pick, at): glow = 1.0; Snd.play("stein", -2); h.game.buzz(20)

# --- a lord ------------------------------------------------------------------------------------
func card_lord() -> void:
	var k: int = h.over.i; var L: Dictionary = Trek.LORDS[k]; h.area(h.everywhere(), func(): h.over = {}); var r := h.card(680, L.n); var x := r.position.x + 32; var w := r.size.x - 64; var y := r.position.y + 84
	h.label(Vector2(h.room.x / 2, y), L.w, 22, Hud.DIM, Db.font_text, 1); y += 34; var tx := "%s" % Db.t("„%s“"); h.para(Vector2(x, y + 8), w, tx % Db.t(L.say), 22, Hud.INK, 2); y += 78
	h.label(Vector2(x, y), "Seine Schläge", 19, Hud.DIM); var px := x; var shown := {}
	for v in L.moves:
		if shown.has(v): continue
		var tw := Db.font_text.get_string_size(Db.t(Core.MOVES[v][0]), 0, -1, 21).x; if px + tw > x + w: px = x; y += 28
		shown[v] = 1; h.label(Vector2(px, y + 30), Core.MOVES[v][0], 21, Color("ffb89a")); px += tw + 26
	y += 70
	h.label(Vector2(x, y), Db.t("Bei zwei Dritteln: %s") % Db.t(Core.WRATHS[L.rage[0]][0]), 20, Hud.INK); h.label(Vector2(x, y + 28), Db.t("Beim letzten Drittel: %s") % Db.t(Core.WRATHS[L.rage[1]][0]), 20, Hud.INK); y += 70
	h.label(Vector2(x, y), Db.t("Für immer je Sieg: %s") % (Db.t(L.tx) % roundi(L.v * 100)), 22, Hud.GOLD, Db.font_title, 0, w); h.label(Vector2(x, y + 28), "Dazu sein legendäres Stück:" if k == 3 else Db.t("Dazu %s und sein legendäres Stück:") % Db.t(Trek.SHARDS[3 + k]), 19, Hud.INK); y += 56 + h.para(Vector2(x, y + 54), w, Core.LEGEND[Core.CROWNS[k]][1], 19, Core.RARITY[4][1], 2)
	var C := Trek.cost(k); var i := 0
	for q in C: frag(Vector2(x + 20, y + 22 + i * 0), q, 19, Core.frags[q] >= C[q]) if k < 3 else frag(Vector2(x + 20 + i * 48, y + 22), q, 19, Core.frags[q] > 0); i += 1
	h.label(Vector2(x + (52 if k < 3 else 164), y + 30), Db.t("%s: %d von %d") % [Db.t(Trek.SHARDS[k]), Core.frags[k], Trek.NEED] if k < 3 else "Die Siegel der drei anderen", 21, Hud.INK); y += 52
	h.label(Vector2(x, y + 22), "Verliert ihr, bleibt euch die Hälfte." if k < 3 else "Verliert ihr, bleiben euch zwei Siegel.", 18, Hud.DIM)
	h.button(Rect2(x, r.end.y - 104, w, 78), "Rufen", Core.can_call(k) and not Core.trek and not Core.lab and not Core.duel, func(): if Core.call_lord(k): Snd.play("waechter"); h.over = {}, Db.t("wie Ebene %d") % (Core.lord_floor(k) + 8))

# --- the atlas ---------------------------------------------------------------------------------
func card_atlas() -> void:
	var W := h.room.x; var side := h.wide; var r := Rect2(14, h.inset.y + 8, W - 28, minf(1240, h.room.y - h.inset.y - h.inset.w - 16)) if not side else Rect2((W - 1300) / 2, (h.room.y - 800) / 2, 1300, 800); Ui.panel(h, r); h.area(h.everywhere(), func(): h.over = {}); h.area(r, func(): pass)
	var pts := Core.atlas_points(); h.label(Vector2(W / 2, r.position.y + 46), "Der Atlas", 32, Hud.GOLD, Db.font_title, 1); var row := 58.0; var v := Rect2(r.position.x + 16, r.position.y + 64, r.size.x - 32, r.size.y - 64 - 44 - 7 * row - 92) if not side else Rect2(r.position + Vector2(18, 74), Vector2(640, 706))
	Ui.fill(h, v, Color("14100f")); h.draw_texture_rect(Ui.t("parchment"), v, false, Color(0.5, 0.42, 0.36)); Ui.skin(h, "rim", v); var pos := func(i: int) -> Vector2: var q: Array = Trek.PLACES[i]; return v.position + Vector2(28, 26) + Vector2(q[2], q[3]) * (v.size - Vector2(56, 74))
	for i in Trek.PLACES.size() - 1:
		var a: Vector2 = pos.call(i); var b: Vector2 = pos.call(i + 1); var n := int(a.distance_to(b) / 13); var on: bool = Core.atlas[i] > 0
		for j in range(2, n - 1): Ui.spot(h, a.lerp(b, float(j) / n), 2.6, Color("ffcf7a") if on else Color(0.1, 0.06, 0.03, 0.7))
	for i in Trek.PLACES.size():
		var c: Vector2 = pos.call(i); var st: int = Core.atlas[i]; var col: Color = Core.BIOMES[Trek.PLACES[i][1]].torch; var near: bool = st > 0 or i == 0 or Core.atlas[i - 1] > 0
		Ui.spot(h, c, 24, Color(0, 0, 0, 0.8)); Ui.spot(h, c, 21, col.darkened(0.35) if st else (Color("2c2628") if near else Color("191618"))); h.draw_circle(c, 21, Hud.GOLD if st == 2 else (col if st else Color("6a5c50")), false, 3, true)
		if spot == i: h.draw_circle(c, 28 + sin(h.t * 4), Color("fff0c8"), false, 2.5, true)
		h.label(c + Vector2(0, 8), str(i + 1), 23, Color.WHITE if st else (Hud.INK if near else Hud.DIM), Db.font_title, 1); h.area(Rect2(c - Vector2(28, 28), Vector2(56, 56)), func(): spot = i)
	var S: Array = Trek.PLACES[spot]; Ui.fill(h, Rect2(v.position + Vector2(4, v.size.y - 42), Vector2(v.size.x - 8, 38)), Color(0, 0, 0, 0.72)); var kind: int = Trek.OF[S[1]]
	h.label(v.position + Vector2(16, v.size.y - 15), S[0], 21, Hud.GOLD, Db.font_title, 0, 250); h.label(Vector2(v.end.x - 14, v.end.y - 15), Db.t("%s · %d/2 Punkte") % [Db.t(Trek.SHARDS[kind]), Core.atlas[spot]], 18, Hud.INK, Db.font_text, 2)
	if side: v = Rect2(v.end.x + 18, v.position.y, r.end.x - v.end.x - 36, 0); row = 80.0 # beside the map instead of below it
	var y := v.end.y + 32; h.label(Vector2(v.position.x + 4, y), (Db.t("%d Punkte frei") % pts) if pts != 1 else "1 Punkt frei", 23, Hud.GOLD if pts else Hud.DIM, Db.font_title); h.label(Vector2(v.end.x, y), "Je Ort ein Punkt, als seltene Karte zwei.", 18, Hud.DIM, Db.font_text, 2); y += 12
	for k in Trek.GIFTS:
		var G: Array = Trek.GIFTS[k]; var n := Core.atl(k); var q := Rect2(v.position.x, y, v.size.x, row - 5); var can: bool = pts > 0 and n < G[3]; Ui.skin(h, "lit" if can else "card", q)
		h.label(q.position + Vector2(14, 23), G[0], 20, Color("fff0d0") if n or can else Hud.DIM, Db.font_title); h.label(q.position + Vector2(14, 45), Db.t(G[1]) % (G[2] * maxi(1, n)), 18, Color("a8c4ff") if n else Hud.DIM)
		for j in G[3]: Ui.spot(h, Vector2(q.end.x - 78 - (G[3] - 1 - j) * 22, q.get_center().y), 7, Hud.GOLD if j < n else Color("3a3740"))
		h.label(Vector2(q.end.x - 32, q.get_center().y + 11), "+" if can else "", 32, Hud.GOLD, Db.font_title, 1); h.area(q, func(): if Core.learn_gift(k): Snd.play("level_up", -6); h.juice.burst(h.real(q.get_center()), Hud.GOLD, 24)); y += row
	h.button(Rect2(v.position.x, r.end.y - 84, v.size.x / 2 - 5, 66), "Neu verteilen", not Core.gifts.is_empty() and Core.shards >= Trek.RESET, func(): Core.reset_gifts(), Db.t("%d Splitter") % Trek.RESET)
	h.button(Rect2(v.position.x + v.size.x / 2 + 5, r.end.y - 84, v.size.x / 2 - 5, 66), "Fertig", true, func(): h.over = {})
