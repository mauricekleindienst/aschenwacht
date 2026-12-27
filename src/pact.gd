class_name Pact extends RefCounted
## Two heroes who strike as one. Skills and reactions fill the bond; when it is full a touch sets it free, or it goes off by itself.
const AT := 15 # floor from which bonds exist
const WAIT := 10.0 # so long a full bond waits for a touch
const TOUCH := 1.5 # a touch makes it stronger
const FULL := 100.0
## name and what it does. all, one, many (hits) in times of the attack of both, the rest in seconds or shares of life
const PAIRS := {
	"01": ["Glühende Klinge", {all = 5.0, burn = 6.0}], "02": ["Geweihter Wall", {all = 2.6, heal = 0.35, wall = 4.0}], "03": ["Treibjagd", {one = 15.0}],
	"04": ["Gletscherschlag", {all = 4.0, freeze = 2.2}], "05": ["Donnerhammer", {many = 9, hit = 1.9, shock = 6.0}], "12": ["Heilige Flamme", {all = 4.0, burn = 6.0, heal = 0.2}],
	"13": ["Phönixpfeil", {one = 12.0, burn = 8.0}], "14": ["Dampfsturm", {all = 5.4}], "15": ["Flammengewitter", {many = 12, hit = 1.7, burn = 5.0}],
	"23": ["Lied des Waldes", {all = 2.6, heal = 0.3, haste = 7.0}], "24": ["Stille Nacht", {all = 3.0, freeze = 2.8, heal = 0.2}], "25": ["Zorn des Himmels", {many = 10, hit = 2.0, shock = 5.0}],
	"34": ["Frostregen", {many = 11, hit = 1.7, slow = 6.0}], "35": ["Sturmpfeil", {one = 13.0, shock = 8.0}], "45": ["Polarsturm", {all = 4.2, freeze = 1.6, shock = 6.0}]}
var h: Hud
var cut := 9.0 # seconds since two of them stepped forward
var who: Array = []
var name_now := ""

func _init(hud: Hud) -> void:
	h = hud

static func key(a: int, b: int) -> String:
	return "%d%d" % [mini(a, b), maxi(a, b)]

static func words(k: String) -> String:
	var P: Dictionary = PAIRS[k][1]; var L: Array = []; var pc := func(v: float) -> int: return roundi(v * 100)
	if P.has("all"): L.append(Db.t("%d%% auf alle") % pc.call(P.all))
	if P.has("one"): L.append(Db.t("%d%% auf einen") % pc.call(P.one))
	if P.has("many"): L.append(Db.t("%d Treffer mit je %d%%") % [P.many, pc.call(P.hit)])
	for q in [["burn", "setzt in Brand"], ["freeze", "friert ein"], ["shock", "schockt"], ["slow", "verlangsamt"], ["wall", "schützt alle"], ["haste", "beschleunigt alle"]]: if P.has(q[0]): L.append(Db.t(q[1]))
	if P.has("heal"): L.append(Db.t("heilt alle um %d%%") % pc.call(P.heal))
	return ", ".join(L)

func half(c: Vector2, r: float, i: int, right: bool, bright: Color) -> void: # half a face in half a circle
	var p := PackedVector2Array(); var uv := PackedVector2Array(); var tx := Ui.t("por_" + Hud.FACE[i]); var T := tx.get_size(); var from: Vector2 = Hud.CROP[i]
	for q in 21:
		var d := Vector2.from_angle((-PI / 2 if right else PI / 2) + PI * q / 20); p.append(c + d * r); uv.append((from + Vector2(110, 110) + Vector2(d.x * 88 + (-44 if right else 44), d.y * 100)) / T)
	h.draw_polygon(p, [bright], Ui.inside(tx, uv), Ui.page)

func gauge() -> void: # on the edge of the fight
	var P := Core.bonded(); if P.is_empty() or h.busy(): return
	var c := Vector2(50, h.y0 - 160); var full: bool = Core.accord >= FULL; var r := 33.0 + (3 * sin(h.t * 7) if full else 0.0); var a: Color = Core.EL[Core.HEROES[P[0]].el]; var b: Color = Core.EL[Core.HEROES[P[1]].el]
	if full: h.pages.shine(c, Vector2(190, 190), Color(a.lerp(b, 0.5), 0.75)); h.shine(c, 74, a.lerp(b, 0.5).lightened(0.3), 0.5, 10)
	Ui.spot(h, c, r + 8, Color(0.05, 0.05, 0.07, 0.92)); var dull := Color.WHITE if full else Color(0.55, 0.53, 0.56)
	half(c, r, P[0], false, dull); half(c, r, P[1], true, dull); h.draw_line(c - Vector2(0, r), c + Vector2(0, r), Color(0, 0, 0, 0.8), 3, true)
	h.draw_arc(c, r + 4, 0, TAU, 48, Color("34323c"), 6, true); var f := clampf(h.roll("accord", Core.accord) / FULL, 0, 1)
	for s in 2: if f > 0.01: h.draw_arc(c, r + 4, PI / 2, PI / 2 + (PI * f if s == 0 else -PI * f), 26, a if s == 0 else b, 6, true)
	if full: h.label(c + Vector2(r + 16, 8), "Jetzt!", 24, Color("fff0c0"), Db.font_title)
	h.mark("bond", Rect2(c - Vector2(46, 46), Vector2(92, 92)))
	h.area(Rect2(c - Vector2(48, 48), Vector2(96, 100)), func():
		if Core.accord >= FULL:
			if Core.unite(true): h.game.buzz(60)
		else: h.over = {k = "bond"})

