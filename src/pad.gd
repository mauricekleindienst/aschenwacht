class_name Pad extends RefCounted
## A controller moves a frame from button to button. It knows no page: it takes what can be touched right now (`h.hot`) and looks for the next one in that direction.
## A chooses, B goes back, LB and RB turn the pages, X does what comes next, Y strikes together, the left stick or the cross moves.
var h: Hud
var on := false # the controller was used last; the mouse switches it off
var at := Rect2() # what is framed, in the whole picture
var turns: Array = [] # sliders: [place, what a step does]
var way := Vector2i.ZERO
var wait := 0.0
var since := 0.0

func _init(hud: Hud) -> void:
	h = hud

func input(e: InputEvent) -> bool:
	if e is InputEventMouseButton or e is InputEventMouseMotion and e.relative.length() > 2: show(false); return false
	if e is InputEventJoypadMotion or e is InputEventJoypadButton: names(Input.get_joy_name(e.device))
	if e is InputEventJoypadMotion:
		if e.axis > JOY_AXIS_LEFT_Y: return true
		var d := Vector2(Input.get_joy_axis(e.device, JOY_AXIS_LEFT_X), Input.get_joy_axis(e.device, JOY_AXIS_LEFT_Y)); if e.axis == JOY_AXIS_LEFT_X: d.x = e.axis_value
		else: d.y = e.axis_value
		push(Vector2i.ZERO if d.length() < 0.5 else (Vector2i(int(signf(d.x)), 0) if absf(d.x) > absf(d.y) else Vector2i(0, int(signf(d.y))))); return true
	if not e is InputEventJoypadButton: return false
	var cross: Vector2i = {JOY_BUTTON_DPAD_UP: Vector2i.UP, JOY_BUTTON_DPAD_DOWN: Vector2i.DOWN, JOY_BUTTON_DPAD_LEFT: Vector2i.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2i.RIGHT}.get(e.button_index, Vector2i.ZERO)
	if cross != Vector2i.ZERO: push(cross if e.pressed else Vector2i.ZERO); return true
	if not e.pressed: h.held_t = -1; return true
	show(true); h.game.idle = 0.0
	match e.button_index:
		JOY_BUTTON_A: choose()
		JOY_BUTTON_B: if h.over or h.tab != "group": h.game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST) if not (h.over and h.over.k == "title") else null
		JOY_BUTTON_X: h.key(KEY_SPACE)
		JOY_BUTTON_Y: if h.over.is_empty() and h.spots.has("bond"): h.press(h.spots.bond.get_center())
		JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER: leaf(1 if e.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1)
		JOY_BUTTON_START: if h.over.is_empty() and h.rise == 1: h.go_to(4)
	return true

func show(yes: bool) -> void:
	if yes == on: return
	on = yes; Db.say("select" if yes else ("click" if h.game.on_desk else "tap")); if yes: near()
func push(d: Vector2i) -> void:
	if d != Vector2i.ZERO: show(true); h.game.idle = 0.0
	if d == way: return
	way = d; wait = 0.34; if d != Vector2i.ZERO: move()
func leaf(d: int) -> void: # the next page that is open
	if h.over and h.over.k == "stars": h.stars.show(posmod(h.stars.who + d, 6)) if Core.known(posmod(h.stars.who + d, 6)) else null; return
	if h.over or h.rise < 1: return
	var i := h.NAV.map(func(n): return n[0]).find(h.tab)
	for k in h.NAV.size(): i = posmod(i + d, h.NAV.size()); if Core.record >= h.OPENS.get(h.NAV[i][0], 0): break
	h.go_to(i); at = Rect2()

func step(dt: float) -> void:
	if not on: return
	since += dt
	if way != Vector2i.ZERO: wait -= dt; if wait <= 0: wait = 0.11; move()

func spots() -> Array: # not the ground of a card, not the whole picture
	var most := h.size.x * h.size.y * 0.14; return h.hot.map(func(q): return q[0]).filter(func(r): return r.get_area() < most)
