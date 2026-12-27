class_name Trial extends RefCounted
## The trial of the week: ten guardians in two rows, the law and the grace above them, the prizes on every second one.
const LAW_PIC := {wut = "cry", zaeh = "guard", hast = "slash", fluch = "wall_n", stumpf = "orb", schwer = "t0"}
const GRACE_PIC := {funken = "nova", lehre = "storm", klinge = "stahl", kunst = "fireball", schild = "shield", auge = "bounty"}
var h: Hud

func _init(hud: Hud) -> void:
	h = hud

func waits() -> bool: # prizes to fetch, or a week nobody has tried yet
	if Core.record < Core.TRIAL_AT: return false
	return Core.prizes_due() > 0 or not Core.aside() and Core.week() > Core.weekly.w

func prize(i: int, c: Vector2, s: float) -> void:
	var P: Array = Core.PRIZES[i]
	if P[0] == "item": h.draw_texture_rect(Ui.t("nav_loot"), Rect2(c - Vector2(s, s) * 0.6, Vector2(s, s) * 1.2), false, Core.RARITY[P[1]][1])
	else: h.night.icon(P[0], c, s)

func rule(r: Rect2, pic: String, title: String, text: String, col: Color) -> void:
	h.box(r); var c := Vector2(r.position.x + 46, r.get_center().y); h.pages.shine(c, Vector2(130, 110), Color(col, 0.45)); h.pages.medal(c, 28, "sp_" + pic, true, col)
	h.label(Vector2(r.position.x + 88, r.position.y + 32), title, 21, col, Db.font_title, 0, r.size.x - 98); h.para(Vector2(r.position.x + 88, r.position.y + 58), r.size.x - 98, text, 19, Hud.INK, 2)

func page() -> void:
	var W := h.size.x; var y := h.y0 + 76
	if Core.record < Core.TRIAL_AT:
		h.pages.locked("Wochenprüfung", Core.TRIAL_AT, Db.t("Zehn Wächter nacheinander, jede Woche unter einem anderen Gesetz."), "hall"); return
	Core.this_week(); var on: bool = not Core.trial.is_empty(); var w := (W - 44) / 2; var L: Array = Core.LAWS[Core.law()]; var G: Array = Core.GRACES[Core.grace()]
	rule(Rect2(18, y, w, 92), LAW_PIC[L[0]], "Gesetz der Woche", Trek.text(L[0], L[1]), Color("ff8a68")); rule(Rect2(26 + w, y, w, 92), GRACE_PIC[G[0]], "Gunst der Woche", Db.t(G[1]), Color("8fdc8a"))
	y += 100; var cw := (W - 36) / 5; var cur: int = Core.trial.n if on else -1
	for i in Core.TRIAL_N: tile(Rect2(18 + cw * (i % 5), y + 150 * (i / 5), cw, 150).grow(-3), i, i == cur)
	y += 310; var left := Core.week_left(); h.label(Vector2(24, y + 20), Db.t("Diese Woche: %d von 10") % Core.weekly.best, 21, Hud.INK)
	h.label(Vector2(W / 2, y + 20), Db.t("Bestwert: %d") % Core.weekly.top, 21, Hud.GOLD, Db.font_text, 1); h.label(Vector2(W - 24, y + 20), Db.t("noch %d Tage") % left if left > 1 else "letzter Tag", 21, Hud.DIM if left > 2 else Color("ffb07a"), Db.font_text, 2)
	y += 32; var br := Rect2(18, y, W - 36, 76); h.mark("trial", br); var due := Core.prizes_due()
	if due > 0: h.button(br, "Preise abholen", true, func(): Snd.play("inventory_coins"); Core.fetch_prizes(); h.cheer(Hud.GOLD, 34), Db.t("%d Preise warten") % due if due > 1 else "Ein Preis wartet")
	elif on: h.label(br.get_center() + Vector2(0, 8), "Kampf läuft", 24, Hud.GOLD, Db.font_title, 1)
	else: h.button(br, "Antreten", not Core.aside(), func(): if Core.enter_trial(): Snd.play("warcry"), "Anderswo wird noch gekämpft" if Core.aside() else "So oft ihr wollt. Jeden Preis gibt es einmal.")

func tile(r: Rect2, i: int, now: bool) -> void:
	var won: bool = i < Core.weekly.best; var deep := Core.trial_floor(i); var B: Dictionary = Core.BIOMES[Core.trial_biome(i)]; var c := r.get_center().x; h.dip(r); Ui.skin(h, "slot4" if now else "slot0", r)
	h.pages.shine(Vector2(c, r.position.y + 66), Vector2(r.size.x, 110), Color(Hud.GOLD if now else B.torch, 0.5 if now else 0.28)); h.lay(h.lay_o, h.lay_z)
	h.beast(B.boss, Vector2(c, r.position.y + 108), 82, 1.3, h.t + i if now else 0.0)
	if won: Ui.fill(h, r.grow(-4), Color(0.03, 0.03, 0.05, 0.55)); h.draw_polyline([Vector2(c - 17, r.position.y + 62), Vector2(c - 5, r.position.y + 75), Vector2(c + 19, r.position.y + 47)], Hud.GOOD, 6, true)
	h.label(r.position + Vector2(10, 25), str(i + 1), 20, Hud.GOLD if now or won else Hud.DIM, Db.font_title)
	h.label(Vector2(c, r.end.y - 11), Db.t("Ebene %d") % deep, 18, Hud.GOOD if won or deep <= Core.best - 10 else (Color("ffb07a") if deep <= Core.best + 5 else Color("ff7a5a")), Db.font_text, 1, r.size.x - 8)
	if i % 2:
		var p := Vector2(r.end.x - 23, r.position.y + 24); var got: bool = i / 2 < Core.weekly.paid; Ui.spot(h, p, 19, Color("0e0c12")); Ui.spot(h, p, 17, Color("2a2632") if not won or got else Color("7a5a20"))
		if got: h.draw_polyline([p + Vector2(-7, 0), p + Vector2(-2, 5), p + Vector2(8, -6)], Hud.DIM, 3, true)
		else:
			prize(i / 2, p, 24); var P: Array = Core.PRIZES[i / 2]; if P[0] != "item": h.label(p + Vector2(15, 24), str(P[1]), 17, Color("fff4dc"), Db.font_text, 2)

func pips(y: float) -> void: # ten of them, those felled in gold
	for i in Core.TRIAL_N: Ui.spot(h, Vector2(h.size.x / 2 - 72 + i * 16, y - 4), 6 if i % 2 else 4.5, Hud.GOLD if i < Core.trial.n else (Color("ff6a3a") if i == Core.trial.n else Color(1, 1, 1, 0.2)))
