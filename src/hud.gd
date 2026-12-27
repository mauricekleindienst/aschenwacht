class_name Hud
extends Control
## Everything around the fight. Drawn by hand; `hot` holds the touch areas of the last picture.

const PIC := ["slash", "fireball", "wall_k", "jagd", "nova", "chain"]
const FACE := ["hroald", "hedda", "tamir", "sigga", "jorun", "neria"]
const CROP := [Vector2(50, 40), Vector2(53, 30), Vector2(50, 15), Vector2(85, 45), Vector2(58, 62), Vector2(14, 55)] # where the faces are
const SAFE := ["Bleiben", "Behalten", "Nicht löschen", "Abbrechen", "Später", "Zurück"]
const QUIET := ["Holz nachlegen", "Zurück", "Neue Ware", "Alles löschen", "Löschen", "Behalten", "Code einfügen", "Geschichte lesen", "Anleitung neu starten", "Zerlegen", "Alles zerlegen", "Später", "Abbrechen", "Bleiben", "Tauschen", "Verschmelzen", "Werkstatt"]
const NAV := [["group", "Gruppe"], ["loot", "Beute"], ["trips", "Reisen"], ["ash", "Aschetor"], ["more", "Mehr"]]
const INK := Color("ece7dd")
const DIM := Color("a09baa")
const GOLD := Color("ffca52")
const GOOD := Color("9dff8a")
const WHO := {marta = "Marta, Älteste der Wacht", hedda = "Hedda, Schmiedin", anselm = "Anselm, Siechenmönch", roderik = "Roderik, alter Hauptmann", ysra = "Ysra, Hüterin der Asche"}
var game: Node
var tab := "group"
var pain := 0.0 # somebody was hit hard: red from the edges
var sel := 0
var page := 0 # of the party tab: gear, tactics, talents
var more := 0
var mart := 0 # of the loot tab: bag, trader, camp
var road := -1 # of the journeys tab: -1 = the crossroads, then the places of Journey.PLACES
var hot: Array = []
var over := {} # open card: {k = story | back | item | order | trip, ...}
var t := 0.0
var inset := Vector4.ZERO
var y0 := 560.0
var heads := ["", ""] # what stood above the last fight
var fallen := [] # floor and name of the guardian who has just fallen, until they walk on
var ban: Array = ["", "", GOLD, 99.0]
var bans: Array = []
var notes: Array = []
var held: Callable
var held_t := -1.0
var flash := 0.0
var finds := [] # rare finds waiting to be shown
var find_t := 0.0
var guide: Guide
var craft: Craft
var stars: Starmap
var maze: Maze
var night: Night
var trial: Trial
var lands := false # which half of the feats is open
var trials := false # which half of the hall is open
var spoils: Spoils
var rival: Rival
var journey: Journey
var atlas: Atlas
var pages: Pages
var camp: Camp
var desk: Desk
var road_book: Road
var reborn: Reborn
var pact: Pact
var juice: Juice
var spots := {} # name -> rectangle, for the guide
var rise := 0.0 # 0 = only the picture, 1 = the panel is up
var step := 0.0 # time since the last picture
var drawn := true
var odd := false
var page_was := ""
var page_t := 9.0
var over_was := ""
var over_t := 9.0
var tap_r := Rect2()
var tap_t := 0.0
var gold_shown := 0.0
var feats_were := 99
var lay_o := Vector2.ZERO # how everything drawn is shifted and scaled right now
var lay_z := 1.0
var now_o := Vector2.ZERO # the same with the dip of a touched button
var now_z := 1.0
var firm := false # writing on a bright button
var tab_was := "group"
var tab_t := 9.0
var marks := {} # row of tabs: where its light stands, and when it was last drawn
var below := 0.0 # what changes under a row of tabs: its lower edge, 0 = the whole page is new
var rail_end := 0.0
var veil := 0.0 # how dark the picture behind a card is
var opened := true # a card that opens grows, one that follows another does not
var cost := 0.0 # thousandths of a second that one picture takes
var from_right := 1.0
var vals := {} # numbers on their way to a new value: name -> [shown, aim, change, age, last seen]
const TAP := 0.24
const OPENS := {trips = 5, ash = 20} # floor from which a tab is there

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; guide = Guide.new(self); craft = Craft.new(self); stars = Starmap.new(self); maze = Maze.new(self); night = Night.new(self); trial = Trial.new(self); spoils = Spoils.new(self); rival = Rival.new(self); journey = Journey.new(self); atlas = Atlas.new(self); pages = Pages.new(self); camp = Camp.new(self); desk = Desk.new(self); road_book = Road.new(self); reborn = Reborn.new(self); pact = Pact.new(self); gold_shown = Core.gold; juice = Juice.new(); add_child(juice)

var land: Array = ["", "", "", GOLD, 9.0] # name, floor, a line, colour, how long it has been there
func arrive() -> void: # the party enters another region
	var b := Core.region(); land = [b.n, Db.t("Ebene %d") % Core.stage, b.tx, b.torch.lerp(Color.WHITE, 0.35), 0.0]
var guest: Array = ["", "", "", GOLD] # the guardian who steps in: name, where, what he says, colour
func draw_face() -> void: # nothing else on the stage while he does
	var S = game.stage; var s: float = S.SIGHT - S.look; var a := clampf(s * 3, 0, 1) * clampf(S.look * 3, 0, 1); var no := Color(0, 0, 0, 0); var dark := Color(0, 0, 0, a); var top := inset.y + 70
	Ui.fill(self, Rect2(0, 0, room.x, top), dark); draw_polygon([Vector2(0, top), Vector2(room.x, top), Vector2(room.x, top + 90), Vector2(0, top + 90)], [dark, dark, no, no])
	draw_card(guest, s - 1.05, S.SIGHT, y0 - 205)
func draw_land() -> void: draw_card(land, land[4], 3.6, y0 * 0.47)
func draw_card(L: Array, s: float, till: float, y: float) -> void: # a name that takes its time
	var a := clampf(s * 2.2 - 0.3, 0, 1) * clampf(((till - s) if L != guest else game.stage.look) * 1.6, 0, 1); if a <= 0: return
	var cx := room.x / 2; var c: Color = L[3]; var dark := Color(0, 0, 0, 0.72 * a); var no := Color(0, 0, 0, 0)
	draw_polygon([Vector2(0, y - 170), Vector2(room.x, y - 170), Vector2(room.x, y - 30), Vector2(0, y - 30)], [no, no, dark, dark]); Ui.fill(self, Rect2(0, y - 30, room.x, 80), dark); draw_polygon([Vector2(0, y + 50), Vector2(room.x, y + 50), Vector2(room.x, y + 190), Vector2(0, y + 190)], [dark, dark, no, no])
	var w := room.x * 0.42 * (1 - pow(1 - clampf(s / 0.9, 0, 1), 3)); var tight := int(lerpf(14, 3, 1 - pow(1 - clampf(s / 1.4, 0, 1), 3))) # the letters draw together
	label(Vector2(cx, y - 56), L[1], 24, Color(c, a), Db.font_title, 1)
	for q in [y - 38, y + 40]: for k in [-1, 1]: draw_polygon([Vector2(cx, q - 1.5), Vector2(cx + k * w, q), Vector2(cx, q + 1.5)], [Color(c, a), Color(c, 0), Color(c, a)])
	var tx := Db.t(L[0]); var fs := 58; var f: Font = Db.font_title
	while f.get_string_size(tx, 0, -1, fs).x + tight * tx.length() > room.x - 50: fs -= 1
	var x := cx - (f.get_string_size(tx, 0, -1, fs).x + tight * (tx.length() - 1)) / 2
	for i in tx.length(): draw_string_outline(f, Vector2(x, y + 20), tx[i], 0, -1, fs, 10, Color(0, 0, 0, a)); draw_string(f, Vector2(x, y + 20), tx[i], 0, -1, fs, Color(c.lerp(Color.WHITE, 0.4), a)); x += f.get_string_size(tx[i], 0, -1, fs).x + tight
	draw_multiline_string(Db.font_text, Vector2(cx - room.x * 0.38, y + 78), Db.t(L[2]), HORIZONTAL_ALIGNMENT_CENTER, room.x * 0.76, 24, 3, Color(INK, a * clampf(s * 2 - 1.2, 0, 1)))
var placed := 9.0 # how long the name of a new place has been up
var place := ""
var fresh := "" # the kind of place just discovered
var fresh_t := 0.0
func place_name(usual: String) -> String:
	var st = game.stage; if st.land == null or Core.lab or Core.night or st.scene >= 0: return usual
	var a: Array = st.land.name_of(-floori(st.way) - 2); var now := "%s %s" % [Db.t(a[0]), Db.t(a[1])] if a else ""
	if now != place: place = now; placed = 0.0
	fresh_t -= get_process_delta_time(); if fresh_t > 0 and now and st.land.at(-floori(st.way) - 2)[0].n == fresh and placed < 4.0: placed += get_process_delta_time(); return Db.t("Neuer Ort entdeckt: %s") % Db.t(Land.NOUN[fresh][0])
	if Db.testing: Db.words[now] = now # put together from two translated words
	placed += get_process_delta_time(); return place if placed < 4.0 and place != "" else usual
func banner(a: String, b: String, c := GOLD) -> void:
	if ban[3] < 2.2: bans.append([a, b, c, 0.0]); bans = bans.slice(-3) # one after the other
	else: ban = [a, b, c, 0.0]
func note(tx: String, c := INK) -> void:
	notes = notes.filter(func(n): return n[0] != tx); notes.push_front([tx, c, 3.0]); notes = notes.slice(0, 2)

const STILL := ["title", "intro", "reborn", "story", "spoils"] # cards that have a sound of their own
## On a computer with a wide window the picture has two halves: the fight on the left, the pages on the right, cards in the middle.
## Everything is drawn in the measures of its own zone (`room`, `y0`); `real()` and `local()` lead to the whole picture and back.
const COLUMN := 720.0
var span := {map = 806.0, ascend = 800.0, atlas = 1.0, story = 500.0, stars = 1.0, title = 1.0, intro = 1.0} # how high the cards are: what does not fit is drawn smaller
var wide := false
var room := Vector2(720, 1280)
var in_zone := "field"
var base_o := Vector2.ZERO
var base_z := 1.0
var edge := 0.0 # where the pages begin
var low := 0.0 # the same on a phone, from above
var knob := "" # the zone of the knob
var careful := false
var prime := Callable() # what the space bar does
func zone(n: String) -> void:
	in_zone = n; base_o = Vector2.ZERO; base_z = 1.0; room = size; y0 = low
	if wide:
		y0 = size.y
		match n:
			"field": room.x = edge
			"page": room.x = COLUMN; base_o.x = edge; y0 = size.y - 740
			"card":
				var k: String = over.get("k", ""); var whole := k in ["title", "intro", "reborn", "stars", "atlas"]; base_z = clampf((size.y - 28) / span.get(k, 1280.0), size.y / 1280, 1)
				room = Vector2(size.x / base_z if whole else COLUMN, size.y / base_z); base_o.x = 0.0 if whole else (size.x - COLUMN * base_z) / 2; y0 = room.y * 0.6
	lay_o = Vector2.ZERO; lay_z = 1.0; now_o = lay_o; now_z = 1.0
func real(p: Vector2) -> Vector2:
	return base_o + p * base_z
func local(p: Vector2) -> Vector2:
	return (p - base_o) / base_z
func real_rect(r: Rect2) -> Rect2:
	return Rect2(real(r.position), r.size * base_z)
func everywhere() -> Rect2: # the whole picture, seen from this zone
	return Rect2(local(Vector2.ZERO), size / base_z)
func put(o: Vector2, z: float, flat := 1.0) -> void:
	draw_set_transform(base_o + o * base_z, 0, Vector2(z, z * flat) * base_z)

var slide: Callable # a knob under the finger
var finger := Vector2.ZERO
var pad := Pad.new(self)
func _input(e: InputEvent) -> void:
	if pad.input(e): return
	if e is InputEventMouseMotion and slide.is_valid(): zone(knob); slide.call(local(e.position).x); zone("field"); return
	if over and over.k == "stars":
		zone("card"); var own := e if base_z == 1 else e.xformed_by(Transform2D(0, Vector2.ONE / base_z, 0, Vector2.ZERO)); var took := stars.input(own); zone("field"); if took: return
	if not e is InputEventMouseButton or e.button_index != MOUSE_BUTTON_LEFT: return
	if not e.pressed:
		held_t = -1
		if slide.is_valid(): slide = Callable(); Core.save(); Snd.play("coin", -8)
		return
	press(e.position)

var held_zone := "field"
func press(p: Vector2) -> void:
	for i in range(hot.size() - 1, -1, -1):
		if hot[i][0].has_point(p):
			var a: Array = hot[i]; if a[0].size.y < 200 and a[0].size.x > 0: tap_r = a[0]; tap_t = TAP; Snd.play("tap", -9)
			hot = [] # one touch per picture: the next one may look different
			zone(a[3]); finger = local(p); knob = a[3]; a[1].call(); zone("field")
			if a[2]: held = a[1]; held_zone = a[3]; held_t = 0.38
			return
	if over:
		if not over.k in ["story", "gift", "title", "intro", "reborn"]: over = {}
	elif wide and p.x > edge: pass
	elif p.y < y0 - 60 and game.stage.fall > game.stage.REWARD: game.stage.fall = game.stage.REWARD + 0.01
	elif p.y < y0 - 60 and game.stage.look > 0: game.stage.look = minf(game.stage.look, 0.4) # seen enough
	elif p.y < y0 - 60 and rise == 1: game.stage.touch(p)

var over_hot := false
func hand(on: bool) -> void: # the mouse shows what can be clicked
	if on != over_hot and hot: over_hot = on; Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if on else Input.CURSOR_ARROW)
func area(r: Rect2, c: Callable, repeat := false) -> void:
	hot.append([real_rect(r), c, repeat, in_zone])

