class_name Camp extends RefCounted
## What gold is for: Skrit the trader, and the camp that grows for good.
const ICON := {shards = 71, key = 226, map = 224, rune = 76}
const PLACE := [103, 1, 176, 22, 6, 30]
const SAYS := ["Alles ehrlich gefunden. Fast alles.", "Gold ist schwer. Gebt es mir.", "Für euch mache ich einen Preis!", "Aus der Tiefe, noch warm.", "Fragt nicht, wem das gehörte."]
var h: Hud
var hero := -1
var won := {} # the last lucky find
var won_t := -9.0
var built := -1
var built_t := -9.0
var seen_t := 0.0 # when the goods were looked at

func _init(hud: Hud) -> void:
	h = hud

func news() -> bool:
	return Core.record >= Core.SHOP_AT and float(Core.shop.get("t", 1.0)) > seen_t
func can() -> bool:
	return Core.record >= Core.CAMP_AT and range(6).any(func(i): return Core.camp[i] < Core.CAMP[i][2] and Core.gold >= Core.camp_cost(i))

func wait(tx: String, at: int, about: String) -> void:
	h.pages.locked(tx, at, Db.t(about), "camp" if at == Core.CAMP_AT else "shop")

func price(c: Vector2, v: float, on: bool, fs := 23) -> void: # a coin and a number, centred
	var tx := Core.short(v); var w := Db.font_text.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; var x := c.x - (w + 30) / 2
	h.draw_texture_rect(Db.icon(88), Rect2(x, c.y - 21, 26, 26), false, Color.WHITE if on else Color(0.6, 0.55, 0.55)); h.label(Vector2(x + 32, c.y), tx, fs, Hud.GOLD if on else Color("c07a68"))

# --- the trader --------------------------------------------------------------------------------
func title(g: Dictionary) -> String:
	match g.k:
		"gear": return Db.item_name(g.it) if g.has("it") else ""
		"stone": return Db.t("%d× %s") % [g.c, Db.t(Core.STONES[g.n][0])] if g.c > 1 else Db.t(Core.STONES[g.n][0])
		"rune": return Db.t("Rune: %s") % Db.t(Core.RUNES[g.n][0])
		"shards": return Db.t("%d Splitter") % g.c
	return Db.t("Schlüssel" if g.k == "key" else "Karte")

func colour(g: Dictionary) -> Color:
	return Core.RARITY[g.it.r][1] if g.k == "gear" and g.has("it") else (Core.STONES[g.n][4].lerp(Color.WHITE, 0.4) if g.k == "stone" else (Core.RUNES[g.n][3] if g.k == "rune" else Hud.INK))

func picture(g: Dictionary, r: Rect2) -> void:
	if g.k == "gear": h.item_tile(r, g.get("it"))
	elif g.k == "stone": h.draw_texture_rect(Db.icon(Core.STONES[g.n][3]), r.grow(-6), false, Core.STONES[g.n][4])
	else: h.draw_texture_rect(Db.icon(ICON[g.k]), r.grow(-6), false, Core.RUNES[g.n][3] if g.k == "rune" else Color.WHITE)

