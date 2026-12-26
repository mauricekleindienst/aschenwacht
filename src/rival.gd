class_name Rival extends RefCounted
## The one who keeps crossing their way: his picture, his bounty and the choice to face him or to let him grow.
var h: Hud

func _init(hud: Hud) -> void:
	h = hud

func stars(c: Vector2, n: int) -> void:
	for i in Core.RIVAL_TOP: Ui.spot(h, c + Vector2(i * 19, 0), 7, Color("0e0c12")); Ui.spot(h, c + Vector2(i * 19, 0), 5, Color("ff6a3a") if i < n else Color("4a4656"))
func prize(c: Vector2, n: int, s: float, fs: int) -> void:
	h.night.pot(c, Core.rival_pay(n), s, fs, Hud.INK, true)

func draw(y: float) -> void:
	var R: Dictionary = Core.rival; var W: Array = Core.RIVALS[R.k]; var T: Array = Core.TRAITS[R.t]; var k := clampf((Core.RIVAL_WAIT - Core.meet.t) * 4, 0, 1); var r := Rect2(16, y - 14 * (1 - k), h.size.x - 32, 386)
	Ui.skin(h, "pop", r.grow(5), Color.WHITE, 0.6); var p := Rect2(r.position + Vector2(14, 14), Vector2(196, 170)); Ui.skin(h, "slot0", p); h.pages.shine(p.get_center() + Vector2(0, 16), Vector2(210, 170), Color(T[2], 0.45)); h.beast(W[1], Vector2(p.get_center().x, p.end.y - 16), 138, 4.0, h.t)
	var x := p.end.x + 18; var w := r.end.x - x - 14
	h.label(Vector2(x, r.position.y + 42), W[0], 32, Hud.GOLD, Db.font_title, 0, w); h.label(Vector2(x, r.position.y + 70), T[0], 20, T[2], Db.font_text, 0, w - 110); stars(Vector2(r.end.x - 104, r.position.y + 63), R.n)
	if Core.heads: h.label(Vector2(r.end.x - 20, r.position.y + 40), Db.t("Ruhm +%s%%") % ("%.1f" % (Core.fame() * 100)), 18, Hud.GOOD, Db.font_text, 2)
	h.para(Vector2(x, r.position.y + 98), w, T[1], 18, Hud.INK, 2); h.label(Vector2(x, r.position.y + 143), Db.t("%s, schwach gegen %s") % [Db.t(W[5]), Db.t(Core.WEAK[W[6]])], 18, Color("9fdcff"), Db.font_text, 0, w)
	Ui.meter(h, Rect2(x, r.position.y + 153, w, 12), R.hp, Color("d01c10")); h.label(Vector2(x, r.position.y + 184), W[2 if R.met < 2 else 3], 19, Color("ffd9a8"), Db.font_text, 0, w)
	var bw := (r.size.x - 42) / 2; var a := Rect2(r.position.x + 14, r.position.y + 198, bw, 156); var b := Rect2(a.end.x + 14, a.position.y, bw, 156); var more: bool = R.n < Core.RIVAL_TOP
	h.dip(a); h.plate(a, "btn"); var m := a.get_center().x; h.label(Vector2(m, a.position.y + 34), "Stellen", 25, Color("fff4dc"), Db.font_title, 1, bw - 16)
	h.label(Vector2(m, a.position.y + 60), Db.t("Ihr habt %d Sekunden") % int(Core.RIVAL_FOR), 18, Hud.DIM, Db.font_text, 1, bw - 12); prize(Vector2(m, a.position.y + 86), R.n, 24, 19)
	var q: int = Core.rival_rare(R.n); h.label(Vector2(m, a.position.y + 118), Db.t("und ein Stück: %s") % Db.t(Core.RARITY[q][0]), 18, Core.RARITY[q][1], Db.font_text, 1, bw - 12)
	h.label(Vector2(m, a.position.y + 142), Db.t("Für immer: +%s%% Angriff und Leben") % Core.fame_text(R.n), 17, Hud.GOOD, Db.font_text, 1, bw - 8); h.lay(h.lay_o, h.lay_z)
	h.dip(b); h.plate(b, "btn" if more else "off"); m = b.get_center().x; h.label(Vector2(m, b.position.y + 34), "Ziehen lassen", 25, Color("fff4dc") if more else Hud.DIM, Db.font_title, 1, bw - 16)
	if more:
		h.label(Vector2(m, b.position.y + 60), "Er wird stärker und kommt wieder", 18, Color("ff9a7a"), Db.font_text, 1, bw - 12); prize(Vector2(m, b.position.y + 86), R.n + 1, 24, 19)
		var u: int = Core.rival_rare(R.n + 1); h.label(Vector2(m, b.position.y + 118), Db.t("und ein Stück: %s") % Db.t(Core.RARITY[u][0]), 18, Core.RARITY[u][1], Db.font_text, 1, bw - 12)
		h.label(Vector2(m, b.position.y + 142), Db.t("Für immer: +%s%% Angriff und Leben") % Core.fame_text(R.n + 1), 17, Hud.GOOD, Db.font_text, 1, bw - 8)
	else: h.para(Vector2(b.position.x + 18, b.position.y + 74), bw - 36, "Er weicht euch nicht mehr aus.", 19, Hud.DIM, 2)
	h.lay(h.lay_o, h.lay_z); h.mark("rival", a)
	if k == 1:
		h.area(a, func(): Core.choose(0))
		if more: h.area(b, func(): Core.choose(1))
	Ui.meter(h, Rect2(r.position.x + 14, r.end.y - 20, r.size.x - 28, 9), Core.meet.t / Core.RIVAL_WAIT, Color("b8893a"))

