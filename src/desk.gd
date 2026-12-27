class_name Desk extends RefCounted
## The pages under "Mehr" that are more than a list: settings, what the watch has done so far, help with pictures.
var h: Hud

func _init(hud: Hud) -> void:
	h = hud

# --- settings ----------------------------------------------------------------------------------
## The four parts: name, sign, and the settings that belong to it.
const PARTS := [["Ton", "ton", ["all", "mute", "music", "sfx", "amb", "voices", "tense"]], ["Bild", "bild", ["shake", "numbers", "crits", "fps", "glare", "scenes", "eco", "awake"]],
	["Spiel", "group", ["auto", "scrap", "spread", "treks", "fast", "buzz", "hints"]], ["App", "app", ["upd"]]]
var part := 0
var undo := {} # what the last reset changed
var undo_t := -99.0

func settings() -> void:
	var W := h.room.x; var y := h.y0 + 74; var w := (W - 36) / 4
	for i in 4:
		var r := Rect2(18 + w * i, y, w, 62).grow_individual(-3, 0, -3, 0); var on: bool = part == i; Ui.skin(h, "lit" if on else "card", r)
		sign_of(PARTS[i][1], Vector2(r.position.x + 36, r.get_center().y), Color("ffd98a") if on else Color("8f8a9a"))
		h.label(Vector2(r.position.x + 64, r.get_center().y + 8), PARTS[i][0], 23, Color("fff0d0") if on else Hud.DIM, Db.font_text, 0, r.size.x - 70)
		if i == 3 and Upd.state in ["new", "ready"]: h.dot(Vector2(r.end.x - 14, r.position.y + 14))
		h.area(r, func(): part = i; undo = {})
	y += 72
	match part:
		0: y = sound(y, W)
		1: y = picture(y, W)
		2: y = play(y, W)
		_: app(y, W); return
	foot(y + 4, W)

func sound(y: float, W: float) -> float:
	h.box(Rect2(18, y, W - 36, 236))
	for v in [["all", "Gesamt"], ["music", "Musik"], ["sfx", "Geräusche"], ["amb", "Umgebung"]]: slider(Rect2(18, y + 4, W - 36, 57), v[0], v[1], Core.opts.mute); y += 57
	y += 14; var w := (W - 36) / 2
	switch(Rect2(18, y, w, 62).grow(-3), "mute", "Alles stumm"); switch(Rect2(18 + w, y, w, 62).grow(-3), "voices", "Stimmen der Gegner")
	switch(Rect2(18, y + 62, W - 36, 74).grow(-3), "tense", "Musik folgt dem Kampf", "Wird es gefährlich, setzen Trommeln und Bläser ein"); return y + 136

func picture(y: float, W: float) -> float:
	var sh := 0 if float(Core.opts.shake) < 0.1 else (1 if float(Core.opts.shake) < 0.8 else 2)
	choice(Rect2(18, y, W - 36, 60).grow(-3), "Bild wackelt", ["aus", "leicht", "voll"], sh, func(i): Core.opts.shake = [0.0, 0.5, 1.0][i]; if i: h.game.stage.thump(1 + i))
	choice(Rect2(18, y + 60, W - 36, 60).grow(-3), "Schadenszahlen", ["keine", "kritische", "alle"], 0 if not Core.opts.numbers else (1 if Core.opts.crits else 2), func(i): Core.opts.numbers = i > 0; Core.opts.crits = i == 1)
	choice(Rect2(18, y + 120, W - 36, 60).grow(-3), "Bilder pro Sekunde", ["30", "60", "120"], 0 if Core.opts.eco else {30: 0, 60: 1, 120: 2}.get(int(Core.opts.fps), 1), func(i): Core.opts.fps = [30, 60, 120][i]; Core.opts.eco = Core.opts.eco and i == 0)
	y += 180; var w := (W - 36) / 2
	switch(Rect2(18, y, w, 62).grow(-3), "glare", "Helles Aufblitzen"); if h.game.on_desk: tick(Rect2(18 + w, y, w, 62).grow(-3), "Vollbild" if h.pad.on else "Vollbild  (F11)", h.game.full(), h.game.toggle_full)
	else: switch(Rect2(18 + w, y, w, 62).grow(-3), "awake", "Bildschirm bleibt an")
	switch(Rect2(18, y + 62, W - 36, 74).grow(-3), "scenes", "Szenen der Wächter", "Das Bild geht zu ihnen, wenn sie kommen und wenn sie fallen")
	switch(Rect2(18, y + 136, W - 36, 74).grow(-3), "eco", "Akku sparen", "Weniger Licht und Effekte, das Handy bleibt kühler" if not h.game.on_desk else "Weniger Licht und Effekte, der Rechner bleibt leise"); return y + 210

