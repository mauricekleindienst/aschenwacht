class_name Road extends RefCounted
## Journeys: the land somebody walks through, what they write home, and what they bring.
const SKY := [[Color("2a2140"), Color("a85a3c")], [Color("152238"), Color("4a7a86")], [Color("0c1024"), Color("4a3a72")]]
const LAND := [[Color("553040"), Color("3a2030"), Color("1d1218")], [Color("2c4a56"), Color("1c323c"), Color("0f1b20")], [Color("2e2a52"), Color("1e1b3a"), Color("0e0d1c")]]
const FIRST := "Der Hügel wird klein hinter mir."
const LAST := "Ich sehe schon euer Licht."
const NOTES := ["Frische Spuren im Staub. Nicht von uns.", "Rast an einer kalten Feuerstelle.", "Eine Meute. Ich nahm den langen Weg.", "Einer verkauft hier Dinge, die er nicht erklärt.", "Glocken. Hier steht keine Kirche.", "Brot geteilt mit einem Fremden.",
	"Die Truhe war offen. Leer war sie nicht.", "Nebel bis zu den Knien.", "Auf einem Baum geschlafen. Unten schnüffelte etwas.", "Ein Dorf ohne Türen.", "Der Fluss trägt Asche.", "Ein Name im Stein: einer von uns."]
var h: Hud
var back := {} # who has just come home: h, k, and the spoils in the order they are laid out
var back_t := 0.0

func _init(hud: Hud) -> void:
	h = hud

func ridge(r: Rect2, y: float, amp: float, wide: float, off: float, c: Color) -> void:
	var P := PackedVector2Array([r.position + Vector2(0, r.size.y)]); var n := 38
	for i in n + 1:
		var x := r.size.x * i / n; var u := (x + off) / wide
		P.append(r.position + Vector2(x, r.size.y * y - amp * (0.5 + 0.3 * sin(u) + 0.2 * sin(u * 2.7 + 1.3) + 0.12 * sin(u * 6.1))))
	P.append(r.end); h.draw_colored_polygon(P, c)

func land(r: Rect2, k: int, go: float) -> void: # `go` = how far they have walked, in picture points
	var a: Color = SKY[k][0]; var b: Color = SKY[k][1]
	h.draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [a, a, b, b])
	var m := Vector2(r.position.x + r.size.x * 0.66, r.position.y + r.size.y * 0.36); var s := r.size.y * 0.7; h.pages.shine(m, Vector2(s, s), Color(1, 0.85, 0.65, 0.5)); h.draw_circle(m, r.size.y * 0.09, Color("ffe9c8"), true, -1, true)
	ridge(r, 0.80, r.size.y * 0.46, 95, go * 0.10, LAND[k][0]); ridge(r, 0.90, r.size.y * 0.34, 60, go * 0.28, LAND[k][1])
	for i in 9: # what stands along the way
		var x := fposmod(i * 97.0 + sin(i * 7.3) * 40 - go * 0.6, r.size.x + 40) - 20; if x < 8 or x > r.size.x - 8: continue
		var f := r.position + Vector2(x, r.size.y * 0.90); var t := r.size.y * (0.22 + 0.10 * sin(i * 3.1)); var c: Color = LAND[k][2]
		if (i + k) % 3 == 2: h.draw_colored_polygon([f + Vector2(-5, 3), f + Vector2(-4, -t * 0.7), f + Vector2(2, -t * 0.8), f + Vector2(5, 3)], c)
		else: h.draw_colored_polygon([f + Vector2(-t * 0.28, 2), f + Vector2(0, -t), f + Vector2(t * 0.28, 2)], c)
	h.draw_rect(Rect2(r.position.x, r.position.y + r.size.y * 0.88, r.size.x, r.size.y * 0.12), LAND[k][2])

