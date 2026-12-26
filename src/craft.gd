class_name Craft extends RefCounted
## The workshop: one piece on the anvil, stones, a bench for a chosen property, and the forge.
var h: Hud
var it = null # the piece on the anvil
var who := 0
var tab := 0
var pick := "wirr"
var wish := ""
var sure := false # the heart of ash asks twice
var before := {} # properties before the last stone, to show what is new
var glow := 0.0
var said := ""
var rune := "wucht"
var aim := "atk" # what rolling on its own looks for
var aim_t := 3
## The signs, as strokes in a square from -1 to 1
const SIGN := {wucht = [[-0.5, 1, -0.5, -1], [-0.5, -0.6, 0.6, 0], [0.6, 0, -0.5, 0.6]], hast = [[-0.6, 1, -0.6, -0.6], [-0.6, -0.6, 0, 0.1], [0, 0.1, 0.6, -0.6], [0.6, -0.6, 0.6, 1]], hall = [[-0.6, -1, -0.6, 1], [0.6, -1, 0.6, 1], [-0.6, -0.3, 0.6, 0.3]], bresche = [[0, 1, 0, -1], [0, -1, -0.6, -0.3], [0, -1, 0.6, -0.3]],
	gabel = [[0, 1, 0, -1], [0, 0.1, -0.7, -0.8], [0, 0.1, 0.7, -0.8]], blut = [[-0.5, 1, -0.5, -1], [-0.5, -1, 0.5, -0.5], [0.5, -0.5, -0.5, 0], [-0.5, 0, 0.6, 1]], wall = [[0, -1, 0.7, 0], [0.7, 0, 0, 1], [0, 1, -0.7, 0], [-0.7, 0, 0, -1]], glut = [[0.5, -1, -0.5, 0], [-0.5, 0, 0.5, 1]],
	frost = [[0, -1, 0, 1], [-0.6, -0.4, 0.6, 0.4], [-0.6, 0.4, 0.6, -0.4]], sturm = [[0.5, -1, -0.4, -0.1], [-0.4, -0.1, 0.4, 0.1], [0.4, 0.1, -0.5, 1]], gift = [[-0.1, -1, -0.1, 1], [-0.1, -0.5, 0.6, -0.9], [-0.1, 0.5, -0.7, 0.9]]}
const TIER_C: Array[Color] = [Color("ffb02a"), Color("e08aff"), Color("8ac8ff"), Color("b8c8a8"), Color("9a8f80")]
const OUT := {mehr = "Aschenherz: eine Eigenschaft über alle Grenzen!", stark = "Aschenherz: alle Werte 30% stärker!", macht = "Aschenherz: Das Stück trägt nun eine legendäre Macht!", nichts = "Aschenherz: Nichts ist geschehen.", wirr = "Aschenherz: Alles wurde neu gewürfelt."}

func _init(hud: Hud) -> void:
	h = hud

func open(piece = null, hero := -1) -> void:
	who = hero if hero >= 0 else h.sel; it = piece; before = {}; glow = 0; said = ""; sure = false
	if it != null and it.s < 2: who = it.h
	if it == null: first()
	if it != null: h.over = {k = "craft"}
	else: h.note("Dafür braucht ihr erst ein Stück Ausrüstung.")

func first() -> void:
	it = null
	for n in 6:
		var a := (who + n) % 6
		for q in Core.worn[a]: if q != null: who = a; put(q); return
func put(q) -> void:
	it = q; aim = "atk" if Core.fits(q, "atk") else aim; before = {}; glow = 0; said = ""; sure = false; wish = ""
	if Core.refuses(pick, q) != "":
		for k in Core.STONES: if k != "herz" and Core.refuses(k, q) == "": pick = k; break

func done(out: String) -> void:
	if out == "": Snd.play("inventory_cloth"); return
	glow = 1.6; sure = false; said = OUT.get(out, "")
	var top: bool = it.af.keys().any(func(k): return Core.tier(k, it.af[k]) == 1 and before.get(k) != it.af[k])
	var c: Color = Color("ff5a3a") if out in OUT else (TIER_C[0] if top else Core.STONES[pick][4] if tab == 0 else Hud.GOLD)
	h.cheer(c, 46 if top or out in OUT else 20); Snd.play("stein")
	if top or out in ["mehr", "stark", "macht"]: Snd.play("level_up"); h.juice.rain(c, 34); h.game.buzz(60)
	elif out in ["wirr", "nichts"] and said: Snd.play("platzen")

