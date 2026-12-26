class_name Reborn extends RefCounted
## The way through the ash gate: the party walks into the fire, everything they were burns, and the first blessing is chosen on the other side.
const WALK := 2.6 # seconds until the fire has them
var h: Hud
var t := 0.0
var done := false # the fire has taken what it takes
var got := 0
var who: Array = []
var lost: Array = []
var took := -9.0
var pick := ""

func _init(hud: Hud) -> void:
	h = hud

func begin() -> void:
	t = 0; done = false; got = Core.reward(); who = Core.party.duplicate(); took = -9.0; h.over = {k = "reborn"}
	lost = [Core.party.reduce(func(s, i): return maxi(s, Core.lvl[i]), 0), Core.tree.reduce(func(s, q): return s + q.size(), 0), Core.gold]
	Snd.play("teleport", -4)

func through() -> void: # the fire takes them
	if done: return
	done = true; t = maxf(t, WALK); h.game.burn()

func card() -> void:
	t += minf(h.step, 0.1); var W := h.size.x; var H := h.size.y; var mid := Vector2(W / 2, H * 0.40)
	if not done and t >= WALK: through()
	h.draw_rect(Rect2(Vector2.ZERO, h.size), Color(0.035, 0.02, 0.03, minf(1, t * 3)))
	if done: after(W, H)
	else: before(W, H, mid)

func embers(n: int, H: float, W: float, a: float) -> void:
	for i in n: var u := fposmod(h.t * (0.09 + 0.05 * sin(i * 3.7)) + i * 0.137, 1); h.draw_circle(Vector2(fposmod(i * 173.0 + 34 * sin(h.t * 0.8 + i), W), H * (1.02 - u)), 1.4 + 1.8 * absf(sin(i * 1.9)), Color(1, 0.55 + 0.25 * sin(i), 0.25, a * sin(PI * u)))

func blaze(c: Vector2, high: float, wide: float) -> void: # tongues of fire, standing on c
	h.pages.shine(c - Vector2(0, high * 0.35), Vector2(wide * 3.4, high * 2.6), Color(1, 0.42, 0.12, 0.65))
	for pass_no in 2: # soft clouds of glow that rise and grow thin: first the red mantle, then the bright core
		var n := 26 if pass_no == 0 else 18
		for i in n:
			var u := fposmod(h.t * (0.75 + 0.35 * absf(sin(i * 5.3))) + i * 0.618, 1); var core := pass_no == 1; var spread := wide * (0.42 if not core else 0.24)
			var x := sin(i * 2.4) * spread * (1 - u * 0.8) + sin(h.t * 5 + i + u * 5) * wide * 0.05; var size := wide * (0.85 if not core else 0.52) * (1 - u * 0.75)
			var col := Color(0.95, 0.24, 0.05).lerp(Color(1, 0.5, 0.1), 1 - u) if not core else Color(1, 0.55, 0.15).lerp(Color(1, 0.93, 0.68), 1 - u)
			h.pages.shine(c + Vector2(x, -size * 0.28 - high * (0.95 if not core else 0.6) * u), Vector2(size, size * 1.45), Color(col, 0.75 * sin(PI * minf(1, u * 0.85 + 0.15))))

func before(W: float, H: float, mid: Vector2) -> void:
	var k := t / WALK; var foot := Vector2(W * 0.66, mid.y + 150); var big := 1 + 0.5 * k * k
	blaze(foot, 330 * big, 210 * big); embers(26, H, W, 0.8)
	h.draw_rect(Rect2(0, foot.y, W, 3), Color(1, 0.5, 0.2, 0.25))
	for i in who.size(): # one after the other into the light
		var u := clampf(k * 1.5 - i * 0.13, 0, 1); if u >= 1: continue
		h.road_book.figure(who[i], Vector2(lerpf(W * 0.02 - 20 * i, foot.x, u), foot.y + 10 + 8 * (i % 2)), 2.5, "run", 5, h.t * 0.9 + i * 0.3)
	for i in 3: # what they were rises as ash
		var a := clampf(k * 4 - i * 0.7, 0, 1) * clampf(4.0 - k * 4 + i * 0.3, 0, 1); var tx: String = [Db.t("Stufe %d") % lost[0], Db.t("%d Talente") % lost[1], Db.t("%s Gold") % Core.short(lost[2])][i]
		h.label(Vector2(W / 2, foot.y + 96 + i * 44 - 30 * k), tx, 30, Color(Color("ffb07a").lerp(Color("6a6068"), clampf(k * 2.4 - i * 0.4, 0, 1)), a), Db.font_title, 1)
	h.label(Vector2(W / 2, H * 0.13), "Was ihr wart, wird Asche.", 32, Color(1, 0.9, 0.75, minf(1, t * 2)), Db.font_title, 1, W - 40)
	h.draw_rect(Rect2(Vector2.ZERO, h.size), Color(1, 0.8, 0.55, pow(maxf(0, k - 0.8) / 0.2, 2)))
	h.area(Rect2(Vector2.ZERO, h.size), func(): if t > 0.5: through())

