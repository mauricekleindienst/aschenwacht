class_name Desk extends RefCounted
## The pages under "Mehr" that are more than a list: settings, what the watch has done so far, help with pictures.
var h: Hud

func _init(hud: Hud) -> void:
	h = hud

func settings() -> void:
	var W := h.size.x; var y := h.y0 + 78; h.box(Rect2(18, y, W - 36, 176))
	for v in [["music", "Musik"], ["sfx", "Geräusche"], ["amb", "Umgebung"]]: slider(Rect2(18, y + 2, W - 36, 56), v[0], v[1]); y += 57
	y += 10; var w := (W - 36) / 2; var j := 0
	for v in [["shake", "Bild wackelt"], ["numbers", "Schadenszahlen"], ["buzz", "Vibration"], ["awake", "Bildschirm bleibt an"]]:
		switch(Rect2(18 + w * (j % 2), y + 62 * (j / 2), w, 62).grow(-3), v[0], v[1]); j += 1
	y += 124; switch(Rect2(18, y, W - 36, 74).grow(-3), "eco", "Akku sparen", "Weniger Licht und Effekte, das Handy bleibt kühler")
	y += 80; h.box(Rect2(18, y, W - 36, 150)); h.label(Vector2(36, y + 38), "Updates", 25, Color("fff0d0"), Db.font_title); h.label(Vector2(36, y + 70), Upd.line(), 21, Hud.GOLD if Upd.state in ["new", "ready"] else Hud.INK, Db.font_text, 0, 360)
	if Upd.state in ["new", "load", "ready"]: h.button(Rect2(W - 18 - 270, y + 14, 256, 62), "Ansehen", true, func(): h.over = {k = "update"})
	else: h.button(Rect2(W - 18 - 270, y + 14, 256, 62), "Jetzt suchen", Upd.state != "check", func(): Upd.check())
	h.draw_rect(Rect2(36, y + 86, W - 72, 1), Color(1, 1, 1, 0.08))
	h.label(Vector2(36, y + 122), "Beim Start auf GitHub nachsehen", 21, Hud.INK, Db.font_text, 0, 480); h.toggle(Rect2(W - 18 - 100, y + 92, 86, 46), Core.opts.upd, func(): Core.opts.upd = not Core.opts.upd; Core.save())

func switch(r: Rect2, k: String, tx: String, sub := "") -> void: # the whole field can be touched
	h.box(r); h.label(r.position + Vector2(16, 36 if sub == "" else 30), tx, 21, Hud.INK, Db.font_text, 0, r.size.x - 120)
	if sub: h.label(r.position + Vector2(16, 55), sub, 19, Hud.DIM, Db.font_text, 0, r.size.x - 130)
	var c := func(): Core.opts[k] = not Core.opts[k]; h.game.comfort(); h.game.buzz(30); Core.save()
	h.toggle(Rect2(r.end.x - 90, r.position.y, 80, r.size.y), Core.opts[k], c); h.area(r, c)

func slider(r: Rect2, k: String, tx: String) -> void:
	var v: float = Core.opts[k]; var q := Rect2(r.position.x + 170, r.get_center().y - 9, r.size.x - 280, 18); var x := q.position.x + q.size.x * v; var c := Vector2(x, q.get_center().y)
	h.label(Vector2(r.position.x + 18, c.y + 8), tx, 23, Hud.INK); Ui.skin(h, "rail", q)
	if v > 0.02: Ui.skin(h, "fill", Rect2(q.position + Vector2(3, 3), Vector2(maxf(12, x - q.position.x - 3), 12)), Color(1, 0.66, 0.24))
	for i in range(1, 4): h.draw_circle(Vector2(q.position.x + q.size.x * i / 4.0, c.y), 2, Color(1, 1, 1, 0.22))
	h.draw_circle(c + Vector2(0, 3), 20, Color(0, 0, 0, 0.55), true, -1, true); h.draw_circle(c, 19, Color("b98a3c"), true, -1, true); h.draw_circle(c, 16, Color("fff0cc"), true, -1, true); h.draw_circle(c, 6, Color("d9a24a"), true, -1, true)
	h.label(Vector2(r.end.x - 18, c.y + 8), Db.t("aus") if v < 0.01 else "%d%%" % roundi(v * 100), 21, Hud.GOLD if v > 0.01 else Hud.DIM, Db.font_text, 2)
	h.area(Rect2(q.position.x - 24, r.position.y, q.size.x + 48, r.size.y), func():
		h.slide = func(at: float): Core.opts[k] = snappedf(clampf((at - q.position.x) / q.size.x, 0, 1), 0.05)
		h.slide.call(h.finger.x))

func record() -> void:
	var W := h.size.x; var y := h.y0 + 78; var T: int = Core.tally.get("time", 0); var p := Rect2(18, y, W - 36, 148)
	h.road_book.land(p, Core.biome(Core.stage) % 3, h.t * 6); h.draw_rect(p, Color(0, 0, 0, 0.35)); h.draw_rect(p, Color("a9834a"), false, 2)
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