func _process(dt: float) -> void:
	dt /= game.flow; pain = maxf(0, pain - dt * 1.7); t += dt; ban[3] += dt; land[4] += dt; if bans and ban[3] >= 2.2 and spoils.at <= 0: ban = bans.pop_front()
	flash = maxf(0, flash - dt * 0.7)
	for n in notes: n[2] -= dt
	notes = notes.filter(func(n): return n[2] > 0)
	if held_t >= 0:
		held_t -= dt
		if held_t < 0: held_t = 0.09; tap_t = maxf(tap_t, TAP * 0.7); zone(held_zone); held.call(); zone("field")
	if OS.has_feature("mobile"):
		var sa := DisplayServer.get_display_safe_area(); var win := DisplayServer.window_get_size()
		if win.x > 0: inset = Vector4(0, sa.position.y, 0, maxi(0, win.y - sa.end.y)) * (size.x / win.x)
	rise = move_toward(rise, 0.0 if over and over.k in ["title", "intro"] else 1.0, dt * 1.5); var up := ease(rise, -2.4); low = lerpf(size.y + 16, size.y - inset.w - 740, up); edge = size.x - COLUMN * up; zone("field"); step = dt + (0.0 if drawn else step); drawn = false
	if game.on_desk: var m := get_viewport().get_mouse_position(); hand(hot.any(func(q): return q[0].size.y < 300 and q[0].has_point(m)))
	var k := "%s %d %d %d %d" % [tab, page, road, more, mart]; if k != page_was: from_right = 1.0 if place_of(k) > place_of(page_was) else -1.0; below = rail_end if k.get_slice(" ", 0) == page_was.get_slice(" ", 0) else 0.0; page_was = k; page_t = 0
	if tab != tab_was: tab_was = tab; tab_t = 0
	tab_t += dt
	k = over.get("k", ""); if k != over_was:
		if not k in STILL and not over_was in STILL or k == "" and not over_was in STILL: Snd.play("tab" if k == "" else "page", -10)
		opened = over_was == ""; over_was = k; over_t = 0
	veil = move_toward(veil, 1.0 if over and not k in ["title", "intro", "reborn"] else 0.0, dt * 6)
	page_t += dt; over_t += dt; tap_t -= dt; gold_shown = Core.gold if absf(Core.gold - gold_shown) < 1 or Core.gold < gold_shown * 0.5 else lerpf(gold_shown, Core.gold, minf(1, dt * 9))
	var n := range(Core.FEATS.size()).filter(Core.feat_ready).size(); if n > feats_were and rise == 1: note("Neuer Erfolg! Hol ihn unter Reisen ab.", GOLD)
	spoils.step(dt)
	if finds and not spoils.on() and over.is_empty() and not busy() and ban[3] > 2.4 and rise == 1:
		var great: bool = finds[0].r == 4; var was := find_t; find_t += dt; var c: Color = Core.RARITY[finds[0].r][1]; var at := find_spot()
		if was == 0: Snd.play("fund" if great else "fund_klein", 1 if great else -5); if great: Snd.duck(2.2)
		if great and was < WAKE and find_t >= WAKE: juice.burst(real(at), c, 60, 480); juice.rain(c, 40); game.stage.thump(3, Vector2(0, 1)); flash = 0.22
		if find_t > (4.6 if great else 2.4): finds.pop_front(); find_t = 0
	pad.step(dt); feats_were = n; odd = not odd # every other picture is enough while nothing moves
	if odd or cost < 2.5 or veil > 0 and veil < 1 or hot.is_empty() or finds or spoils.on() or tap_t > -0.1 or page_t < 0.35 or over_t < 0.35 or tab_t < 0.4 or flash > 0 or rise < 1 or held_t >= 0: queue_redraw()

func place_of(k: String) -> int: # pages lie side by side
	var p := k.split(" "); return 0 if p.size() < 4 else NAV.map(func(n): return n[0]).find(p[0]) * 100 + p[1].to_int() + p[2].to_int() + p[3].to_int() + p[4].to_int()

func lay(o := Vector2.ZERO, z := 1.0) -> void:
	lay_o = o; lay_z = z; now_o = o; now_z = z; put(o, z)
## What is under the finger gives way and springs back; every dip needs its `lay(lay_o, lay_z)` afterwards.
func dip(r: Rect2) -> void:
	if tap_t > 0 and tap_r.is_equal_approx(real_rect(r)): var k := tap_t / TAP; grow_at(r.get_center(), 1 - 0.08 * k * cos((1 - k) * 5.0))
func grow_at(c: Vector2, q: float) -> void:
	now_o = lay_o + c * (1 - q) * lay_z; now_z = lay_z * q; put(now_o, now_z)

## A number that runs to its new value; `vals[k]` knows by how much and since when.
func roll(k: String, v: float) -> float:
	var e: Array = vals.get(k, [])
	if e.is_empty() or t - e[4] > 0.4: e = [v, v, 0.0, 9.0, t]; vals[k] = e
	if absf(v - e[1]) > absf(v) * 0.0005: e[2] = v - e[1] + (e[2] if e[3] < 0.5 else 0.0); e[3] = 0.0; e[1] = v
	e[0] = v if absf(v - e[0]) < absf(v) * 0.002 else lerpf(e[0], v, minf(1, step * 7)); e[3] += step; e[4] = t; return e[0]

## Something was gained: sparks where the finger was.
func cheer(c := GOLD, n := 18) -> void:
	juice.burst(tap_r.get_center(), c, n); game.buzz(20)

func mark(n: String, r: Rect2) -> void: # a place the guide may point at
	spots[n] = real_rect(r)

# --- drawing helpers ---------------------------------------------------------------------------
func label(p: Vector2, tx: String, fs: int, c := INK, f: Font = Db.font_text, align := 0, w := -1.0) -> void:
	tx = Db.t(tx)
	if w > 0: # shrink long words instead of letting them run out; the wide capitals give way to the narrow letters first
		if f == Db.font_title and f.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w * 1.18: f = Db.font_text
		while fs > 14 and f.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w: fs -= 1
	p.x -= f.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * [0.0, 0.5, 1.0][align]
	var W := [f, fs, 5 if firm or p.y < y0 and not over else 3, p, tx, Color(0.3, 0.12, 0.02, c.a * 0.95) if firm else Color(0, 0, 0, c.a * (0.8 if p.y < y0 and not over else 0.5)), c, now_o, now_z]
	if gather: words.append(W)
	else: draw_string_outline(f, p, tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, W[2], W[5]); draw_string(f, p, tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

## The words of a page are collected and written at its end, sorted by letter size: every change of room would cost a call of its own, twice.
var gather := false
var words: Array = []
func write() -> void:
	gather = false; var L := words; words = []; var at := [Vector2.INF, 0.0]
	L.sort_custom(func(a, b): return a[1] * 100 + a[2] * 2 + int(a[0] == Db.font_title) < b[1] * 100 + b[2] * 2 + int(b[0] == Db.font_title))
	for turn in 2:
		for W in L:
			if at[0] != W[7] or at[1] != W[8]: at = [W[7], W[8]]; put(W[7], W[8])
			if turn: draw_string(W[0], W[3], W[4], HORIZONTAL_ALIGNMENT_LEFT, -1, W[1], W[6])
			else: draw_string_outline(W[0], W[3], W[4], HORIZONTAL_ALIGNMENT_LEFT, -1, W[1], W[2], W[5])
	lay(lay_o, lay_z)

func para(p: Vector2, w: float, tx: String, fs: int, c := INK, lines := -1) -> float:
	tx = Db.t(tx)
	draw_multiline_string(Db.font_text, p, tx, HORIZONTAL_ALIGNMENT_LEFT, w, fs, lines, c)
	return Db.font_text.get_multiline_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, w, fs, lines).y

## One family of surfaces: card, button, bright button, disabled button.
static var looks := {}
static func look(n: String) -> StyleBoxFlat:
	if not looks.has(n):
		var d: Array = {card = ["15100dd0", "6b5638", 2, 10], lit = ["33261acc", "a9834a", 2, 10], btn = ["43321f", "a27b43", 2, 10], main = ["8a5518", "f0c169", 2, 10], off = ["241d18", "4a3d2e", 2, 10], tab = ["1d1612", "4f4030", 2, 8], tabon = ["5a401d", "e0b05c", 2, 8], tap = ["fff0c8", "fff0c800", 0, 10]}[n]
		var b := StyleBoxFlat.new(); b.bg_color = Color(d[0]); b.border_color = Color(d[1]); b.set_border_width_all(d[2]); b.set_corner_radius_all(d[3]); b.anti_aliasing = true
		if n in ["btn", "main"]: b.shadow_color = Color(0, 0, 0, 0.5); b.shadow_size = 3; b.shadow_offset = Vector2(0, 3)
		looks[n] = b
	return looks[n]

func box(r: Rect2, shade := 0.42) -> void:
	Ui.skin(self, "lit" if shade > 0.55 else "card", r)

func plate(r: Rect2, n: String) -> void:
	Ui.skin(self, n, r.grow(2))
	if n == "main" and r.size.x > 170 and not Core.opts.eco: # now and then a gleam runs across
		var k := fmod(t + r.position.y * 0.0045, 4.2) / 0.75
		if k < 1: var a := r.grow(-3); var x := lerpf(a.position.x + 16, a.end.x - 48, k); var c := Color(1, 0.96, 0.8, 0.34 * sin(PI * k)); draw_polygon([Vector2(x, a.position.y), Vector2(x + 24, a.position.y), Vector2(x + 8, a.end.y), Vector2(x - 16, a.end.y)], [Color(c, c.a * 0.4), c, c, Color(c, c.a * 0.4)])

func segs(y: float, names: Array, cur: int, pick: Callable, dots := []) -> void:
	var w := (room.x - 36) / names.size(); Ui.skin(self, "trough", Rect2(18, y, room.x - 36, 50))
	for i in names.size():
		var r := Rect2(18 + w * i, y, w, 50)
		if i == cur: mark_tab(r)
		label(r.get_center() + Vector2(0, 8), names[i], 23 if names.size() < 6 else 19, Color("fff2d8") if i == cur else DIM, Db.font_text, 1, r.size.x - 22)
		if i in dots: dot(Vector2(r.end.x - 13, r.position.y + 13))
		area(r, func(): pick.call(i))
func mark_tab(r: Rect2) -> void: # light from below, no box
	if r.position.y < y0 + 600: rail_end = maxf(rail_end, r.end.y + 3)
	var key := roundi(r.position.y); var was: Array = marks.get(key, [r.get_center().x, -9.0]); var m: float = lerpf(was[0], r.get_center().x, 1 - exp(-step * 18)) if t - was[1] < 0.25 else r.get_center().x; marks[key] = [m, t] # it glides over from its neighbour
	var y := r.end.y - 4; var c := Color("ffcf7a"); var w := r.size.x * 1.1; var up := minf(r.size.y * 0.8, 60); draw_texture_rect_region(Ui.t("light"), Rect2(m - w / 2, y - up, w, up), Rect2(0, 0, 128, 64), Color(1, 0.62, 0.2, 0.5)) # soft on every side
	for s in [-1, 1]: draw_polygon([Vector2(m, y - 1.5), Vector2(m + s * r.size.x * 0.42, y), Vector2(m, y + 1.5)], [c, Color(c, 0), c])

func dot(c: Vector2) -> void:
	Ui.spot(self, c, 7.5, Color(0, 0, 0, 0.8)); Ui.spot(self, c, 5.5, Color("ff5a2e").lerp(Color("ffb070"), 0.35 + 0.35 * sin(t * 3)))

func face(r: Rect2, h: int, bright := true) -> void:
	Ui.fill(self, r, Color("2b2320")); draw_texture_rect_region(Ui.t("por_" + FACE[h]), r, Rect2(CROP[h], Vector2(220, 220 * r.size.y / r.size.x)), Color.WHITE if bright else Color(0.36, 0.34, 0.36))

func hover(r: Rect2) -> bool: # under the mouse of a computer
	return game.on_desk and not pad.on and real_rect(r).has_point(get_viewport().get_mouse_position())
func button(r: Rect2, tx: String, on: bool, c: Callable, sub := "", repeat := false, loud := true) -> void:
	if on and not repeat and not tx in QUIET: var then := c; c = func(): game.buzz(12); then.call()
	if not on: var dead := c; c = func(): Snd.play("no", -7); dead.call()
	var n := ("main" if loud and not tx in QUIET else "btn") if on else "off"; dip(r); plate(r, n); firm = n == "main"; var y := r.get_center().y
	if on and hover(r): Ui.fill(self, r.grow(-4), Color(1, 0.95, 0.85, 0.12))
	if on and over and tx in SAFE and not careful: prime = c; careful = true # the space bar never burns or deletes anything
	elif on and not prime.is_valid() and n == "main" and (over or tx == "Vorrücken"): prime = c
	label(Vector2(r.get_center().x, y + (8 if sub == "" else -3)), tx, 24 if sub == "" else 23, Color("fff8e8") if on else DIM, Db.font_title, 1, r.size.x - 20)
	if sub: label(Vector2(r.get_center().x, y + 18), sub, 17, Color("fff0c0") if firm else (Color("ffe08a") if on else Color("a08a80")), Db.font_text, 1, r.size.x - 20)
	firm = false; lay(lay_o, lay_z); area(r, c, repeat)

func chip(r: Rect2, tx: String, on: bool, c: Callable) -> void:
	if tx in ["ja", "nein"]: toggle(r, on, c); return
	dip(r); plate(r, "main" if on else "btn"); firm = on; label(r.get_center() + Vector2(0, 7), tx, 21, Color("fff8e8"), Db.font_text, 1, r.size.x - 14); firm = false; lay(lay_o, lay_z); area(r, c)

## A switch: the knob slides over when it is touched.
func toggle(r: Rect2, on: bool, c: Callable) -> void:
	var q := Rect2(r.get_center() - Vector2(36, 17), Vector2(72, 34)); var k := roll("sw%d_%d" % [r.position.x, r.position.y], 1.0 if on else 0.0)
	Ui.skin(self, "rail", q); if k > 0.02: Ui.skin(self, "fill", q.grow(-3), Color(1, 0.62, 0.2, k * 0.9))
	var at := Vector2(lerpf(q.position.x + 17, q.end.x - 17, k), q.get_center().y); Ui.spot(self, at + Vector2(0, 2), 15, Color(0, 0, 0, 0.6)); Ui.spot(self, at, 14, Color("8c8898").lerp(Color("fff0cc"), k)); Ui.spot(self, at, 10, Color("a5a1b2").lerp(Color("ffd98a"), k))
	area(r, c)