func draw(dt: float) -> void:
	if not Core.mine(it): first()
	if it == null: h.over = {}; return
	glow = maxf(0, glow - dt)
	var r := h.card(1040, "Werkstatt"); var x := r.position.x + 20; var w := r.size.x - 40; var y := r.position.y + 72
	pieces(x, y, w); piece(Rect2(x, y + 86, w, 306))
	for i in 4:
		var q := Rect2(x + i * (w + 8) / 4, y + 402, (w + 8) / 4 - 8, 46)
		h.draw_style_box(Hud.look("tabon" if tab == i else "tab"), q); h.label(q.get_center() + Vector2(0, 8), ["Steine", "Werkbank", "Runen", "Schmiede"][i], 22, Color("fff0d0") if tab == i else Hud.DIM, Db.font_text, 1, q.size.x - 10)
		h.area(q, func(): tab = i; sure = false; said = "")
	var b := Rect2(x, y + 460, w, r.end.y - 20 - y - 460)
	match tab:
		0: stones(b)
		1: bench(b)
		2: carve(b)
		3: forge(b)

func pieces(x: float, y: float, w: float) -> void:
	var s := (w - 7 * 7) / 8; h.face(Rect2(x, y, s, 74), who); h.draw_rect(Rect2(x, y, s, 74), Hud.GOLD, false, 2)
	h.label(Vector2(x + s - 5, y + 70), ">", 24, Hud.GOLD, Db.font_title, 2)
	h.area(Rect2(x, y, s, 74), func():
		for n in range(1, 7):
			var a := (who + n) % 6
			if Core.worn[a].any(func(q): return q != null): who = a; first(); break)
	var L: Array = Core.worn[who].duplicate(); var B: Array = Core.bag.filter(func(q): return q.s == 2 or q.h == who)
	B.sort_custom(func(p, q): return p.r * 1000 + p.il > q.r * 1000 + q.il)
	if it in Core.bag and not it in B.slice(0, 4): B.push_front(it)
	B = B.slice(0, 4); B.resize(4); L += B
	for i in 7:
		var q := Rect2(x + (i + 1) * (s + 7), y, s, 74); h.item_tile(q, L[i], Core.SLOTS[i] if i < 3 else "")
		if L[i] == null: continue
		if is_same(L[i], it): h.draw_rect(q.grow(2), Color("fff0c8"), false, 3)
		var t = L[i]; h.area(q, func(): put(t))

func piece(r: Rect2) -> void:
	h.draw_style_box(Hud.look("card"), r); var c: Color = Core.RARITY[it.r][1]; var x := r.position.x + 16; var e := r.end.x - 16; var y := r.position.y + 32
	if glow > 0: h.draw_rect(r.grow(-2), Color(c, 0.16 * minf(1, glow)))
	h.label(Vector2(x, y), Db.item_name(it), 25, c, Db.font_title, 0, r.size.x - 180); if it.get("keep", false): h.label(Vector2(e, y), "geschützt", 18, Hud.GOOD, Db.font_text, 2)
	h.label(Vector2(x, y + 28), Db.t("%s, Stufe %d, %s") % [Db.t(Core.RARITY[it.r][0]), it.il, h.item_lines(it)[0][0]], 19, Hud.DIM, Db.font_text, 0, r.size.x - 32)
	for n in it.get("so", 0): glyph(Vector2(e - 18 - n * 42, y + 22), it.get("ru", [])[n] if n < it.get("ru", []).size() else "", 16)
	y += 62; var ks: Array = it.af.keys(); ks.sort_custom(func(p, q): return Core.AFFIX[p][3] < Core.AFFIX[q][3])
	for k in ks:
		var t := Core.tier(k, it.af[k]); var fresh: bool = glow > 0 and before.get(k) != it.af[k]
		if fresh: h.draw_rect(Rect2(r.position.x + 6, y - 22, r.size.x - 12, 29), Color(TIER_C[t - 1], 0.3 * minf(1, glow)))
		h.label(Vector2(x, y), ["Präfix", "Suffix"][Core.AFFIX[k][3]], 16, Hud.GOOD if Core.held(it, k) else Hud.DIM)
		h.label(Vector2(x + 66, y), h.percent(k, it.af[k]), 22, Color("fff4dc") if fresh else Color("a8c4ff"), Db.font_text, 0, 330)
		if it.get("bench", "") == k: h.label(Vector2(e - 50, y), "Werkbank", 16, Hud.GOLD, Db.font_text, 2)
		elif Core.held(it, k): h.label(Vector2(e - 50, y), "gehalten", 16, Hud.GOOD, Db.font_text, 2)
		h.label(Vector2(e, y), "T%d" % t, 22, TIER_C[t - 1], Db.font_title, 2); y += 31
	for n in maxi(0, Core.ROOM[it.r] - it.af.size()):
		if it.get("sealed", false): break
		var a := Core.room(it, 0); var b := Core.room(it, 1)
		h.label(Vector2(x, y), "Platz für ein Präfix oder Suffix" if a and b else ("Platz für ein Präfix" if a else "Platz für ein Suffix"), 19, Color(Hud.DIM, 0.75)); y += 31
	if it.leg != "": y += h.para(Vector2(x, y), r.size.x - 32, Core.LEGEND[it.leg][1], 19, Core.RARITY[4][1], 2) + 4
	if it.get("set", "") != "" and it.af.size() < 5: h.label(Vector2(x, y), Db.t("%d Teile: %s") % [2, Db.t(Core.SETS[it.set][1])], 18, Hud.DIM, Db.font_text, 0, r.size.x - 32); y += 28
	if it.get("sealed", false): h.label(Vector2(e, r.end.y - 14), "Verdorben", 22, Color("ff5a3a"), Db.font_title, 2)