func play(y: float, W: float) -> float:
	var w := (W - 36) / 2
	switch(Rect2(18, y, W - 36, 74).grow(-3), "auto", "Besseres selbst anlegen", "Neue Funde werden getragen, wenn sie stärker machen"); y += 74
	choice(Rect2(18, y, W - 36, 60).grow(-3), "Gleich zerlegen", ["nichts", "Gewöhnlich", "bis Magisch", "bis Selten"], Core.opts.scrap, func(i): Core.opts.scrap = i); y += 60
	switch(Rect2(18, y, W - 36, 74).grow(-3), "spread", "Talente von selbst", "Jeder neue Punkt geht dorthin, wo er am meisten hilft"); y += 74
	if h.game.on_desk: switch(Rect2(18, y, W - 36, 62).grow(-3), "hints", "Hinweise zeigen")
	else: switch(Rect2(18, y, w, 62).grow(-3), "buzz", "Vibration"); switch(Rect2(18 + w, y, w, 62).grow(-3), "hints", "Hinweise zeigen")
	y += 62
	if Core.runs > 0: switch(Rect2(18, y, W - 36, 74).grow(-3), "fast", "Doppeltes Tempo", "Kämpfe laufen zweimal so schnell")
	else: later(Rect2(18, y, W - 36, 74).grow(-3), "Doppeltes Tempo", "Öffnet sich nach dem ersten Aschetor")
	y += 74
	if Core.record >= Core.MAP_AT: switch(Rect2(18, y, W - 36, 74).grow(-3), "treks", "Karten von selbst", "Ist der Weg versperrt, geht die Gruppe auf Karten")
	else: later(Rect2(18, y, W - 36, 74).grow(-3), "Karten von selbst", Db.t("Öffnet sich auf Ebene %d") % Core.MAP_AT)
	return y + 74

func app(y: float, W: float) -> void:
	if Upd.shop(): # the store looks after new versions
		h.box(Rect2(18, y, W - 36, 150)); h.label(Vector2(36, y + 38), Db.t("Version %s") % Upd.here, 25, Color("fff0d0"), Db.font_title); h.para(Vector2(36, y + 74), W - 72, "Der Store hält das Spiel aktuell. Das Spiel selbst geht nie ins Netz und sammelt nichts.", 21, Hud.INK, 3); rest(y + 160, W); return
	h.box(Rect2(18, y, W - 36, 150)); h.label(Vector2(36, y + 38), "Updates", 25, Color("fff0d0"), Db.font_title); h.label(Vector2(36, y + 70), Upd.line(), 21, Hud.GOLD if Upd.state in ["new", "ready"] else Hud.INK, Db.font_text, 0, 360)
	if Upd.state in ["new", "load", "ready"]: h.button(Rect2(W - 18 - 270, y + 14, 256, 62), "Ansehen", true, func(): h.over = {k = "update"})
	else: h.button(Rect2(W - 18 - 270, y + 14, 256, 62), "Jetzt suchen", Upd.state != "check", func(): Upd.check())
	Ui.fill(h, Rect2(36, y + 86, W - 72, 1), Color(1, 1, 1, 0.08))
	h.label(Vector2(36, y + 122), "Beim Start auf GitHub nachsehen", 21, Hud.INK, Db.font_text, 0, 480); h.toggle(Rect2(W - 18 - 100, y + 92, 86, 46), Core.opts.upd, func(): Core.opts.upd = not Core.opts.upd; Core.save())
	rest(y + 160, W)