func item_tile(r: Rect2, it, empty := "") -> void:
	if it == null: Ui.skin(self, "off", r); label(r.get_center() + Vector2(0, 6), empty, 18, DIM, Db.font_text, 1, r.size.x - 8); return
	var c: Color = Core.RARITY[it.r][1]; Ui.skin(self, "slot%d" % it.r, r)
	var s := minf(r.size.x, r.size.y) - 20; draw_texture_rect(Db.item_icon(it), Rect2(r.get_center() - Vector2(s, s) / 2 - Vector2(0, 5), Vector2(s, s)), false)
	label(Vector2(r.position.x + 7, r.end.y - 7), str(int(it.il)), 18, INK)
	if it.up > 0: label(Vector2(r.end.x - 6, r.end.y - 7), "+%d" % it.up, 18, GOLD, Db.font_text, 2)
	if it.leg != "" or it.get("set", "") != "": Ui.spot(self, r.end - Vector2(11, 11), 5, c if it.leg != "" else GOOD)

func _draw() -> void:
	var began := Time.get_ticks_usec(); drawn = true; hot = []; spots = {}; pad.turns = []; prime = Callable(); zone("field"); lay(); guide.current()
	Ui.fill(self, Rect2(Vector2.ZERO, Vector2(room.x, y0)), Color(0, 0, 0, game.stage.fade)); draw_texture_rect(Ui.t("vignette"), Rect2(0, 0, room.x, y0 + 30), false)
	if pain > 0 and Core.opts.shake:
		var red := Color(0.85, 0.06, 0.02, 0.5 * pain); var no := Color(red, 0)
		for s in [[0.0, 90.0], [room.x, room.x - 90]]: draw_polygon([Vector2(s[0], 0), Vector2(s[1], 0), Vector2(s[1], y0), Vector2(s[0], y0)], [red, no, no, red])
	if rise > 0:
		if rise > 0.6:
			gather = true; draw_top(); write()
			if wide: pad.legend(y0 - 40)
			else: ask(); guide.strip()
			if not over: pact.cut_in()
			if not busy(): draw_find(); spoils.draw()
		zone("page"); lay(); Ui.wall(self, Rect2(0, 0 if wide else y0, room.x, room.y - (0.0 if wide else y0) + 20))
		var k := pow(maxf(0, 1 - page_t / 0.24), 2); rail_end = 0.0; lay(Vector2((0 if below > 0 else 14) * (1.0 if wide else from_right) * k, 0)); gather = true; call("draw_" + tab); write(); lay()
		if k > 0: Ui.veil(self, Rect2(0, 0 if wide else y0, room.x, room.y - (0.0 if wide else y0) + 20), k, below)
		if wide and rise > 0.6: crest()
		gather = true; draw_nav(); write()
	zone("all"); lay()
	if tap_t > 0 and (wide or tap_r.position.y < y0 + 620): var b := look("tap"); b.bg_color.a = tap_t * tap_t * 1.6; draw_style_box(b, tap_r)
	if flash > 0 and Core.opts.glare: Ui.fill(self, Rect2(Vector2.ZERO, size), Color(1, 0.85, 0.6, flash))
	if not over:
		if veil > 0 and rise == 1: Ui.fill(self, Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.66 * veil))
		guide.point(step); pad.draw(); zone("field"); cost = lerpf(cost, (Time.get_ticks_usec() - began) / 1000.0, 0.1); return
	hot = []; pad.turns = []; prime = Callable(); careful = false; var soft: bool = not over.k in ["title", "intro", "reborn"]
	if soft: Ui.fill(self, Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.66 * veil))
	zone("card"); lay(); if soft: var z := 1 - (0.06 * pow(maxf(0, 1 - over_t / 0.2), 3) if opened else 0.0); lay(room / 2 * (1 - z), z)
	call("card_" + over.k); zone("all"); lay(); pad.draw(); zone("field")

func ask() -> void: # what this screen is about
	if tab == "more" or rise < 1: return
	var key := tab + str({group = page, trips = road, loot = mart}.get(tab, "")); var c := Vector2(38, y0 - 84); Ui.spot(self, c, 21, Color("6d6a78")); Ui.spot(self, c, 19, Color("1a1920")); label(c + Vector2(0, 9), "?", 26, GOLD, Db.font_title, 1)
	area(Rect2(c - Vector2(34, 28), Vector2(72, 58)), func(): over = {k = "explain", p = key})
func crest() -> void: # above the pages of a wide window: where one is, and the next goal
	for n in NAV: if n[0] == tab: label(Vector2(room.x / 2, y0 - 72), n[1], 32, Color("ffe2b0"), Db.font_title, 1)
	ask(); guide.strip()

## The keys of a computer: 1 to 5 for the pages, space for what comes next.
func key(k: Key) -> void:
	var i := k - KEY_1 if k >= KEY_1 and k <= KEY_9 else k - KEY_KP_1
	if i >= 0 and i < NAV.size():
		if over.is_empty() and rise == 1: go_to(i)
	elif k == KEY_SPACE:
		zone("card" if over else "field"); if guide.shown != "" and over.is_empty() and hot.size(): hot[0][1].call()
		elif prime.is_valid(): var c := prime; prime = Callable(); c.call()
		zone("field")

func card_quit() -> void: # out of the labyrinth
	var on: bool = not Core.trek.is_empty(); var dark: bool = not Core.night.is_empty(); var r := card(300, "Das Feuer verlassen?" if dark else ("Karte verlassen?" if on else "Labyrinth verlassen?")); para(r.position + Vector2(36, 100), r.size.x - 72, "Mitten in der Stunde bleibt euch nur ein Drittel aus dem Topf. Haltet sie zu Ende, dann gehört euch alles." if dark else "Sie ist dann verloren. Was ihr gefunden habt, behaltet ihr." if on else "Der Schlüssel zerbricht dabei. Was ihr gefunden habt, behaltet ihr.", 23); var w := (r.size.x - 72) / 2
	button(Rect2(r.position.x + 28, r.end.y - 100, w, 70), "Bleiben", true, func(): over = {}); button(Rect2(r.position.x + 44 + w, r.end.y - 100, w, 70), "Verlassen", true, leave)
func card_map() -> void: atlas.card_map()
func card_lord() -> void: atlas.card_lord()
func card_atlas() -> void: atlas.card_atlas()
func leave() -> void:
	over = {}
	if Core.night: Core.lose_night()
	elif Core.trek: Core.lose_trek()
	elif Core.lab: Core.keys -= 1; Core.leave_lab()
func card_ascend() -> void: maze.card()
func meeting() -> bool: # they stand in front of it; before that a victory has the stage
	return not Core.meet.is_empty() and not game.stage.stand.is_empty() and game.stage.goal - game.stage.way < 0.5
func busy() -> bool: # something on the way waits for an answer
	return meeting() or not Core.lab.is_empty() and Core.lab.at != "fight" or not Core.night.is_empty() and Core.night.at != "fight"
func card_stars() -> void: lay(); stars.draw(step)
func card_craft() -> void: craft.draw(step)
func card_title() -> void: guide.title()
func card_intro() -> void: guide.prologue(step)
func card_bond() -> void: pact.card()
func card_reborn() -> void: reborn.card()
func card_home() -> void: road_book.card()
func card_path() -> void: guide.path()
func card_fallen() -> void: guide.fallen()
func card_explain() -> void: guide.explain()

func prize_text(w: Dictionary) -> String:
	return Db.t(Core.PRIZE[w.p][0]) % roundi(Core.PRIZE[w.p][1] * (Core.HARD_PAY if w.hard else 1) * 100)
func draw_fork(y: float) -> void: # two ways, each with its sign and its prize
	var k := clampf((Core.FORK_FOR - Core.meet.t) * 4, 0, 1); var r := Rect2(16, y - 14 * (1 - k), room.x - 32, 452); var w := (r.size.x - 42) / 2
	Ui.skin(self, "pop", r.grow(5), Color.WHITE, 0.6); label(Vector2(room.x / 2, r.position.y + 36), "Der Weg gabelt sich", 28, GOLD, Db.font_title, 1, r.size.x - 30); label(Vector2(room.x / 2, r.position.y + 66), "Er gilt bis zum nächsten Wächter.", 20, DIM, Db.font_text, 1, r.size.x - 30)
	for i in 2:
		var W: Dictionary = Core.meet.ways[i]; var O: Array = Core.OMENS[W.o]; var q := Rect2(r.position.x + 14 + (w + 14) * i, r.position.y + 82, w, 336); var x := q.get_center().x; dip(q); plate(q, "btn")
		var c := Color("ff8a5a") if i else Color("9fd0ff"); label(Vector2(x, q.position.y + 28), "Gefährlicher Weg" if i else "Sicherer Weg", 19, c, Db.font_text, 1, w - 16)
		pages.medal(Vector2(x, q.position.y + 66), 24, "sp_" + OMEN_PIC[W.o], true, c); q.position.y += 60
		label(Vector2(x, q.position.y + 62), O[0], 25, Color("fff4dc"), Db.font_title, 1, w - 16); draw_line(Vector2(x - 60, q.position.y + 74), Vector2(x + 60, q.position.y + 74), Color(c, 0.5), 1)
		para(Vector2(q.position.x + 18, q.position.y + 100), w - 36, O[1], 19, INK, 4)
		label(Vector2(x, q.position.y + 208), prize_text(W), 26, GOOD, Db.font_title, 1, w - 16)
		label(Vector2(x, q.position.y + 236), "Gegner 15% zäher" if i else "Gegner wie immer", 18, Color("ff9a7a") if i else DIM, Db.font_text, 1, w - 16)
		label(Vector2(x, q.position.y + 260), "Am Ende: Splitter und ein guter Fund" if i else "Wählt sich von selbst", 17, GOLD if i else DIM, Db.font_text, 1, w - 12)
		q.position.y -= 60; lay(lay_o, lay_z); mark("way%d" % i, q); if k == 1: area(q, func(): Core.choose(i))
	Ui.meter(self, Rect2(r.position.x + 14, r.end.y - 20, r.size.x - 28, 9), Core.meet.t / Core.FORK_FOR, Color("b8893a"))

func draw_meet(y: float) -> void: # something in the way, two answers, and time runs
	if Core.meet.k == "weg": draw_fork(y); return
	if Core.meet.k == "feind": rival.draw(y); return
	var M: Array = Core.MEETS[Core.meet.k]; var k := clampf((Core.MEET_FOR - Core.meet.t) * 4, 0, 1); var r := Rect2(16, y - 14 * (1 - k), room.x - 32, 218)
	Ui.skin(self, "pop", r.grow(5), Color.WHITE, 0.6); label(Vector2(room.x / 2, r.position.y + 36), M[0], 28, GOLD, Db.font_title, 1, r.size.x - 30); label(Vector2(room.x / 2, r.position.y + 68), M[1], 21, INK, Db.font_text, 1, r.size.x - 30)
	for i in 2:
		var W: Array = M[2][i]; var w := (r.size.x - 42) / 2; var q := Rect2(r.position.x + 14 + (w + 14) * i, r.position.y + 86, w, 100); var can: bool = Core.gold >= Core.price(i); dip(q); plate(q, "btn" if can else "off")
		label(Vector2(q.get_center().x, q.position.y + 34), W[0], 23, Color("fff4dc") if can else DIM, Db.font_title, 1, w - 16)
		var lines := split_two(W[1], w - 20, 18)
		for n in lines.size(): draw_string(Db.font_text, Vector2(q.position.x + 6, q.position.y + 60 + 22 * n), lines[n], HORIZONTAL_ALIGNMENT_CENTER, w - 12, 18, Color("ffe08a") if can else DIM)
		if W[2] and lines.size() < 2: label(Vector2(q.get_center().x, q.position.y + 82), Db.t("Kostet %s Gold") % Core.short(Core.price(i)), 18, GOLD if can else Color("d07050"), Db.font_text, 1, w - 16)
		lay(lay_o, lay_z); if i == 0: mark("pick", q.merge(Rect2(q.end.x + 14, q.position.y, w, 100)))
		if k == 1: area(q, func(): Core.choose(i))
	Ui.meter(self, Rect2(r.position.x + 14, r.end.y - 22, r.size.x - 28, 9), Core.meet.t / Core.MEET_FOR, Color("b8893a"))

func split_two(tx: String, w: float, fs: int) -> Array: # one line, or two of about the same length
	tx = Db.t(tx); if Db.font_text.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= w: return [tx]
	var W := tx.split(" "); var best := [tx]; var least := 1e9
	for i in range(1, W.size()):
		var two := [" ".join(W.slice(0, i)), " ".join(W.slice(i))]; var wide: float = two.map(func(q): return Db.font_text.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x).max()
		if wide < least: least = wide; best = two
	return best

func boss_name() -> String:
	return "Der Baumeister" if Core.lab else (Trek.LORDS[Core.trek.lord].n if Core.trek and Core.trek.lord >= 0 else Core.BIOMES[Core.biome()].bn)