func after(W: float, H: float) -> void:
	var a := t - WALK; var fade := clampf(a * 1.6, 0, 1); var y := maxf(h.inset.y + 60, H * 0.5 - 520); embers(34, H, W, 0.9)
	blaze(Vector2(W / 2, y + 236), 150, 120)
	for i in who.size(): h.road_book.figure(who[i], Vector2(W / 2 + (i - (who.size() - 1) / 2.0) * 96, y + 250 + 10 * (i % 2)), 2.0, "stance", 6, h.t * 0.7 + i)
	h.label(Vector2(W / 2, y + 40), "Aus der Asche", 46, Color(Color("ffb07a"), fade), Db.font_title, 1); h.label(Vector2(W / 2, y + 302), Db.t("Durchgang %d") % (Core.runs + 1), 22, Color(Hud.DIM, fade), Db.font_text, 1)
	var now := clampf((a - 0.4) / 0.9, 0, 1); h.label(Vector2(W / 2, y + 366), Db.t("%s Asche") % Core.short(roundf(Core.ash - got * (1 - now) if now < 1 else float(Core.ash))), 44, Hud.GOLD, Db.font_title, 1)
	h.label(Vector2(W / 2, y + 402), "Wählt euren Segen. Er wirkt für immer.", 22, Hud.INK, Db.font_text, 1, W - 40)
	var L: Array = ["kraft", "herz", "xp" if Core.runs < 2 or Core.boon("pfad") >= Core.BOONS.pfad[4] else "pfad"]; var w := (W - 32) / 3
	for i in 3:
		var k: String = L[i]; var B: Array = Core.BOONS[k]; var in_t := clampf((a - 0.7 - i * 0.15) / 0.25, 0, 1); if in_t <= 0: continue
		var r := Rect2(16 + w * i, y + 424 + 40 * pow(1 - in_t, 2), w, 268).grow(-5); var cost := Core.boon_cost(k); var can: bool = Core.boon(k) < B[4] and Core.ash >= cost; var n := Core.boon(k); var c := Vector2(r.get_center().x, r.position.y + 72); var hit := maxf(0, 1 - (h.t - took) / 0.5) if pick == k else 0.0
		h.dip(r); h.box(r, 0.7 if can else 0.4); if can or hit > 0: h.pages.shine(c, Vector2(190, 190) * (1 + hit), Color(1, 0.5, 0.2, 0.45 + 0.5 * hit))
		h.pages.medal(c, 46 + 8 * hit, Ui.t("sp_" + Pages.BOON_PIC[k]), can or n > 0, Color("ff8a3a") if can else Pages.RIM[0])
		h.label(Vector2(c.x, r.position.y + 150), B[0], 23, Color("fff0d0"), Db.font_title, 1, w - 20); h.label(Vector2(c.x, r.position.y + 180), B[1], 19, Hud.INK, Db.font_text, 1, w - 20)
		h.label(Vector2(c.x, r.position.y + 212), Db.t("Stufe %d") % n if n else "", 20, Hud.GOOD, Db.font_text, 1); h.label(Vector2(c.x, r.end.y - 18), Db.t("%s Asche") % Core.short(cost), 22, Color("ffb07a") if can else Color("8a7060"), Db.font_text, 1); h.lay(h.lay_o, h.lay_z)
		if i == 0: h.mark("bless", r)
		h.area(r, func(): if Core.buy_boon(k): pick = k; took = h.t; Snd.play("inventory_gem"); Snd.play("rune", -6); h.juice.burst(c, Color("ff8a4a"), 40, 320); h.game.buzz(30))
	var z := y + 716; if a > 1.2:
		var far := Core.known_to(); if far > 1: h.para(Vector2(50, z + 22), W - 100, Db.t("Ihr kennt den Weg: Bis Ebene %d reicht eine Welle je Ebene, und sie zählt dreifach.") % far, 21, Hud.GOOD, 3)
		if Core.can_swear(): # a harder way down for more ash, for those who want it
			h.label(Vector2(W / 2, z + 96), "Wollt ihr einen Eid schwören? Er gilt für diesen Abstieg.", 20, Hud.DIM, Db.font_text, 1, W - 40); var i := 0
			for k in Core.OATHS:
				var O: Array = Core.OATHS[k]; var r := Rect2(16 + w * i, z + 110, w, 132).grow(-5); i += 1; var on: bool = Core.oath == k; h.dip(r); h.box(r, 0.95 if on else 0.45)
				h.label(Vector2(r.get_center().x, r.position.y + 34), O[0], 21, Color("fff0d0") if on else Hud.INK, Db.font_title, 1, w - 20); h.para(r.position + Vector2(16, 60), w - 42, O[1], 18, Hud.INK if on else Hud.DIM, 2)
				h.label(Vector2(r.get_center().x, r.end.y - 12), Db.t("+%d%% Asche") % roundi(O[3] * 100), 20, Hud.GOOD if on else Color("ffb07a"), Db.font_text, 1); h.lay(h.lay_o, h.lay_z)
				h.area(r, func(): Core.swear(k); Snd.play("rune" if Core.oath else "inventory_gem", -4); h.game.buzz(40))
		h.button(Rect2(W / 2 - 180, z + 262, 360, 76), "Losziehen", true, func(): h.over = {}; h.tab = "group"; h.game.wake())
