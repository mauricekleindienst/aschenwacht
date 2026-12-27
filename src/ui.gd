class_name Ui
## Shared drawing helpers for the painted interface.

static var cache := {}

static var sheet: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sheet.json"))
static var page: Texture2D
## A picture of the interface. Nearly all of them lie on one sheet (tools/build_sheet.py), so that a whole page of them costs a few draw calls.
static func t(n: String) -> Texture2D:
	if not cache.has(n): cache[n] = piece(Rect2(sheet[n][0], sheet[n][1], sheet[n][2], sheet[n][3])) if sheet.has(n) else load("res://assets/ui/%s.png" % n)
	return cache[n]
static func piece(r: Rect2) -> AtlasTexture:
	if page == null: page = load("res://assets/ui/sheet.png")
	var a := AtlasTexture.new(); a.atlas = page; a.region = r; return a
static func inside(tx: Texture2D, uv: PackedVector2Array) -> PackedVector2Array: # from the picture to its place on the sheet
	if not tx is AtlasTexture: return uv
	var r: Rect2 = tx.region; var s: Vector2 = tx.atlas.get_size(); var o := PackedVector2Array()
	for q in uv: o.append((r.position + q * r.size) / s)
	return o
static func fill(ci: CanvasItem, r: Rect2, c: Color) -> void: # a plain rectangle, from the same sheet
	ci.draw_texture_rect(t("white"), r, false, c)

static func nine(ci: CanvasItem, n: String, r: Rect2, m: float, k := 1.0, c := Color.WHITE) -> void:
	var tx := t(n); var s := tx.get_size(); var M := m * k
	var sx := [0.0, m, s.x - m, s.x]; var sy := [0.0, m, s.y - m, s.y]
	var dx := [r.position.x, r.position.x + M, r.end.x - M, r.end.x]; var dy := [r.position.y, r.position.y + M, r.end.y - M, r.end.y]
	for y in 3:
		for x in 3:
			if dx[x + 1] > dx[x] and dy[y + 1] > dy[y]:
				ci.draw_texture_rect_region(tx, Rect2(dx[x], dy[y], dx[x + 1] - dx[x], dy[y + 1] - dy[y]), Rect2(sx[x], sy[y], sx[x + 1] - sx[x], sy[y + 1] - sy[y]), c)

const SKIN := ["card", "lit", "btn", "main", "off", "pop", "tabon", "pick", "rail", "fill", "slot0", "slot1", "slot2", "slot3", "slot4", "trough", "rim"]
## A surface from the painted sheet (tools/build_skin.py). Corners keep their size, everything else stretches.
static func skin(ci: CanvasItem, n: String, r: Rect2, c := Color.WHITE, k := 0.5) -> void:
	var i := SKIN.find(n); if i < 0: return
	var m := 40.0; k = minf(k, minf(r.size.x, r.size.y) / 96.0); var M := m * k; var o := Vector2(i % 4, i / 4) * 96; var tx := t("skin")
	var sx := [0.0, m, 96 - m, 96.0]; var dx := [r.position.x, r.position.x + M, r.end.x - M, r.end.x]; var dy := [r.position.y, r.position.y + M, r.end.y - M, r.end.y]
	for y in 3: for x in 3: if dx[x + 1] > dx[x] and dy[y + 1] > dy[y]: ci.draw_texture_rect_region(tx, Rect2(dx[x], dy[y], dx[x + 1] - dx[x], dy[y + 1] - dy[y]), Rect2(o + Vector2(sx[x], sx[y]), Vector2(sx[x + 1] - sx[x], sx[y + 1] - sx[y])), c)

## The dark wall behind the lower half, with a lit edge.
static func wall(ci: CanvasItem, r: Rect2) -> void:
	var e := r.position.y; var w := r.size.x; var g := Color("ffc56a")
	ci.draw_polygon([Vector2(0, e - 26), Vector2(w, e - 26), Vector2(w, e), Vector2(0, e)], [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.7), Color(0, 0, 0, 0.7)]); ci.draw_texture_rect(t("wall"), r, false)
	for s in [-1, 1]: ci.draw_polygon([Vector2(w / 2, e), Vector2(w / 2 + s * w * 0.52, e), Vector2(w / 2 + s * w * 0.52, e + 2), Vector2(w / 2, e + 2)], [g, Color(g, 0.12), Color(g, 0.12), g])
	for q in [[9.0, Color("0a090d")], [7.0, g], [4.0, Color("8a3d10")]]: ci.draw_colored_polygon([Vector2(w / 2 - q[0], e + 1), Vector2(w / 2, e + 1 - q[0]), Vector2(w / 2 + q[0], e + 1), Vector2(w / 2, e + 1 + q[0])], q[1])