func rest(y: float, W: float) -> void:
	var clean: bool = PARTS.all(func(P): return tidy(P[2]))
	for L in [["Einstellungen zurücksetzen", "Alles ist, wie es am Anfang war." if clean else "Ton, Bild und Spielhilfen wie am ersten Tag. Der Spielstand bleibt.", "Rückgängig" if fresh() else "Zurücksetzen", fresh() or not clean, back if fresh() else func(): h.over = {k = "plain"}, Color("fff0d0")], ["Neu beginnen", "Löscht Helden, Beute und Fortschritt. Es wird zweimal gefragt.", "Alles löschen", true, func(): h.over = {k = "wipe", n = 0}, Color("ffa08c")]]:
		h.box(Rect2(18, y, W - 36, 112)); h.label(Vector2(36, y + 38), L[0], 24, L[5], Db.font_title, 0, 370); h.para(Vector2(36, y + 66), 370, L[1], 20, Hud.DIM, 2)
		h.button(Rect2(W - 18 - 270, y + 24, 256, 62), L[2], L[3], L[4], "", false, false); y += 120
	if h.game.on_desk: h.button(Rect2(W / 2 - 170, y + 2, 340, 58), "Spiel beenden", true, h.game.leave, "", false, false)

func foot(y: float, W: float) -> void: # back to the beginning, and back again
	var K: Array = PARTS[part][2]; var r := Rect2(W / 2 - 170, y, 340, 46)
	if fresh(): h.chip(r, "Rückgängig", false, back)
	elif tidy(K): h.label(r.get_center() + Vector2(0, 7), "Alles auf Standard", 20, Hud.DIM, Db.font_text, 1)
	else: h.chip(r, "Auf Standard zurücksetzen", false, func(): plain(K))

func fresh() -> bool:
	return not undo.is_empty() and h.t - undo_t < 8

func back() -> void: # the last reset was not meant
	for k in undo: Core.opts[k] = undo[k]
	undo = {}; h.game.comfort(); Core.save()

func tidy(K: Array) -> bool:
	return K.all(func(k): return float(Core.opts[k]) == float(Core.PLAIN[k]))

func plain(K: Array) -> void:
	undo = Core.reset_opts(K); undo_t = h.t; h.game.comfort(); Core.save(); h.note("Die Einstellungen sind zurückgesetzt.", Hud.GOOD)

func sign_of(k: String, c: Vector2, col: Color) -> void:
	match k:
		"ton":
			h.draw_colored_polygon([c + Vector2(-14, -5), c + Vector2(-7, -5), c + Vector2(1, -12), c + Vector2(1, 12), c + Vector2(-7, 5), c + Vector2(-14, 5)], col)
			for i in 2: h.draw_arc(c + Vector2(2, 0), 7 + 6 * i, -0.8, 0.8, 10, col, 2.5, true)
		"bild": h.draw_arc(c, 6, 0, TAU, 20, col, 5, true); for i in 8: var d := Vector2.from_angle(TAU * i / 8); h.draw_line(c + d * 11, c + d * 16, col, 2.5, true)
		"app": h.draw_rect(Rect2(c - Vector2(9, 15), Vector2(18, 30)), col, false, 2.5); h.draw_line(c + Vector2(-3, 10), c + Vector2(3, 10), col, 2.5)
		_: h.draw_texture_rect(Ui.t("nav_" + k), Rect2(c - Vector2(19, 19), Vector2(38, 38)), false, col)

func choice(r: Rect2, tx: String, L: Array, cur: int, pick: Callable) -> void: # one of a few
	h.box(r); h.label(Vector2(r.position.x + 16, r.get_center().y + 7), tx, 21, Hud.INK, Db.font_text, 0, 200); var a := Rect2(r.position.x + 226, r.position.y + 7, r.size.x - 236, r.size.y - 14); var w := a.size.x / L.size(); Ui.skin(h, "trough", a)
	for i in L.size():
		var q := Rect2(a.position.x + w * i, a.position.y, w, a.size.y); if i == cur: h.mark_tab(q)
		h.label(q.get_center() + Vector2(0, 7), L[i], 20, Color("fff2d8") if i == cur else Hud.DIM, Db.font_text, 1, w - 8)
		h.area(Rect2(q.position.x, r.position.y, w, r.size.y), func(): pick.call(i); h.game.comfort(); h.game.buzz(20); Core.save())

func later(r: Rect2, tx: String, when: String) -> void: # not yet
	Ui.skin(h, "off", r); h.label(r.position + Vector2(16, 30), tx, 21, Hud.DIM, Db.font_text, 0, r.size.x - 40); h.label(r.position + Vector2(16, 55), when, 19, Hud.DIM, Db.font_text, 0, r.size.x - 40)

func tick(r: Rect2, tx: String, on: bool, c: Callable) -> void: # a switch that is not a setting
	h.box(r); h.label(r.position + Vector2(16, 36), tx, 21, Hud.INK, Db.font_text, 0, r.size.x - 120); h.toggle(Rect2(r.end.x - 96, r.get_center().y - 23, 86, 46), on, c)

