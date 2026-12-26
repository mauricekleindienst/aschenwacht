class_name Night extends RefCounted
## Everything on screen about the long night: its page, the sky with twenty hours, and the choice between two hours.
const SIGN := {ash = "Asche", shards = "Splitter", stone = "Steine", rune = "Runen"}
const SAVED := {ash = "Asche %s", shards = "Splitter %s", stone = "Steine %s", rune = "Runen %s"}
var h: Hud

func _init(hud: Hud) -> void:
	h = hud

func icon(k: String, c: Vector2, s: float) -> void:
	var r := Rect2(c - Vector2(s, s) / 2, Vector2(s, s))
	match k:
		"ash": h.draw_texture_rect(Ui.t("sp_fire"), r, false)
		"shards": h.draw_texture_rect(Db.icon(71), r, false)
		"stone": var S: Array = Core.STONES.kraft; h.draw_texture_rect(Db.icon(S[3]), r, false, S[4])
		"rune": h.draw_texture_rect(Db.icon(Camp.ICON.rune), r, false, Core.RUNES.sturm[3])

## What lies in a pot: signs with numbers, in the middle of `c`.
func pot(c: Vector2, P: Dictionary, s := 30.0, fs := 22, col := Hud.INK, plus := false) -> void:
	var L: Array = Core.POT.filter(func(k): return P[k] > 0); if L.is_empty(): L = ["ash"]
	var T := L.map(func(k): return ("+" if plus else "") + Core.short(P[k])); var wide := 0.0
	for t in T: wide += s + 5 + Db.font_text.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 16
	var x := c.x - (wide - 16) / 2
	for i in L.size():
		icon(L[i], Vector2(x + s / 2, c.y), s); h.label(Vector2(x + s + 5, c.y + fs * 0.34), T[i], fs, col); x += s + 21 + Db.font_text.get_string_size(T[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x

func torch(c: Vector2, on: bool) -> void:
	h.draw_line(c + Vector2(-3, 20), c + Vector2(1, -2), Color("6a4526") if on else Color("35313c"), 7, true); h.draw_line(c + Vector2(-5, 0), c + Vector2(6, -1), Color("8a8494") if on else Color("45424d"), 5, true)
	if on: h.pages.shine(c - Vector2(0, 10), Vector2(64, 64), Color(1, 0.5, 0.15, 0.7)); blaze(c - Vector2(0, 1), 0.42)

func blaze(f: Vector2, k: float) -> void:
	for i in 3: var z: float = k * (1 - i * 0.3); var u := sin(h.t * (7 + i * 2) + i + f.x) * 4 * z; h.draw_colored_polygon(PackedVector2Array([f + Vector2(-15 * z, -4 * k), f + Vector2(-13 * z, -20 * z), f + Vector2(u, -58 * z + u), f + Vector2(12 * z, -22 * z), f + Vector2(15 * z, -4 * k)]), [Color("e8541c"), Color("ff9a30"), Color("ffe48a")][i])

## The sky over the fire. The hours climb from the left and sink to the right, where one day it may get light again.
func sky(r: Rect2, now: int) -> void:
	dusk(r, now)
	hours(r, now)
func dusk(r: Rect2, now := 0) -> void: # the sky, the stars and the hills
	var a := Color("0a0d22"); var b := Color("2a2348"); var d := Color("8a4a3a").lerp(b, 0.25 if now >= Core.DAWN - 2 else 0.6)
	h.draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [a, a.lightened(0.04), d, b])
	for i in (46 if r.size.x > 500 else 18): # the same stars every night
		var p := r.position + Vector2(fposmod(i * 137.5, 1000) / 1000 * r.size.x, fposmod(i * 61.8 + i * i * 3.1, 100) / 100 * r.size.y * 0.72); Ui.spot(h, p, 1.0 + 0.8 * float(i % 5 == 0), Color(1, 1, 1, 0.25 + 0.3 * absf(sin(h.t * 0.6 + i * 1.7))))
	h.road_book.ridge(r, 0.86, r.size.y * 0.30, 110, 40, Color("1c1a36")); h.road_book.ridge(r, 0.95, r.size.y * 0.24, 70, 260, Color("12111f"))
func hours(r: Rect2, now: int) -> void:
	var c := Vector2(r.get_center().x, r.end.y + 44); var R := Vector2(r.size.x * 0.455, r.size.y * 0.98)
	for i in Core.DAWN:
		var n := i + 1; var p := c + Vector2.from_angle(PI + PI * (0.10 + 0.80 * i / (Core.DAWN - 1))) * R; var held := n <= Core.longest; var great := n % 5 == 0; var s := 8.5 if great else 5.5
		if great: h.pages.shine(p, Vector2(54, 54), Color(1, 0.7, 0.3, 0.5 if held else 0.16))
		Ui.spot(h, p, s + 2.5, Color(0, 0, 0, 0.6)); Ui.spot(h, p, s + 0.3, Hud.GOLD if held else (Color("6d6a90") if great else Color("4a4870")))
		if n == now: h.draw_circle(p, s + 6 + 1.5 * sin(h.t * 4), Color("fff0c8"), false, 2.5, true)
		if great or n == now: h.label(p + Vector2(0, 34 if n < Core.DAWN else -18), str(n), 19, Color("fff0d0") if held or n == now else Color("8a88a8"), Db.font_text, 1)

func fire(f: Vector2, who: Array) -> void: # those who keep it, around it
	h.pages.shine(f - Vector2(0, 14), Vector2(420, 210), Color(1, 0.5, 0.18, 0.55 + 0.06 * sin(h.t * 9)))
	for i in who.size(): h.road_book.figure(who[i], f + [Vector2(-66, 8), Vector2(66, 8), Vector2(-128, 2), Vector2(128, 2)][i], 1.5, "stance", [5, 7, 5, 7][i], h.t * 0.7 + i * 0.6)
	for s in [-1, 1]: h.draw_line(f + Vector2(-20 * s, 3), f + Vector2(18 * s, -7), Color("4a2c18"), 7, true)
	blaze(f, 1.0)

# --- the page ----------------------------------------------------------------------------------
func page() -> void:
	var W := h.size.x; var y := h.y0 + 76
	if Core.record < Core.NIGHT_AT:
		h.pages.locked("Die lange Nacht", Core.NIGHT_AT, Db.t("Haltet ein Feuer, Stunde um Stunde. Jede füllt den Topf. Wer zu lange bleibt, verliert das meiste davon."), "night"); return
	var on: bool = not Core.night.is_empty(); var r := Rect2(18, y, W - 36, 262); sky(r, Core.night.h if on else 0); fire(Vector2(r.get_center().x, r.end.y - 26), Core.party); Ui.skin(h, "rim", r)
	if on: run(Rect2(18, y + 272, W - 36, 268)); return
	h.label(r.position + Vector2(18, 34), "Längste Wacht", 19, Hud.INK); h.label(r.position + Vector2(18, 66), Db.t("%d Stunden") % Core.longest if Core.longest != 1 else "1 Stunde", 27, Hud.GOLD, Db.font_title)
	for i in Core.TORCHES: torch(Vector2(r.end.x - 34 - 40 * i, r.position.y + 36), i < Core.torches_left())
	y += 272; var w := (W - 44) / 2; var a := Rect2(18, y, w, 92); var b := Rect2(26 + w, y, w, 92); h.box(a); h.box(b)
	h.label(a.position + Vector2(16, 32), "Für immer", 19, Hud.DIM); h.label(a.position + Vector2(16, 64), Db.t("+%d%% Angriff und Leben") % roundi(Core.WATCH * 100 * Core.longest), 23, Hud.GOLD, Db.font_title, 0, w - 28); h.label(Vector2(a.end.x - 14, a.position.y + 32), Db.t("+%d%% je neuer Stunde") % roundi(Core.WATCH * 100), 18, Hud.GOOD, Db.font_text, 2)
	var great := (Core.longest / 5 + 1) * 5; h.label(b.position + Vector2(16, 32), "Als Nächstes", 19, Hud.DIM); h.label(b.position + Vector2(16, 64), Db.t("Stunde %d: Legendäres") % great if great <= Core.DAWN else "Ihr habt den Morgen gesehen", 23, Core.RARITY[4][1] if great <= Core.DAWN else Hud.GOLD, Db.font_title, 0, w - 28)
	y += 100; var n := Core.first_hour(); var q := Rect2(18, y, W - 36, 84); h.box(q); h.para(q.position + Vector2(16, 30), q.size.x - 32, Db.t("Ihr beginnt in Stunde %d, das ist wie Ebene %d. Nach jeder Stunde wählt ihr: heimgehen oder unter einer neuen Last bleiben.") % [n, Core.hour_floor(n)], 21, Hud.INK, 3)
	y += 94; var why := Core.night_why(); var br := Rect2(18, y, W - 36, 76); h.mark("night", br)
	h.button(br, "Fackel entzünden", why == "" and not Core.aside(), func(): if Core.light(): Snd.play("burn"); h.cheer(Color("ff9a40"), 34), why if why else "Kostet eine Fackel. Jeden Tag gibt es eine neue.")

func run(b: Rect2) -> void: # while they hold it: the pot, the burdens, the wounds
	h.box(b, 0.6); var N: Dictionary = Core.night; h.label(b.position + Vector2(20, 36), Db.t("Stunde %d") % N.h, 25, Color("fff0d0"), Db.font_title); h.label(Vector2(b.end.x - 20, b.position.y + 35), Db.t("%d Stunden gehalten") % (N.h - N.from + int(N.at == "choice")), 20, Hud.DIM, Db.font_text, 2)
	var n: int = Core.team.size(); var w := minf(96, (b.size.x - 40) / n)
	for i in n:
		var m: Dictionary = Core.team[i]; var q := Rect2(b.position.x + 20 + w * i, b.position.y + 52, w - 14, 70); var v := clampf(m.hp / m.max, 0, 1); h.face(q, m.h, m.up); Ui.skin(h, "rim", q); Ui.meter(h, Rect2(q.position.x, q.end.y + 5, q.size.x, 13), v if m.up else 0.0, Color("58c850") if v > 0.5 else (Color("e0a030") if v > 0.25 else Color("e04a30")))
	var p := Rect2(b.end.x - 262, b.position.y + 52, 242, 88); Ui.skin(h, "trough", p); h.label(Vector2(p.get_center().x, p.position.y + 28), "Im Topf", 19, Hud.GOLD, Db.font_title, 1); pot(p.get_center() + Vector2(0, 14), N.pot, 26, 20)
	h.label(b.position + Vector2(20, 176), "Lasten", 21, Color("ff9a78"), Db.font_title)
	if N.af.is_empty(): h.label(b.position + Vector2(20, 206), "Noch keine. Mit jeder Stunde kommt eine dazu.", 19, Hud.DIM, Db.font_text, 0, b.size.x - 40)
	else: h.para(b.position + Vector2(20, 202), b.size.x - 40, "  ·  ".join(N.af.keys().map(func(k): return Trek.text(k, N.af[k]))), 19, Hud.INK, 3)

# --- in the fight ------------------------------------------------------------------------------
func pips(y: float) -> void: # the waves of this hour, and what is in the pot
	var W := h.size.x
	for i in 3: var big: bool = i == 2 and Core.boss_hour(); h.draw_circle(Vector2(W / 2 - 18 + i * 18, y - 4), 7 if big else 5, Hud.GOLD if i < Core.night.step else (Color("ff6a3a") if big else Color(1, 1, 1, 0.2)), true, -1, true)

func inside(y: float) -> void: # stay or go
	var N: Dictionary = Core.night; if N.at == "fight": return
	var W := h.size.x; var r := Rect2(16, y, W - 32, 336); Ui.skin(h, "pop", r.grow(5), Color.WHITE, 0.6); var w := (r.size.x - 30) / 2
	h.label(Vector2(W / 2, y + 36), Db.t("Stunde %d ist gehalten") % N.h, 27, Hud.GOLD, Db.font_title, 1); var next: int = N.h + 1; var foe := Db.t("Die nächste ist wie Ebene %d, und ein Wächter kommt.") if next % 3 == 0 else Db.t("Die nächste ist wie Ebene %d."); h.label(Vector2(W / 2, y + 68), foe % Core.hour_floor(next), 21, Hud.GOOD if Core.hour_floor(next) <= Core.best - 5 else (Color("ffb07a") if Core.hour_floor(next) <= Core.best + 5 else Color("ff7a5a")), Db.font_text, 1, r.size.x - 36)
	for i in 2:
		var o: Dictionary = N.offers[i]; var q := Rect2(r.position.x + 10 + (w + 10) * i, y + 82, w, 146); h.dip(q); h.plate(q, "btn"); var c := q.get_center().x; var T := h.split_two(Trek.text(o.k, o.v), w - 22, 19)
		for l in T.size(): h.draw_string(Db.font_text, Vector2(q.position.x + 6, q.position.y + (30 if T.size() > 1 else 41) + 22 * l), T[l], HORIZONTAL_ALIGNMENT_CENTER, w - 12, 19, Color("ffb090"))
		h.draw_rect(Rect2(q.position.x + 24, q.position.y + 66, w - 48, 1), Color(1, 1, 1, 0.14)); h.label(Vector2(c, q.position.y + 91), Db.t("Mehr %s") % Db.t(SIGN[o.p]), 20, Hud.GOLD, Db.font_title, 1, w - 16)
		pot(Vector2(c, q.position.y + 118), Core.promise(i), 26, 20, Color("fff4dc"), true); h.lay(h.lay_o, h.lay_z); h.area(q, func(): answer(i))
	var a := Rect2(r.position.x + 10, y + 236, w, 78); var b := Rect2(a.end.x + 10, y + 236, w, 78); h.mark("home", b)
	h.button(a, "Holz nachlegen", N.wood > 0, func(): answer(2), "alle heil, halber Lohn, keine Last" if N.wood else "das Holz ist verbraucht")
	h.dip(b); h.plate(b, "btn"); h.label(Vector2(b.get_center().x, b.position.y + 32), "Heimgehen", 23, Color("fff4dc"), Db.font_title, 1); pot(Vector2(b.get_center().x, b.position.y + 55), N.pot, 24, 20, Hud.GOOD); h.lay(h.lay_o, h.lay_z); h.area(b, func(): Snd.play("inventory_coins"); Core.go_home())
	Ui.meter(h, Rect2(r.position.x + 14, r.end.y - 16, r.size.x - 28, 8), N.t / Core.NIGHT_WAIT, Color("b8893a"))

func answer(i: int) -> void:
	Snd.play("warcry" if i < 2 else "burn", -5); Core.next_hour(i)
