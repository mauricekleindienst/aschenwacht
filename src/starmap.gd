class_name Starmap extends RefCounted
## The talent tree as a map: drag to look around, two fingers or the buttons to come closer, touch a node to see the way to it.
var h: Hud
var who := 0
var pick := -1
var at := Vector2.ZERO # what lies in the middle of the view
var zoom := 1.0
var goal := Vector2.INF # glides there
var down := false
var moved := 0.0
var last := Vector2.ZERO
var fingers := {}
var spread := 0.0
var bloom := {} # node -> seconds since it was learned
var way: Array = []
const U := 78.0 # pixels between two rings at zoom 1
const ICON := {atk = 1, hp = 11, skill = 20, boss = 12, react = 34, heal = 25, crit = 16, critd = 5, haste = 9, cdr = 26, dr = 4, own = 29}
static var sheet: ImageTexture # disc, ring, glow
static var signs: ImageTexture # the white signs without their grey ground

func _init(hud: Hud) -> void:
	h = hud

static func paint() -> void: # everything on the map comes from two pictures, so it stays quick
	var im := Image.create(192, 64, false, Image.FORMAT_RGBA8)
	for y in 64: for x in 64:
		var r := Vector2(x - 31.5, y - 31.5).length() / 31.5
		im.set_pixel(x, y, Color(1, 1, 1, clampf((0.94 - r) * 30, 0, 1)))
		im.set_pixel(64 + x, y, Color(1, 1, 1, clampf((0.97 - r) * 28, 0, 1) * clampf((r - 0.8) * 28, 0, 1)))
		im.set_pixel(128 + x, y, Color(1, 1, 1, pow(maxf(0, 1 - r), 2)))
	im.generate_mipmaps(); sheet = ImageTexture.create_from_image(im)
	var src: Image = Db.tex("icons").get_image(); if src.is_compressed(): src.decompress()
	src = src.get_region(Rect2i(0, 0, 512, 320)); src.convert(Image.FORMAT_RGBA8)
	for y in 320: for x in 512: var v := src.get_pixel(x, y).v; src.set_pixel(x, y, Color(1, 1, 1, smoothstep(0.62, 0.9, v)))
	src.generate_mipmaps(); signs = ImageTexture.create_from_image(src)

func open(hero: int) -> void:
	if sheet == null: paint()
	h.over = {k = "stars"}; menu = false; show(hero)
func show(hero: int) -> void:
	who = hero; pick = -1; way = []; zoom = 0.95; goal = Vector2.INF; at = Stars.N[Stars.starts[who]].p * 0.86; hint()
func hint() -> void: # with a point to spend a good star is already chosen
	var w := Core.advise(who) if Core.points(who) > 0 else []; tip = w[-1] if w else -1
	if tip >= 0: look(tip)
var tip := -1
func look(n: int) -> void:
	pick = n; way = Stars.way(Core.learned(who), who, n)
func view() -> Rect2:
	return Rect2(0, 138 + h.inset.y, h.room.x, h.room.y - 138 - 226 - h.inset.y - h.inset.w)
func spot(p: Vector2) -> Vector2:
	return view().get_center() + (p - at) * U * zoom

func input(e: InputEvent) -> bool: # true = it was for the map
	if e is InputEventScreenTouch:
		if e.pressed: fingers[e.index] = e.position
		else: fingers.erase(e.index)
		spread = 0; return false
	if e is InputEventScreenDrag:
		fingers[e.index] = e.position
		if fingers.size() == 2:
			var d: float = fingers.values()[0].distance_to(fingers.values()[1]); if spread > 0: nearer(d / spread)
			spread = d; moved = 99
		return true
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: nearer(1.1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.9); return true
		if e.button_index != MOUSE_BUTTON_LEFT: return false
		if e.pressed and view().has_point(e.position): down = true; moved = 0; last = e.position; goal = Vector2.INF; return true
		if not e.pressed and down: down = false; if moved < 14: touch(e.position)
		return false
	if e is InputEventMouseMotion and down:
		moved += e.position.distance_to(last)
		if moved >= 14 and fingers.size() < 2: at = (at - (e.position - last) / U / zoom).limit_length(10.5)
		last = e.position; return true
	return false
func nearer(f: float) -> void:
	zoom = clampf(zoom * f, 0.38, 1.7)
func touch(p: Vector2) -> void:
	var b := -1; var bd := 40.0
	for n in Stars.N.size():
		var d := spot(Stars.N[n].p).distance_to(p); if d < bd: bd = d; b = n
	if b < 0: pick = -1; way = []; return
	look(b); Snd.play("tab", -8)