func draw_top() -> void:
	if game.stage.look > 0: draw_face(); return
	var y := inset.y; var cx := room.x / 2
	draw_polygon([Vector2(0, 0), Vector2(room.x, 0), Vector2(room.x, y + 150), Vector2(0, y + 150)], [Color(0, 0, 0, 0.75), Color(0, 0, 0, 0.75), Color(0, 0, 0, 0), Color(0, 0, 0, 0)])
	var gp := 5 * juice.pulse; draw_texture_rect(Db.icon(88), Rect2(14, y + 16, 34, 34).grow(gp), false); label(Vector2(54, y + 43), Core.short(gold_shown), 27 + int(gp * 0.8), GOLD.lerp(Color.WHITE, juice.pulse * 0.6))
	var sp := 5 * juice.pulse_s; draw_texture_rect(Db.icon(71), Rect2(14, y + 54, 32, 32).grow(sp), false); label(Vector2(54, y + 79), Core.short(roundf(roll("shards", Core.shards))), 23 + int(sp * 0.8), Color("cfe4ff").lerp(Color.WHITE, juice.pulse_s * 0.6))
	if Core.runs > 0 or Core.ash > 0: draw_texture_rect(Ui.t("nav_ash"), Rect2(room.x - 49, y + 15, 36, 36), false, Color("ff9a50")); label(Vector2(room.x - 54, y + 43), Core.short(Core.ash), 27, Color("ffb07a"), Db.font_text, 2)
	var where: String = fallen[0] if fallen else (Db.t("Ebene %d") % Core.stage if not Core.aside() else Db.t("Stunde %d") % Core.night.h if Core.night else (Db.t("Halle, Rang %d") % Core.duel.n if Core.duel else Db.t("Prüfung, %d von 10") % mini(10, Core.trial.n + 1) if Core.trial else (Db.t("Labyrinth %d") % Core.lab.n if Core.lab else (Db.t("Karte %d") % Core.trek.m.t if Core.trek.lord < 0 else "Thronsaal"))))
	if fallen.is_empty(): heads = [where, Db.t(boss_name())]
	label(Vector2(cx, y + 42), where, 32, INK, Db.font_title, 1)
	var B := Core.region()
	if Core.foes.size() and Core.foes[0].boss and fallen.is_empty():
		var b: Dictionary = Core.foes[0]
		label(Vector2(cx, y + 76), boss_name(), 24, Color("ffb08a"), Db.font_title, 1); Ui.meter(self, Rect2(cx - 190, y + 88, 380, 18), b.hp / b.max, Color("d01c10"))
		if Core.trek and Core.trek.lord >= 0: for i in range(b.phase, 2): Ui.fill(self, Rect2(cx - 190 + 380 * [0.66, 0.33][i], y + 88, 3, 18), Color(INK, 0.75))
		elif Core.stage >= 20 and not b.wrath: Ui.fill(self, Rect2(cx - 1.5, y + 88, 3, 18), Color(INK, 0.75)) # here he changes
		if b.wrath and b.hp > 0 and ban[3] >= 2.6 and Core.windup < 0 and b.open <= 0 and b.ward <= 0 and b.chain < 0: label(Vector2(cx, y + 132), Core.WRATHS[Core.wrath_no()][0], 20, Color("ff9a6a"), Db.font_title, 1)
		if Core.stage >= Core.WARD_AT and not b.stood and not Core.lab and not Core.trek: Ui.fill(self, Rect2(cx - 190 + 76, y + 88, 3, 18), Color("9fdcff"))
		if b.ward > 0:
			Ui.meter(self, Rect2(cx - 150, y + 114, 300, 14), b.ward / b.ward_max, Color("5ab8ff")); var left := ceili(b.ward_t)
			var bx := cx - (75 if room.y < 1400 else 0); label(Vector2(bx, y + 158), Db.t("Bollwerk! Brecht es: %d") % left, 27, Color("9fdcff") if left > 3 else Color("ff6a4a").lerp(Color.WHITE, 0.4 + 0.4 * sin(t * 18)), Db.font_title, 1); label(Vector2(bx, y + 184), "Tippt darauf. Reaktionen zählen dreifach.", 19, INK, Db.font_text, 1)
		elif b.chain >= 0 and b.hp > 0:
			var bx := cx - (75 if room.y < 1400 else 0); Ui.meter(self, Rect2(bx - 110, y + 118, 220, 12), b.chain_v / b.chain_max, Color("b48cff"))
			label(Vector2(bx, y + 158), Db.t("Befreit %s: %d") % [Core.HEROES[Core.team[b.chain].h].n, ceili(b.chain_t)], 27, Color("d8c0ff").lerp(Color("ff6a4a"), 0.5 + 0.5 * sin(t * 12)), Db.font_title, 1); label(Vector2(bx, y + 184), "Tippt auf den Wächter.", 19, INK, Db.font_text, 1)
		elif b.open > 0 and b.hp > 0: Ui.meter(self, Rect2(cx - 80, y + 124, 160, 10), b.open / 5.0, Color("ffd24a")); label(Vector2(cx, y + 158), "Steht offen!", 24, GOLD, Db.font_title, 1)
		elif Core.windup >= 0: label(Vector2(cx, y + 144), "%s!" % Db.t(Core.MOVES[Core.move_no()][0]), 28, Color("ff6a4a").lerp(Color.WHITE, 0.4 + 0.4 * sin(t * 18)), Db.font_title, 1)
	elif fallen: label(Vector2(cx, y + 76), fallen[1], 24, Color("ffb08a", 0.6), Db.font_title, 1)
	elif not meeting(): # a choice in the way covers these lines
		label(Vector2(cx, y + 70), place_name("Die lange Nacht" if Core.night else B.n if not Core.trek else Trek.PLACES[Core.trek.m.t - 1][0]), 21, DIM.lerp(GOLD, clampf(minf(4.0 - placed, placed * 3.0), 0, 0.75)), Db.font_text, 1)
		if Core.lab: maze.pips(y + 94)
		elif Core.trek: atlas.pips(y + 94)
		elif Core.night: night.pips(y + 94)
		elif Core.trial: trial.pips(y + 94)
		elif Core.known_way(): label(Vector2(cx, y + 96), "Vertrauter Weg", 20, GOOD, Db.font_text, 1)
		else: for i in 3: Ui.spot(self, Vector2(cx - 18 + i * 18, y + 88), 5, GOLD if i < Core.wave else Color(1, 1, 1, 0.2))
	if meeting(): write(); draw_meet(y + 62); return # the panel lies over the words above
	if Core.night and Core.night.at != "fight" and game.stage.fall <= 0 and fallen.is_empty(): night.inside(y + 108); return
	if Core.trek or Core.night: chip(Rect2(room.x - 150, y + 60, 136, 44), "Aufgeben", false, func(): over = {k = "quit"})
	if Core.lab: chip(Rect2(room.x - 150, y + 60, 136, 44), "Aufgeben", false, func(): over = {k = "quit"}); if busy() and game.stage.fall <= 0 and fallen.is_empty(): maze.inside(y + 118); return
	if Core.favor > 0: label(Vector2(16, y + (184 if Core.runs > 0 else 132)), Db.t("Segen %d:%02d") % [int(Core.favor) / 60, int(Core.favor) % 60], 19, Color("ffe08a"))
	var om := Core.omen()
	if om and fallen.is_empty(): var q := Rect2(room.x - 190, y + 112, 176, 44); chip(q, Core.OMENS[om][0], false, func(): over = {k = "omen", o = om})
	if Core.runs > 0: chip(Rect2(14, y + 112, 76, 44), "2×" if Core.opts.fast else "1×", Core.opts.fast, func(): Core.opts.fast = not Core.opts.fast)
	if Core.duel or Core.trial: chip(Rect2(room.x - 150, y + 112, 136, 44), "Aufgeben", false, func(): Core.leave_hall(false); Core.leave_trial())
	elif not Core.opts.push and not Core.aside():
		button(Rect2(cx - 155, y + 108, 310, 68), "Vorrücken", true, func(): Core.opts.push = true, Db.t("von selbst in %d s") % ceili(Core.retry) if Core.retry > 0 else "ihr sammelt hier Kraft")
	for i in notes.size():
		var nw := minf(room.x * 0.7, Db.font_text.get_string_size(Db.t(notes[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x) + 60; var na := 0.62 * minf(1, notes[i][2]); var nr := Rect2(room.x - nw, y0 - 95 - i * 27, nw, 28) # dark behind it, whatever burns there
		draw_polygon([nr.position, Vector2(nr.position.x + 46, nr.position.y), Vector2(nr.end.x, nr.position.y), nr.end, Vector2(nr.position.x + 46, nr.end.y), Vector2(nr.position.x, nr.end.y)], [Color(0, 0, 0, 0), Color(0, 0, 0, na), Color(0, 0, 0, na), Color(0, 0, 0, na), Color(0, 0, 0, na), Color(0, 0, 0, 0)])
		label(Vector2(room.x - 18, y0 - 74 - i * 27), notes[i][0], 20, Color(notes[i][1].lerp(Color.WHITE, 0.25), minf(1, notes[i][2])), Db.font_text, 2, room.x * 0.7)
	if land[4] < 3.6: draw_land()
	elif ban[3] < 2.6:
		var a := minf(1, ban[3] * 5) * clampf((2.6 - ban[3]) * 2, 0, 1)
		var z := 1 + 0.6 * pow(maxf(0, 1 - ban[3] / 0.22), 2); var by := y + (218 if Core.opts.push or Core.aside() else 256); var wide := room.x * 0.5 * minf(1, ban[3] / 0.25)
		draw_polygon([Vector2(cx - wide, by - 54), Vector2(cx, by - 54), Vector2(cx + wide, by - 54), Vector2(cx + wide, by + 50), Vector2(cx, by + 50), Vector2(cx - wide, by + 50)], [Color(0, 0, 0, 0), Color(0, 0, 0, 0.75 * a), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.75 * a), Color(0, 0, 0, 0)])
		for v in [by - 54, by + 50]: draw_polygon([Vector2(cx - wide, v), Vector2(cx, v - 1.5), Vector2(cx + wide, v), Vector2(cx, v + 1.5)], [Color(ban[2], 0), Color(ban[2], a), Color(ban[2], 0), Color(ban[2], a)])
		put(Vector2(cx, by) * (1 - z), z); label(Vector2(cx, by - 6), ban[0], 46, Color(ban[2], a), Db.font_title, 1, room.x - 40); put(Vector2.ZERO, 1); label(Vector2(cx, by + 30), ban[1], 23, Color(INK, a), Db.font_text, 1, room.x - 40)
	for i in Core.foes.size():
		var f: Dictionary = Core.foes[i]; var a: ActorSprite = game.stage.foe_at(i)
		if a and f.hp > 0 and (f.elite != "" or f.flee > 0): # the one worth pointing at
			var q := Rect2(game.stage.seen(a.position) - Vector2(48, 92) * a.scale.x, Vector2(96, 104) * a.scale.x); mark("elite", q); area(q, func(): game.stage.touch(q.get_center()))
			if f.flee > 0: var fy := y + (112 if Core.opts.push else 186); Ui.meter(self, Rect2(cx - 110, fy, 220, 12), f.flee / Core.FLEES, Color("ffd24a")); label(Vector2(cx, fy + 38), "Schatzträger! Lass ihn nicht entkommen.", 21, GOLD, Db.font_text, 1)
			elif f.has("rival"):
				if ban[3] >= 2.6: rival.inside(f, y + 128)
			elif (Core.focus == i or Core.duel or Core.trial) and Core.windup < 0 and ban[3] >= 2.6: label(Vector2(cx, y + 180), Db.t(Core.TRAITS[f.elite][1]), 20, Core.TRAITS[f.elite][2], Db.font_text, 1, room.x - 30)
			break
	mark("stage", Rect2(4, y + 4, room.x - 8, y0 - y - 70)); mark("level", Rect2(cx - 130, y + 6, 260, 96))
	pact.gauge()

func go_to(i: int) -> void:
	if Core.record < OPENS.get(NAV[i][0], 0): note(Db.t("%s öffnet sich auf Ebene %d.") % [Db.t(NAV[i][1]), OPENS[NAV[i][0]]]); return
	if NAV[i][0] == "trips": road = -1
	tab = NAV[i][0]
func draw_nav() -> void:
	var y := y0 + 632; var w := room.x / NAV.size()
	Ui.fill(self, Rect2(0, y - 4, room.x, 130 + inset.w), Color(0.02, 0.018, 0.03, 0.62)); Ui.fill(self, Rect2(0, y - 4, room.x, 1), Color(1, 1, 1, 0.1))
	for i in NAV.size():
		var n: Array = NAV[i]; var on: bool = tab == n[0]; var c := Vector2(w * (i + 0.5), y + 34); var locked: bool = Core.record < OPENS.get(n[0], 0)
		if on: mark_tab(Rect2(w * i + 4, y - 2, w - 8, 98))
		var up := sin(PI * minf(1, tab_t / 0.32)) if on else 0.0
		draw_texture_rect(Ui.t("nav_" + n[0]), Rect2(c - Vector2(26, 26 + 9 * up), Vector2(52, 52)).grow(5 * up), false, Color("ffd98a") if on else (Color("8f8a9a") if not locked else Color("45424d")))
		label(c + Vector2(0, 50), n[1], 21, Color("fff0d0") if on else (DIM if not locked else Color("6f6a7a")), Db.font_text, 1, w - 14)
		if locked: var tx := Db.t("Ebene %d") % OPENS[n[0]]; var tw := Db.font_text.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 18; var q := Rect2(c + Vector2(-tw / 2, -13), Vector2(tw, 26)); Ui.skin(self, "pop", q); label(q.get_center() + Vector2(0, 6), tx, 18, Color("d8c8a0"), Db.font_text, 1)
		var d := false
		match n[0]:
			"group": d = range(6).any(func(h): return Core.known(h) and todo(h))
			"trips": d = range(6).any(func(j): return journey.open(j) and journey.waits(j))
			"ash": d = Core.gate_time() or Core.BOONS.keys().any(func(k): return Core.boon(k) < Core.BOONS[k][4] and Core.ash >= Core.boon_cost(k))
			"more": d = Upd.state in ["new", "ready"]
		mark("nav_" + n[0], Rect2(w * i + 6, y, w - 12, 96))
		if locked: area(Rect2(w * i, y - 4, w, 108), go_to.bind(i)); continue
		if d: dot(c + Vector2(32, -20))
		if wide and not pad.on: label(c + Vector2(-w / 2 + 14, -12), str(i + 1), 18, DIM)
		area(Rect2(w * i, y - 4, w, 108), go_to.bind(i))

# --- the party ---------------------------------------------------------------------------------
func draw_group() -> void:
	var w := (room.x - 30) / 6
	for h in 6:
		var H: Dictionary = Core.HEROES[h]; var have := Core.known(h); var fights: bool = h in Core.party
		var r := Rect2(15 + w * h, y0 + 14, w, 122).grow_individual(-4, 0, -4, 0); var p := Rect2(r.position, Vector2(r.size.x, 92))
		face(p, h, fights)
		draw_polygon([Vector2(p.position.x, p.end.y - 40), Vector2(p.end.x, p.end.y - 40), p.end, Vector2(p.position.x, p.end.y)], [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.85), Color(0, 0, 0, 0.85)])
		Ui.skin(self, "rim", p); if h == sel: Ui.skin(self, "pick", p.grow(2))
		label(Vector2(p.get_center().x, p.end.y - 10), Db.t("Stufe %d") % Core.lvl[h] if have else Db.t("ab %d") % H.at, 19, INK if have else DIM, Db.font_text, 1, w - 14)
		label(Vector2(r.get_center().x, r.end.y - 5), H.n, 21, Core.EL[H.el] if fights else DIM, Db.font_text, 1, w - 8)
		if fights:
			for m in Core.team: if m.h == h: Ui.fill(self, Rect2(p.position + Vector2(3, 3), Vector2(p.size.x - 6, 7)), Color(0, 0, 0, 0.8)); Ui.fill(self, Rect2(p.position + Vector2(4, 4), Vector2((p.size.x - 8) * m.hp / m.max, 5)), Color("58c83a"))
		if have and todo(h): dot(Vector2(p.end.x - 10, p.position.y + 20))
		area(Rect2(15 + w * h, y0 + 8, w, 130), func(): sel = h); mark("face%d" % h, Rect2(15 + w * h, y0 + 10, w, 130))
	var H: Dictionary = Core.HEROES[sel]; var y := y0 + 146
	label(Vector2(22, y + 28), H.n, 29, Core.EL[H.el], Db.font_title); var nw := Db.font_title.get_string_size(H.n, 0, -1, 29).x
	label(Vector2(34 + nw, y + 27), Ascend.C[sel][Core.ascent[sel][0]][0] if Core.ascent[sel][0] >= 0 else H.role, 22, GOLD if Core.ascent[sel][0] >= 0 else DIM)
	if not Core.known(sel): label(Vector2(room.x - 22, y + 27), Db.t("Kommt ab Ebene %d dazu") % H.at, 22, GOLD, Db.font_text, 2)
	else:
		var inside: bool = sel in Core.party; Ui.meter(self, Rect2(24, y + 40, 330, 11), Core.xp[sel] / Core.xp_need(Core.lvl[sel]), Color("e0a030"))
		if inside and Core.party.size() == 1: pass # nobody else to fight
		else: chip(Rect2(room.x - 18 - 156, y + 2, 156, 50), "Herausnehmen" if inside else ("unterwegs" if Core.away(sel) else "Aufnehmen"), not inside and not Core.away(sel), func():
			var m := Core.toggle_party(sel); if m: note(m))
		if inside and Core.party[0] != sel: chip(Rect2(room.x - 18 - 322, y + 2, 156, 50), "Nach vorn", false, func(): Core.lead(sel))
		elif inside and Core.party.size() > 1: label(Vector2(room.x - 18 - 244, y + 34), "steht vorn", 21, DIM, Db.font_text, 1)
	segs(y + 62, ["Ausrüstung", "Taktik", "Talente"], page, func(i): page = i, [2] if Core.known(sel) and todo(sel) else [])
	for i in 3: mark("seg%d" % i, Rect2(18 + (room.x - 36) / 3 * i, y + 62, (room.x - 36) / 3, 50))
	y += 120
	match page:
		0: gear(y)
		1: for j in 3: skill_row(Rect2(18, y + j * 113, room.x - 36, 106), j)
		2: talents(y)

# --- a rare find ---------------------------------------------------------------------------------
const WAKE := 0.78 # so long the light gathers before a legendary piece shows itself
var gains: Array = [] # [piece, how much stronger it made its bearer]
func reveal(it: Dictionary) -> void:
	if it.r < 4 and spoils.holds(it): return
	if it.r == 4: finds = finds.filter(func(q): return q.r == 4 or is_same(q, finds[0])) # the great one does not wait for the small ones
	if finds.size() < 4: finds.append(it); gains = gains.slice(-6); gains.append([it, Core.gain_now])
func find_spot() -> Vector2:
	return Vector2(room.x / 2, inset.y + (y0 - inset.y) * 0.44)

func draw_find() -> void:
	if finds.is_empty() or find_t <= 0 or over or spoils.on(): return
	var it: Dictionary = finds[0]; var great: bool = it.r == 4; var c: Color = Core.RARITY[it.r][1]; var at := find_spot(); var life := 4.6 if great else 2.4; var a := clampf((life - find_t) * 3, 0, 1)
	var k := find_t - (WAKE if great else 0.0); var wide := room.x * (0.5 if great else 0.36)
	if k < 0: # it wakes: light runs together and trembles
		var f := 1 + k / WAKE; Ui.spot(self, at, 190 * f, Color(0, 0, 0, 0.12 * f)); shine(at, 60 + 190 * f, c, 0.5 * f, 6 + int(8 * f))
		var o := at + Vector2(sin(find_t * 71), cos(find_t * 57)) * 5 * f; for i in 4: Ui.spot(self, o, (12 + 15 * i) * (0.5 + 0.6 * f), Color(c.lerp(Color.WHITE, 0.8 - 0.2 * i), 0.55 - 0.12 * i))
		return
	var high := 118.0 if great else 74.0; var dark := Color(0, 0, 0, (0.9 if great else 0.86) * a); var no := Color(0, 0, 0, 0)
	Ui.fill(self, Rect2(at - Vector2(wide * 0.45, high), Vector2(wide * 0.9, high * 2)), dark)
	for q in [-0.45, 0.45]: draw_polygon([at + Vector2(wide * q, -high), at + Vector2(wide * q * 2.22, -high), at + Vector2(wide * q * 2.22, high), at + Vector2(wide * q, high)], [dark, no, no, dark])
	for v in [-high, high]: for q in [-1.0, 1.0]: draw_polygon([at + Vector2(0, v - 1.5), at + Vector2(wide * q * minf(1, k * 4), v), at + Vector2(0, v + 1.5)], [Color(c, a), Color(c, 0), Color(c, a)])
	var tile := 104.0 if great else 72.0; var pop := 1 + 0.9 * exp(-k * 9) * cos(k * 16); var p := at + Vector2(0, -38 if great else -24)
	shine(p, (230.0 if great else 110.0) * minf(1, 0.3 + k * 3), c, 0.62 * a, 14 if great else 9)
	if a > 0.6: grow_at(p, maxf(0.2, pop)); item_tile(Rect2(p - Vector2(tile, tile) / 2, Vector2(tile, tile)), it); lay()
	var who := -1; for h in 6: for q in Core.worn[h]: if q != null and is_same(q, it): who = h
	var say := Db.t("%s trägt es jetzt") % Core.HEROES[who].n if who >= 0 else Db.t("liegt in der Tasche"); for q in gains: if is_same(q[0], it) and q[1] >= 0.005 and who >= 0: say = Db.t("%s trägt es jetzt: +%d%% Kraft") % [Core.HEROES[who].n, roundi(q[1] * 100 * minf(1, maxf(0, k) * 1.6))]
	var b := minf(1, k * 4) * a
	if great:
		label(at + Vector2(0, -98), "Legendär!", 24, Color(c.lerp(Color.WHITE, 0.35), b), Db.font_title, 1); label(at + Vector2(0, 46), Db.item_name(it), 32, Color(c, b), Db.font_title, 1, room.x - 60)
		if it.leg != "": label(at + Vector2(0, 76), Core.LEGEND[it.leg][1], 21, Color(INK, b), Db.font_text, 1, room.x - 60)
		label(at + Vector2(0, 104), say, 20, Color(GOOD if who >= 0 else DIM, b), Db.font_text, 1)
	else: label(at + Vector2(0, 38), Db.item_name(it), 25, Color(c, b), Db.font_title, 1, room.x - 80); label(at + Vector2(0, 63), say, 19, Color(GOOD if who >= 0 else DIM, b), Db.font_text, 1)
	area(Rect2(at - Vector2(200, high), Vector2(400, high * 2)), func():
		finds.pop_front(); find_t = 0; if who >= 0 or it in Core.bag: over = {k = "item", it = it, h = who})

func shine(at: Vector2, long: float, c: Color, a: float, n: int) -> void: # rays that turn slowly
	for i in n:
		var d := Vector2.from_angle(i * TAU / n + t * 0.35 * (1 if i % 2 else -0.6)); var l := long * (0.7 + 0.3 * sin(i * 2.3 + t * 1.7)); var w := d.orthogonal() * l * 0.085
		draw_polygon([at, at + d * l + w, at + d * l - w], [Color(c.lerp(Color.WHITE, 0.4), a), Color(c, 0), Color(c, 0)])

func gear(y: float) -> void:
	var s := Core.stats(sel); var H: Dictionary = Core.HEROES[sel]; var el: Color = Core.EL[H.el]
	var tint := func(b: Rect2, c: Color, a: float) -> void: b = b.grow(-3); draw_polygon([b.position, Vector2(b.position.x + b.size.x * 0.75, b.position.y), Vector2(b.position.x + b.size.x * 0.6, b.end.y), Vector2(b.position.x, b.end.y)], [Color(c, a), Color(c, 0), Color(c, 0), Color(c, a * 0.7)])
	draw_texture_rect(Ui.t("light"), Rect2(-70, y - 70, 390, 420), false, Color(el, 0.22)) # everybody stands in the light of their element
	var p := Rect2(18, y, 214, 224); face(p, sel, Core.known(sel)); draw_polygon([p.position + Vector2(0, 110), Vector2(p.end.x, p.position.y + 110), p.end, Vector2(p.position.x, p.end.y)], [Color(el, 0), Color(el, 0), Color(el.darkened(0.45), 0.55), Color(el.darkened(0.45), 0.55)]); Ui.skin(self, "rim", p)
	var q := Rect2(18, y + 232, 214, 98); Ui.skin(self, "trough", q); draw_texture_rect(Ui.t("light"), Rect2(q.position + Vector2(12, 6), q.size - Vector2(24, 12)), false, Color(GOLD, 0.16)); label(Vector2(q.get_center().x, q.position.y + 30), "Kraft", 19, DIM, Db.font_text, 1); stat("st%d0" % sel, Core.strength(sel), Core.short, Vector2(q.get_center().x, q.position.y + 72), 40, GOLD, Db.font_title)
	for i in 3:
		var r := Rect2(242, y + i * 82, room.x - 260, 78); var it = Core.worn[sel][i]; dip(r); Ui.skin(self, "card", r); if it != null: tint.call(r, Core.RARITY[it.r][1], 0.30)
		var nw := "new%d%d" % [sel, i]; roll(nw, float(it.hash()) if it != null else 0.0); var age: float = vals[nw][3]
		if age < 0.4: grow_at(r.position + Vector2(39, 39), 1 + 0.3 * pow(1 - age / 0.4, 2))
		item_tile(Rect2(r.position + Vector2(2, 1), Vector2(76, 76)), it); lay(lay_o, lay_z); dip(r)
		if age < 0.7: draw_style_box(gleam(0.18 * (1 - age / 0.7)), r)
		mark("gear%d" % i, r); var w := r.size.x - 126
		if it == null: label(r.position + Vector2(92, 47), Db.t("%s: noch nichts") % Db.t(Core.SLOTS[i]), 21, DIM, Db.font_text, 0, w); lay(lay_o, lay_z); continue
		label(r.position + Vector2(92, 35), Db.item_name(it), 21, Core.RARITY[it.r][1], Db.font_title, 0, w); label(r.position + Vector2(92, 62), item_lines(it)[0][0], 20, INK, Db.font_text, 0, w)
		var c := Vector2(r.end.x - 22, r.get_center().y); draw_polyline([c + Vector2(-4, -8), c + Vector2(4, 0), c + Vector2(-4, 8)], DIM, 3, true); lay(lay_o, lay_z)
		area(r, func(): over = {k = "item", it = it, h = sel})
	q = Rect2(242, y + 248, room.x - 260, 82); Ui.skin(self, "trough", q); var pct := func(v): return "%d%%" % roundi(v)
	var L: Array = [["Angriff", s.atk, Core.short], ["Leben", s.hp, Core.short], ["Kritisch", s.crit * 100, pct], ["Schlag alle", s.spd, func(v): return ("%.1f s" % v).replace(".", Db.point)], ["Schutz", s.dr * 100, pct]]
	for i in 5: var x := q.position.x + 8 + (q.size.x - 16) / 5 * (i + 0.5); stat("st%d%d" % [sel, i + 1], L[i][1], L[i][2], Vector2(x, q.position.y + 40), 24, [Color("ffb08a"), Color("9fe08a"), Color("ffe27a"), Color("9fdcff"), Color("d8c8ff")][i], Db.font_text, i == 3); label(Vector2(x, q.position.y + 66), L[i][0], 17, DIM, Db.font_text, 1, 82)

## A number that swells and turns green or red for a moment when it changes.
func stat(k: String, to: float, how: Callable, p: Vector2, fs: int, c: Color, f: Font, less := false) -> void:
	var v := roll(k, to); var e: Array = vals[k]; var a := maxf(0, 1 - e[3] / 1.5) if e[3] < 1.5 else 0.0
	label(p, how.call(v), fs + int(fs * 0.14 * a), c.lerp(GOOD if (e[2] > 0) != less else Color("ff8a6a"), minf(1, a * 1.6)), f, 1)

func gleam(a: float) -> StyleBoxFlat:
	var b := look("tap"); b.bg_color.a = a; return b

func todo(h: int) -> bool: # talents or a mastery to choose
	return Core.points(h) > 0 or Core.lvl[h] >= Core.MASTER_AT and Core.master[h] < 0

func talents(y: float) -> void:
	var H: Dictionary = Core.HEROES[sel]; var pts := Core.points(sel) if Core.known(sel) else 0
	var n: int = Core.tree[sel].size(); var r0 := Rect2(18, y, room.x - 36, 164); box(r0); var turns: Array = Core.tree[sel].filter(func(q): return Stars.N[q].k == Stars.TURN); var named: Array = Core.tree[sel].filter(func(q): return Stars.N[q].k == Stars.NAMED)
	var pic := Rect2(r0.end.x - 268, r0.position.y + 8, 260, 148); stars.small(pic, sel); if Core.known(sel): var hs := sel; area(pic, func(): stars.open(hs))
	label(r0.position + Vector2(16, 36), Db.t("%d Punkte frei") % pts if pts != 1 else "1 Punkt frei", 26, GOLD if pts else INK, Db.font_title); label(r0.position + Vector2(384, 34), Stars.N[turns[0]].n if turns else Db.t("%d gelernt") % n, 19, GOLD if turns else DIM, Db.font_text, 2, 170)
	var sum: Array = []
	for k in Core.AFFIX: if Core.gain(sel, k) > 0: sum.append([percent(k, Core.gain(sel, k)), Core.gain(sel, k)])
	sum.sort_custom(func(p, q): return p[1] > q[1])
	for i in mini(4, sum.size()): var two: PackedStringArray = (sum[i][0] as String).split(" ", true, 1); label(r0.position + Vector2(96, 70 + i * 26), two[0], 21, GOLD, Db.font_text, 2); label(r0.position + Vector2(108, 70 + i * 26), two[1], 20, INK, Db.font_text, 0, 280)
	if sum.is_empty(): para(r0.position + Vector2(16, 72), 360, Db.t("Noch nichts gelernt. Alle zwei Stufen gibt es einen Punkt."), 20, DIM, 3)
	mark("plus", Rect2(18, y + 172, (room.x - 44) * 0.6, 62)); button(Rect2(18, y + 172, (room.x - 44) * 0.6, 62), "Talentbaum", Core.known(sel), func(): stars.open(sel))
	mark("share", Rect2(26 + (room.x - 44) * 0.6, y + 172, (room.x - 44) * 0.4, 62)); button(Rect2(26 + (room.x - 44) * 0.6, y + 172, (room.x - 44) * 0.4, 62), "Selbst verteilen", pts > 0, func(): Core.count("spread"); Core.spend(sel); cheer(); Snd.play("rune", -4))
	var open: bool = Core.known(sel) and Core.lvl[sel] >= Core.MASTER_AT; var h := sel; var w := (room.x - 44) / 2; mark("master", Rect2(18, y + 242, room.x - 36, 114))
	for i in 2: # one of the two, changed at will
		var M: Array = Core.MASTERY[sel][i]; var on: bool = open and Core.master[sel] == i; var r := Rect2(18 + i * (w + 8), y + 242, w, 114); dip(r); Ui.skin(self, "lit" if on else "card", r)
		var j := range(3).filter(func(q): return Core.SKILLS[h][q][0] in M[1]); var c := r.position + Vector2(38, 57); Ui.disc(self, c, 24, "sp_" + Core.SKILLS[sel][j[0] if j else i][7], Color.WHITE if open else Color(0.35, 0.35, 0.35)); Ui.ring(self, c, 24, GOLD if on else (Color.WHITE if open else Color(0.5, 0.5, 0.5)))
		label(r.position + Vector2(76, 32), M[0], 21, GOLD if on else (Color("fff0d0") if open else INK), Db.font_title, 0, w - 88); para(r.position + Vector2(76, 56), w - 88, M[1], 18, INK if open else DIM, 2 if not open else 3)
		if not open: label(r.position + Vector2(76, 104), Db.t("ab Stufe %d") % Core.MASTER_AT, 18, Color("c8a860"))
		lay(lay_o, lay_z)
		if open: area(r, func(): if Core.choose_mastery(h, i): cheer(Color("9fe4ff"), 26); Snd.play("level_up", -8))

const EL_PIC := {feuer = "sp_fire", eis = "sp_frost", blitz = "sp_blitz", stahl = "sp_stahl", holz = "sp_jagd", licht = "sp_orb"}
const EL_NAME := {feuer = "Feuer", eis = "Eis", blitz = "Blitz", stahl = "Stahl", holz = "Natur", licht = "Licht"}
func skill_row(r: Rect2, j: int) -> void:
	var K: Array = Core.SKILLS[sel][j]; var open := Core.unlocked(sel, j) and Core.known(sel); var h := sel; var c := r.position + Vector2(54, 45); var col: Color = Core.EL[Core.HEROES[sel].el]
	dip(r); box(r); if open: pages.shine(c, Vector2(170, 120), Color(col, 0.2))
	Ui.disc(self, c, 32, "sp_" + K[7], Color.WHITE if open else Color(0.35, 0.35, 0.35)); var ready := open
	if open:
		for m in Core.team:
			if m.h == sel and m.sk[j] > 0:
				var k := clampf(m.sk[j] / (K[2] * m.st.cdr), 0.02, 0.98); var p := PackedVector2Array([c]); ready = false
				for i in 21: p.append(c + Vector2.from_angle(-PI / 2 - TAU * k * i / 20) * 32)
				draw_colored_polygon(p, Color(0, 0, 0, 0.6))
	Ui.ring(self, c, 32, (col if ready else col.darkened(0.35)) if open else Color(0.5, 0.5, 0.5))
	label(Vector2(c.x, r.end.y - 9), Db.t("%s s") % recharge(sel, j), 17, INK if open else DIM, Db.font_text, 1)
	label(r.position + Vector2(108, 34), K[0], 24, Color("fff0d0") if open else DIM, Db.font_title, 0, r.size.x - 316)
	para(r.position + Vector2(108, 60), r.size.x - 322, K[1], 20, INK if open else DIM, 2); lay(lay_o, lay_z)
	if not open: label(Vector2(r.end.x - 104, r.get_center().y + 7), Db.t("ab Stufe %d") % [1, 6, 15][j], 21, DIM, Db.font_text, 1); return
	area(Rect2(r.position, Vector2(r.size.x - 204, r.size.y)), func(): over = {k = "skill", h = h, j = j})
	var q := Rect2(r.end.x - 196, r.position.y + 8, 184, 52); mark("order%d" % j, q); chip(q, Core.ORDERS[Core.orders[sel][j]], false, func(): over = {k = "order", h = h, j = j})
	var L: Array = Core.partners(sel, j); var x := r.end.x - 188
	for i in mini(L.size(), 5): pages.medal(Vector2(x + 10 + i * 34, r.end.y - 22), 12, EL_PIC[L[i][1]], true, Core.EL[L[i][1]])
	if L.size() == 1: label(Vector2(x + 32, r.end.y - 15), Core.REACT[L[0][0]][0], 18, Color("ffd98a"), Db.font_text, 0, 150)

func recharge(h: int, j: int) -> String: # as fast as it is right now
	var f := 1.0; for m in Core.team: if m.h == h: f = m.st.cdr
	return str(snappedf(Core.SKILLS[h][j][2] * f * (1 - Core.rune_of(h, j).get("hast", 0.0)), 0.1))

func card_skill() -> void: # one skill, and who in the party makes more of it
	var h: int = over.h; var j: int = over.j; var K: Array = Core.SKILLS[h][j]; var L: Array = Core.partners(h, j); var el: String = Core.HEROES[h].el; var col: Color = Core.EL[el]; var lies: Array = Core.leaves(h, j)
	var r := card(452 + 84 * maxi(1, L.size()), K[0]); var c := r.position + Vector2(92, 136); pages.shine(c, Vector2(280, 230), Color(col, 0.4)); pages.medal(c, 48, "sp_" + K[7], true, col)
	para(r.position + Vector2(168, 108), r.size.x - 196, K[1], 23, INK, 3)
	var w := (r.size.x - 52) / 3; var y := r.position.y + 206
	var cells := [["Element", Db.t(EL_NAME[el]), col], ["Lädt in", Db.t("%s s") % recharge(h, j), INK], ["Rang", "%d  +%d%%" % [Core.skill_rank(h, j), roundi(Core.skill_power(h, j) * 100 - 100)], GOLD]]
	for i in 3: var q := Rect2(r.position.x + 26 + w * i, y, w, 76).grow(-3); box(q); label(Vector2(q.get_center().x, q.position.y + 26), cells[i][0], 18, DIM, Db.font_text, 1); label(Vector2(q.get_center().x, q.position.y + 56), cells[i][1], 24, cells[i][2], Db.font_text, 1, q.size.x - 10)
	y += 112; label(Vector2(r.position.x + 32, y), "Reaktionen in eurer Gruppe", 22, Color("ffcf80"), Db.font_title); y += 14
	for P in L:
		var X: Array = Core.REACT[P[0]]; var q := Rect2(r.position.x + 26, y, r.size.x - 52, 84).grow(-3); box(q); var two: PackedStringArray = str(P[0]).split("+")
		for i in 2: pages.medal(Vector2(q.position.x + 34 + 42 * i, q.get_center().y), 21, EL_PIC[two[i]], true, Core.EL[two[i]])
		label(Vector2(q.position.x + 112, q.get_center().y - 5), X[0], 23, Color("fff0d0"), Db.font_text, 0, 220); label(Vector2(q.position.x + 112, q.get_center().y + 21), Db.t("%d%%, alle Gegner" if X[2] else "%d%%, ein Gegner") % roundi(X[1] * 100), 18, GOLD if X[2] else DIM)
		for i in P[2].size(): var f := Vector2(q.end.x - 38 - 58 * i, q.get_center().y); pages.medal(f, 24, "face_" + FACE[P[2][i]], true, Core.EL[Core.HEROES[P[2][i]].el])
		y += 84
	if L.is_empty(): para(Vector2(r.position.x + 32, y + 26), r.size.x - 64, "Dieses Element reagiert mit nichts." if el == "licht" and lies.is_empty() else ("Sie trifft keinen Gegner." if not Core.strikes(h, j) and lies.is_empty() else "Noch passt niemand dazu. Holt jemanden mit einem anderen Element in die Gruppe."), 21, DIM, 2)
	button(Rect2(r.position.x + 26, r.end.y - 92, 344, 66), Core.ORDERS[Core.orders[h][j]], true, func(): over = {k = "order", h = h, j = j}, "Einsatz")
	button(Rect2(r.end.x - 256, r.end.y - 92, 230, 66), "Verstanden", true, func(): over = {})

# --- loot --------------------------------------------------------------------------------------
func head(a: String, b: String) -> void:
	label(Vector2(24, y0 + 46), a, 31, INK, Db.font_title); para(Vector2(24, y0 + 76), room.x - 48, b, 21, DIM, 2)

func draw_loot() -> void:
	segs(y0 + 14, ["Tasche", "Händler", "Lager"], mart, func(i): mart = i, ([1] if camp.news() else []) + ([2] if camp.can() else []))
	for i in 3: var sw := (room.x - 36) / 3; mark("mart%d" % i, Rect2(18 + sw * i, y0 + 14, sw, 50))
	if mart: camp.trader() if mart == 1 else camp.place(); return
	var L := Core.better(); var y := y0 + 420; var two := (room.x - 44) / 2; var half := (room.x - 52) / 3 # what helps now is bright, everything else stays quiet
	button(Rect2(18, y, two, 60), "Bestes anlegen" if L else "Bestes angelegt", not L.is_empty(), func():
		var was: float = Core.party.reduce(func(q, h): return q + Core.strength(h), 0.0); var n := Core.wear_best()
		var up := roundi((Core.party.reduce(func(q, h): return q + Core.strength(h), 0.0) / maxf(was, 1) - 1) * 100)
		if n: cheer(GOOD, 30); Snd.play("inventory_metal"); Snd.play("neu", -9); note(Db.t("%d Stücke angelegt, Gruppe +%d%% Kraft") % [n, up] if up > 0 else Db.t("%d Stücke angelegt") % n, GOOD), Db.t("%d bessere Stücke") % L.size() if L.size() > 1 else ("Ein besseres Stück" if L else ""))
	var wr := Rect2(18, y + 68, half, 50); chip(wr, "Werkstatt", false, func(): craft.open()); mark("craft", wr); if Core.stones.values().any(func(n): return n > 0): dot(Vector2(wr.end.x - 12, wr.position.y + 12))
	chip(Rect2(26 + half, y + 68, half, 50), Db.t("Sammlung %d/%d") % [Core.legends(), Core.LEGEND.size()], false, func(): over = {k = "legends"})
	var w := (room.x - 36) / 8
	var few: bool = Core.bag.size() <= 16
	if few: # room to show what the party wears
		if Core.bag.is_empty(): # nothing to sort: how far it is to something great
			label(Vector2(room.x / 2, y0 + 108), "Noch leer. Besseres legen eure Helden gleich an.", 20, DIM, Db.font_text, 1, room.x - 60)
			for i in 2:
				var b := Rect2(18 + i * (room.x - 31) / 2, y0 + 126, (room.x - 41) / 2, 108); Ui.skin(self, "card", b); var c: Color = Core.RARITY[3 + i][1]; var most: int = [25, 100][i]; var have := mini(Core.pity[i], most)
				pages.shine(b.position + Vector2(48, 54), Vector2(130, 130), Color(c, 0.5)); draw_texture_rect(Ui.t("nav_loot"), Rect2(b.position + Vector2(20, 26), Vector2(56, 56)), false, c.lerp(Color.WHITE, 0.3))
				label(b.position + Vector2(96, 38), Core.RARITY[3 + i][0], 23, c, Db.font_title); label(b.position + Vector2(96, 64), Db.t("sicher in %d Funden") % maxi(1, most - have), 18, INK, Db.font_text, 0, b.size.x - 106); Ui.meter(self, Rect2(b.position + Vector2(96, 78), Vector2(b.size.x - 114, 12)), float(have) / most, c)
		for n in Core.party.size():
			var i: int = Core.party[n]; var bw := (room.x - 36 - 5) / (2.0 if Core.party.size() > 1 else 1.0); var b := Rect2(18 + (bw + 5) * (n % 2), y0 + 246 + 84 * (n / 2), bw - 2, 79); Ui.skin(self, "card", b)
			var fr := Rect2(b.position + Vector2(8, 8), Vector2(58, 63)); face(fr, i); area(Rect2(b.position, Vector2(72, 79)), func(): tab = "group"; page = 0; sel = i)
			for s in 3:
				var q := Rect2(b.position.x + 74 + s * (bw - 82) / 3, b.position.y + 4, (bw - 82) / 3 - 4, 71); var it = Core.worn[i][s]; item_tile(q, it, ["Waffe", "Rüstung", "Ring"][s])
				if it != null: area(q, func(): over = {k = "item", it = it, h = i})
	for i in (16 if few and Core.bag.size() else (0 if few else Core.BAG + 2)):
		var r := Rect2(18 + w * (i % 8), y0 + 76 + 84 * (i / 8), w - 5, 79)
		if i >= Core.BAG: break
		var it = Core.bag[i] if i < Core.bag.size() else null; item_tile(r, it)
		if it != null:
			if it.s < 2: face(Rect2(r.position + Vector2(4, 4), Vector2(23, 25)), it.h)
			if Core.wearer(it) >= 0: draw_colored_polygon([Vector2(r.end.x - 16, r.position.y + 4), Vector2(r.end.x - 5, r.position.y + 18), Vector2(r.end.x - 27, r.position.y + 18)], GOOD)
			area(r, func(): over = {k = "item", it = it, h = -1})
	var fr := Rect2(26 + two, y, two, 60); mark("forge", fr); button(fr, "Gruppe schmieden", Core.shards > 0, func():
		var n := Core.forge_all(); if n: cheer(Color("ffb45a"), 34); Snd.play("hammer"); note(Db.t("%d-mal geschmiedet") % n, GOLD)
		else: note("Dafür fehlen Gold oder Splitter."), "", false, L.is_empty())
	chip(Rect2(34 + half * 2, y + 68, half, 50), "Alles zerlegen", false, func():
		var keep: Array = []; var n := 0
		for it in Core.bag:
			if it.r < 3 and Core.wearer(it) < 0: Core.scrap_it(it); n += 1
			else: keep.append(it)
		Core.bag = keep; if n: Snd.play("platzen", -5)
		note(Db.t("%d Stücke zerlegt") % n if n else "Episch und Legendär bleiben immer."))
	var a := Rect2(18, y + 125, (room.x - 44) / 2, 48); var b := Rect2(26 + (room.x - 44) / 2, y + 125, (room.x - 44) / 2, 48); box(a); box(b); var flip := func(): Core.opts.auto = not Core.opts.auto
	label(a.position + Vector2(14, 32), "Besseres selbst anlegen", 20, INK, Db.font_text, 0, a.size.x - 110); toggle(Rect2(a.end.x - 88, a.position.y, 80, 50), Core.opts.auto, flip); area(a, flip)
	label(b.position + Vector2(14, 32), "Gleich zerlegen", 20, INK, Db.font_text, 0, 150); label(Vector2(b.end.x - 34, b.position.y + 32), ["nichts", "Gewöhnlich", "bis Magisch", "bis Selten"][Core.opts.scrap], 20, [DIM, Color("d8d4cc"), Core.RARITY[1][1], Core.RARITY[2][1]][Core.opts.scrap], Db.font_text, 2, 150)
	draw_polyline([Vector2(b.end.x - 24, b.position.y + 19), Vector2(b.end.x - 17, b.position.y + 25), Vector2(b.end.x - 24, b.position.y + 31)], DIM, 2.5, true); area(b, func(): Core.opts.scrap = (Core.opts.scrap + 1) % 4)
	if Core.bag: label(Vector2(room.x / 2, y + 196), Db.t("Sicher episch in höchstens %d Funden, legendär in %d.") % [maxi(1, 25 - Core.pity[0]), maxi(1, 100 - Core.pity[1])], 20, DIM, Db.font_text, 1)

# --- journeys and tasks ------------------------------------------------------------------------
func free_heroes() -> Array:
	return range(6).filter(func(h): return Core.known(h) and not h in Core.party and not Core.away(h))

func mins(s: float) -> String: # 6:05
	return "%d:%02d" % [int(s) / 60, int(s) % 60]
func clock(s: float) -> String:
	var m := ceili(s / 60); return (Db.t("%d Std") % (m / 60) + (Db.t(" %d Min") % (m % 60) if m % 60 else "")) if m >= 60 else Db.t("%d Min") % m

func draw_trips() -> void:
	if road < 0: journey.hub(); return
	journey.head()
	match road:
		0: draw_out()
		1: draw_feats()
		2: night.page()
		3: draw_hall()
		4: maze.page()
		5: atlas.page()

func maps_wait() -> bool:
	return Core.atlas_points() > 0 or range(4).any(Core.can_call)

func can_rise() -> bool:
	return range(6).any(func(i): return Core.known(i) and Core.ascent_points(i) > 0)

func night_waits() -> bool:
	return Core.record >= Core.NIGHT_AT and not Core.aside() and Core.night_why() == ""

func hall_open() -> bool: # a seal waits, and somebody can be challenged
	return Core.record >= Core.HALL_AT and Core.seals_left() > 0 and range(7).any(func(b): return Core.beaten(b) and Core.duel_floor(b, Core.relics[b] + 1) <= Core.best)

func draw_hall() -> void:
	if trials: trial.page()
	else: pages.hall()
func draw_feats() -> void:
	if lands: pages.lands()
	else: pages.feats()
func card_beasts() -> void: var r := card(650, "Arten"); pages.beasts(r.position.y + 78)

## A creature standing at a point. With a time it breathes, and strikes now and then.
func beast(id: String, foot: Vector2, high := 70.0, most := 1.0, time := 0.0) -> void:
	var A: Dictionary = Db.anims[id]; var F: Array = A.stance.f[0][6 % A.stance.f[0].size()]; var k := minf(most, high / F[3]); var f := F
	if time > 0:
		var n := "stance"; var u := fmod(time, 4.6) * 1000
		if A.has("swing") and u < A.swing.ms * 1.3: n = "swing"; u /= 1.3
		var a: Dictionary = A[n]; var i := int(u / a.ms * a.n)
		if n == "stance": i = i % int(a.n) if a.type == "looped" else int(pingpong(i, a.n - 1))
		var d: Array = a.f[clampi(i, 0, a.f.size() - 1)]; f = d[6 % d.size()]
	var at := foot + Vector2(F[4] - F[2] / 2.0, F[5] - F[3]) * k
	draw_texture_rect_region(Db.tex(id), Rect2(at - Vector2(f[4], f[5]) * k, Vector2(f[2], f[3]) * k), Rect2(f[0], f[1], f[2], f[3]))

func draw_out() -> void:
	label(Vector2(24, y0 + 94), "Wer nicht kämpft, kann auf Reisen gehen und Beute mitbringen.", 21, DIM, Db.font_text, 0, room.x - 48)
	var two := Core.trip_slots() > 1
	for i in 2:
		var r := Rect2(18, y0 + 112 + i * 84, room.x - 36, 80) if two else (Rect2(18, y0 + 112, room.x - 36, 126) if i == 0 else Rect2(18, y0 + 244, room.x - 36, 34))
		if i >= Core.trip_slots(): label(r.get_center() + Vector2(0, 7), "Zweite Reise ab Ebene 31", 19, DIM, Db.font_text, 1); continue
		if i >= Core.trips.size():
			var can := free_heroes().size() > 0; box(r, 0.5); var p := r.grow(-5); road_book.land(p, i * 2, 400); Ui.fill(self, p, Color(0, 0, 0, 0.55))
			label(Vector2(r.position.x + 22, r.get_center().y + 8), "Der Weg ist frei" if can else "Alle Helden kämpfen oder reisen", 23, Color("fff0d0") if can else DIM, Db.font_title if can else Db.font_text)
			if can: var b := Rect2(r.end.x - 256, r.get_center().y - 31, 244, 62); mark("send", b); button(b, "Losschicken", true, func(): over = {k = "trip", h = free_heroes()[0]})
			continue
		road_book.row(r, Core.trips[i])
	label(Vector2(24, y0 + 312), "Aufträge", 26, INK, Db.font_title); var rw := Core.task_reward(); label(Vector2(room.x - 24, y0 + 312), Db.t("je %s Gold und %d Splitter") % [Core.short(rw[0]), rw[1]], 20, GOLD, Db.font_text, 2)
	for i in Core.tasks.size():
		var q: Dictionary = Core.tasks[i]; var r := Rect2(18, y0 + 326 + i * 86, room.x - 36, 80); var ok: bool = q.have >= q.n; box(r, 0.62 if ok else 0.45)
		pages.medal(r.position + Vector2(44, 40), 28, "sp_" + Pages.FEAT_PIC.get(q.k, "wall_k"), true, GOLD if ok else Pages.RIM[0])
		label(r.position + Vector2(88, 48 if ok else 34), Db.t(Core.TASKS[q.k][0]) % q.n, 23, Color("fff0d0"), Db.font_text, 0, r.size.x - (320 if ok else 110))
		if ok: button(Rect2(r.end.x - 220, r.position.y + 10, 210, 60), "Abholen", true, func(): if i < Core.tasks.size() and Core.claim(i): Snd.play("inventory_coins"); cheer(); juice.send(tap_r.get_center(), Vector2(31, inset.y + 33), Juice.COIN, 8))
		else: Ui.meter(self, Rect2(r.position.x + 88, r.position.y + 48, r.size.x - 256, 16), float(q.have) / q.n, Color("e0a030")); label(Vector2(r.end.x - 18, r.position.y + 62), "%d / %d" % [q.have, q.n], 21, INK, Db.font_text, 2)

# --- the gate of ash ---------------------------------------------------------------------------
func draw_ash() -> void: pages.ash()

func draw_more() -> void:
	segs(y0 + 14, ["Einstellungen", "Spielstand", "Hilfe", "Quellen"], more, func(i): more = i); var y := y0 + 78
	match more:
		0: desk.settings(); return
		1: desk.record(); return
		2: desk.help(); return
	desk.credits(y)

# --- cards -------------------------------------------------------------------------------------
func card(h: float, title: String, c := GOLD) -> Rect2:
	var r := Rect2(36, (room.y - h) / 2, room.x - 72, h); Ui.panel(self, r, 0.6); label(Vector2(room.x / 2, r.position.y + 52), title, 31, c, Db.font_title, 1, r.size.x - 50)
	area(r, func(): pass); if over: span[over.k] = h
	return r

func card_legends() -> void: pages.legends()
func card_good() -> void: camp.good()

func card_story() -> void:
	var L: Array = over.lines[over.i]; var th := Db.font_text.get_multiline_string_size(L[1], HORIZONTAL_ALIGNMENT_LEFT, room.x - 48 - 264, 27).y; var hh := maxf(262, th + 160)
	var r := Rect2(24, y0 - hh / 2, room.x - 48, hh); Ui.panel(self, r, 0.55)
	draw_texture_rect(Ui.t("por_" + {hedda = "oda"}.get(L[0], L[0])), Rect2(r.position + Vector2(24, 30), Vector2(196, 196)), false); Ui.nine(self, "frame_thin", Rect2(r.position + Vector2(20, 26), Vector2(204, 204)), 19)
	label(r.position + Vector2(244, 56), WHO[L[0]], 24, GOLD, Db.font_title, 0, r.size.x - 264); para(r.position + Vector2(244, 98), r.size.x - 264, L[1], 27, INK)
	label(Vector2(r.end.x - 24, r.end.y - 22), Db.t("Weiter  %d/%d") % [over.i + 1, over.lines.size()], 21, DIM, Db.font_text, 2)
	prime = func(): over.i += 1; if over.i >= over.lines.size(): over = {}
	area(everywhere(), prime)

func card_gift() -> void: desk.gift()

func card_bring() -> void:
	var r := card(400, "Spielstand übernehmen?"); var d: Dictionary = over.d
	para(r.position + Vector2(36, 108), r.size.x - 72, Db.t("Der Code enthält: tiefste Ebene %d, %d Durchgänge. Dein jetziger Spielstand (tiefste Ebene %d) wird dadurch ersetzt.") % [d.record, d.runs, Core.record], 25)
	button(Rect2(r.position.x + 26, r.end.y - 98, 260, 70), "Behalten", true, func(): over = {}); button(Rect2(r.end.x - 286, r.end.y - 98, 260, 70), "Ersetzen", true, func(): Core.apply(d); game.restart())

func card_plain() -> void: # every setting back to its beginning
	var r := card(380, "Einstellungen zurücksetzen?")
	para(r.position + Vector2(36, 108), r.size.x - 72, "Ton, Bild und Spielhilfen sind danach wie am ersten Tag. Euer Spielstand bleibt, wie er ist.", 25)
	button(Rect2(r.position.x + 26, r.end.y - 98, 260, 70), "Abbrechen", true, func(): over = {}, "", false, false)
	button(Rect2(r.end.x - 286, r.end.y - 98, 260, 70), "Zurücksetzen", true, func(): over = {}; desk.plain(Desk.PARTS.reduce(func(a, b): return a + b[2], [])))

func card_wipe() -> void: # asks twice
	var r := card(380, "Alles löschen?" if over.n == 0 else "Wirklich alles?")
	para(r.position + Vector2(36, 108), r.size.x - 72, "Helden, Beute, Asche und Erfolge sind danach fort. Kopiere vorher den Code, wenn du sie behalten willst." if over.n == 0 else "Das lässt sich nicht rückgängig machen.", 25)
	button(Rect2(r.position.x + 26, r.end.y - 98, 260, 70), "Nicht löschen", true, func(): over = {})
	button(Rect2(r.end.x - 286, r.end.y - 98, 260, 70), "Löschen", true, game.forget)

const OMEN_PIC := {haut = "quake", glut = "fireball", raserei = "fire_k", sturm = "storm", gold = "orb", frost = "frost_n", reihe = "wall_k", blut = "slash", dunst = "echo"}
const ORDER_PIC := ["blitz", "fire_n", "wall_k", "echo", "fire", "stahl", "wall_n", "guard", "slash"]
func card_omen() -> void:
	var O: Array = Core.OMENS[over.o]; var mine: bool = Core.on_way(); var r := card(510 if mine else 410, O[0]); var m := Vector2(room.x / 2, r.position.y + 138)
	pages.shine(m, Vector2(300, 190), Color(1, 0.6, 0.25, 0.4)); pages.medal(m, 50, "sp_" + OMEN_PIC[over.o], true, GOLD); var L := split_two(O[1], r.size.x - 72, 24)
	for i in L.size(): label(Vector2(room.x / 2, r.position.y + 236 + i * 32), L[i], 24, INK, Db.font_text, 1, r.size.x - 50)
	if mine:
		label(Vector2(room.x / 2, r.position.y + 336), prize_text(Core.way), 30, GOOD, Db.font_title, 1); label(Vector2(room.x / 2, r.position.y + 372), "Gefährlicher Weg: Gegner 15% zäher" if Core.hard() else "Sicherer Weg", 21, Color("ff9a7a") if Core.hard() else DIM, Db.font_text, 1)
	button(Rect2(room.x / 2 - 150, r.end.y - 92, 300, 66), "Verstanden", true, func(): over = {})

func card_update() -> void:
	if not Upd.state in ["new", "load", "ready", "fail"] or Upd.info.is_empty(): over = {}; return
	var tx: String = Upd.info.notes.left(700) if Upd.info.notes else "Keine Beschreibung."; var r := card(330 + Db.font_text.get_multiline_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, room.x - 144, 23, 10).y, Db.t("Version %s") % Upd.info.version)
	para(r.position + Vector2(36, 104), r.size.x - 72, tx, 23, INK, 10); var y := r.end.y - 174
	match Upd.state:
		"load": Ui.meter(self, Rect2(r.position.x + 40, y + 20, r.size.x - 80, 22), Upd.progress(), Color("e0a030")); label(Vector2(room.x / 2, y + 4), Upd.line(), 22, INK, Db.font_text, 1)
		"fail": label(Vector2(room.x / 2, y + 40), Upd.why, 22, Color("ff9a7a"), Db.font_text, 1, r.size.x - 50)
		_: label(Vector2(room.x / 2, y + 40), "Die Seite mit der neuen Version öffnet sich im Browser." if game.on_desk else (Db.t("%d MB, am besten im WLAN. Dein Spielstand bleibt.") % roundi(Upd.info.size / 1048576.0)) if Upd.state == "new" else "Android fragt noch einmal nach.", 22, DIM, Db.font_text, 1, r.size.x - 50)
	button(Rect2(r.position.x + 24, r.end.y - 98, 262, 70), "Abbrechen" if Upd.state == "load" else "Später", true, func(): Upd.cancel(); over = {})
	if Upd.state != "load": button(Rect2(r.end.x - 286, r.end.y - 98, 262, 70), "Installieren" if Upd.state == "ready" else "Seite öffnen" if game.on_desk else "Laden", true, Upd.install if Upd.state == "ready" else Upd.fetch)