static func veil(ci: CanvasItem, r: Rect2, a: float, from := 0.0) -> void: # the same wall again: what lies under it comes out of the dark, without an edge
	var k := clampf((from - r.position.y) / r.size.y, 0, 1); var s := t("wall").get_size(); ci.draw_texture_rect_region(t("wall"), Rect2(r.position + Vector2(0, r.size.y * k), Vector2(r.size.x, r.size.y * (1 - k))), Rect2(0, s.y * k, s.x, s.y * (1 - k)), Color(1, 1, 1, a))

static func panel(ci: CanvasItem, r: Rect2, _shade := 0.55, _thin := false) -> void:
	skin(ci, "pop", r.grow(6), Color.WHITE, 0.62)

## Wooden plate with pointed metal ends.
static func plate(ci: CanvasItem, r: Rect2, n := "btn", c := Color.WHITE) -> void:
	var tx := t(n); var k := r.size.y / 54.0; var cap := 36.0
	ci.draw_texture_rect_region(tx, Rect2(r.position, Vector2(cap * k, r.size.y)), Rect2(0, 0, cap, 54), c)
	ci.draw_texture_rect_region(tx, Rect2(r.position + Vector2(cap * k, 0), Vector2(r.size.x - 2 * cap * k, r.size.y)), Rect2(cap, 0, 213, 54), c)
	ci.draw_texture_rect_region(tx, Rect2(r.end.x - cap * k, r.position.y, cap * k, r.size.y), Rect2(285 - cap, 0, cap, 54), c)

## Round cut-out of a square picture.
static func disc(ci: CanvasItem, c: Vector2, r: float, n: String, col := Color.WHITE) -> void:
	ci.draw_texture_rect(t("o_" + n), Rect2(c - Vector2(r, r), Vector2(r, r) * 2), false, col)

## Discs, rims and their shine. All of them come from one picture, so that any number in a row costs a single call.
static func spot(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var big := r > 14; var s := r * (64 / 60.0 if big else 16 / 14.5); ci.draw_texture_rect_region(t("rounds"), Rect2(c - Vector2(s, s), Vector2(s, s) * 2), Rect2(256, 0, 128, 128) if big else Rect2(384, 0, 32, 32), col)
static func rim(ci: CanvasItem, c: Vector2, r: float, col: Color, gleam := 0.0) -> void: # `r` = the middle of the metal
	var s := r * 64 / 57.0; var b := Rect2(c - Vector2(s, s), Vector2(s, s) * 2); ci.draw_texture_rect_region(t("rounds"), b, Rect2(0, 0, 128, 128), col)
	if gleam > 0: ci.draw_texture_rect_region(t("rounds"), b, Rect2(128, 0, 128, 128), Color(1, 1, 1, gleam))

static func ring(ci: CanvasItem, c: Vector2, r: float, col := Color.WHITE) -> void:
	var s := r / 0.845
	ci.draw_texture_rect(t("ring"), Rect2(c - Vector2(s, s), Vector2(s, s) * 2), false, col)

static func medal(ci: CanvasItem, c: Vector2, r: float, pic: String, on := true, rim := Color.WHITE) -> void:
	ci.draw_circle(c + Vector2(0, 4), r * 1.2, Color(0, 0, 0, 0.45))
	disc(ci, c, r, "sp_" + pic, Color.WHITE if on else Color(0.3, 0.3, 0.33))
	ring(ci, c, r, rim if on else rim.darkened(0.45))

static func meter(ci: CanvasItem, r: Rect2, v: float, c: Color) -> void:
	r = r.grow(1); skin(ci, "rail", r); r = r.grow(-2); var w := r.size.x * clampf(v, 0, 1)
	if w >= 1: skin(ci, "fill", Rect2(r.position, Vector2(maxf(w, r.size.y * 0.7), r.size.y)), c)