func switch(r: Rect2, k: String, tx: String, sub := "") -> void: # the whole field can be touched
	h.box(r); h.label(r.position + Vector2(16, 36 if sub == "" else 30), tx, 21, Hud.INK, Db.font_text, 0, r.size.x - 120)
	if sub: h.label(r.position + Vector2(16, 55), sub, 19, Hud.DIM, Db.font_text, 0, r.size.x - 130)
	var c := func(): Core.opts[k] = not Core.opts[k]; h.game.comfort(); h.game.buzz(30); Core.save()
	h.toggle(Rect2(r.end.x - 90, r.position.y, 80, r.size.y), Core.opts[k], c); h.area(r, c)

func slider(r: Rect2, k: String, tx: String, silent := false) -> void:
	var v: float = Core.opts[k]; var q := Rect2(r.position.x + 170, r.get_center().y - 9, r.size.x - 280, 18); var x := q.position.x + q.size.x * v; var c := Vector2(x, q.get_center().y)
	h.label(Vector2(r.position.x + 18, c.y + 8), tx, 23, Hud.INK); Ui.skin(h, "rail", q)
	if v > 0.02: Ui.skin(h, "fill", Rect2(q.position + Vector2(3, 3), Vector2(maxf(12, x - q.position.x - 3), 12)), Color(1, 0.66, 0.24) if not silent else Color(0.45, 0.43, 0.48))
	for i in range(1, 4): Ui.spot(h, Vector2(q.position.x + q.size.x * i / 4.0, c.y), 2, Color(1, 1, 1, 0.22))
	Ui.spot(h, c + Vector2(0, 3), 20, Color(0, 0, 0, 0.55)); Ui.spot(h, c, 19, Color("b98a3c")); Ui.spot(h, c, 16, Color("fff0cc")); Ui.spot(h, c, 6, Color("d9a24a"))
	h.label(Vector2(r.end.x - 18, c.y + 8), Db.t("aus") if v < 0.01 else "%d%%" % roundi(v * 100), 21, Hud.GOLD if v > 0.01 else Hud.DIM, Db.font_text, 2)
	var field := Rect2(q.position.x - 24, r.position.y, q.size.x + 48, r.size.y); h.pad.turns.append([h.real_rect(field), func(d: int): Core.opts[k] = clampf(snappedf(Core.opts[k] + d * 0.05, 0.05), 0, 1); Core.opts.mute = false; h.game.comfort(); Core.save()])
	h.area(field, func():
		h.slide = func(at: float):
			var n := snappedf(clampf((at - q.position.x) / q.size.x, 0, 1), 0.05)
			if n != Core.opts[k]: Core.opts[k] = n; Core.opts.mute = false; h.game.comfort(); if k != "music": Snd.play("tap", -5) # so that one hears how loud it is
		h.slide.call(h.finger.x))