func glyph(c: Vector2, r: String, s: float, on := true) -> void: # a rune, or an empty socket
	h.draw_circle(c, s, Color("0e0a08"), true, -1, true); h.draw_arc(c, s, 0, TAU, 28, Color("8a6a3c") if on else Color("4a3d2e"), 2, true)
	if r == "": return
	var k := r.rstrip("12345"); var col: Color = Core.RUNES[k][3] if on else Color("5a5048"); var q := s * 0.6
	if on: h.draw_circle(c, s * 0.82, Color(col, 0.13), true, -1, true)
	for L in SIGN[k]: h.draw_line(c + Vector2(L[0], L[1]) * q, c + Vector2(L[2], L[3]) * q, col, maxf(2, s * 0.13), true)

func roman(l: int) -> String:
	return ["", "I", "II", "III", "IV", "V"][l]

func carve(b: Rect2) -> void:
	var j: int = it.s; var K: Array = Core.SKILLS[who][j]; var x := b.position.x; var y := b.position.y
	h.label(Vector2(x, y + 18), Db.t("Verändert %s von %s") % [Db.t(K[0]), Core.HEROES[who].n], 21, Hud.INK, Db.font_text, 0, b.size.x)
	for n in 2: # the sockets
		var q := Rect2(x + n * (b.size.x + 8) / 2, y + 32, b.size.x / 2 - 4, 58); var has: bool = n < it.get("so", 0); var r: String = it.get("ru", [])[n] if n < it.get("ru", []).size() else ""
		h.draw_style_box(Hud.look("card" if has else "off"), q); if has: glyph(q.position + Vector2(30, 29), r, 21)
		h.label(q.position + Vector2(62, 26 if r else 36), "%s %s" % [Db.t(Core.RUNES[r.left(-1)][0]), roman(int(r.right(1)))] if r else ("Leere Fassung" if has else "Keine Fassung"), 20, Core.RUNES[r.left(-1)][3] if r else Hud.DIM, Db.font_text, 0, q.size.x - 72)
		if r: h.label(q.position + Vector2(62, 48), "Antippen zum Herausnehmen", 15, Hud.DIM, Db.font_text, 0, q.size.x - 72); h.area(q, func(): if Core.free_rune(it, n): Snd.play("inventory_gem"))
	var s := (b.size.x - 5 * 6) / 6; var i := 0
	for k in Core.RUNES:
		var l := Core.best_rune(k); var q := Rect2(Vector2(x, y + 102) + Vector2(i % 6 * (s + 6), i / 6 * 84), Vector2(s, 78))
		h.draw_style_box(Hud.look("lit" if rune == k else ("card" if l else "off")), q); if rune == k: h.draw_rect(q, Color("fff0c8"), false, 2)
		glyph(q.get_center() - Vector2(0, 4), k + "1", 25, l > 0); if l: h.label(Vector2(q.end.x - 7, q.end.y - 7), roman(l), 18, Hud.INK, Db.font_text, 2)
		h.area(q, func(): rune = k); i += 1
	y += 296; var at := maxi(1, Core.best_rune(rune)); var R: Array = Core.RUNES[rune]
	h.label(Vector2(x, y), "%s %s" % [Db.t(R[0]), roman(at)], 25, R[3], Db.font_title); var have := x + b.size.x
	for l in range(5, 0, -1):
		var n: int = Core.runes.get(rune + str(l), 0)
		if n: h.label(Vector2(have, y), "%s ×%d" % [roman(l), n], 18, Hud.INK, Db.font_text, 2); have -= 72
	h.para(Vector2(x, y + 28), b.size.x, Db.t(R[1]) % (("%.1f" % (R[2] * Core.RUNE_UP[at - 1] / 10.0)).replace(".", Db.point) if "%s" in R[1] else roundi(R[2] * Core.RUNE_UP[at - 1])), 20, Hud.INK, 2)
	var why := ""
	if it.get("so", 0) == 0: why = "Ein Bohrstein schlägt Fassungen."
	elif Core.best_rune(rune) == 0: why = "Von Wächtern, besonderen Gegnern und Reisen."
	elif it.get("ru", []).any(func(r): return r.left(-1) == rune): why = "Steckt schon in diesem Stück."
	elif it.get("ru", []).size() >= it.so: why = "Keine Fassung frei."
	h.button(Rect2(x, b.end.y - 76, b.size.x * 0.6, 74), "Einsetzen", why == "", func(): if Core.set_rune(it, rune + str(Core.best_rune(rune))): Snd.play("rune"); h.cheer(R[3], 30), why)
	var can: bool = range(1, 5).any(func(l): return Core.runes.get(rune + str(l), 0) >= 3)
	h.button(Rect2(x + b.size.x * 0.6 + 8, b.end.y - 76, b.size.x * 0.4 - 8, 74), "Verschmelzen", can, func():
		var l := Core.melt_rune(rune); if l: Snd.play("rune"); Snd.play("stein"); h.cheer(R[3], 40); h.note(Db.t("%s, Stufe %s") % [Db.t(R[0]), roman(l)], R[3]), "drei gleiche zu einer")

