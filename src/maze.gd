class_name Maze extends RefCounted
## Everything on screen about the labyrinth: its page, the doors inside, the corridor of blades, and the classes it brings.
var h: Hud
var who := 0
var look := 0 # class that is being looked at
var hit := 9.0 # seconds since the last blade, and how it went
var fine := false
const SIGN := {dorn = 15, saug = 25, hall = 26, reif = 24, henk = 12, jagd = 16, schar = 31, hut = 4, auf = 19, eile = 23, takt = 7, schild = 4, quell = 11, m_feuer = 18, m_blitz = 36, m_holz = 27}

func _init(hud: Hud) -> void:
	h = hud

# --- the page ----------------------------------------------------------------------------------
func page() -> void:
	var W := h.size.x; var y := h.y0 + 76
	if Core.record < Core.LAB_AT:
		h.pages.locked("Das Labyrinth", Core.LAB_AT, Db.t("Neun Räume ohne Rast. Wer sie besiegt, steigt auf: Jeder Held wählt eine von zwei Klassen."), "maze"); return
	h.label(Vector2(24, y + 22), "Neun Räume ohne Rast. Der Baumeister wartet dreimal.", 20, Hud.DIM, Db.font_text, 0, W - 240)
	for i in Core.KEYS_MAX: key(Vector2(W - 36 - i * 34, y + 14), i < Core.keys)
	var from := maxi(1, Core.maze - 1); if Core.lab: run(Rect2(18, y + 40, W - 36, 270))
	for i in 0 if Core.lab else 3:
		var n := from + i; var r := Rect2(18, y + 40 + i * 92, W - 36, 86); var why := Core.lab_why(n); var beaten := n <= Core.maze; Ui.skin(h, "lit" if why == "" else "card", r)
		Ui.disc(h, r.position + Vector2(46, 43), 32, Ui.t("sp_guard"), Color.WHITE if n <= Core.maze + 1 else Color(0.35, 0.35, 0.4)); h.label(r.position + Vector2(92, 36), Db.t("Labyrinth %d") % n, 24, Color("fff0d0") if n <= Core.maze + 1 else Hud.DIM, Db.font_title); h.label(r.position + Vector2(262, 36), Db.t("wie Ebene %d") % Core.lab_floor(n), 19, Hud.GOOD if Core.best >= Core.lab_floor(n) else Color("ffb07a"))
		var gain := "Episches Stück, 2 Runen" if beaten else ("2 Aufstiegspunkte je Held, legendäres Stück" if n < 3 else "Legendäres Stück und Asche"); h.label(r.position + Vector2(92, 66), gain, 18, Hud.INK if beaten else Hud.GOLD, Db.font_text, 0, r.size.x - 260)
		if i == 0: h.mark("lab", r)
		h.button(Rect2(r.end.x - 158, r.position.y + 13, 146, 60), "Betreten", why == "", func(): go_in(n))
	y += 326; var pts := range(6).filter(func(q): return Core.known(q)).map(func(q): return Core.ascent_points(q)).max() as int
	h.label(Vector2(24, y + 24), "Aufstieg", 26, Hud.INK, Db.font_title); h.label(Vector2(W - 24, y + 22), "Bleibt auch nach dem Aschetor." if Core.maze else "Besiegt erst ein Labyrinth.", 19, Hud.DIM, Db.font_text, 2)
	for i in 6:
		var w := (W - 30) / 6; var q := Rect2(15 + w * i, y + 38, w, 92).grow_individual(-4, 0, -4, 0); var A: Array = Core.ascent[i]; var on: bool = Core.known(i) and Core.maze > 0; h.face(q, i, on); Ui.skin(h, "rim", q)
		h.label(Vector2(q.get_center().x, q.end.y + 20), Ascend.C[i][A[0]][0] if A[0] >= 0 else (Core.HEROES[i].n if on else "–"), 17, Hud.GOLD if A[0] >= 0 else Hud.DIM, Db.font_text, 1, w - 6)
		if on: h.area(q, func(): open(i)); if Core.ascent_points(i) > 0: h.dot(Vector2(q.end.x - 10, q.position.y + 11))
	h.mark("ascend", Rect2(15, y + 38, W - 30, 92))