func trader() -> void:
	if not Core.shop_open(): wait("Händler", Core.SHOP_AT, "Skrit, ein Goblin mit einem großen Sack, verkauft Steine, Splitter und Ausrüstung für Gold."); return
	seen_t = maxf(seen_t, Core.shop.t); var W := h.size.x; var y := h.y0 + 76; var b := Rect2(18, y, W - 36, 112); h.box(b); var f := Vector2(84, y + 98)
	h.pages.shine(f - Vector2(0, 40), Vector2(210, 170), Color(1, 0.65, 0.2, 0.45)); h.beast("goblin_runner", f, 112, 2.8, h.t)
	h.label(Vector2(160, y + 38), "Skrit, Händler", 27, Color("fff0d0"), Db.font_title, 0, 280); h.label(Vector2(160, y + 68), SAYS[int(h.t / 9) % SAYS.size()], 20, Hud.INK, Db.font_text, 0, 280); h.label(Vector2(160, y + 96), Db.t("Neue Ware in %s") % h.clock(Core.shop_left()), 20, Hud.DIM, Db.font_text, 0, 280)
	var c := Core.again_cost(); h.button(Rect2(W - 36 - 216, y + 20, 216, 72), "Neue Ware", Core.gold >= c, func(): if Core.restock(): Snd.play("inventory_cloth"); h.cheer(), Db.t("%s Gold") % Core.short(c))
	var w := (W - 36) / 3; y += 118
	for i in Core.shop.goods.size():
		var g: Dictionary = Core.shop.goods[i]; var r := Rect2(18 + w * (i % 3), y + 142 * (i / 3), w, 142).grow(-4); var on: bool = not g.sold and Core.gold >= Core.good_cost(i)
		h.dip(r); h.box(r, 0.6 if on else 0.4)
		if g.sold: h.label(r.get_center() + Vector2(0, 8), "Verkauft", 23, Color("6a6674"), Db.font_title, 1); h.lay(h.lay_o, h.lay_z); continue
		var c2 := Vector2(r.get_center().x, r.position.y + 39); h.pages.shine(c2, Vector2(150, 96), Color(colour(g), 0.5 if on else 0.22)); picture(g, Rect2(c2 - Vector2(32, 32), Vector2(64, 64)))
		var T: Array = h.split_two(title(g), r.size.x - 14, 18)
		if T.size() < 2: h.label(Vector2(c2.x, r.position.y + 94), title(g), 20, colour(g), Db.font_text, 1, r.size.x - 14)
		else: for l in 2: h.draw_string(Db.font_text, Vector2(r.position.x + 5, r.position.y + 82 + 17 * l), T[l], HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 10, 17, colour(g))
		if g.k == "gear" and Core.wearer(g.it) >= 0: h.draw_colored_polygon([Vector2(r.end.x - 24, r.position.y + 14), Vector2(r.end.x - 11, r.position.y + 32), Vector2(r.end.x - 37, r.position.y + 32)], Hud.GOOD)
		h.draw_rect(Rect2(r.position.x + 3, r.end.y - 34, r.size.x - 6, 31), Color(0, 0, 0, 0.32)); price(Vector2(r.get_center().x, r.end.y - 11), Core.good_cost(i), on); h.lay(h.lay_o, h.lay_z)
		h.area(r, func(): Snd.play("inventory_cloth"); h.over = {k = "good", i = i})
	luck(Rect2(18, y + 290, W - 36, 130))

func luck(b: Rect2) -> void: # a piece of a chosen kind, covered until it is paid
	h.box(b, 0.5); var who := range(6).filter(Core.known); if not hero in who: hero = who[0]
	var p := Rect2(b.position + Vector2(14, 14), Vector2(74, 82)); h.dip(p); h.face(p, hero); h.draw_rect(p, Color("a9834a"), false, 2); h.lay(h.lay_o, h.lay_z); h.area(p.grow(10), func(): Snd.play("inventory_cloth"); hero = who[(who.find(hero) + 1) % who.size()])
	h.label(Vector2(p.get_center().x, b.end.y - 11), Core.HEROES[hero].n, 19, Hud.INK, Db.font_text, 1, 90)
	var x := p.end.x + 22; var age := h.t - won_t; var c := Core.luck_cost(); var on := Core.gold >= c
	if won and age < 6: h.label(Vector2(x, b.position.y + 36), Db.item_name(won), 24 + int(8 * maxf(0, 1 - age * 4)), Core.RARITY[won.r][1], Db.font_title, 0, 380); h.label(Vector2(b.end.x - 16, b.position.y + 35), Core.RARITY[won.r][0], 20, Core.RARITY[won.r][1], Db.font_text, 2)
	else: h.label(Vector2(x, b.position.y + 36), "Glücksgriff", 25, Hud.GOLD, Db.font_title); h.label(Vector2(b.end.x - 16, b.position.y + 35), "Was es ist, wisst ihr. Wie gut, zeigt sich.", 19, Hud.DIM, Db.font_text, 2, 330)
	var w := (b.end.x - 14 - x) / 3
	for s in 3: h.button(Rect2(x + w * s, b.position.y + 50, w - 8, 68), ["Waffe", "Rüstung", "Ring"][s], on, func():
		var it := Core.try_luck(hero, s)
		if it: won = it; won_t = h.t; Snd.play("inventory_metal" if s < 2 else "inventory_gem"); h.juice.burst(h.tap_r.get_center(), Core.RARITY[it.r][1], 10 + it.r * 14, 260 + it.r * 60), Db.t("%s Gold") % Core.short(c))