func help() -> void:
	var W := h.size.x; var y := h.y0 + 76; var i := 0
	for L in [["Reaktionen", "Trifft eine Fähigkeit einen Gegner, an dem noch ein anderes Element haftet, gibt es Zusatzschaden. Feuer auf Eis: Dampf. Stahl auf Eis: Splittern. Blitz auf Feuer: Überladung."], ["Wächter", "Auf jeder zehnten Ebene. Vor dem großen Schlag holen sie aus. Frieren sie in diesem Moment ein, fällt der Schlag aus."], ["Omen", "Ab Ebene 31 gilt alle zehn Ebenen eine Regel. Sie steht oben im Kampf. Passe Gruppe und Taktik an."], ["Beute", "Grüner Pfeil: besser als das, was jemand trägt. Überzählige Stücke werden zu Splittern für die Schmiede."]]:
		var r := Rect2(18, y, W - 36, 114); h.box(r); var c := Vector2(r.position.x + 66, r.get_center().y)
		h.pages.shine(c, Vector2(150, 130), Color([Color("ff9a4a"), Color("ff5a3a"), Color("a08aff"), Color("ffc45a")][i], 0.45))
		match i:
			0: h.pages.medal(c + Vector2(-15, -9), 28, Ui.t("sp_frost"), true, Pages.RIM[0]); h.pages.medal(c + Vector2(17, 13), 28, Ui.t("sp_fire"), true, Hud.GOLD)
			1: h.beast(Core.BIOMES[0].boss, c + Vector2(0, 42), 88, 2.0, h.t)
			2: h.pages.medal(c, 36, Ui.t("sp_t0"), true, Pages.RIM[0])
			3: h.draw_texture_rect(Ui.t("nav_loot"), Rect2(c - Vector2(34, 34), Vector2(68, 68)), false, Color("ffd58a")); var a := c + Vector2(30, -30 - 3 * sin(h.t * 3)); h.draw_colored_polygon([a + Vector2(0, -12), a + Vector2(14, 8), a + Vector2(-14, 8)], Hud.GOOD)
		h.label(Vector2(r.position.x + 136, y + 32), L[0], 23, Hud.GOLD, Db.font_title); h.para(Vector2(r.position.x + 136, y + 57), r.size.x - 152, L[1], 19, Hud.INK, 3); y += 119; i += 1
	var w := (W - 44) / 2; y = h.y0 + 558
	h.button(Rect2(18, y, w, 58), "Anleitung neu starten", true, func(): Core.seen = {}; h.tab = "group"; h.page = 0)
	h.button(Rect2(26 + w, y, w, 58), "Geschichte lesen", true, func():
		var all: Array = []
		for k in Core.STORY: if k == 1 or Core.heard.has(k): all += Core.STORY[k]
		h.over = {k = "story", lines = all, i = 0})

# --- the people whose work is in this game --------------------------------------------------------
const MADE := [["echo", "Musik", "Für dieses Spiel komponiert. Orchester: VS Chamber Orchestra CE von Versilian Studios (CC0). Chor, Laute, Trommeln: MuseScore General von S. Christian Collins, nach Frank Wen und Michael Cowgill (MIT)."], ["whirl", "Geräusche", "Für dieses Spiel gemischt aus gemeinfreien Aufnahmen von OpenGameArt (CC0)."], ["", "Figuren, Porträts, Kacheln", "FLARE, Free/Libre Action Roleplaying Engine (CC-BY-SA 3.0)."],
	["bounty", "Symbole und Rahmen", "J. W. Bjerk, eleazzaar (CC-BY 3.0). Rahmen von Lamoot (CC-BY 3.0)."], ["fireball", "Schriften und Technik", "Cinzel und Alegreya Sans (OFL). Gebaut mit der Godot Engine (MIT)."],
	["guard", "Datenschutz", "Kein Konto, keine Werbung, keine Auswertung. Der Spielstand bleibt auf deinem Gerät. Nur die Suche nach Updates fragt GitHub."]]
func credits(y: float) -> void:
	for L in MADE:
		var tall := 104.0 if L[0] == "guard" else (122.0 if L[0] == "echo" else 74.0); var r := Rect2(18, y, h.size.x - 36, tall); h.box(r, 0.5); var c := Vector2(r.position.x + 52, r.get_center().y)
		if L[0] == "": h.pages.shine(c, Vector2(110, 90), Color(1, 0.6, 0.25, 0.3)); h.road_book.figure(4, Vector2(c.x, r.end.y - 12), 1.5, "stance", 6, h.t)
		else: h.pages.medal(c, 27, Ui.t("sp_" + L[0]), true, Pages.RIM[1])
		h.label(Vector2(r.position.x + 100, y + 31), L[1], 22, Hud.GOLD, Db.font_title, 0, r.size.x - 116); h.para(Vector2(r.position.x + 100, y + 58), r.size.x - 116, L[2], 19); y += tall + 6
