class_name Spoils extends RefCounted
## What a night, a map or the labyrinth brought home: every find springs up on its own, then all of it flies into the bag.
const EACH := 0.17 # between two finds
const STAY := 1.9 # so long the full row stays to be looked at
const OFF := 0.45
const ROW := 5
var h: Hud
var L: Array = [] # [kind, what, how many]
var at := 0.0 # its own clock
var heard := 0

func _init(hud: Hud) -> void:
	h = hud

func open(q: Dictionary) -> void:
	if L: away()
	L = []; at = 0; heard = 0
	for k in ["ash", "shards"]: if q[k] > 0: L.append([k, "", q[k]])
	for k in q.stones: L.append(["stone", k, q.stones[k]])
	for k in q.runes: L.append(["rune", k, q.runes[k]])
	for k in q.frags: L.append(["frag", k, q.frags[k]])
	var G: Array = q.items.duplicate(); G.sort_custom(func(a, b): return a.r < b.r); G = G.slice(-6); var room := ROW * 2 - G.size() # the best comes last
	L = L.slice(0, room); for it in G: L.append(["gear", it, 1])
	h.finds = h.finds.filter(func(it): return it.r == 4 or not holds(it))
func holds(it: Dictionary) -> bool:
	return L.any(func(q): return q[0] == "gear" and is_same(q[1], it))
func full() -> float:
	return L.size() * EACH
func on() -> bool:
	return not L.is_empty()

func tint(q: Array) -> Color:
	match q[0]:
		"ash": return Color("ff7a4a")
		"shards": return Color("b8d4ff")
		"stone": return Core.STONES[q[1]][4]
		"rune": return Core.RUNES[q[1].left(-1)][3]
		"frag": return Atlas.FRAG_C[q[1]]
	return Core.RARITY[q[1].r][1]
func step(dt: float) -> void:
	if L and at > 0 and h.busy(): away() # the next venture has begun
	if L.is_empty() or h.over or h.busy() or h.ban[3] < 1.5 or at == 0 and h.guide.shown != "" and h.guide.shown != h.guide.rest: return
	at += dt; var n := clampi(int(at / EACH) + 1, 0, L.size())
	if n > heard:
		heard = n; var q: Array = L[n - 1]; var r: int = q[1].r if q[0] == "gear" else 0; Snd.play("inventory_metal" if q[0] == "gear" else ("inventory_gem" if q[0] in ["stone", "rune", "frag"] else "inventory_coins"), -7 + r * 2)
		if r >= 3: h.juice.burst(spot(n - 1), tint(q), 24, 320); h.game.buzz(30)
	if at > full() + STAY + OFF: away()
func away() -> void:
	L = []; at = 0; heard = 0

func spot(i: int) -> Vector2:
	var row := i / ROW; var rows := ceili(L.size() / float(ROW)); var in_row := mini(ROW, L.size() - row * ROW)
	return h.find_spot() + Vector2((i % ROW - (in_row - 1) / 2.0) * 112, (row - (rows - 1) / 2.0) * 122 - 8)
func draw() -> void:
	if L.is_empty() or at <= 0 or h.over: return
	var go := maxf(0, at - full() - STAY); var a := minf(1, at * 5) * (1 - minf(1, go / OFF)); var c := h.find_spot(); var rows := ceili(L.size() / float(ROW)); var high := 74.0 + (rows - 1) * 61; var W := h.room.x
	var dark := Color(0.02, 0.02, 0.04, 0.8 * a); var no := Color(0, 0, 0, 0); var gold := Color(Hud.GOLD, 0.8 * a)
	h.draw_rect(Rect2(W * 0.14, c.y - high, W * 0.72, high * 2), dark)
	for q in [[0.14, 0.0], [0.86, 1.0]]: h.draw_polygon([Vector2(W * q[0], c.y - high), Vector2(W * q[1], c.y - high), Vector2(W * q[1], c.y + high), Vector2(W * q[0], c.y + high)], [dark, no, no, dark])
	for v in [-high, high]: for q in [0.02, 0.98]: h.draw_primitive([Vector2(W / 2, c.y + v - 1.5), Vector2(W * q, c.y + v), Vector2(W / 2, c.y + v + 1.5)], [gold, Color(gold, 0), gold], [])
	var bag := Vector2(h.edge + 216 if h.wide else W * 0.3, h.room.y - h.inset.w - 60)
	for i in L.size():
		var age := at - i * EACH; if age < 0: break
		var q: Array = L[i]; var off := clampf((go - i * 0.02) / (OFF - 0.2), 0, 1); if off >= 1: continue
		var p := spot(i).lerp(bag, off * off); var z := (1 + 0.8 * exp(-age * 10) * cos(age * 18)) * (1 - 0.6 * off); var good: bool = q[0] == "gear" and q[1].r >= 3
		if good: h.shine(p, 92 * minf(1, age * 4) * (1 - off), tint(q), 0.5, 9)
		tile(q, p, 68 * z)
		if off <= 0: h.label(p + Vector2(0, 58), Db.t(Core.RARITY[q[1].r][0]) if q[0] == "gear" else "+" + Core.short(maxi(1, q[2] * minf(1, age * 3))) if q[2] > 9 else "+%d" % q[2], 20, tint(q).lerp(Color.WHITE, 0.25), Db.font_text, 1, 108)
	h.area(Rect2(20, c.y - high, W - 40, high * 2), func(): at = maxf(at, full() + STAY))
func tile(q: Array, p: Vector2, s: float) -> void:
	var b := Rect2(p - Vector2(s, s) / 2, Vector2(s, s))
	if q[0] == "gear": h.item_tile(b, q[1]); return
	if q[0] == "frag": h.atlas.frag(p, q[1], s / 2, true); return
	Ui.skin(h, "slot1", b); var g := b.grow(-s * 0.17)
	match q[0]:
		"ash": h.draw_texture_rect(Ui.t("sp_fire"), g, false)
		"shards": h.draw_texture_rect(Db.icon(71), g, false)
		"stone": h.draw_texture_rect(Db.icon(Core.STONES[q[1]][3]), g, false, Core.STONES[q[1]][4])
		"rune": h.draw_texture_rect(Db.icon(Camp.ICON.rune), g, false, Core.RUNES[q[1].left(-1)][3])