func good() -> void: # one of his goods, seen closely
	var i: int = h.over.i
	if i >= Core.shop.get("goods", []).size() or Core.shop.goods[i].sold: h.over = {}; return
	var g: Dictionary = Core.shop.goods[i]; var gear: bool = g.k == "gear"; var L: Array = h.item_lines(g.it) if gear else []
	var r := h.card(560 if gear else 430, title(g), colour(g)); var mid := r.get_center().x; var x := r.position.x + 34; var wide := r.size.x - 68
	h.pages.shine(Vector2(mid, r.position.y + 124), Vector2(260, 200), Color(colour(g), 0.4)); picture(g, Rect2(mid - 48, r.position.y + 76, 96, 96)); var y := r.position.y + 206
	if gear:
		h.label(Vector2(mid, y), Db.t("%s, Stufe %s") % [Db.t(Core.RARITY[g.it.r][0]), str(int(g.it.il))] + ("" if g.it.h < 0 else ", " + Core.HEROES[g.it.h].n), 21, Hud.DIM, Db.font_text, 1); y += 34
		for l in L.slice(0, 7): h.label(Vector2(mid, y), l[0], 21, l[1], Db.font_text, 1, wide); y += 29
		var who: int = g.it.h if g.it.s < 2 else maxi(0, Core.wearer(g.it)); var d := Core.worth(g.it) / maxf(1.0, Core.worth(Core.worn[who][g.it.s])) - 1
		h.label(Vector2(mid, r.end.y - 122), Db.t("%s%d%% gegenüber jetzt") % ["+" if d >= 0 else "", roundi(d * 100)], 23, Hud.GOOD if d >= 0 else Color("ff8a7a"), Db.font_text, 1)
	else: h.draw_multiline_string(Db.font_text, Vector2(x, y), Db.t({stone = Core.STONES[g.n][1] if g.k == "stone" else "", rune = Db.t(Core.RUNES[g.n][1]) % Core.RUNES[g.n][2] if g.k == "rune" else "", shards = "Für die Schmiede und die Werkstatt.", key = "Öffnet das Labyrinth.", map = "Führt an einen Ort jenseits des Abstiegs."}[g.k]), HORIZONTAL_ALIGNMENT_CENTER, wide, 23, 4, Hud.INK)
	var full: bool = g.k == "key" and Core.keys >= Core.KEYS_MAX or g.k == "map" and Core.maps.size() >= Core.MAPS_MAX; var c := Core.good_cost(i)
	h.button(Rect2(r.position.x + 24, r.end.y - 100, 262, 76), "Zurück", true, func(): h.over = {})
	h.button(Rect2(r.end.x - 286, r.end.y - 100, 262, 76), "Kaufen", Core.gold >= c and not full, func(): if Core.buy(i): Snd.play("inventory_coins"); h.cheer(Hud.GOLD, 34); h.over = {}, "Davon habt ihr genug" if full else Db.t("%s Gold") % Core.short(c))