func gem(c: Vector2, k: String, s: float, on := true) -> void:
	var S: Array = Core.STONES[k]; h.draw_texture_rect(Db.icon(S[3]), Rect2(c - Vector2(s, s) / 2, Vector2(s, s)), false, S[4] if on else Color(S[4].darkened(0.55), 0.6))

func stones(b: Rect2) -> void:
	var s := (b.size.x - 6 * 6) / 7; var i := 0
	for k in Core.STONES:
		var n: int = Core.stones.get(k, 0); var q := Rect2(b.position + Vector2(i % 7 * (s + 6), i / 7 * 84), Vector2(s, 78)); var fits := Core.refuses(k, it) == ""
		h.draw_style_box(Hud.look("lit" if pick == k else ("card" if fits else "off")), q); gem(q.get_center() - Vector2(0, 7), k, 46, fits); if pick == k: h.draw_rect(q, Color("fff0c8"), false, 2)
		h.label(Vector2(q.end.x - 7, q.end.y - 7), str(n) if n < 1000 else Core.short(n), 19, Hud.INK if n else Hud.DIM, Db.font_text, 2)
		h.area(q, func(): pick = k; sure = false; said = ""); i += 1
	var S: Array = Core.STONES[pick]; var y := b.position.y + 200; var no := Core.refuses(pick, it)
	h.label(Vector2(b.position.x, y), S[0], 25, Color("fff0d0"), Db.font_title); h.label(Vector2(b.end.x, y), Db.t("Bester Rang auf Stufe %d: T%d") % [it.il, 5 - Core.top_tier(it.il)], 18, Hud.DIM, Db.font_text, 2)
	h.para(Vector2(b.position.x, y + 30), b.size.x, S[1], 20, Hud.INK, 3)
	if pick in ["funke", "wandel", "krone", "wirr", "fuege"] and not it.get("sealed", false): # how likely each tier is
		var best := Core.top_tier(it.il); var sum := 0.0; for i_t in best + 1: sum += 6 - i_t
		var x := b.position.x; h.label(Vector2(x, y + 78), "Chance je Eigenschaft", 18, Hud.DIM); x += 196
		for i_t in range(best, -1, -1): h.label(Vector2(x, y + 78), "T%d" % (5 - i_t), 20, TIER_C[4 - i_t], Db.font_title); h.label(Vector2(x + 32, y + 78), "%d%%" % roundi((6 - i_t) / sum * 100), 18, Hud.INK); x += 82
	if pick in ["wandel", "wirr", "kraft", "leben", "schaerfe", "eile"] and not it.get("sealed", false): # rolling on its own
		var p := Vector2(b.position.x, y + 96); var ks: Array = Core.AFFIX.keys().filter(func(k): return Core.fits(it, k)); if not aim in ks: aim = ks[0]
		h.label(p + Vector2(0, 28), "Suche", 19, Hud.DIM)
		h.chip(Rect2(p + Vector2(66, 0), Vector2(258, 42)), Core.AFFIX[aim][0], false, func(): aim = ks[(ks.find(aim) + 1) % ks.size()])
		h.chip(Rect2(p + Vector2(332, 0), Vector2(100, 42)), Db.t("ab T%d") % aim_t, false, func(): aim_t = aim_t % 4 + 1)
		h.chip(Rect2(p + Vector2(440, 0), Vector2(b.size.x - 440, 42)), "Bis Treffer", no == "", func():
			if no != "": return
			if aim_t < 5 - Core.top_tier(it.il): said = Db.t("T%d gibt es erst ab Gegenstandsstufe %d.") % [aim_t, Core.TIER_AT[5 - aim_t]]; return
			if it.af.has(aim) and Core.tier(aim, it.af[aim]) <= aim_t: said = "Das Stück hat das schon."; return
			before = it.af.duplicate(); var got: Array = Core.roll_until(pick, it, aim, aim_t); done("neu"); said = Db.t("Treffer nach %d Steinen!") % got[0] if got[1] else Db.t("Kein Treffer, %d Steine verbraucht.") % got[0])
	var low := y + 166
	if said: h.label(Vector2(b.get_center().x, low), said, 21, Color("ff9a6a"), Db.font_text, 1, b.size.x)
	elif no: h.label(Vector2(b.get_center().x, low), no, 20, Color("ff8a7a"), Db.font_text, 1, b.size.x)
	var ask := pick == "herz" and sure
	h.button(Rect2(b.end.x - 164, b.end.y - 76, 164, 74), "Tauschen", Core.stones.get(pick, 0) >= 3, func():
		var got := Core.swap_stones(pick); if got: Snd.play("stein"); said = Db.t("Eingetauscht: %s") % Db.t(Core.STONES[got][0]), "drei gegen einen")
	h.button(Rect2(b.position.x, b.end.y - 76, b.size.x - 172, 74), "Wirklich? Das lässt sich nicht umkehren." if ask else "Anwenden", no == "", func():
		if pick == "herz" and not sure: sure = true; return
		before = it.af.duplicate(); done(Core.use_stone(pick, it)))
	h.mark("stone", Rect2(b.position.x, b.end.y - 76, b.size.x, 74))

