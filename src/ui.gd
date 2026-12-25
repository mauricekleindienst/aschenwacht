class_name Ui
## Shared drawing helpers for the painted interface.

static var cache := {}

static func t(n: String) -> Texture2D:
	if not cache.has(n): cache[n] = load("res://assets/ui/%s.png" % n)
	return cache[n]

static func nine(ci: CanvasItem, n: String, r: Rect2, m: float, k := 1.0, c := Color.WHITE) -> void:
	var tx := t(n); var s := tx.get_size(); var M := m * k
	var sx := [0.0, m, s.x - m, s.x]; var sy := [0.0, m, s.y - m, s.y]
	var dx := [r.position.x, r.position.x + M, r.end.x - M, r.end.x]; var dy := [r.position.y, r.position.y + M, r.end.y - M, r.end.y]
	for y in 3:
		for x in 3:
			if dx[x + 1] > dx[x] and dy[y + 1] > dy[y]:
				ci.draw_texture_rect_region(tx, Rect2(dx[x], dy[y], dx[x + 1] - dx[x], dy[y + 1] - dy[y]), Rect2(sx[x], sy[y], sx[x + 1] - sx[x], sy[y + 1] - sy[y]), c)

## Stone panel with a bronze frame.
static func panel(ci: CanvasItem, r: Rect2, shade := 0.55, thin := false) -> void:
	ci.draw_texture_rect(t("stone"), r, true, Color(shade, shade * 0.94, shade * 0.9))
	for i in 5: # darker towards the rim
		ci.draw_rect(r.grow(-i * 7 - 3), Color(0, 0, 0, 0.13 - i * 0.022), false, 8)
	if thin: nine(ci, "frame_thin", r.grow(5), 19)
	else: nine(ci, "frame", r.grow(8), 24, 1.25)

## Wooden plate with pointed metal ends.
static func plate(ci: CanvasItem, r: Rect2, n := "btn", c := Color.WHITE) -> void:
	var tx := t(n); var k := r.size.y / 54.0; var cap := 36.0
	ci.draw_texture_rect_region(tx, Rect2(r.position, Vector2(cap * k, r.size.y)), Rect2(0, 0, cap, 54), c)
	ci.draw_texture_rect_region(tx, Rect2(r.position + Vector2(cap * k, 0), Vector2(r.size.x - 2 * cap * k, r.size.y)), Rect2(cap, 0, 213, 54), c)
	ci.draw_texture_rect_region(tx, Rect2(r.end.x - cap * k, r.position.y, cap * k, r.size.y), Rect2(285 - cap, 0, cap, 54), c)

## Round cut-out of a square picture.
static func disc(ci: CanvasItem, c: Vector2, r: float, tx: Texture2D, col := Color.WHITE) -> void:
	var p := PackedVector2Array(); var uv := PackedVector2Array()
	for i in 40:
		var d := Vector2.from_angle(TAU * i / 40)
		p.append(c + d * r); uv.append(Vector2(0.5, 0.5) + d * 0.5)
	ci.draw_polygon(p, [col], uv, tx)

static func ring(ci: CanvasItem, c: Vector2, r: float, col := Color.WHITE) -> void:
	var s := r / 0.845
	ci.draw_texture_rect(t("ring"), Rect2(c - Vector2(s, s), Vector2(s, s) * 2), false, col)

static func medal(ci: CanvasItem, c: Vector2, r: float, pic: String, on := true, rim := Color.WHITE) -> void:
	ci.draw_circle(c + Vector2(0, 4), r * 1.2, Color(0, 0, 0, 0.45))
	disc(ci, c, r, t("sp_" + pic), Color.WHITE if on else Color(0.3, 0.3, 0.33))
	ring(ci, c, r, rim if on else rim.darkened(0.45))

static func meter(ci: CanvasItem, r: Rect2, v: float, c: Color) -> void:
	ci.draw_rect(r, Color(0.02, 0.015, 0.02, 0.92))
	var f := Rect2(r.position + Vector2(2, 2), Vector2((r.size.x - 4) * clampf(v, 0, 1), r.size.y - 4))
	if f.size.x > 0.5:
		ci.draw_polygon([f.position, Vector2(f.end.x, f.position.y), f.end, Vector2(f.position.x, f.end.y)], [c.lightened(0.25), c.lightened(0.25), c.darkened(0.45), c.darkened(0.45)])
		ci.draw_rect(Rect2(f.position, Vector2(f.size.x, 2)), Color(1, 1, 1, 0.25))
	nine(ci, "frame_thin", r.grow(6), 19, 0.9)