func near() -> void: # the thing that is framed may have gone or moved
	var L := spots(); if L.is_empty(): at = Rect2(); return
	if L.any(func(r): return r.is_equal_approx(at)): return
	var c: Vector2 = at.get_center() if at.has_area() else (h.spots.get("nav_" + h.tab, L[0]) as Rect2).get_center() if h.over.is_empty() else L[-1].get_center()
	L.sort_custom(func(a, b): return a.get_center().distance_squared_to(c) < b.get_center().distance_squared_to(c)); at = L[0]
func move() -> void:
	if h.over and h.over.k == "stars" and h.stars.walk(Vector2(way)): return
	near(); var d := Vector2(way)
	if way.x != 0: for q in turns: if q[0].is_equal_approx(at): q[1].call(way.x); Snd.play("tap", -9); return
	var best := INF; var to := at; var c := at.get_center()
	for r in spots():
		if r.is_equal_approx(at): continue
		var v: Vector2 = r.get_center() - c; var far := v.dot(d); if far < 6: continue
		var off := maxf(0, (absf(v.x) - (r.size.x + at.size.x) / 2) if way.x == 0 else (absf(v.y) - (r.size.y + at.size.y) / 2)); var bent := absf(v.dot(Vector2(d.y, d.x)))
		var s := far + off * 4 + bent * 0.35; if s < best: best = s; to = r
	if to != at: at = to; since = 0; Snd.play("tab", -16)
func choose() -> void:
	if h.over and h.over.k == "stars" and not h.stars.menu and h.spots.has("learn"): h.press(h.spots.learn.get_center()); return
	if turns.any(func(q): return q[0].is_equal_approx(at)): return
	var L := spots(); if L.is_empty(): if h.hot: h.press(h.hot[-1][0].get_center()); return
	near(); h.press(at.get_center())

func draw() -> void: # after everything else, in the whole picture
	if not on or h.over and h.over.k in ["title", "intro"]: return
	if h.over and h.over.k == "stars" and not h.stars.menu: return
	near(); if not at.has_area(): return
	var r := at.grow(5 + 4 * exp(-since * 12) + sin(h.t * 5)); var b := Hud.look("card").duplicate(); b.draw_center = false; b.set_border_width_all(5); b.border_color = Color(0, 0, 0, 0.75); h.draw_style_box(b, r.grow(2)); b.set_border_width_all(3); b.border_color = Color("fff0c8"); h.draw_style_box(b, r)

## The names of the buttons, only while the controller is in use. They follow the maker; Godot goes by the place of a button.
var make := "xbox"
func names(id: String) -> void:
	id = id.to_lower(); make = "sony" if ["ps3", "ps4", "ps5", "playstation", "dualshock", "dualsense", "sony"].any(func(q): return q in id) else ("nintendo" if ["nintendo", "switch", "joy-con"].any(func(q): return q in id) else "xbox")
const OTHER := {nintendo = ["B", "A", "Y", "L R"], sony = ["cross", "circle", "square", "L1 R1"]}
func glyph(n: String, c: Vector2, col: Color) -> void: # the signs of Sony are drawn, no typeface is sure to have them
	match n:
		"cross": for s in [-1, 1]: h.draw_line(c + Vector2(-6, -6 * s), c + Vector2(6, 6 * s), col, 2.5, true)
		"circle": h.draw_arc(c, 7, 0, TAU, 24, col, 2.5, true)
		"square": h.draw_rect(Rect2(c - Vector2(6, 6), Vector2(12, 12)), col, false, 2.5)
		_: h.label(c + Vector2(0, 7), n, 19, col, Db.font_text, 1)
const KEYS := [["A", "Wählen", Color("7ed06a")], ["B", "Zurück", Color("f07a62")], ["X", "Weiter", Color("6ab0ff")], ["LB RB", "Seiten", Color("d8d4de")]]
func legend(y: float) -> void:
	if not on: return
	var x := 18.0
	for i in KEYS.size():
		var K: Array = KEYS[i]; var n: String = OTHER[make][i] if OTHER.has(make) else K[0]; var w := 32.0 if n in ["cross", "circle", "square"] else Db.font_text.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 18; Ui.skin(h, "off", Rect2(x, y, w, 30)); glyph(n, Vector2(x + w / 2, y + 15), K[2] if make == "xbox" else Color("e8e4ee"))
		h.label(Vector2(x + w + 8, y + 22), K[1], 19, Hud.INK); x += w + 24 + Db.font_text.get_string_size(Db.t(K[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