func cost(at: Vector2, C: Dictionary) -> void:
	for k in C:
		gem(at + Vector2(16, -7), k, 34, Core.stones.get(k, 0) >= C[k]); var tx := "%d/%d" % [Core.stones.get(k, 0), C[k]]
		h.label(at + Vector2(38, 0), tx, 20, Hud.INK if Core.stones.get(k, 0) >= C[k] else Color("ff8a7a")); at.x += 110

func bench(b: Rect2) -> void:
	var ks: Array = Core.AFFIX.keys().filter(func(k): return Core.fits(it, k)); var w := (b.size.x - 8) / 2; var t := maxi(0, Core.top_tier(it.il) - 1)
	if not wish in ks: wish = ks[0]
	h.label(b.position + Vector2(0, 16), Db.t("Wähle eine Eigenschaft in Rang T%d. Je Stück nur eine.") % (5 - t), 19, Hud.DIM, Db.font_text, 0, b.size.x)
	var L := [0, 0]
	for k in ks:
		var s: int = Core.AFFIX[k][3]; var q := Rect2(b.position + Vector2(s * (w + 8), 28 + L[s] * 40), Vector2(w, 36)); L[s] += 1; var no := Core.bench_why(it, k); var ok := no in ["", "Dafür fehlen Steine."]
		h.draw_style_box(Hud.look("lit" if wish == k else "card"), q); h.label(q.position + Vector2(12, 25), Core.AFFIX[k][0], 19, Hud.INK if ok else Color(Hud.DIM, 0.7), Db.font_text, 0, w - 130)
		h.label(Vector2(q.end.x - 10, q.position.y + 25), ("%.0f–%.0f%%" % [Core.AFFIX[k][2] * Core.SPAN[t] * 100, Core.AFFIX[k][2] * Core.SPAN[t + 1] * 100]), 18, Hud.DIM, Db.font_text, 2); h.area(q, func(): wish = k)
	var y := b.position.y + 28 + 7 * 40 + 6; var why := Core.bench_why(it, wish)
	h.label(Vector2(b.position.x, y + 18), "Eine Seite vor dem nächsten Stein schützen", 18, Hud.DIM, Db.font_text, 0, 380); cost(Vector2(b.end.x - 212, y + 20), Core.HOLD)
	for i in 2:
		var side: String = ["pre", "suf"][i]; var on: bool = it.get("hold", "") == side
		h.chip(Rect2(b.position.x + i * (w + 8), y + 30, w, 40), ["Präfixe halten", "Suffixe halten"][i], on, func():
			before = it.af.duplicate()
			if Core.hold_side(it, side): Snd.play("shield"); h.cheer(Hud.GOOD, 18)
			elif it.get("hold", "") == "": h.note("Das geht erst ab Selten, mit Eigenschaften auf dieser Seite und genug Steinen."))
	cost(Vector2(b.position.x, b.end.y - 34), Core.BENCH)
	h.button(Rect2(b.position.x + 224, b.end.y - 76, b.size.x - 224, 74), "Einsetzen", why == "", func():
		before = it.af.duplicate(); if Core.bench(it, wish): done("neu"), why)