func card_back() -> void:
	var r := card(430, "Willkommen zurück")
	for i in over.lines.size(): label(Vector2(room.x / 2, r.position.y + 112 + i * 42), over.lines[i], 25, INK, Db.font_text, 1, r.size.x - 40)
	button(Rect2(room.x / 2 - 150, r.end.y - 92, 300, 66), "Weiter", true, func(): over = {})

func card_gate() -> void: # the great choice: what burns, what stays, what it is good for
	var r := card(700, "Durch das Aschetor?"); var g := Core.reward(); var mid := r.get_center().x; var c := Vector2(mid - 96, r.position.y + 142); var cold := 1 + 5 * Core.boon("pfad")
	pages.shine(c, Vector2(300, 240) * (1 + 0.05 * sin(t * 2.4)), Color(1, 0.4, 0.12, 0.75)); pages.medal(c, 50, "sp_whirl", true, Color("ff8a3a"))
	label(Vector2(mid - 24, c.y + 4), "+%s" % Core.short(g), 50, Color("ffb07a"), Db.font_title); label(Vector2(mid - 22, c.y + 36), "Asche", 23, INK)
	var w := (r.size.x - 52) / 2; var y := r.position.y + 216; var x2 := r.end.x - 20 - w
	for k in 2:
		var q := Rect2(r.position.x + 20 if k == 0 else x2, y, w, 262); box(q, 0.5); label(q.position + Vector2(q.size.x / 2, 38), "Das verbrennt" if k == 0 else "Das bleibt", 25, Color("ff9a78") if k == 0 else GOOD, Db.font_title, 1)
		var L: Array = [Db.t("Ebene %d, zurück auf %d") % [Core.stage, cold], "Alle Stufen und Talente", Db.t("%s Gold") % Core.short(Core.gold), "Ware des Händlers", "Ausrüstung verliert an Stufe"] if k == 0 else ["Alle Helden", "Splitter, Steine, Runen", "Lager und Relikte", "Segen und Erfolge", "Seltenheit und Eigenschaften"]
		for n in L.size():
			var p := q.position + Vector2(24, 76 + n * 40)
			if k == 0: Ui.spot(self, p + Vector2(0, -7), 5, Color(1, 0.45 + 0.15 * sin(t * 5 + n * 1.7), 0.2))
			else: draw_polyline([p + Vector2(-7, -8), p + Vector2(-2, -2), p + Vector2(8, -15)], GOOD, 3, true)
			label(p + Vector2(18, 0), L[n], 20, INK, Db.font_text, 0, w - 50)
	var most := Core.boon_reach("kraft", Core.ash + g); y += 300
	label(Vector2(mid, y), Db.t("Eure Asche reicht für %d× Glutkern: +%d%% Schaden, für immer.") % [most, roundi((pow(1.2, most) - 1) * 100)] if most else "Mit Asche kauft ihr Segen, die für immer wirken.", 22, Color("fff0d0"), Db.font_text, 1, r.size.x - 50)
	if Core.gate_time(): label(Vector2(mid, y + 34), Db.t("Seit %s keine neue Ebene: Jetzt lohnt es sich.") % clock(Core.stalled()), 20, GOOD, Db.font_text, 1, r.size.x - 50)
	else: label(Vector2(mid, y + 34), Db.t("Kommt ihr erst noch bis Ebene %d, sind es %s.") % [(Core.best / 10 + 1) * 10, Core.short(Core.ash_at((Core.best / 10 + 1) * 10))], 20, DIM, Db.font_text, 1, r.size.x - 50)
	if Core.oath: label(Vector2(mid, r.position.y + 206), Db.t("%s gehalten: +%d%% Asche") % [Db.t(Core.OATHS[Core.oath][0]), roundi(Core.OATHS[Core.oath][3] * 100)], 19, GOOD, Db.font_text, 1)
	var bw := (r.size.x - 52) / 2; button(Rect2(r.position.x + 20, r.end.y - 98, bw, 72), "Bleiben", true, func(): over = {}); button(Rect2(x2, r.end.y - 98, bw, 72), "Hindurch", true, func(): over = {}; game.gate())