func run(b: Rect2) -> void: # while they are inside: their wounds, their gifts, how far it is to him
	h.box(b, 0.6); var L: Dictionary = Core.lab; var n: int = Core.team.size(); var w := minf(150, (b.size.x - 24) / n); var x0 := b.get_center().x - w * n / 2
	h.label(b.position + Vector2(20, 36), Db.t("Raum %d von %d") % [L.step + 1, Core.LAB_LEN], 24, Color("fff0d0"), Db.font_title)
	var far: int = 2 - L.step % 3; h.label(Vector2(b.end.x - 20, b.position.y + 35), "Der Baumeister wartet" if far == 0 else ("Danach: der Baumeister" if far == 1 else Db.t("Noch %d Räume bis zum Baumeister") % far), 19, Color("ff9a78"), Db.font_text, 2)
	for i in n:
		var m: Dictionary = Core.team[i]; var q := Rect2(x0 + w * i + 8, b.position.y + 54, w - 16, 96); var v := clampf(m.hp / m.max, 0, 1); h.face(q, m.h, m.up); Ui.skin(h, "rim", q)
		Ui.meter(h, Rect2(q.position.x, q.end.y + 6, q.size.x, 14), v if m.up else 0.0, Color("58c850") if v > 0.5 else (Color("e0a030") if v > 0.25 else Color("e04a30")))
	h.label(b.position + Vector2(20, 206), "Gaben", 21, Hud.GOLD, Db.font_title); var x := b.position.x + 20
	if L.gift.is_empty(): h.label(b.position + Vector2(20, 240), "Noch keine. Altäre und Klingengänge geben welche.", 19, Hud.DIM, Db.font_text, 0, b.size.x - 40)
	for k in L.gift:
		var tx := Db.t("%s +%d%%") % [Db.t(Core.BLESS[k][0]), roundi(L.gift[k] * 100)]; var tw := Db.font_text.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 24
		if x + tw > b.end.x - 10: break
		var q := Rect2(x, b.position.y + 218, tw, 36); h.box(q, 0.9); h.label(q.position + Vector2(12, 25), tx, 19, Hud.GOOD); x += tw + 8

func key(c: Vector2, on: bool) -> void:
	var k := Hud.GOLD if on else Color("45424d"); h.draw_circle(c + Vector2(0, -7), 6, k, false, 3, true); h.draw_line(c + Vector2(0, -1), c + Vector2(0, 14), k, 3, true); for d in [8, 13]: h.draw_line(c + Vector2(0, d), c + Vector2(6, d), k, 3, true)

# --- inside ------------------------------------------------------------------------------------
func pips(y: float) -> void: # nine rooms, the builder in every third
	var W := h.size.x; var x := W / 2 - 4 * 34
	h.draw_line(Vector2(x, y), Vector2(x + 8 * 34, y), Color(1, 1, 1, 0.18), 2)
	for i in Core.LAB_LEN:
		var c := Vector2(x + i * 34, y); var big := i % 3 == 2; var r := 10.0 if big else 6.5; var past: bool = i < Core.lab.step; var now: bool = i == Core.lab.step
		h.draw_circle(c, r + 2.5, Color(0, 0, 0, 0.75), true, -1, true); h.draw_circle(c, r, Hud.GOLD if past else (Color("ff6a3a") if big else Color("6a6678")), true, -1, true)
		if now: h.draw_circle(c, r + 5 + sin(h.t * 5), Color("fff0c8"), false, 2.5, true)

var news := ["", Color.WHITE, 9.0] # what the last room has brought
func tell(tx: String, c: Color) -> void:
	news = [tx, c, 0.0]