# --- the camp ----------------------------------------------------------------------------------
## The six things to build: where they stand (seen from the middle of the picture), how much room a finger gets,
## and their pieces: [set, piece, x, y, size, from which level].
const YARD := [
	[Vector2(-78, 60), Rect2(-34, -40, 84, 66), [["grassland", 103, 0, 0, 1.15, 1], ["grassland", 98, 38, -4, 0.8, 2], ["dungeon", 147, -24, -20, 0.9, 3], ["dungeon", 151, 26, 18, 1.0, 4], ["dungeon", 130, -40, 6, 0.8, 5]]],
	[Vector2(112, 78), Rect2(-50, -56, 98, 80), [["grassland", 107, -8, -32, 0.9, 2], ["grassland", 104, -40, -20, 0.9, 3], ["dungeon", 130, 34, -18, 0.8, 4], ["grassland", 137, 10, 0, 0.95, 1]]],
	[Vector2(-168, -8), Rect2(-54, -100, 134, 116), [["grassland", 208, -26, -13, 0.8, 1], ["grassland", 211, 51, -26, 0.8, 1], ["grassland", 210, 26, -13, 0.8, 1], ["grassland", 209, 0, 0, 0.8, 1], ["grassland", 107, -44, 14, 0.8, 2], ["dungeon", 146, 40, 6, 0.9, 3], ["grassland", 98, 62, -2, 0.8, 4], ["dungeon", 147, 26, 16, 0.8, 5]]],
	[Vector2(6, -38), Rect2(-46, -80, 104, 98), [["grassland", 132, -38, -6, 0.7, 3], ["grassland", 229, 27, -14, 0.85, 1], ["grassland", 228, 0, 0, 0.85, 1], ["grassland", 98, 42, 8, 0.7, 2], ["grassland", 134, 60, -8, 0.6, 4], ["dungeon", 163, -28, 14, 0.8, 5]]],
	[Vector2(118, -12), Rect2(0, -108, 118, 122), [["grassland", 296, 0, 0, 0.36, 1], ["dungeon", 146, 28, 8, 0.8, 2], ["grassland", 98, 100, 4, 0.7, 3], ["dungeon", 128, 6, 8, 0.7, 5]]],
	[Vector2(206, 74), Rect2(-38, -44, 80, 66), [["dungeon", 146, 0, 0, 1.0, 1], ["dungeon", 147, -26, 4, 0.95, 2], ["dungeon", 162, 20, -10, 1.0, 3], ["grassland", 76, 2, 20, 0.75, 4]]]]
const HOLDS := [["grassland", 248, -222, -34, 0.48], ["grassland", 250, -88, -52, 0.38], ["grassland", 249, 86, -52, 0.38], ["grassland", 73, -168, 62, 1.0], ["grassland", 72, -200, 78, 1.0], ["dungeon", 136, 4, 80, 0.9]] # what stands there from the start
const SEATS := [[Vector2(-46, 32), 4], [Vector2(46, 40), 1], [Vector2(-34, 66), 5], [Vector2(40, 70), 0], [Vector2(4, 8), 6]] # around the fire: where, looking which way
var sel := -1

func piece(set_of: String, id: int, p: Vector2, k: float, c: Color) -> void:
	var a: Array = Db.tiles[set_of][str(id)]; h.draw_texture_rect_region(Db.tex("tiles_" + set_of), Rect2(p - Vector2(a[4], a[5]) * k, Vector2(a[2], a[3]) * k), Rect2(a[0], a[1], a[2], a[3]), c)

func lit(q: Vector2) -> Color: # by the fire, q seen from the middle
	var d := clampf(1 - Vector2(q.x, (q.y - 45) * 1.7).length() / (285 + 9 * sin(h.t * 7) + 6 * sin(h.t * 11.3)), 0, 1)
	return Color(0.50, 0.58, 0.84).lerp(Color(1.55, 1.22, 0.86), d * d * (3 - 2 * d))

func choice() -> int: # what to show at first: the cheapest that is not finished
	var L := range(6).filter(func(i): return Core.camp[i] < Core.CAMP[i][2]); if L.is_empty(): return 0
	return L.reduce(func(a, b): return b if Core.camp_cost(b) < Core.camp_cost(a) else a)

func place() -> void:
	if Core.record < Core.CAMP_AT: wait("Lager", Core.CAMP_AT, "Baut mit Gold ein Lager aus. Was dort steht, bleibt für immer, auch nach dem Aschetor."); return
	if sel < 0: sel = choice()
	yard(Rect2(18, h.y0 + 70, h.size.x - 36, 330)); plan(Rect2(18, h.y0 + 408, h.size.x - 36, 212))