## Somebody of the watch, drawn on a menu. d = where they look: 5 to the right, 6 towards us.
func figure(who: int, foot: Vector2, k: float, what: String, d: int, t: float) -> void:
	var L: Array = Stage.LOOK[who]; h.draw_set_transform(foot, 0, Vector2(k, k * 0.5)); h.draw_circle(Vector2.ZERO, 13, Color(0, 0, 0, 0.4), true, -1, true); h.draw_set_transform(Vector2.ZERO)
	for part in ActorSprite.ORDER[d]:
		var n: String = L[1].get(part, ""); if n == "": continue
		var a: Dictionary = Db.anims[n].get(what, {}); if a.is_empty(): continue
		var i := int(t * 1000 / a.ms * a.n); i = int(pingpong(i, a.n - 1)) if a.type == "back_forth" else i % int(a.n)
		var q: Array = a.f[mini(i, a.f.size() - 1)][d]; h.draw_texture_rect_region(Db.tex(n), Rect2(foot - Vector2(q[4], q[5]) * k, Vector2(q[2], q[3]) * k), Rect2(q[0], q[1], q[2], q[3]), L[3] * Color(1.75, 1.7, 1.65))

func says(q: Dictionary, v: float) -> String: # the last line of the letter; the same journey always tells the same
	if v < 0.12: return FIRST
	if v > 0.9: return LAST
	return NOTES[posmod(int(q.start) * 7 + int(v * 7) * 5 + int(q.h), NOTES.size())]

func row(r: Rect2, q: Dictionary) -> void:
	var left := Core.trip_left(q); var v := 1 - left / Core.trip_len(q.k, q.h); var on := left > 0
	h.box(r, 0.5); var p := r.grow(-5); land(p, q.k, h.t * 26 if on else 400.0)
	h.draw_polygon([p.position, p.position + Vector2(p.size.x * 0.62, 0), Vector2(p.position.x + p.size.x * 0.5, p.end.y), Vector2(p.position.x, p.end.y)], [Color(0, 0, 0, 0.72), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.72)])
	var x0 := p.position.x + p.size.x * 0.5; figure(q.h, Vector2(lerpf(x0, p.end.x - 34, v) if on else x0 + 20, p.end.y - 10), clampf(r.size.y / 62.0, 1.2, 1.8), "run" if on else "stance", 5 if on else 6, h.t * 0.8)
	h.label(p.position + Vector2(14, 28), "%s: %s" % [Core.HEROES[q.h].n, Db.t(Core.TRIPS[q.k][0])], 23, Color("fff0d0"), Db.font_title, 0, p.size.x * 0.55)
	if on:
		h.para(p.position + Vector2(14, 50), p.size.x * 0.46, Db.t("„%s“") % Db.t(says(q, v)), 18, Color("e8dcc4"), 2); h.label(Vector2(p.end.x - 12, p.position.y + 25), Db.t("noch %s") % h.clock(left), 20, Hud.INK, Db.font_text, 2)
		if r.size.y > 100: Ui.meter(h, Rect2(p.position.x + 14, p.end.y - 20, p.size.x * 0.36, 12), v, Color("6aa0e0"))
		else: h.draw_rect(Rect2(p.position.x, p.end.y - 4, p.size.x, 4), Color(0, 0, 0, 0.6)); h.draw_rect(Rect2(p.position.x, p.end.y - 4, p.size.x * v, 4), Color("6aa0e0"))
	else:
		h.label(p.position + Vector2(14, 54), "Wieder da!", 20, Hud.GOOD); h.button(Rect2(r.end.x - 256, r.get_center().y - 31, 244, 62), "Willkommen heißen", true, func(): h.game.home(q))

# --- back home ---------------------------------------------------------------------------------
func welcome(q: Dictionary, got: Dictionary) -> void:
	var L: Array = [["gold", got.gold]]
	for it in got.items: L.append(["gear", it])
	if got.shards > 0: L.append(["shards", got.shards])
	for k in got.stones: L.append(["stone", k, got.stones[k]])
	for k in got.runes: L.append(["rune", k, got.runes[k]])
	back = {h = q.h, k = q.k, l = L, shown = 0}; back_t = h.t; h.over = {k = "home"}