func step_up(e: Dictionary) -> void:
	who = [e.a, e.b]; cut = 0.0; name_now = PAIRS[key(e.a, e.b)][0]

func cut_in() -> void: # both faces sweep across the picture
	if cut > 1.5: return
	cut += h.step; var k := clampf(cut / 0.16, 0, 1); var off := clampf((cut - 1.15) / 0.3, 0, 1); var W := h.room.x; var y := h.inset.y + 190; var H := 190.0
	for s in 2:
		var i: int = who[s]; var c: Color = Core.EL[Core.HEROES[i].el]; var dx := (1 - k * k) * W + off * off * W; var x := -dx if s == 0 else W * 0.5 + dx; var tilt := 34.0; var drift := cut * 14 * (1 if s == 0 else -1)
		var Q := PackedVector2Array([Vector2(x - (0 if s == 0 else tilt), y + (0 if s == 0 else H)), Vector2(x + (0 if s == 0 else tilt), y), Vector2(x + W * 0.5 + (tilt if s == 0 else 0), y), Vector2(x + W * 0.5 - (tilt if s == 0 else 0), y + H)])
		if s == 0: Q = PackedVector2Array([Vector2(x, y), Vector2(x + W * 0.5 + tilt, y), Vector2(x + W * 0.5 - tilt, y + H), Vector2(x, y + H)])
		else: Q = PackedVector2Array([Vector2(x + tilt, y), Vector2(x + W * 0.5, y), Vector2(x + W * 0.5, y + H), Vector2(x - tilt, y + H)])
		h.draw_polygon(Q, [Color(c.darkened(0.72), 0.94), Color(c.darkened(0.35), 0.94), Color(c.darkened(0.45), 0.94), Color(c.darkened(0.8), 0.94)] if s == 0 else [Color(c.darkened(0.35), 0.94), Color(c.darkened(0.72), 0.94), Color(c.darkened(0.8), 0.94), Color(c.darkened(0.45), 0.94)])
		var tx := Ui.t("por_" + Hud.FACE[i]); var w := 200.0; var fx := x + drift + (36.0 if s == 0 else W * 0.5 - 36 - w)
		h.draw_texture_rect_region(tx, Rect2(fx, y, w, H), Rect2(Hud.CROP[i], Vector2(220, 220 * H / w)))
		for q in 5: var ly := y + 18 + 36 * q; var lx := fposmod(cut * 900 + q * 170, W * 0.5); h.draw_line(Vector2(x + lx, ly), Vector2(minf(x + lx + 70, x + W * 0.5 - tilt), ly), Color(1, 1, 1, 0.16), 2)
		h.draw_line(Q[0], Q[1], c.lightened(0.3), 3, true); h.draw_line(Q[3], Q[2], c.lightened(0.3), 3, true)
	if off <= 0: Ui.fill(h, Rect2(0, y + H - 2, W, 46), Color(0, 0, 0, 0.72 * k)); h.label(Vector2(W / 2, y + H + 33), name_now, 32, Color(Color("fff0c0"), k), Db.font_title, 1, W - 40)

func card() -> void: # which two of the party belong together
	var up: Array = Core.party.duplicate(); up.sort(); var L: Array = []; for i in up.size(): for j in range(i + 1, up.size()): L.append([up[i], up[j]])
	var r := h.card(196 + 92 * L.size(), "Bündnis"); var now := Core.bonded(); h.para(r.position + Vector2(28, 86), r.size.x - 56, "Fähigkeiten und Reaktionen laden es auf. Tippt, wenn es leuchtet: Dann wirkt es um die Hälfte stärker.", 20, Hud.DIM, 3)
	for n in L.size():
		var q: Array = L[n]; var k := key(q[0], q[1]); var b := Rect2(r.position.x + 20, r.position.y + 156 + 92 * n, r.size.x - 40, 84); var on := q == now; h.dip(b); h.plate(b, "btn"); if on: h.box(b, 0.9)
		var c := b.position + Vector2(46, 42); half(c, 32, q[0], false, Color.WHITE); half(c, 32, q[1], true, Color.WHITE); Ui.ring(h, c, 32)
		h.label(b.position + Vector2(94, 34), PAIRS[k][0], 24, Hud.GOLD if on else Hud.INK, Db.font_title, 0, b.size.x - (230 if on else 110)); h.label(b.position + Vector2(94, 64), words(k), 19, Hud.INK, Db.font_text, 0, b.size.x - 106)
		if on: h.label(Vector2(b.end.x - 16, b.position.y + 33), "gewählt", 20, Hud.GOOD, Db.font_text, 2)
		h.lay(h.lay_o, h.lay_z); h.area(b, func(): Core.bond = q; Snd.play("inventory_gem"); h.over = {}; Core.save())