## Over the fight: his life, and how long he stays.
func inside(f: Dictionary, y: float) -> void:
	var cx := h.size.x / 2; var T: Array = Core.TRAITS[f.elite]
	h.draw_polygon([Vector2(cx - 250, y - 26), Vector2(cx, y - 26), Vector2(cx + 250, y - 26), Vector2(cx + 250, y + 116), Vector2(cx, y + 116), Vector2(cx - 250, y + 116)], [Color(0, 0, 0, 0), Color(0, 0, 0, 0.62), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0)]) # dark behind it, whatever burns there
	var nm := Db.t(Core.RIVALS[Core.rival.k][0]); var tw := Db.font_title.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x; h.label(Vector2(cx - 160, y), nm, 24, Color("ffb08a"), Db.font_title); h.label(Vector2(cx + 160, y), T[0], 19, T[2], Db.font_text, 2, 310 - tw)
	Ui.meter(h, Rect2(cx - 160, y + 11, 320, 16), f.hp / f.max, Color("d01c10"))
	if f.wind > 0: # the blow is coming: how close they are to breaking it
		var W: Array = Core.RIVALS[Core.rival.k]; h.label(Vector2(cx, y + 58), W[5], 28, Color("ff6a4a").lerp(Color.WHITE, 0.4 + 0.4 * sin(h.t * 18)), Db.font_title, 1)
		Ui.meter(h, Rect2(cx - 110, y + 70, 220, 14), minf(1, f.crack), Color("5ab8ff")); h.label(Vector2(cx, y + 106), Db.t("Brecht es! Schwach gegen %s") % Db.t(Core.WEAK[W[6]]), 19, Hud.INK, Db.font_text, 1); return
	if f.open > 0: Ui.meter(h, Rect2(cx - 80, y + 33, 160, 10), f.open / 4.0, Color("ffd24a")); h.label(Vector2(cx, y + 66), "Steht offen!", 24, Hud.GOLD, Db.font_title, 1); return
	var late: bool = f.rival < 6; Ui.meter(h, Rect2(cx - 110, y + 33, 220, 9), f.rival / Core.RIVAL_FOR, Color("ff7a4a") if late else Color("ffd24a")); h.label(Vector2(cx, y + 64), Db.t("Er zieht weiter in %d s") % ceili(f.rival), 19, Color("ff9a7a") if late else Hud.INK, Db.font_text, 1)