func record() -> void:
	var W := h.room.x; var y := h.y0 + 78; var T: int = Core.tally.get("time", 0); var p := Rect2(18, y, W - 36, 148)
	h.road_book.land(p, Core.biome(Core.stage) % 3, h.t * 6); Ui.fill(h, p, Color(0, 0, 0, 0.35)); h.draw_rect(p, Color("a9834a"), false, 2)
	var n := Core.party.size()
	for i in n: h.road_book.figure(Core.party[i], Vector2(p.end.x - 60 - 78 * (n - 1 - i), p.end.y - 18), 1.7, "stance", 6, h.t * 0.6 + i * 0.7)
	h.label(p.position + Vector2(22, 38), "Tiefste Ebene", 20, Hud.INK); h.label(p.position + Vector2(20, 96), str(Core.record), 60, Hud.GOLD, Db.font_title); h.label(p.position + Vector2(22, 130), Db.t("%d Std %d Min gespielt") % [T / 3600, T / 60 % 60], 20, Hud.INK, Db.font_text, 0, 260)
	y += 156; var w := (W - 36) / 4
	var L := [["stahl", "Gegner besiegt", Core.short(Core.done("kill"))], ["fire_k", "Wächter besiegt", Core.short(Core.done("boss"))], ["nova", "Reaktionen", Core.short(Core.done("react"))], ["bounty", "Legendäres gefunden", str(Core.done("legend"))],
		["quake", "Niederlagen", Core.short(Core.done("wipe"))], ["whirl", "Aschetor", str(Core.runs)], ["codex", "Erfolge", "%d / 100" % Core.feats.values().reduce(func(a, b): return a + b, 0)], ["map", "Tage dabei", str(Core.daily.n)]]
	for i in 8:
		var r := Rect2(18 + w * (i % 4), y + 100 * (i / 4), w, 100).grow(-3); h.box(r)
		h.draw_texture_rect(Ui.t("sp_" + L[i][0]), Rect2(r.position + Vector2(14, 14), Vector2(38, 38)), false, Color(1, 1, 1, 0.9)); h.label(r.position + Vector2(64, 43), L[i][2], 26, Color("fff0d0"), Db.font_title, 0, r.size.x - 72)
		h.label(Vector2(r.get_center().x, r.end.y - 14), L[i][1], 19, Hud.DIM, Db.font_text, 1, r.size.x - 12)
	var br := Rect2(p.position.x + 214, p.position.y + 86, 122, 46); h.chip(br, "Arten", false, func(): h.over = {k = "beasts"})
	y += 208; y += h.para(Vector2(26, y + 18), W - 52, Db.t("Gespeichert wird von selbst, mit Sicherung. Ohne dich kämpft die Gruppe bis zu %d Stunden weiter. Mit dem Code nimmst du den Spielstand auf ein anderes Gerät mit.") % int(Core.away_limit() / 3600), 20, Hud.DIM) + 10
	w = (W - 44) / 2; h.button(Rect2(18, y, w, 58), "Code kopieren", true, func(): DisplayServer.clipboard_set(Core.to_code()); h.note("Der Code liegt in der Zwischenablage.", Hud.GOOD))
	h.button(Rect2(26 + w, y, w, 58), "Code einfügen", true, func():
		var d := Core.from_code(DisplayServer.clipboard_get()); if d: h.over = {k = "bring", d = d}
		else: h.note("In der Zwischenablage liegt kein gültiger Code.", Color("ff9a7a")))
	var del := Rect2(W / 2 - 120, y + 62, 240, 44); h.label(del.get_center() + Vector2(0, 7), "Alles löschen", 20, Color("e08a78"), Db.font_text, 1); h.area(del, func(): h.over = {k = "wipe", n = 0})

## The gift of the day: a chest that wants to be opened, and the days before and after it.
func chest(c: Vector2, k: float, open: bool, dim := false) -> void: # as it stands in the crypts; c is the middle of its foot
	var a: Array = Db.tiles.dungeon["289" if open else "288"]; h.draw_texture_rect_region(Db.tex("tiles_dungeon"), Rect2(c - Vector2(a[4], a[5]) * k, Vector2(a[2], a[3]) * k), Rect2(a[0], a[1], a[2], a[3]), Color(0.4, 0.38, 0.42) if dim else Color.WHITE)