func forge(b: Rect2) -> void:
	var y := b.position.y; var full: bool = it.up >= 10
	h.button(Rect2(b.position.x, y, b.size.x, 76), "Voll geschmiedet" if full else Db.t("Schmieden auf +%d") % (it.up + 1), not full and Core.gold >= Core.upgrade_gold(it) and Core.shards >= Core.upgrade_shards(it), func(): if Core.upgrade(it): Snd.play("inventory_metal"); h.cheer(Color("ffb45a"), 22), "" if full else Db.t("%s Gold, %d Splitter") % [Core.short(Core.upgrade_gold(it)), Core.upgrade_shards(it)], true)
	h.para(Vector2(b.position.x, y + 104), b.size.x, "Jeder Schlag macht den Grundwert 8% stärker.", 19, Hud.DIM, 1); y += 134
	var deep: bool = it.il >= Core.best
	h.button(Rect2(b.position.x, y, b.size.x, 76), "Auf der Höhe der Zeit" if deep else Db.t("Auf Stufe %d bringen") % Core.best, not deep and Core.gold >= Core.raise_gold(it) and Core.shards >= Core.raise_shards(it), func(): if Core.raise(it): Snd.play("inventory_metal"); Snd.play("erwachen"); h.cheer(Hud.GOLD, 40), "" if deep else Db.t("%s Gold, %d Splitter") % [Core.short(Core.raise_gold(it)), Core.raise_shards(it)])
	h.para(Vector2(b.position.x, y + 104), b.size.x, "Zieht ein geliebtes Stück auf eure jetzige Ebene nach. Neue Steine können dann bessere Ränge treffen.", 19, Hud.DIM, 2); y += 156
	var keep: bool = it.get("keep", false); h.label(Vector2(b.position.x, y + 28), "Stück schützen", 23, Hud.INK, Db.font_title)
	h.chip(Rect2(b.end.x - 110, y, 110, 44), "ja" if keep else "nein", keep, func(): it.keep = not keep; Core.save())
	h.para(Vector2(b.position.x, y + 70), b.size.x, "Geschützte Stücke legt niemand von selbst ab. Tiefere Funde bis Selten schmelzen hinein und heben ihre Stufe.", 19, Hud.DIM, 3)