func yard(b: Rect2) -> void:
	var K := 1.36; var o := b.get_center(); h.draw_rect(b, Color("0a0e18"))
	for y in range(-9, 10): for x in range(-5, 6):
		var q := Vector2(x * 64 + (32 if y % 2 else 0), y * 16); var p := o + q * K; var R := Rect2(p - Vector2(32, 16) * K, Vector2(64, 32) * K); if not b.intersects(R): continue
		var a: Array = Db.tiles.grassland[str(16 + posmod(x * 7 + y * 13, 4))]; var cut := R.intersection(b) # nothing may stand out over the edge
		h.draw_texture_rect_region(Db.tex("tiles_grassland"), cut, Rect2(Vector2(a[0], a[1]) + (cut.position - R.position) / K, cut.size / K), lit(q))
	var free: Array = range(6).filter(func(i): return Core.known(i) and not i in Core.party and not Core.trips.any(func(q): return q.h == i))
	var trains := -1; if Core.camp[1] and free.size() > 1: trains = free.pop_back()
	var L := [] # everything that stands, from back to front
	for v in HOLDS: L.append([v[3], func(): piece(v[0], v[1], o + Vector2(v[2], v[3]) * K, v[4] * K, lit(Vector2(v[2], v[3])))])
	for i in 6: L.append([YARD[i][0].y, func(): thing(i, o, K)])
	for i in mini(free.size(), SEATS.size()): L.append([SEATS[i][0].y, func(): h.road_book.figure(free[i], o + SEATS[i][0] * K, 1.15, "stance", SEATS[i][1], h.t * 0.7 + i * 0.6)])
	if trains >= 0: L.append([80, func(): h.road_book.figure(trains, o + Vector2(82, 88) * K, 1.15, "swing" if Db.anims[Stage.LOOK[trains][1].get("chest", Stage.LOOK[trains][1].get("main", ""))].has("swing") and fposmod(h.t, 2.4) < 0.6 else "stance", 5, fposmod(h.t, 2.4))])
	L.append([45, func(): fire(o + Vector2(0, 45) * K, K)])
	L.sort_custom(func(p, q): return p[0] < q[0])
	for v in L: v[1].call()
	h.draw_rect(b, Color("a9834a"), false, 2)

func fire(p: Vector2, K: float) -> void:
	h.pages.shine(p, Vector2(430, 260) * (1 + 0.03 * sin(h.t * 9)), Color(1, 0.55, 0.2, 0.34)); piece("grassland", 102, p, K, Color(1.2, 0.9, 0.7))
	for i in 5: # flames
		var x := (i - 2) * 6.0; var f := (30 - absf(i - 2) * 7) * (1 + 0.22 * sin(h.t * (8 + i) + i * 2)); var w := 7.0; var s := 4 * sin(h.t * 5 + i)
		h.draw_colored_polygon([p + Vector2(x - w, -8), p + Vector2(x + s, -8 - f), p + Vector2(x + w, -8), p + Vector2(x, -2)], Color(1, 0.45 + 0.1 * (i % 3), 0.12, 0.85))
	for i in 3: h.draw_colored_polygon([p + Vector2(i * 6 - 10, -8), p + Vector2(i * 6 - 6 + 2 * sin(h.t * 7 + i), -22 - 4 * sin(h.t * 9 + i * 2)), p + Vector2(i * 6 - 2, -8)], Color(1, 0.9, 0.55, 0.9))
	for i in 6: var u := fposmod(h.t * 0.35 + i / 6.0, 1); h.draw_circle(p + Vector2(10 * sin(i * 2.4 + h.t * 1.3 + u * 4), -20 - 95 * u), 2.2 * (1 - u), Color(1, 0.7, 0.3, 1 - u))

