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
	h.label(Vector2(h.size.x / 2, h.y0 + 250), tx, 34, Hud.DIM, Db.font_title, 1); h.label(Vector2(h.size.x / 2, h.y0 + 292), Db.t("ab Ebene %d") % at, 24, Hud.GOLD, Db.font_text, 1); h.para(Vector2(90, h.y0 + 340), h.size.x - 180, about, 23, Hud.DIM)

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
		picture(g, Rect2(r.position + Vector2(12, 12), Vector2(66, 66))); h.para(r.position + Vector2(86, 32), r.size.x - 92, title(g), 19, colour(g), 3)
		if g.k == "gear" and Core.wearer(g.it) >= 0: h.draw_colored_polygon([Vector2(r.end.x - 20, r.end.y - 34), Vector2(r.end.x - 9, r.end.y - 20), Vector2(r.end.x - 31, r.end.y - 20)], Hud.GOOD)
		h.draw_rect(Rect2(r.position.x + 12, r.end.y - 45, r.size.x - 24, 1), Color(1, 1, 1, 0.1)); price(Vector2(r.get_center().x, r.end.y - 16), Core.good_cost(i), on); h.lay(h.lay_o, h.lay_z)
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
func place() -> void:
	if Core.record < Core.CAMP_AT: wait("Lager", Core.CAMP_AT, "Baut mit Gold ein Lager aus. Was dort steht, bleibt für immer, auch nach dem Aschetor."); return
	var w := (h.size.x - 36) / 2; var y := h.y0 + 72
	for i in 6:
		var P: Array = Core.CAMP[i]; var n: int = Core.camp[i]; var full: bool = n >= P[2]; var c := 0.0 if full else Core.camp_cost(i); var on := not full and Core.gold >= c
		var r := Rect2(18 + w * (i % 2), y + 182 * (i / 2), w, 182).grow(-4); var m := r.position + Vector2(56, 58); h.dip(r); h.box(r, 0.62 if on else 0.42)
		var glow := maxf(0, 1 - (h.t - built_t) / 0.8) if built == i else 0.0
		if n or glow > 0: h.pages.shine(m, Vector2(170, 170) * (1 + glow), Color(1, 0.6, 0.2, 0.3 + 0.6 * glow))
		h.pages.medal(m, 38, null, true, Hud.GOLD if full else (Color("c98a4a") if n else Pages.RIM[0])); h.draw_texture_rect(Db.icon(PLACE[i]), Rect2(m - Vector2(23, 23), Vector2(46, 46)).grow(9 * glow), false, Color.WHITE if n else Color(0.55, 0.53, 0.6)); h.pages.pips(m, 38, n, P[2])
		h.label(r.position + Vector2(112, 38), P[0], 23, Color("fff0d0"), Db.font_title, 0, r.size.x - 124); h.para(r.position + Vector2(112, 64), r.size.x - 122, Db.t(P[1]) % Core.camp_v(i, maxi(n, 1)), 20, Hud.GOOD if n else Hud.DIM, 3)
		h.draw_rect(Rect2(r.position.x + 14, r.end.y - 48, r.size.x - 28, 1), Color(1, 1, 1, 0.1))
		if full: h.label(Vector2(r.get_center().x, r.end.y - 17), "Fertig gebaut", 21, Hud.GOOD, Db.font_text, 1)
		else:
			h.label(Vector2(r.position.x + 18, r.end.y - 17), "Bauen" if n == 0 else Db.t("Dann: %s") % (str(Core.camp_v(i, n + 1)) if i in [5] else (("+%d" if i == 0 else "%d%%") % Core.camp_v(i, n + 1))), 21, Hud.INK if on else Hud.DIM); price(Vector2(r.end.x - 74, r.end.y - 17), c, on)
		h.lay(h.lay_o, h.lay_z)
		h.area(r, func():
			if Core.build(i): built = i; built_t = h.t; Snd.play("inventory_metal"); Snd.play("schlag", -6); h.cheer(Color("ffb45a"), 44)
			elif not full: h.note("Dafür fehlt Gold."))