func card() -> void:
	if back.is_empty(): h.over = {}; return
	var L: Array = back.l; var n := mini(L.size(), 10); var rows := ceili(n / 5.0); var r := h.card(478 + rows * 122, Db.t("%s ist zurück") % Core.HEROES[back.h].n); var age := h.t - back_t
	var p := Rect2(r.position.x + 20, r.position.y + 78, r.size.x - 40, 210); land(p, back.k, 400); h.draw_rect(p, Color("a9834a"), false, 2)
	var come := minf(1, age / 0.9); h.pages.shine(Vector2(p.get_center().x, p.end.y - 50), Vector2(300, 220), Color(1, 0.75, 0.4, 0.35 * come)); figure(back.h, Vector2(lerpf(p.position.x + 40, p.get_center().x, 1 - pow(1 - come, 2)), p.end.y - 20), 3.0, "run" if come < 1 else "stance", 5 if come < 1 else 6, h.t)
	h.label(Vector2(r.get_center().x, p.end.y + 34), Db.t("„%s“") % Db.t(Core.GIFT[back.h][2]), 21, Color("e8dcc4"), Db.font_text, 1, r.size.x - 50)
	var w := (r.size.x - 40) / 5.0; var seen := clampi(int((age - 0.9) / 0.22) + 1, 0, n) if age > 0.9 else 0
	if seen > back.shown: back.shown = seen; Snd.play(["inventory_coins", "inventory_metal", "inventory_gem"][mini(seen - 1, 2)], -6)
	for i in seen:
		var S: Array = L[i]; var in_row := mini(5, n - i / 5 * 5); var c := Vector2(r.get_center().x + (i % 5 - (in_row - 1) / 2.0) * w, p.end.y + 96 + i / 5 * 122); var z := 1 + 0.5 * pow(maxf(0, 1 - (age - 0.9 - i * 0.22) / 0.2), 2); var b := Rect2(c - Vector2(38, 38) * z, Vector2(76, 76) * z)
		if S[0] == "gear": h.pages.shine(c, Vector2(150, 150), Color(Core.RARITY[S[1].r][1], 0.35)); h.item_tile(b, S[1])
		else:
			Ui.skin(h, "slot1", b)
			if S[0] == "gold": h.draw_texture_rect(Db.icon(88), b.grow(-14), false)
			elif S[0] == "shards": h.draw_texture_rect(Db.icon(71), b.grow(-14), false)
			elif S[0] == "stone": h.draw_texture_rect(Db.icon(Core.STONES[S[1]][3]), b.grow(-12), false, Core.STONES[S[1]][4])
			else: h.draw_texture_rect(Db.icon(76), b.grow(-12), false, Core.RUNES[S[1].left(-1)][3])
		var tx: String = Core.short(S[1] * clampf((age - 0.9) / 0.6, 0, 1)) if S[0] == "gold" else ("+%d" % S[1] if S[0] == "shards" else (Db.t(Core.RARITY[S[1].r][0]) if S[0] == "gear" else "×%d" % S[2]))
		h.label(c + Vector2(0, 62), tx, 20, Hud.GOLD if S[0] == "gold" else (Core.RARITY[S[1].r][1] if S[0] == "gear" else Hud.INK), Db.font_text, 1, w - 6)
	var y := r.end.y - 92; var bw := (r.size.x - 52) / 2; var again: bool = not back.h in Core.party and Core.trips.size() < Core.trip_slots()
	h.button(Rect2(r.position.x + 20, y, bw, 68), "Weiter", true, func(): h.over = {})
	h.button(Rect2(r.end.x - 20 - bw, y, bw, 68), "Gleich wieder los", again, func(): if Core.send_off(back.h, back.k): Snd.play("inventory_cloth"); h.over = {}, Core.TRIPS[back.k][0])