var menu := false # a controller is at the buttons above, not among the stars
func walk(d: Vector2) -> bool: # to the next star in this direction; upwards out of the map to the buttons
	if menu:
		if d.y > 0: menu = false; return true
		return false
	var from: Vector2 = Stars.N[pick].p if pick >= 0 else at; var best := INF; var n := -1
	for i in Stars.N.size():
		var v: Vector2 = Stars.N[i].p - from; var far := v.dot(d); if i == pick or far < 0.15: continue
		var s := far + absf(v.dot(Vector2(d.y, d.x))) * 1.6; if s < best: best = s; n = i
	if n < 0: menu = d.y < 0; return menu
	look(n); goal = Stars.N[n].p; Snd.play("tab", -14); return true

func draw(dt: float) -> void:
	if goal != Vector2.INF: at = at.lerp(goal, minf(1, dt * 6)); if at.distance_to(goal) < 0.02: goal = Vector2.INF
	for n in bloom.keys(): bloom[n] += dt; if bloom[n] > 1.2: bloom.erase(n)
	h.area(Rect2(Vector2.ZERO, h.room), func(): pass)
	h.draw_rect(Rect2(Vector2.ZERO, h.room), Color("07060c")); sky(); map(); frame()

func sky() -> void:
	var c := view().get_center() - at * U * zoom
	for i in 6: var p := c + Vector2.from_angle(deg_to_rad(i * 60 - 90)) * 6.4 * U * zoom; var s := 900 * zoom; h.draw_texture_rect_region(sheet, Rect2(p - Vector2(s, s) / 2, Vector2(s, s)), Rect2(128, 0, 64, 64), Color(Core.EL[Core.HEROES[Stars.ORDER[i]].el], 0.15))
	for i in 90: # far lights move less than the map
		var p := Vector2(fposmod(sin(i * 91.7) * 9973 - at.x * 16, 1) * h.room.x, 0); p = Vector2(fposmod(i * 137.51 - at.x * 14, h.room.x), fposmod(i * 311.7 - at.y * 14, h.room.y)); var s := 5.0 + i % 4 * 2
		h.draw_texture_rect_region(sheet, Rect2(p, Vector2(s, s)), Rect2(128, 0, 64, 64), Color(1, 0.95, 0.85, 0.35 + 0.3 * sin(h.t * 1.3 + i)))