func inside(y: float) -> void:
	news[2] += h.step
	if Core.lab.at == "fight": return
	var W := h.size.x; var r := Rect2(16, y, W - 32, 236 if Core.lab.at == "blade" else 296); Ui.skin(h, "pop", r.grow(5), Color.WHITE, 0.6); var L: Dictionary = Core.lab
	if L.at == "blade": blades(r); return
	var altar: bool = L.at == "altar"; var boss: bool = L.doors == ["boss"]; var n: int = L.doors.size(); var w := (r.size.x - 20 - 10 * (n - 1)) / n
	h.label(Vector2(W / 2, y + 34), "Wählt eine Gabe" if altar else ("Der Baumeister" if boss else "Wählt eine Tür"), 26, Hud.GOLD, Db.font_title, 1)
	for i in n:
		var q := Rect2(r.position.x + 10 + (w + 10) * i, y + 48, w, 218); var k: String = L.doors[i]; var D: Array = Core.BLESS[k] if altar else Core.ROOMS[k]; h.dip(q); h.plate(q, "btn"); var c := Vector2(q.get_center().x, q.position.y + 82)
		arch(Vector2(c.x, q.position.y + 146), 1.0, GLOW.get(k, Color("6aa8ff")), i)
		Ui.disc(h, c, 30, Ui.t("sp_" + ({atk = "cry", hp = "orb", dr = "shield", cdr = "rift", crit = "slash"}[k] if altar else D[2]))); Ui.ring(h, c, 30)
		h.label(Vector2(c.x, q.position.y + 172), D[0], 21, Color("fff4dc"), Db.font_title, 1, w - 16); var T := h.split_two(D[1], w - 20, 17)
		for l in T.size(): h.draw_string(Db.font_text, Vector2(q.position.x + 6, q.position.y + 192 + 18 * l), T[l], HORIZONTAL_ALIGNMENT_CENTER, w - 12, 17, Hud.INK)
		h.lay(h.lay_o, h.lay_z); h.area(q, func(): answer(i))
	if news[2] < 6.0 or L.get("pact", 0) > 0: # it stays in mind while it lasts
		var fresh: bool = news[2] < 6.0; var tx: String = news[0] if fresh else Db.t("Blutpakt: Gegner schlagen %d%% härter zu.") % roundi(Core.PACT * L.pact * 100); var q := Rect2(W / 2 - 330, r.end.y + 10, 660, 40)
		h.draw_rect(q, Color(0, 0, 0, 0.6 * minf(1, news[2] * 4) if fresh else 0.45)); h.draw_string(Db.font_text, Vector2(q.position.x + 8, q.position.y + 27), tx, HORIZONTAL_ALIGNMENT_CENTER, q.size.x - 16, 20, Color(news[1], minf(1, news[2] * 4)) if fresh else Color("ff8a6a"))
	Ui.meter(h, Rect2(r.position.x + 14, r.end.y - 22, r.size.x - 28, 9), L.t / 20.0, Color("b8893a"))

const GLOW := {kampf = Color("d8a070"), elite = Color("b070ff"), falle = Color("b8c4d8"), altar = Color("6aa8ff"), rast = Color("70e090"), truhe = Color("ffd060"), fluch = Color("e0302a"), esse = Color("ff9a40"), boss = Color("ff5030"), atk = Color("ff7a4a"), hp = Color("70e090"), crit = Color("ffd060")}
func arch(foot: Vector2, k: float, col: Color, n: int) -> void: # a doorway of stone with light behind it
	var out := PackedVector2Array([foot + Vector2(-62, 0) * k]); var inn := PackedVector2Array([foot + Vector2(-46, 0) * k]); var flick := 0.85 + 0.15 * sin(h.t * (4 + n) + n * 2)
	for i in 13: var d := Vector2.from_angle(PI + PI * i / 12); out.append(foot + (Vector2(0, -76) + d * 62) * k); inn.append(foot + (Vector2(0, -76) + d * 46) * k)
	out.append(foot + Vector2(62, 0) * k); inn.append(foot + Vector2(46, 0) * k)
	h.draw_colored_polygon(out, Color("4a4650")); var C := PackedColorArray(); for p in inn: C.append(Color(col.darkened(0.75).lerp(col, 0.55 * flick * clampf(1 - (foot.y - p.y) / (150 * k), 0, 1)), 1))
	h.draw_polygon(inn, C); h.pages.shine(foot - Vector2(0, 30) * k, Vector2(150, 150) * k, Color(col, 0.5 * flick))
	for i in range(1, 13, 2): var d := Vector2.from_angle(PI + PI * i / 12); h.draw_line(foot + (Vector2(0, -76) + d * 47) * k, foot + (Vector2(0, -76) + d * 61) * k, Color("26232c"), 2, true) # the joints
	for s in [-1, 1]: for i in 3: h.draw_line(foot + Vector2(47 * s, -4 - 24 * i) * k, foot + Vector2(61 * s, -4 - 24 * i) * k, Color("26232c"), 2, true)
	h.draw_polyline(out, Color(1, 1, 1, 0.14), 2, true); h.draw_polyline(inn, Color(0, 0, 0, 0.6), 3, true)

func answer(i: int) -> void:
	if Core.lab.at == "altar": Snd.play("rune", -2); Core.take_gift_of(i)
	else: Snd.play("inventory_metal", -4); Core.pick_door(i)