func card_order() -> void:
	var K: Array = Core.SKILLS[over.h][over.j]; var now: int = Core.orders[over.h][over.j]; var r := card(716, Db.t("Wann soll %s „%s“ einsetzen?") % [Core.HEROES[over.h].n, Db.t(K[0])]); var w := (r.size.x - 64) / 3
	for i in 9: # a sign and a name each; what it means stands below
		var o: int = [0, 1, 2, 4, 5, 6, 3, 7, 8][i]; var q := Rect2(r.position.x + 22 + (w + 10) * (i % 3), r.position.y + 78 + 146 * (i / 3), w, 136); var on: bool = now == o; var c := Vector2(q.get_center().x, q.position.y + 54)
		dip(q); box(q, 0.95 if on else 0.4); if on: pages.shine(c, Vector2(w, 120), Color(1, 0.6, 0.25, 0.45))
		pages.medal(c, 33, "sp_" + ORDER_PIC[o], on, GOLD if on else Color("8a7a60")); label(Vector2(c.x, q.end.y - 17), Core.ORDERS[o], 21, Color("fff0d0") if on else INK, Db.font_text, 1, w - 14); lay(lay_o, lay_z)
		area(q, func(): Core.orders[over.h][over.j] = o; Core.save(); if on: over = {})
	label(Vector2(room.x / 2, r.position.y + 556), Core.ORDERS[now], 25, GOLD, Db.font_title, 1); label(Vector2(room.x / 2, r.position.y + 588), Core.ORDER_TEXT[now], 21, INK, Db.font_text, 1, r.size.x - 44)
	button(Rect2(room.x / 2 - 150, r.end.y - 92, 300, 66), "Verstanden", true, func(): over = {})