func thing(i: int, o: Vector2, K: float) -> void:
	var Y: Array = YARD[i]; var n: int = Core.camp[i]; var p: Vector2 = o + Y[0] * K; var age := h.t - built_t if built == i else 9.0; var c := lit(Y[0]); var room := Rect2(p + Y[1].position * K, Y[1].size * K); var on: bool = n < Core.CAMP[i][2] and Core.gold >= Core.camp_cost(i)
	if sel == i: h.pages.shine(Vector2(room.get_center().x, p.y), Vector2(room.size.x * 1.7, 120), Color(1, 0.85, 0.5, 0.5))
	if age < 0.8: h.pages.shine(room.get_center(), room.size * 2.2, Color(1, 0.7, 0.3, 0.8 - age))
	for v in Y[2]:
		if v[5] > maxi(n, 1): continue
		var up := 60 * pow(maxf(0, 1 - age / 0.28), 2) if v[5] == n else 0.0 # the new piece comes down from above
		piece(v[0], v[1], p + Vector2(v[2], v[3]) * K - Vector2(0, up), v[4] * K, c if n else Color(0.6, 0.78, 1.2, 0.38))
	if i == 4 and n: h.pages.shine(p + Vector2(50, -74) * K, Vector2(60, 50) * (0.8 + 0.2 * n), Color(1, 0.7, 0.3, 0.5 + 0.1 * sin(h.t * 6)))
	if i == 0 and n >= 4: h.pages.shine(p + Vector2(26, 14) * K, Vector2(70, 60), Color(1, 0.4, 0.15, 0.7))
	if on: var m := Vector2(room.get_center().x, maxf(room.position.y + 4, o.y - 138) + 4 * sin(h.t * 3 + i)); h.draw_circle(m, 15, Color(0, 0, 0, 0.55), true, -1, true); h.draw_texture_rect(Db.icon(88), Rect2(m - Vector2(12, 12), Vector2(24, 24)), false)
	h.area(room, func(): sel = i; Snd.play("inventory_cloth", -6))

func plan(b: Rect2) -> void: # what the chosen thing does, and what the next level costs
	var i := sel; var P: Array = Core.CAMP[i]; var n: int = Core.camp[i]; var full: bool = n >= P[2]; var c := 0.0 if full else Core.camp_cost(i); var m := b.position + Vector2(66, 64); h.box(b, 0.6)
	h.pages.medal(m, 40, null, true, Hud.GOLD if full else (Color("c98a4a") if n else Pages.RIM[0])); h.draw_texture_rect(Db.icon(PLACE[i]), Rect2(m - Vector2(24, 24), Vector2(48, 48)), false, Color.WHITE if n else Color(0.6, 0.58, 0.64)); h.pages.pips(m, 40, n, P[2])
	h.label(b.position + Vector2(128, 40), P[0], 27, Color("fff0d0"), Db.font_title, 0, 340); h.label(Vector2(b.end.x - 20, b.position.y + 39), Db.t("Stufe %d von %d") % [n, P[2]] if n else "Noch nicht gebaut", 20, Hud.DIM, Db.font_text, 2)
	h.label(b.position + Vector2(128, 74), Db.t(P[1]) % Core.camp_v(i, maxi(n, 1)), 22, Hud.GOOD if n else Hud.INK, Db.font_text, 0, b.size.x - 148)
	if n and not full: h.label(b.position + Vector2(128, 104), Db.t("Dann: %s") % (Db.t(P[1]) % Core.camp_v(i, n + 1)), 20, Hud.INK, Db.font_text, 0, b.size.x - 148)
	elif full: h.label(b.position + Vector2(128, 104), "Fertig gebaut", 20, Hud.GOLD)
	else: h.label(b.position + Vector2(128, 104), "Bleibt für immer, auch nach dem Aschetor.", 20, Hud.DIM, Db.font_text, 0, b.size.x - 148)
	if full: return
	var q := Rect2(b.position.x + 128, b.end.y - 86, b.size.x - 148, 72); h.mark("build", q)
	h.button(q, "Bauen" if n == 0 else "Erweitern", Core.gold >= c, func():
		if Core.build(i): built = i; built_t = h.t; Snd.play("inventory_metal"); Snd.play("schlag", -6); h.cheer(Color("ffb45a"), 44)
		else: h.note("Dafür fehlt Gold."), Db.t("%s Gold") % Core.short(c))