func go_in(n: int) -> void:
	var why := Core.lab_why(n)
	if why != "": h.note(why)
	elif Core.enter(n): Snd.play("teleport")
func turn(d: int) -> void: # to the next hero who is there
	var k := posmod(who + d, 6)
	while not Core.known(k): k = posmod(k + d, 6)
	open(k)
func swing() -> float: # where the blade is, -1..1
	return sin(h.t * (2.6 + 0.5 * Core.lab.blade))
func blades(r: Rect2) -> void:
	hit += h.step; var L: Dictionary = Core.lab; var m := Vector2(r.get_center().x, r.position.y + 128); var half := r.size.x / 2 - 46; var x := swing()
	h.label(Vector2(m.x, r.position.y + 34), "Klingengang", 26, Hud.GOLD, Db.font_title, 1); h.label(Vector2(m.x, r.position.y + 62), "Tippe, wenn die Klinge im Licht ist.", 20, Hud.INK, Db.font_text, 1, r.size.x - 30)
	Ui.skin(h, "rail", Rect2(m - Vector2(half + 12, 15), Vector2(half * 2 + 24, 30))); Ui.skin(h, "fill", Rect2(m - Vector2(half * 0.26, 12), Vector2(half * 0.52, 24)), Color("6fd66a") if absf(x) < 0.26 else Color("3f7a44"))
	var c := m + Vector2(half * x, 0); var a := h.t * 14 # a wheel of blades
	for i in 6: var d := Vector2.from_angle(a + TAU * i / 6); h.draw_colored_polygon([c + d * 30, c + d.rotated(0.55) * 15, c + d.rotated(-0.35) * 13], Color("d6d2e0"))
	h.draw_circle(c, 14, Color("5a5666"), true, -1, true); h.draw_circle(c, 7, Color("ff7a3a"), true, -1, true)
	for i in 3: h.draw_circle(Vector2(m.x - 24 + i * 24, r.position.y + 180), 7, Color("45424d") if i >= L.blade else Hud.GOLD, true, -1, true)
	if hit < 0.7: h.label(m + Vector2(0, -26 - hit * 20), "Durch!" if fine else "Getroffen!", 26, Color(Hud.GOOD if fine else Color("ff6a4a"), 1 - hit / 0.7), Db.font_title, 1)
	else: h.label(Vector2(m.x, r.position.y + 214), "Dreimal ohne Treffer: +10% Schaden und zwei Steine.", 18, Hud.DIM, Db.font_text, 1, r.size.x - 30)
	if hit > 0.25: h.area(Rect2(0, 0, h.size.x, h.y0 - 60), func(): hit = 0; fine = absf(swing()) < 0.26; Core.blade(fine))

# --- classes -----------------------------------------------------------------------------------
func open(hero: int) -> void:
	if Starmap.sheet == null: Starmap.paint()
	who = hero; look = maxi(0, Core.ascent[who][0]); h.over = {k = "ascend"}