func map() -> void:
	var have := Core.learned(who); have[Stars.starts[who]] = true; var v := view().grow(60); var P: Array = Stars.N.map(func(q): return spot(q.p))
	var dim := PackedVector2Array(); var lit := PackedVector2Array(); var plan := PackedVector2Array(); var on := {}; for n in way: on[n] = true
	for a in Stars.N.size(): for b in Stars.L[a]:
		if b < a or not (v.has_point(P[a]) or v.has_point(P[b])): continue
		var to := lit if have.has(a) and have.has(b) else (plan if (on.has(a) or have.has(a)) and (on.has(b) or have.has(b)) else dim); to.append(P[a]); to.append(P[b])
	if dim: h.draw_multiline(dim, Color("4a4258"), 3 * zoom + 0.5)
	if plan: h.draw_multiline(plan, Color(1, 0.95, 0.8, 0.55 + 0.35 * sin(h.t * 5)), 4 * zoom + 1)
	if lit: h.draw_multiline(lit, Color("ffb04a", 0.35), 11 * zoom); h.draw_multiline(lit, Color("ffd890"), 4 * zoom + 0.5)
	var R := [17.0, 25.0, 33.0, 40.0, 34.0]; var seen: Array = range(Stars.N.size()).filter(func(n): return v.has_point(P[n]))
	for n in seen:
		var q: Dictionary = Stars.N[n]; var r: float = R[q.k] * zoom; var c: Color = Core.EL[Core.HEROES[q.s].el] if q.s >= 0 else Color("ffc860"); var mine := have.has(n)
		if mine or n == pick or on.has(n): var g := r * (2.3 + 0.2 * sin(h.t * 2 + n)); put(P[n], g, 128, Color(c if mine else Color.WHITE, 0.6 if mine else 0.35))
		put(P[n], r, 0, c.darkened(0.35) if mine else Color("1b1724")); put(P[n], r, 64, Color("fff0c8") if n == pick else (c.lightened(0.3) if mine else (c.darkened(0.25) if q.k != Stars.SMALL else Color("6a6078"))))
		if bloom.has(n): var k: float = bloom[n] / 1.2; put(P[n], r * (1 + 3 * k), 64, Color(c, 1 - k))
	for n in seen:
		var q: Dictionary = Stars.N[n]; if q.k == Stars.START: continue
		var i: int = 31 if q.k == Stars.TURN else (37 if q.k == Stars.HEART else ICON[q.g.keys()[0]]); var s: float = R[q.k] * zoom * 1.25
		h.draw_texture_rect_region(signs, Rect2(P[n] - Vector2(s, s) / 2, Vector2(s, s)), Rect2(i % 8 * 64, i / 8 * 64, 64, 64), Color.WHITE if have.has(n) else Color(1, 1, 1, 0.5))
	for n in seen:
		var q: Dictionary = Stars.N[n]
		if q.k == Stars.START:
			var r: float = R[q.k] * zoom * 0.86; Ui.disc(h, P[n], r, "sp_" + Core.SKILLS[q.s][0][7], Color.WHITE if q.s == who else Color(0.45, 0.45, 0.5)); if zoom > 0.6: Ui.fill(h, Rect2(P[n] + Vector2(-38, 40 * zoom + 4), Vector2(76, 22)), Color(0.045, 0.035, 0.06, 0.88)); h.label(P[n] + Vector2(0, 40 * zoom + 20), Core.HEROES[q.s].n, 19, Color("fff0d0") if q.s == who else Hud.DIM, Db.font_title, 1)
		elif zoom > 0.8 and q.k in [Stars.NAMED, Stars.TURN]: var w := Db.font_text.get_string_size(Db.t(q.n), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 18; var at: Vector2 = P[n] + Vector2(0, R[q.k] * zoom + 22); Ui.fill(h, Rect2(at - Vector2(w / 2, 17), Vector2(w, 23)), Color(0.045, 0.035, 0.06, 0.88)); h.label(at, q.n, 18, Color("ffe8b0") if have.has(n) else Color("a8a2b4"), Db.font_text, 1)
	if have.has(0) and Core.tree[who].count(0) > 1: h.label(P[0] + Vector2(24, 34) * zoom, "×%d" % Core.tree[who].count(0), 20, Hud.GOLD)
## The part of the sky around somebody's own stars, small, for the page before the map.
func small(v: Rect2, who_: int) -> void:
	if sheet == null: paint()
	h.draw_rect(v, Color("0c0a12")); var have := Core.learned(who_); var mid: Vector2 = Stars.N[Stars.starts[who_]].p * 0.72; var u := 17.0; var dim := PackedVector2Array(); var lit := PackedVector2Array(); var P: Array = Stars.N.map(func(q): return v.get_center() + (q.p - mid) * u); var w := v.grow(-7)
	for a in Stars.N.size(): for b in Stars.L[a]:
		if b < a or not (w.has_point(P[a]) and w.has_point(P[b])): continue
		var to := lit if have.has(a) and have.has(b) else dim; to.append(P[a]); to.append(P[b])
	if dim: h.draw_multiline(dim, Color("3e384c"), 1.5)
	if lit: h.draw_multiline(lit, Color("ffd890"), 2.5)
	for n in Stars.N.size():
		if not w.has_point(P[n]): continue
		var q: Dictionary = Stars.N[n]; var r: float = [3.4, 5.0, 6.5, 8.0, 7.0][q.k]; var c: Color = Core.EL[Core.HEROES[q.s].el] if q.s >= 0 else Color("ffc860")
		if have.has(n): put(P[n], r * 2.6, 128, Color(c, 0.6)); put(P[n], r, 0, c.lightened(0.25))
		else: put(P[n], r, 0, Color("565066") if q.k == Stars.SMALL else c.darkened(0.5))
	h.draw_rect(v, Color("4a4754"), false, 1.5)
func put(c: Vector2, r: float, x: int, col: Color) -> void:
	h.draw_texture_rect_region(sheet, Rect2(c - Vector2(r, r), Vector2(r, r) * 2), Rect2(x, 0, 64, 64), col)

func frame() -> void:
	var y := h.inset.y + 14; var w := h.room.x; var pts := Core.points(who)
	h.draw_rect(Rect2(0, 0, w, view().position.y), Color("0e0b12e8")); h.draw_line(Vector2(0, view().position.y), Vector2(w, view().position.y), Color("4a4754"), 2)
	for i in 6:
		var q := Rect2(16 + i * 78, y, 70, 74); if not Core.known(i): Ui.skin(h, "off", q); continue
		h.face(q, i, i == who); Ui.skin(h, "rim", q); Ui.skin(h, "pick" if i == who else "", q.grow(2)); if Core.points(i) > 0: h.dot(q.position + Vector2(62, 9))
		h.area(q, func(): show(i))
	h.label(Vector2(16, y + 106), Db.t("%d Punkte frei") % pts if pts != 1 else "1 Punkt frei", 23, Hud.GOLD if pts else Hud.DIM); h.label(Vector2(w - 16, y + 106), "Alle zwei Stufen gibt es einen Punkt.", 18, Hud.DIM, Db.font_text, 2)
	h.mark("ready", Rect2(w - 16 - 210, y, 210, 74)); h.button(Rect2(w - 16 - 210, y, 210, 74), "Fertig", true, func(): h.over = {})
	var v := view(); for i in 2: h.chip(Rect2(w - 70, v.end.y - 128 + i * 62, 56, 54), ["+", "–"][i], false, func(): nearer(1.3 if i == 0 else 1 / 1.3))
	var b := Rect2(0, v.end.y, w, h.room.y - v.end.y); h.draw_rect(b, Color("0e0b12f2")); h.draw_line(b.position, Vector2(w, b.position.y), Color("4a4754"), 2)
	var aside := maxf(0, w - 760) / 2; h.base_o.x += aside * h.base_z; h.lay(); foot(b.position.y, w - aside * 2, pts); h.base_o.x -= aside * h.base_z; h.lay()

func foot(y: float, w: float, pts: int) -> void: # what the chosen star gives; in a wide window it stays in the middle
	if pick < 0:
		h.label(Vector2(w / 2, y + 44), "Tippe auf einen Knoten. Du lernst dann den ganzen Weg dorthin.", 21, Hud.INK, Db.font_text, 1, w - 40)
		h.label(Vector2(w / 2, y + 74), "Große Knoten bringen viel, die sechs äußeren verändern den Kampf.", 19, Hud.DIM, Db.font_text, 1, w - 40)
		h.button(Rect2(16, y + 104, (w - 40) / 2, 72), "Selbst verteilen", pts > 0, func(): var was := Core.learned(who); Core.spend(who); celebrate(was))
		h.button(Rect2(24 + (w - 40) / 2, y + 104, (w - 40) / 2, 72), "Alles vergessen", Core.tree[who].size() > 0 and Core.shards >= Core.FORGET * 5, func(): if Core.forget_all(who): Snd.play("platzen"), Db.t("%d Splitter") % (Core.FORGET * 5))
		return
	var q: Dictionary = Stars.N[pick]; var mine: bool = pick in Core.tree[who]; var c: Color = Core.EL[Core.HEROES[q.s].el] if q.s >= 0 else Hud.GOLD
	var name: String = q.n if q.n else (Core.HEROES[q.s].n if q.k == Stars.START else ("Eigene Kunst" if q.g.has("own") else Core.AFFIX[q.g.keys()[0]][0]))
	h.label(Vector2(16, y + 38), name, 27, c, Db.font_title, 0, w - 200); if mine: h.label(Vector2(w - 16, y + 36), "gelernt", 20, Hud.GOOD, Db.font_text, 2)
	elif pick == tip: h.label(Vector2(w - 16, y + 36), "Guter nächster Schritt", 20, Hud.GOLD, Db.font_text, 2)
	var tx: Array = []
	for g in q.g: tx.append(h.percent(g, q.g[g]) if g != "own" else Db.t(Core.HEROES[who].t[1]))
	if q.t: tx.append(Db.t(q.t))
	if q.k == Stars.START: tx = [Db.t("Hier beginnt %s.") % Core.HEROES[q.s].n]
	h.draw_multiline_string(Db.font_text, Vector2(16, y + 66), "  ·  ".join(tx) if q.k != Stars.HEART else ", ".join(tx.slice(0, 2)) + ". " + tx[-1], HORIZONTAL_ALIGNMENT_LEFT, w - 32, 21, 2, Hud.INK)
	if q.k == Stars.START: return
	if mine and pick != 0: h.button(Rect2(16, y + 118, w - 32, 72), "Vergessen", Core.can_forget(who, pick) and Core.shards >= Core.FORGET, func(): if Core.forget(who, pick): Snd.play("inventory_cloth"); look(pick), Db.t("%d Splitter") % Core.FORGET if Core.can_forget(who, pick) else "Ein anderer Knoten hängt daran.")
	else:
		var can := way.size() > 0 and way.size() <= pts
		h.mark("learn", Rect2(16, y + 118, w - 32, 72)); h.button(Rect2(16, y + 118, w - 32, 72), "Lernen", can, func(): var was := Core.learned(who); if Core.learn_node(who, pick): celebrate(was); look(pick); hint(), Db.t("%d Punkte") % way.size() if way.size() != 1 else "1 Punkt")

func celebrate(was: Dictionary) -> void:
	var big := false; var i := 0
	for n in Core.tree[who]: if not was.has(n): bloom[n] = -0.08 * i; i += 1; big = big or Stars.N[n].k in [Stars.NAMED, Stars.TURN]
	Snd.play("rune", -3); if big: Snd.play("erfolg", -4)
	if pick >= 0: h.juice.burst(h.real(spot(Stars.N[pick].p)), Core.EL[Core.HEROES[who].el], 40 if big else 16)
	h.game.buzz(50 if big else 20); Core.save()