func gift() -> void:
	var O: Dictionary = h.over; var got: bool = O.has("got"); var day: int = (Core.daily.n - (1 if got else 0)) % 7; var G: Array = Core.GIFTS[day]; var r := h.card(664, "Tägliche Gabe"); var c := Vector2(r.get_center().x, r.position.y + 292)
	var col: Color = Color("cfe0ff") if G[0] == "shards" else Core.RARITY[G[1]][1]; var k: float = h.t - O.at if got else 0.0
	h.label(Vector2(c.x, r.position.y + 90), Db.t("Tag %d") % (day + 1), 24, Hud.INK, Db.font_text, 1)
	h.pages.shine(c - Vector2(0, 50), Vector2(620, 420), Color(col, 0.55 if got else 0.26 + 0.06 * sin(h.t * 2.2)))
	if got: # light breaks out, and turns slowly
		var far := 210.0 * (1 - pow(1 - minf(1, k / 0.4), 3)); for i in 12: var d := Vector2.from_angle(i * TAU / 12 + h.t * 0.22); var n := d.orthogonal() * 11; var m := c - Vector2(0, 62); h.draw_polygon([m + n, m + d * far * (1.0 if i % 2 else 0.72), m - n], [Color(col, 0.3), Color(col, 0), Color(col, 0.3)])
	h.pages.shine(c + Vector2(0, 28), Vector2(330, 110), Color(0, 0, 0, 0.75))
	var beat := fmod(h.t, 1.9); var sway := sin(beat * 44) * 5 * maxf(0, 1 - beat / 0.32) if not got else 0.0; chest(c + Vector2(sway, 26 - (12 * maxf(0, 1 - k / 0.2) if got else 0.0)), 2.5, got)
	if got: # what was in it rises
		var up := 1 - pow(1 - clampf((k - 0.1) / 0.5, 0, 1), 3); var p := c - Vector2(0, 40 + 88 * up); var z := 50 * up
		if O.got is Dictionary: Ui.skin(h, "slot%d" % O.got.r, Rect2(p - Vector2(z, z) * 0.92, Vector2(z, z) * 1.84)); h.draw_texture_rect(Db.item_icon(O.got), Rect2(p - Vector2(z, z) * 0.74, Vector2(z, z) * 1.48), false)
		else: h.draw_texture_rect(Db.icon(71), Rect2(p - Vector2(z, z), Vector2(z, z) * 2), false)
		if k > 0.45: h.label(Vector2(c.x, r.position.y + 400), Db.t("+%d Splitter") % O.got if not O.got is Dictionary else str(O.got.n), 29, col, Db.font_title, 1, r.size.x - 60)
	else: h.label(Vector2(c.x, r.position.y + 400), Db.t("+%d Splitter") % (G[1] + Core.record / 4) if G[0] == "shards" else Db.t(Core.RARITY[G[1]][0]), 25, col, Db.font_title, 1)
	var w := (r.size.x - 44) / 7
	for i in 7:
		var q := Rect2(r.position.x + 22 + w * i, r.position.y + 424, w, 104).grow(-3); var X: Array = Core.GIFTS[i]; var past: bool = i < day or i == day and got; Ui.skin(h, "lit" if i == day else "card", q); var m := q.get_center() + Vector2(0, 8)
		h.label(Vector2(m.x, q.position.y + 22), str(i + 1), 18, Hud.GOLD if i == day else Hud.DIM, Db.font_text, 1); var ink := Color.WHITE if X[0] == "shards" else Core.RARITY[X[1]][1] as Color; if past: ink = Color(ink.darkened(0.55), 0.6)
		h.draw_texture_rect(Db.icon(71 if X[0] == "shards" else 30), Rect2(m - Vector2(20, 20), Vector2(40, 40)), false, ink)
		if past: h.draw_polyline([m + Vector2(-13, 1), m + Vector2(-4, 11), m + Vector2(15, -12)], Hud.GOOD, 5, true)
		elif X[0] == "shards": h.label(Vector2(m.x, q.end.y - 8), str(X[1] + Core.record / 4), 17, Hud.INK, Db.font_text, 1)
	if not got: h.label(Vector2(c.x, r.end.y - 104), "Verpasste Tage nehmen dir nichts weg.", 19, Hud.DIM, Db.font_text, 1)
	if got: h.button(Rect2(c.x - 150, r.end.y - 88, 300, 66), "Annehmen", k > 0.5, func(): h.over = {}); return
	h.button(Rect2(c.x - 150, r.end.y - 88, 300, 66), "Aufmachen", true, func():
		var g = Core.take_gift(); if g == null: h.over = {}; return
		h.over.got = g; h.over.at = h.t; Snd.play("holz", -3); Snd.play("inventory_metal", -2); Snd.play("fund" if g is Dictionary else "inventory_gem", -2); Snd.play("neu", -6)
		h.juice.burst(h.real(c - Vector2(0, 50)), col, 44, 360); h.game.buzz(35))

## Everything there is to know, one picture each: the page it explains, its name, its picture, the floor that opens it.
const TOPICS := [["react", "Reaktionen", "fire", 0], ["guard", "Wächter", "cry", 0], ["meet", "Am Weg", "blink", Core.MEET_AT],
	["group0", "Ausrüstung", "shield", 0], ["group1", "Taktik", "slash", 0], ["group2", "Talente", "codex", 0],
	["loot0", "Beute", "bounty", 0], ["craft", "Werkstatt", "orb", Core.STONES_AT], ["loot1", "Händler", "guard", Core.SHOP_AT],
	["loot2", "Lager", "wall", Core.CAMP_AT], ["trips0", "Unterwegs", "jagd", 0], ["trips1", "Erfolge", "stahl", 0],
	["trips4", "Labyrinth", "fireball", Core.LAB_AT], ["ash", "Aschetor", "whirl", 30], ["omen", "Omen", "t0", 31],
	["trips3", "Wächterhalle", "quake", Core.HALL_AT], ["trips2", "Lange Nacht", "meteor", Core.NIGHT_AT], ["trips5", "Karten", "map", Core.MAP_AT]]