func card() -> void:
	var W := h.size.x; var hh := 790.0; var r := Rect2(20, maxf(h.inset.y + 8, (h.size.y - hh) / 2), W - 40, hh); Ui.panel(h, r); h.area(Rect2(Vector2.ZERO, h.size), func(): h.over = {}); h.area(r, func(): pass); var A: Array = Core.ascent[who]; var pts := Core.ascent_points(who); var x := r.position.x + 20; var w := r.size.x - 40; var y := r.position.y
	var p := Rect2(x, y + 22, 112, 112); h.face(p, who); Ui.skin(h, "rim", p); h.label(Vector2(x + 128, y + 58), Core.HEROES[who].n, 30, Core.EL[Core.HEROES[who].el], Db.font_title); h.label(Vector2(x + 128, y + 90), Ascend.C[who][A[0]][0] if A[0] >= 0 else "Noch ohne Klasse", 21, Hud.GOLD if A[0] >= 0 else Hud.DIM)
	h.label(Vector2(x + 128, y + 122), Db.t("%d Punkte frei") % pts if pts != 1 else "1 Punkt frei", 20, Hud.GOLD if pts else Hud.DIM)
	for i in 2: # step to another hero
		var q := Rect2(r.end.x - 136 + i * 60, y + 26, 54, 54); h.chip(q, ["<", ">"][i], false, func(): turn(i * 2 - 1))
	y += 150
	for i in 2:
		var q := Rect2(x + (w / 2 + 4) * i, y, w / 2 - 4, 70); var C: Array = Ascend.C[who][i]; Ui.skin(h, "lit" if look == i else "card", q); if look == i: Ui.skin(h, "pick", q)
		h.label(Vector2(q.get_center().x, q.position.y + 31), C[0], 23, Color("fff0d0") if look == i else Hud.DIM, Db.font_title, 1, q.size.x - 20); h.label(Vector2(q.get_center().x, q.position.y + 56), C[1], 18, Hud.INK if look == i else Hud.DIM, Db.font_text, 1, q.size.x - 20); h.area(q, func(): look = i)
	y += 84; var mine: bool = A[0] == look
	for b in 3:
		var q := Rect2(x, y + b * 134, w, 126); Ui.skin(h, "trough", q); var B: Array = Ascend.C[who][look][2 + b]; var s := q.position + Vector2(40, 63); var g := q.position + Vector2(q.size.x - 52, 63)
		for k in 2:
			var n: int = b * 2 + k; var has: bool = mine and n in A[1]; var can: bool = mine and pts > 0 and not has and (k == 0 or n - 1 in A[1]); var c := s if k == 0 else g; var rad := 24.0 if k == 0 else 38.0; var col: Color = Core.EL[Core.HEROES[who].el]
			if k == 0: h.draw_line(s, g, Hud.GOLD if mine and n + 1 in A[1] else Color(1, 1, 1, 0.12), 3); h.draw_rect(Rect2(q.position + Vector2(76, 12), Vector2(q.size.x - 178, 102)), Color("0d0c11"))
			if can or has: var rr := rad * (2.0 + 0.2 * sin(h.t * 4 + n)); h.draw_texture_rect_region(Starmap.sheet, Rect2(c - Vector2(rr, rr), Vector2(rr, rr) * 2), Rect2(128, 0, 64, 64), Color(Hud.GOLD if can else col, 0.55))
			h.draw_circle(c, rad, col.darkened(0.35) if has else Color("1b1a21"), true, -1, true); h.draw_circle(c, rad, Hud.GOLD if can else (col.lightened(0.3) if has else Color("5a5666")), false, 3, true)
			var ic: int = Starmap.ICON.get(B[0][0], 31) if k == 0 else SIGN[B[2][0]]; var z := rad * 1.2; h.draw_texture_rect_region(Starmap.signs, Rect2(c - Vector2(z, z) / 2, Vector2(z, z)), Rect2(ic % 8 * 32, ic / 8 * 32, 32, 32), Color.WHITE if has or can else Color(1, 1, 1, 0.4))
			if can: h.mark("rise", Rect2(c - Vector2(rad, rad), Vector2(rad, rad) * 2)); h.area(Rect2(c - Vector2(rad + 12, rad + 20), Vector2(rad + 12, rad + 20) * 2), func(): if Core.ascend(who, n): Snd.play("level_up", -4); h.juice.burst(c, col, 46 if k else 24); h.game.buzz(50))
		h.label(q.position + Vector2(84, 34), h.percent(B[0][0], B[0][1]), 18, Color("a8c4ff") if mine and b * 2 in A[1] else Hud.DIM, Db.font_text, 0, q.size.x - 200); h.label(q.position + Vector2(84, 64), B[1], 22, Hud.GOLD if mine and b * 2 + 1 in A[1] else Color("fff0d0"), Db.font_title, 0, q.size.x - 200)
		h.para(q.position + Vector2(84, 88), q.size.x - 192, Ascend.text(B[2]), 18, Hud.INK, 2)
	y += 408
	if mine: h.label(Vector2(W / 2, y + 26), "Tippe auf einen leuchtenden Kreis." if pts > 0 else ("Weitere Punkte gibt das nächste Labyrinth." if Core.maze < 2 else "Alle Punkte vergeben."), 20, Hud.DIM, Db.font_text, 1); h.button(Rect2(W / 2 - 150, y + 54, 300, 66), "Fertig", true, func(): h.over = {})
	else: h.button(Rect2(x, y + 48, w, 74), Db.t("%s werden") % Db.t(Ascend.C[who][look][0]), Core.maze > 0 and (A[0] < 0 or Core.shards >= Core.RECLASS), func(): if Core.choose_class(who, look): Snd.play("level_up"); h.cheer(Core.EL[Core.HEROES[who].el], 50); h.flash = 0.3, "" if A[0] < 0 else Db.t("%d Splitter, die Punkte bekommst du zurück") % Core.RECLASS)
