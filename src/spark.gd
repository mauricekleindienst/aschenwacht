class_name Spark
extends Node2D
## Short-lived drawn effects: warning circles, shock rings, lightning, floating numbers, beams.

var mode := ""
var life := 1.0
var age := 0.0
var r := 1.0
var col := Color.WHITE
var pts: PackedVector2Array
var text := ""
var big := false
var on_end: Callable
static var unshaded: CanvasItemMaterial
static var additive: CanvasItemMaterial

static func make(m: String, at: Vector2, l: float, c: Color) -> Spark:
	if unshaded == null:
		unshaded = CanvasItemMaterial.new(); unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		additive = CanvasItemMaterial.new(); additive.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var s := Spark.new()
	s.mode = m; s.position = at; s.life = l; s.col = c
	s.material = unshaded if m in ["text", "warn"] else additive
	return s

func _process(dt: float) -> void:
	age += dt
	if age >= life:
		if on_end.is_valid(): on_end.call()
		queue_free()
	elif mode == "text": position.y -= dt * (70 * (1 - age / life))
	queue_redraw()

func ellipse(rad: float, n := 40) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n + 1: p.append(ActorSprite.iso(Vector2.from_angle(TAU * i / n) * rad))
	return p

func disc(rad: float, c: Color) -> void:
	var p := ellipse(maxf(rad, 0.05), 32)
	p.remove_at(p.size() - 1) # the closing point would break the triangulation
	draw_colored_polygon(p, c)

func _draw() -> void:
	var k := clampf(age / life, 0, 1)
	match mode:
		"warn":
			disc(r, Color(col, 0.16))
			disc(r * k, Color(col, 0.28))
			draw_polyline(ellipse(r), Color(col, 0.9), 2.0, true)
		"ring":
			var e := 1 - pow(1 - k, 3)
			draw_polyline(ellipse(r * e), Color(col, (1 - k) * 0.9), 7 * (1 - k) + 1, true)
			disc(r * e, Color(col, (1 - k) * 0.2))
		"bolt":
			for w in [[7.0, 0.25], [2.5, 1.0]]:
				draw_polyline(pts, Color(col, w[1] * (1 - k)), w[0], true)
		"motes":
			for i in 10:
				var a := i * 2.4 + position.x
				var q := Vector2(cos(a) * r * 26 * (0.3 + k), sin(a) * r * 13 * (0.3 + k) - k * 46 * (0.5 + 0.1 * i) + 40 * k * k)
				draw_circle(q, 2.6 * (1 - k), Color(col, 1 - k))
		"spray": # thrown away from the blow, falls to the ground
			for i in pts.size():
				var v := pts[i]; var q := v * k * r + Vector2(0, 60 * k * k); draw_line(q, q - v * 0.13 * (1 - k), Color(col.lerp(Color.WHITE, 0.5 * (1 - k)), 1 - k), 2.4 * (1 - k) + 0.4)
		"flare": # the flash of the hit
			var s := r * (0.5 + 0.8 * k); var a := pow(1 - k, 1.5)
			for q in [[Vector2(26, 0), 3.4], [Vector2(0, 20), 3.0], [Vector2(12, 11), 2.0], [Vector2(12, -11), 2.0]]:
				var n: Vector2 = q[0].orthogonal().normalized() * q[1]; draw_colored_polygon([q[0] * s, n * s, -q[0] * s, -n * s], Color(col.lerp(Color.WHITE, 0.6), a))
			draw_circle(Vector2.ZERO, 8 * s, Color(col, a * 0.5))
		"slash": # the blade draws its path, bright at the edge and thin at the tail
			var head := 1 - pow(1 - minf(1, k * 1.9), 2); var tail := clampf(k * 1.7 - 0.55, 0, 1); var p := PackedVector2Array(); var w := PackedVector2Array(); var cp := PackedColorArray(); var cw := PackedColorArray(); var turn := signf(pts[0].y) if pts[0].y != 0 else 1.0
			for i in 15:
				var q := lerpf(tail, head, i / 14.0); var a: float = pts[0].x + turn * (q - 0.5) * 3.2; var d := Vector2.from_angle(a) * Vector2(1, 0.72); var f := i / 14.0; var c := Color(col.lerp(Color.WHITE, 0.7 * f), f * f * 0.85 * (1 - k * k))
				p.append(d * 33 * r); w.append(d * (33 - 11 * sin(PI * minf(0.98, 0.15 + f * 0.8))) * r); cp.append(c); cw.append(Color(c, c.a * 0.15))
			if head - tail > 0.05: for i in 14: draw_polygon([p[i], p[i + 1], w[i + 1], w[i]], [cp[i], cp[i + 1], cw[i + 1], cw[i]])
		"streak": # follows the shot, thin at its tail
			var q := pts[0].lerp(pts[1], minf(1, k * 2.1)); var p := pts[0].lerp(pts[1], clampf(k * 2.1 - 0.55, 0, 0.96)); var n := (pts[1] - pts[0]).orthogonal().normalized() * 2.6 * (1 - k)
			if q.distance_to(p) > 2: draw_polygon([p, q + n, q - n], [Color(col, 0), Color(col.lerp(Color.WHITE, 0.4), 0.7 * (1 - k)), Color(col.lerp(Color.WHITE, 0.4), 0.7 * (1 - k))])
		"smoke": # ash that rises from the fallen
			for i in 9: var a := i * 2.1 + position.x; draw_circle(Vector2(cos(a) * 16 * r * (0.5 + k) + sin(k * 5 + i) * 4, sin(a) * 7 * r - k * (26 + 7 * i)), (3.4 - 0.2 * i) * (1 - k) + 0.4, Color(col, (1 - k) * 0.7))
		"text":
			var fs := 26 if big else 18
			var sc := 1.0 + (0.7 if big else 0.5) * maxf(0, 1 - age * 7)
			draw_set_transform(Vector2.ZERO, 0, Vector2(sc, sc) * 0.62)
			var a := minf(1, (1 - k) * 2.2)
			var w := Db.font_text.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string_outline(Db.font_text, Vector2(-w / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, a * 0.85))
			draw_string(Db.font_text, Vector2(-w / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col, a))