func help() -> void:
	var W := h.room.x; var y := h.y0 + 76; var w3 := (W - 36) / 3
	for i in TOPICS.size():
		var T: Array = TOPICS[i]; var r := Rect2(18 + w3 * (i % 3), y + 79 * (i / 3), w3, 79).grow(-3); var on: bool = Core.record >= T[3]
		h.dip(r); Ui.skin(h, "card", r); var c := Vector2(r.position.x + 40, r.get_center().y); if on: h.pages.shine(c, Vector2(110, 90), Color(1.0, 0.6, 0.28, 0.28))
		h.pages.medal(c, 25, "sp_" + T[2], on, Hud.GOLD if on else Color("6a6674"))
		h.label(Vector2(r.position.x + 75, c.y + (7 if on else -3)), T[1], 21, Color("fff0d0") if on else Hud.DIM, Db.font_text, 0, r.size.x - 82)
		if not on: h.label(Vector2(r.position.x + 75, c.y + 20), Db.t("Ebene %d") % T[3], 17, Hud.DIM, Db.font_text, 0, r.size.x - 82)
		else: h.area(r, func(): h.over = {k = "explain", p = T[0]})
		h.lay(h.lay_o, h.lay_z)
	var w := (W - 44) / 2; y = h.y0 + 558
	h.button(Rect2(18, y, w, 58), "Anleitung neu starten", true, func(): Core.seen = {}; h.tab = "group"; h.page = 0)
	h.button(Rect2(26 + w, y, w, 58), "Geschichte lesen", true, func():
		var all: Array = []
		for k in Core.STORY: if k == 1 or Core.heard.has(k): all += Core.STORY[k]
		h.over = {k = "story", lines = all, i = 0})

# --- the people whose work is in this game --------------------------------------------------------
const MADE := [["echo", "Musik", "Für dieses Spiel komponiert. Orchester: VS Chamber Orchestra CE von Versilian Studios (CC0). Chor, Laute, Trommeln: MuseScore General von S. Christian Collins, nach Frank Wen und Michael Cowgill (MIT)."], ["whirl", "Geräusche", "Für dieses Spiel gemischt aus gemeinfreien Aufnahmen von OpenGameArt (CC0)."], ["", "Figuren, Porträts, Kacheln", "FLARE, Free/Libre Action Roleplaying Engine, bearbeitet (creativecommons.org/licenses/by-sa/3.0)."],
	["bounty", "Symbole und Rahmen", "J. W. Bjerk, eleazzaar (CC-BY 3.0). Rahmen von Lamoot (CC-BY 3.0)."], ["fireball", "Schriften und Technik", "Cinzel und Alegreya Sans (OFL). Gebaut mit der Godot Engine (MIT)."],
	["guard", "Datenschutz", "Kein Konto, keine Werbung, keine Auswertung. Der Spielstand bleibt auf deinem Gerät. Nur die Suche nach Updates fragt GitHub."]]
const QUIETLY := "Kein Konto, keine Werbung, keine Auswertung. Der Spielstand bleibt auf deinem Gerät. Das Spiel geht nie ins Netz."
func credits(y: float) -> void:
	for L in MADE:
		var tall := 104.0 if L[0] == "guard" else (122.0 if L[0] == "echo" else 74.0); var r := Rect2(18, y, h.room.x - 36, tall); h.box(r, 0.5); var tx: String = QUIETLY if L[0] == "guard" and Upd.shop() else L[2]; var c := Vector2(r.position.x + 52, r.get_center().y)
		if L[0] == "": h.pages.shine(c, Vector2(110, 90), Color(1, 0.6, 0.25, 0.3)); h.road_book.figure(4, Vector2(c.x, r.end.y - 12), 1.5, "stance", 6, h.t)
		else: h.pages.medal(c, 27, "sp_" + L[0], true, Pages.RIM[1])
		h.label(Vector2(r.position.x + 100, y + 31), L[1], 22, Hud.GOLD, Db.font_title, 0, r.size.x - 116); h.para(Vector2(r.position.x + 100, y + 58), r.size.x - 116, tx, 19); y += tall + 6