func card_trip() -> void:
	var free := free_heroes(); var r := card(676, "Wer geht, und wohin?"); var who: int = over.h
	if free.is_empty(): over = {}; return
	if not who in free: who = free[0]; over.h = who
	var p := Rect2(r.position.x + 20, r.position.y + 78, r.size.x - 40, 150); road_book.land(p, 1, t * 12); draw_rect(p, Color("a9834a"), false, 2)
	for i in free.size():
		var c := Vector2(p.get_center().x + (i - (free.size() - 1) / 2.0) * minf(120, p.size.x / free.size()), p.end.y - 16); var on: bool = free[i] == who
		if on: pages.shine(c - Vector2(0, 40), Vector2(150, 170), Color(1, 0.75, 0.4, 0.5))
		road_book.figure(free[i], c, 2.2 if on else 1.7, "run" if on else "stance", 5 if on else 6, t * 0.8 + i); area(Rect2(c - Vector2(50, 130), Vector2(100, 146)), func(): over.h = free[i]; Snd.play("tab", -8))
	label(Vector2(r.get_center().x, p.end.y + 36), Core.HEROES[who].n, 27, Core.EL[Core.HEROES[who].el], Db.font_title, 1); label(Vector2(r.get_center().x, p.end.y + 64), Core.GIFT[who][0], 21, GOOD, Db.font_text, 1)
	for k in 3:
		var q := Rect2(r.position.x + 22, p.end.y + 82 + k * 84, r.size.x - 44, 78); box(q, 0.65); label(q.position + Vector2(18, 34), Core.TRIPS[k][0], 24, Color("fff0d0"), Db.font_title); label(q.position + Vector2(18, 62), Core.TRIPS[k][2], 19, INK); label(Vector2(q.end.x - 18, q.position.y + 46), clock(Core.trip_len(k, who)), 22, GOLD, Db.font_text, 2)
		area(q, func(): if Core.send_off(over.h, k): Snd.play("inventory_cloth"); over = {})
	button(Rect2(room.x / 2 - 130, r.end.y - 86, 260, 62), "Zurück", true, func(): over = {})

func percent(k: String, v: float) -> String:
	return ("+%.1f%% %s" % [v * 100, Db.t(Core.AFFIX[k][0])]).replace(".", Db.point)

func item_lines(it: Dictionary, h := -1) -> Array:
	var L: Array = [["%s ×%s" % [Db.t(["Angriff", "Leben", "Angriff und Leben"][it.s]), ("%.2f" % Core.main(it)).replace(".", Db.point) if Core.main(it) < 1000 else Core.short(Core.main(it))], INK]]
	for k in it.af: L.append([percent(k, it.af[k]), Color("a8c4ff")])
	if it.leg != "": L.append([Core.LEGEND[it.leg][1], Core.RARITY[4][1]])
	if it.get("set", "") != "":
		var n: int = Core.suit(h, it.set) if h >= 0 else 0
		for i in [2, 3]: L.append([Db.t("%d Teile: %s") % [i, Db.t(Core.SETS[it.set][i - 1])], GOOD if n >= i else DIM])
	return L

func card_item() -> void:
	var it: Dictionary = over.it; var worn: bool = over.h >= 0
	if not it in (Core.worn[over.h] if worn else Core.bag): over = {}; return # sold or replaced meanwhile
	var h: int = over.h if worn else (it.h if it.s < 2 else maxi(0, Core.wearer(it))); if over.has("who"): h = over.who
	var old = Core.worn[h][it.s] if not worn else null; var rows: int = maxi(it.af.size(), old.af.size() if old != null else 0) + (3 if it.leg != "" or old != null and old.leg != "" else 0)
	if it.get("set", "") != "" or old != null and old.get("set", "") != "": rows += 3 if worn else 5
	var D: Array = [] if worn else Core.compare(it, h)
	var r := card((376 if worn else 392 + 104 + 32 * D.size()) + 29 * rows + (84 if it.s == 2 and not worn else 0), Db.item_name(it), Core.RARITY[it.r][1])
	label(Vector2(room.x / 2, r.position.y + 82), Db.t("%s, %s%s, Stufe %d%s") % [Db.t(Core.RARITY[it.r][0]), Db.t(Core.SLOTS[it.s]), Db.t(" für %s") % Core.HEROES[it.h].n if it.s < 2 else "", it.il, Db.t(", geschmiedet +%d") % it.up if it.up else ""], 20, DIM, Db.font_text, 1, r.size.x - 40)
	var low := r.end.y - 74; var piece: Dictionary = it
	button(Rect2(r.position.x + 24, r.end.y - 86, r.size.x - 48, 62), "Werkstatt", true, func(): craft.open(piece, h))
	var half := r.size.x / 2 if not worn else r.size.x
	for c in (1 if worn else 2):
		var q = it if c == 0 else old; var x := r.position.x + 28 + c * half; var y := r.position.y + 118
		if not worn: # both pieces side by side, the new one in the light
			var tl := Rect2(x, y - 8, 88, 88); if c == 0: pages.shine(tl.get_center(), Vector2(210, 210), Color(Core.RARITY[it.r][1], 0.5))
			item_tile(tl, q); label(Vector2(x + 100, y + 30), "Neu" if c == 0 else "Jetzt", 23, GOOD if c == 0 else DIM, Db.font_title); label(Vector2(x + 100, y + 58), Core.HEROES[h].n, 20, INK)
			y += 104
		if q == null: label(Vector2(x, y + 34), "nichts", 22, DIM); continue
		y += 32
		for l in item_lines(q, h): y += para(Vector2(x, y), half - 48, l[0], 21, l[1], 5) + 5
	if not worn:
		var top := low - (206 if it.s == 2 else 122) - 34 - 32 * D.size()
		for i in D.size(): # what it does to the numbers of the one who wears it
			var up: bool = D[i][2] > D[i][1]; var c := GOOD if up else Color("ff8a7a")
			var f := func(v: float) -> String: return "%d%%" % roundi(v * 100) if D[i][3] else Core.short(v)
			var ly := top + 26 + 32 * i; var cx := room.x / 2
			Ui.fill(self, Rect2(r.position.x + 24, ly - 23, r.size.x - 48, 29), Color(1, 1, 1, 0.045)); label(Vector2(r.position.x + 38, ly), D[i][0], 21, INK); label(Vector2(cx + 50, ly), f.call(D[i][1]), 21, DIM, Db.font_text, 2)
			draw_polyline([Vector2(cx + 66, ly - 7), Vector2(cx + 88, ly - 7)], c, 2.5, true); draw_colored_polygon([Vector2(cx + 86, ly - 13), Vector2(cx + 96, ly - 7), Vector2(cx + 86, ly - 1)], c); label(Vector2(cx + 108, ly), f.call(D[i][2]), 21, c)
			label(Vector2(r.end.x - 38, ly), "%+d%%" % roundi((D[i][2] - D[i][1]) * 100 if D[i][3] else (D[i][2] / maxf(1, D[i][1]) - 1) * 100), 21, c, Db.font_text, 2)
		var d := Core.worth(it) / maxf(1.0, Core.worth(old)) - 1; label(Vector2(room.x / 2, low - (206 if it.s == 2 else 122)), Db.t("%s%d%% gegenüber jetzt") % ["+" if d >= 0 else "", roundi(d * 100)], 24, GOOD if d >= 0 else Color("ff8a7a"), Db.font_text, 1)
		if it.s == 2: # rings fit everybody
			for i in 6: if Core.known(i): var c := Vector2(room.x / 2 + (i - 2.5) * 84, low - 142); face(Rect2(c - Vector2(30, 32), Vector2(60, 64)), i, i == h); area(Rect2(c - Vector2(40, 34), Vector2(80, 68)), func(): over.who = i)
		button(Rect2(r.position.x + 24, low - 96, 262, 70), "Anlegen", true, func(): if Core.wear(it, h): Snd.play("inventory_metal"); over = {})
		button(Rect2(r.end.x - 286, low - 96, 262, 70), "Zerlegen", true, func(): if Core.salvage(it): Snd.play("platzen", -5); over = {}, Db.t("+%d Splitter") % [1, 2, 5, 14, 40][it.r])
	else:
		var full: bool = it.up >= Core.top_up(); var can: bool = not full and Core.gold >= Core.upgrade_gold(it) and Core.shards >= Core.upgrade_shards(it)
		button(Rect2(r.position.x + 24, low - 100, r.size.x - 48, 76), "Voll geschmiedet" if full else Db.t("Schmieden auf +%d") % (it.up + 1), can, func(): if Core.upgrade(it): Snd.play("hammer"); cheer(Color("ffb45a"), 22), "" if full else Db.t("%s Gold, %d Splitter") % [Core.short(Core.upgrade_gold(it)), Core.upgrade_shards(it)], true)
