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
var wide := 0.0 # half the width of a text, on the screen
var big := false
var size := 1.0 # of a number: heavy blows are written larger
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
	s.material = unshaded if m in ["text", "warn", "cone", "chips", "venom", "puff", "smoke", "cloud"] else additive
	return s

var still := false
func _process(dt: float) -> void:
	age += dt
	if age >= life:
		if on_end.is_valid(): on_end.call()
		queue_free()
	elif mode == "text":
		position.y -= dt * (70 * (1 - age / life)); var g := get_global_transform_with_canvas(); var x := g.origin.x # the world may move on under it
		if x < wide: position.x += (wide - x) / g.get_scale().x
	if mode in ["scorch", "frost"]: # glows for a moment, cools down and fades
		var f := age / life; var g := lerpf(1.0, 0.16 if mode == "scorch" else 0.45, clampf(f * 3.2 - 0.25, 0, 1)); modulate = Color(g, g, g, minf(1, (1 - f) * 1.8) * (0.85 if g < 1 else 1.0))
		if age > life * 0.13 and still: return # it lies there and only fades
	still = age > life * 0.13; queue_redraw()

func ellipse(rad: float, n := 40) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n + 1: p.append(ActorSprite.iso(Vector2.from_angle(TAU * i / n) * rad))
	return p

func disc(rad: float, c: Color) -> void:
	var p := ellipse(maxf(rad, 0.05), 32)
	p.remove_at(p.size() - 1) # the closing point would break the triangulation
	draw_colored_polygon(p, c)

## A soft ball of light or vapour; core > 0 gives it a bright heart.
func glow(at: Vector2, rad: float, c: Color, core := 0.0) -> void:
	var z := Vector2(rad, rad) * 1.6; draw_texture_rect(Ui.t("light"), Rect2(at - z, z * 2), false, c)
	if core > 0: z *= 0.45; draw_texture_rect(Ui.t("light"), Rect2(at - z, z * 2), false, Color(c.lerp(Color.WHITE, 0.6), minf(1, c.a * core)))

## A shock wave over the ground: sharp in front, fading behind it.
func wave(rad: float, thick: float, c: Color) -> void:
	var p := PackedVector2Array(); var q := PackedColorArray(); var ix := PackedInt32Array(); var N := 48; var R := [maxf(0.0, rad - thick), rad - thick * 0.16, rad, rad + thick * 0.1]; var A := [0.0, 0.5, 1.0, 0.0]
	for i in N:
		var d := ActorSprite.iso(Vector2.from_angle(TAU * i / N)); var hot := c.lerp(Color.WHITE, 0.25)
		for j in 4: p.append(d * R[j]); q.append(Color(hot if j == 2 else c, c.a * A[j]))
		for j in 3: var a := i * 4 + j; var b := (i + 1) % N * 4 + j; ix.append_array([a, a + 1, b + 1, a, b + 1, b])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), ix, p, q)

## Glowing ground: light that fades outwards and cracks that run thin, all in one call.
func burn(rad: float, c: Color) -> void:
	var p := PackedVector2Array(); var q := PackedColorArray(); var ix := PackedInt32Array(); var hot := c.lerp(Color(1, 0.95, 0.8), 0.35)
	p.append(Vector2.ZERO); q.append(Color(c, c.a * 0.5))
	for i in 24: p.append(ActorSprite.iso(Vector2.from_angle(TAU * i / 24) * rad)); q.append(Color(c, 0)); ix.append_array([0, 1 + i, 1 + (i + 1) % 24])
	for i in 7:
		var w := i * TAU / 7 + position.x * 0.37; var at := Vector2.ZERO; var wide_was := 0.13
		for j in 4:
			var to := Vector2.from_angle(w + sin(position.y + i * 3.1 + j * 2.0) * 0.24) * rad * (0.2 + 0.22 * j) * (0.78 + 0.22 * sin(i * 5.0)); var n := (to - at).orthogonal().normalized() * minf(1, rad / 2); var wd := 0.09 * (1 - j / 3.0); var b := p.size(); var a0 := c.a * (0.85 - 0.25 * j); var a1 := c.a * (0.6 - 0.2 * j)
			for v in [at + n * wide_was, at - n * wide_was, to - n * wd, to + n * wd]: p.append(ActorSprite.iso(v))
			q.append_array([Color(hot, a0), Color(hot, a0), Color(hot, a1), Color(hot, a1)]); ix.append_array([b, b + 1, b + 2, b, b + 2, b + 3]); at = to; wide_was = wd
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), ix, p, q)

func _draw() -> void:
	var k := clampf(age / life, 0, 1)
	# shots use places in the world, which grow with every floor: draw_primitive needs no triangulation, which fails for thin shapes far out
	match mode:
		"warn":
			disc(r, Color(col, 0.16))
			disc(r * k, Color(col, 0.28))
			draw_polyline(ellipse(r), Color(col, 0.9), 2.0, true)
		"cone": # where a breath will go
			var d := pts[0]; var n := d.orthogonal().normalized() * 74 * r; var far := d * 1.25
			draw_colored_polygon([Vector2.ZERO, far - n, far + n], Color(col, 0.16)); draw_colored_polygon([Vector2.ZERO, (far - n) * k, (far + n) * k], Color(col, 0.26)); draw_polyline([far - n, Vector2.ZERO, far + n], Color(col, 0.85), 2.0, true)
		"gather": # strength runs together in somebody
			var l := PackedVector2Array(); var lc := PackedColorArray()
			for i in 26:
				var f := fmod(i * 0.618 + age * (0.7 + k * 1.3), 1.0); var w := i * 2.4 + f * 1.6; var q := Vector2(cos(w), sin(w) * 0.8) * 86 * r * (1 - f); l.append(q); l.append(q * (1.12 + 0.12 * k)); lc.append(Color(col, f * (0.35 + 0.65 * k)))
			draw_multiline_colors(l, lc, 2.4)
			glow(Vector2.ZERO, 19 * r * (0.3 + k) * (1 + 0.12 * sin(age * 22)), Color(col, 0.6 * k), 1.0)
		"thread": # life is drawn out: from pts to here
			for p in pts:
				var m := p * 0.5 + p.orthogonal() * 0.22; var l := PackedVector2Array()
				for i in 15: var f := i / 14.0; l.append(p.lerp(m, f).lerp(m.lerp(Vector2.ZERO, f), f) + p.orthogonal().normalized() * sin(f * 9 - age * 9) * 3 * sin(PI * f))
				draw_polyline(l, Color(col, 0.55 * minf(1, k * 3) * minf(1, (1 - k) * 6) * r), 2.0 + 1.5 * r, true)
				for i in 5: var f := fmod(i / 5.0 + age * 1.1, 1.0) * 14; glow(l[int(f)].lerp(l[mini(14, int(f) + 1)], f - int(f)), 4.6 * r, Color(col, minf(1, (1 - k) * 6)), 1.0)
		"jet": # breath, from here to pts[0], ever wider
			var n := pts[0].orthogonal().normalized()
			for i in 34:
				var f := k * 1.7 - i * 0.021
				if f > 0 and f < 1.15: glow(pts[0] * f + n * sin(i * 2.4) * 62 * f * r, (6 + 24 * f) * r, Color(col.lerp(Color.WHITE, maxf(0, 0.35 - f)), 0.42 * (1.15 - f)))
		"ring":
			var e := 1 - pow(1 - k, 3)
			wave(r * e, maxf(0.04, r * e * (0.42 - 0.2 * k)), Color(col, (1 - k) * 0.75))
		"bolt":
			for w in [[7.0, 0.25], [2.5, 1.0]]:
				draw_polyline(pts, Color(col, w[1] * (1 - k)), w[0], true)
		"motes":
			for i in 10:
				var a := i * 2.4 + position.x
				var q := Vector2(cos(a) * r * 26 * (0.3 + k), sin(a) * r * 13 * (0.3 + k) - k * 46 * (0.5 + 0.1 * i) + 40 * k * k)
				var z := (0.6 + 0.5 * fmod(i * 0.618, 1.0)) * (1 - k); glow(q, 4.4 * z, Color(col, 0.7 * (1 - k)), 1.4)
		"spray": # thrown away from the blow, falls to the ground
			for i in pts.size():
				var v := pts[i]; var q := v * k * r + Vector2(0, 60 * k * k); draw_line(q, q - v * 0.13 * (1 - k), Color(col.lerp(Color.WHITE, 0.5 * (1 - k)), 1 - k), 2.4 * (1 - k) + 0.4)
		"chips": # splinters fly in a bow, jump once and stay lying; pts = way over the ground, r = how high they start
			var l := PackedVector2Array(); var lc := PackedColorArray(); var fade := minf(1, (1 - k) * 3)
			for i in pts.size():
				var up := 90.0 + 70 * fmod(i * 0.618, 1.0); var t1 := (up + sqrt(up * up + 1400 * r)) / 700; var t2 := t1 + up * 0.7 / 700; var h := 0.0; var on := minf(age, t2)
				if age < t1: h = r + up * age - 350 * age * age
				elif age < t2: h = up * 0.35 * (age - t1) - 350 * (age - t1) * (age - t1)
				var way := minf(on, t1) + (on - minf(on, t1)) * 0.4; var q := pts[i] * way + Vector2(0, r - h); var w := i * 2.4 + on * (9 + i % 5) * (1 if i % 2 else -1); var d := Vector2(cos(w), sin(w) * (0.8 if age < t2 else 0.4)) * (1.6 + 1.7 * fmod(i * 0.37, 1.0))
				l.append(q - d); l.append(q + d); lc.append(Color(col.darkened(0.35 * fmod(i * 0.73, 1.0)), fade))
			draw_multiline_colors(l, lc, 2.2)
		"claws": # three furrows torn beside each other
			var head := 1 - pow(1 - minf(1, k * 2.4), 2); var tail := clampf(k * 1.6 - 0.6, 0, 1); var d := pts[0] * r; var n := d.orthogonal().normalized()
			for i in 3:
				var o := n * (i - 1) * 9 * r + d.normalized() * absf(i - 1) * -7; var a := o + d * (tail - 0.5); var b := o + d * (head - 0.5); var m := (a + b) / 2 + n * 4 * r; var th := n * 1.5 * r * (1 - 0.4 * k) * minf(1, k * 5)
				if head - tail > 0.06: draw_primitive([a, m + th, b, m - th], [Color(col, 0.2 * (1 - k)), Color(col.lerp(Color.WHITE, 0.5), 1 - k * k), Color(col.lerp(Color.WHITE, 0.8), 1 - k * k), Color(col, 1 - k * k)], [])
		"flare": # the flash of the hit
			var s := pow(r, 0.7) * (0.55 + 0.6 * k); var a := pow(1 - k, 2.0); var turn := fmod(position.x * 0.71 + position.y * 0.37, 1.0) * 1.1 - 0.55
			for i in 5: # a burst, no star: every ray has its own length
				var d := Vector2.from_angle(turn + i * TAU / 5 + 0.5 * sin(i * 2.3)) * Vector2(1, 0.8) * (15 + 9 * fmod(i * 0.618 + position.x * 0.13, 1.0)) * s; var n := d.orthogonal().normalized() * 2.6 * s * (1 - k)
				if n.length() > 0.2: draw_primitive([n, d, -n], [Color(col.lerp(Color.WHITE, 0.6), a), Color(col, 0), Color(col.lerp(Color.WHITE, 0.6), a)], [])
			glow(Vector2.ZERO, 10 * s * (1 - 0.5 * k), Color(col, a * 0.8), 1.2)
		"slash": # the blade draws its path, bright at the edge and thin at the tail
			var head := 1 - pow(1 - minf(1, k * 1.9), 2); var tail := clampf(k * 1.7 - 0.55, 0, 1); var p := PackedVector2Array(); var w := PackedVector2Array(); var cp := PackedColorArray(); var cw := PackedColorArray(); var turn := signf(pts[0].y) if pts[0].y != 0 else 1.0
			for i in 15:
				var q := lerpf(tail, head, i / 14.0); var a: float = pts[0].x + turn * (q - 0.5) * 3.2; var d := Vector2.from_angle(a) * Vector2(1, 0.72); var f := i / 14.0; var c := Color(col.lerp(Color.WHITE, 0.7 * f), f * f * 0.85 * (1 - k * k))
				p.append(d * 33 * r); w.append(d * (33 - 17 * sin(PI * minf(0.98, 0.15 + f * 0.8))) * r); cp.append(c); cw.append(Color(c, c.a * 0.15))
			if head - tail > 0.05: for i in 14: draw_primitive([p[i], p[i + 1], w[i + 1], w[i]], [cp[i], cp[i + 1], cw[i + 1], cw[i]], [])
		"streak": # follows the shot, thin at its tail
			var q := pts[0].lerp(pts[1], minf(1, k * 2.1)); var p := pts[0].lerp(pts[1], clampf(k * 2.1 - 0.55, 0, 0.96)); var n := (pts[1] - pts[0]).orthogonal().normalized() * 2.6 * (1 - k)
			if q.distance_to(p) > 2 and n.length() > 0.25: draw_primitive([p, q + n, q - n], [Color(col, 0), Color(col.lerp(Color.WHITE, 0.4), 0.7 * (1 - k)), Color(col.lerp(Color.WHITE, 0.4), 0.7 * (1 - k))], [])
		"puff": # dust or snow from under a foot
			for i in 3: var z := Vector2(13 + 19 * k - 2 * i, 9 + 12 * k - i) * r; draw_texture_rect(Ui.t("light"), Rect2(Vector2(5 * i - 8 * k, -9 * k * (0.6 + i * 0.5)) * r - z, z * 2), false, Color(col, col.a * (1 - k) * minf(1, k * 8)))
		"smoke": # ash that rises from the fallen
			for i in 9: var a := i * 2.1 + position.x; glow(Vector2(cos(a) * 16 * r * (0.5 + k) + sin(k * 5 + i) * 4, sin(a) * 7 * r - k * (26 + 7 * i)), (5.0 - 0.3 * i) * (1 - 0.5 * k) + 0.4, Color(col, (1 - k) * minf(1, k * 8) * 0.55))
		"comet": # falls out of the sky, tail first thin then wide
			var q := pts[0].lerp(pts[1], k * k); var b := pts[0].lerp(pts[1], maxf(0, k * k - 0.45)); var n := (pts[1] - pts[0]).orthogonal().normalized() * 9 * r
			if q.distance_to(b) > 3: draw_primitive([b, q + n, q - n], [Color(col, 0), Color(col, 0.75), Color(col, 0.75)], []); draw_primitive([b.lerp(q, 0.4), q + n * 0.45, q - n * 0.45], [Color(1, 1, 1, 0), Color(1, 1, 0.8, 0.9), Color(1, 1, 0.8, 0.9)], [])
			glow(q, 15 * r, Color(col, 1), 1.0)
		"scorch", "frost": # what stays on the ground for a while
			var e := minf(1, k * 9); burn(r * e, col); if mode == "frost": disc(r * e * 0.75, Color(col, 0.12))
		"beam": # light from above, like a blade
			var w := 13 * r * sin(PI * minf(0.97, 0.12 + k * 0.88)); var top := Vector2(0, -330); var a := 1 - k * k
			draw_polygon([top + Vector2(-w * 0.4, 0), top + Vector2(w * 0.4, 0), Vector2(w, -8), Vector2(0, 5), Vector2(-w, -8)], [Color(col, 0), Color(col, 0), Color(col, 0.6 * a), Color(col, 0.8 * a), Color(col, 0.6 * a)])
			draw_polygon([top, Vector2(w * 0.35, -6), Vector2(0, 2), Vector2(-w * 0.35, -6)], [Color(1, 1, 1, 0), Color(1, 1, 1, 0.9 * a), Color(1, 1, 1, a), Color(1, 1, 1, 0.9 * a)])
		"swirl": # wind around somebody
			for i in 3:
				var p := PackedVector2Array(); var c := PackedColorArray()
				for j in 16: var f := j / 15.0; var w := k * 11 + i * TAU / 3 - f * 2.4; p.append(Vector2(cos(w) * 24 * r * (1 - f * 0.25), sin(w) * 11 * r - k * 40 - i * 13 + 14)); c.append(Color(col, (1 - f) * (1 - k) * 0.9))
				draw_polyline_colors(p, c, 2.6, true)
		"dome": # a shell of light
			var g := minf(1, k * 6); var a := minf(1, (1 - k) * 3); var p := PackedVector2Array()
			for i in 25: var w := PI + PI * i / 24; p.append(Vector2(cos(w) * 30, sin(w) * 62 + 6) * r * g)
			var u := p.duplicate(); for i in 13: var w := PI * i / 12; u.append(Vector2(cos(w) * 30, sin(w) * 11 + 6) * r * g)
			draw_colored_polygon(u.slice(0, 25) + u.slice(26, 37), Color(col, 0.13 * a)); p.append_array(u.slice(26, 38)); p.append(p[0]); draw_polyline(p, Color(col.lerp(Color.WHITE, 0.3), 0.6 * a), 1.8, true)
			var x := fmod(age * 0.9, 1.0) * 2 - 1; draw_line(Vector2(x * 24, -sqrt(1 - x * x) * 56 + 6) * r * g, Vector2(x * 27, 8 + sqrt(1 - x * x) * 7) * r * g, Color(1, 1, 1, 0.35 * a), 3.0, true)
		"aegis": # four shields of light that turn around somebody
			var up := minf(1, k * 9) * minf(1, (1 - k) * 5)
			for i in 4:
				var w := k * life * 2.4 + i * TAU / 4; var f := sin(w); var c := Vector2(cos(w) * 27, f * 9 - 22 + 14 * (1 - up)) * r; var x := (3.0 + 7.5 * absf(f)) * r; var a := up * (0.5 + 0.4 * f)
				var P := PackedVector2Array([c + Vector2(-x, -13 * r), c + Vector2(0, -16 * r), c + Vector2(x, -13 * r), c + Vector2(x * 0.9, 3 * r), c + Vector2(0, 17 * r), c + Vector2(-x * 0.9, 3 * r)])
				draw_colored_polygon(P, Color(col, a * 0.3)); P.append(P[0]); draw_polyline(P, Color(col, a * 0.85), 1.5, true); draw_line(c + Vector2(0, -13 * r), c + Vector2(0, 13 * r), Color(col, a * 0.5), 1.4, true); draw_line(c + Vector2(-x * 0.8, -3 * r), c + Vector2(x * 0.8, -3 * r), Color(col, a * 0.5), 1.4, true)
		"sigil": # a sign on the ground: two circles, a star between them, runes that wander
			var a := minf(1, k * 7) * (1 - k * k); var R := 118.0 * r * (0.6 + 0.4 * (1 - pow(1 - minf(1, k * 4), 3))); var turn := k * 1.1; var flat := Vector2(1, 0.5)
			for q in [1.0, 0.86]: draw_polyline(PackedVector2Array(range(49).map(func(i): return Vector2.from_angle(i * TAU / 48) * R * q * flat)), Color(col, a * 0.7), 1.8, true)
			for q in 2: draw_polyline(PackedVector2Array(range(5).map(func(i): return Vector2.from_angle(turn + q * PI / 4 + i * TAU / 4) * R * 0.86 * flat)), Color(col, a * 0.5), 1.5, true)
			for i in 24: var v := Vector2.from_angle(-turn * 0.7 + i * TAU / 24); draw_line(v * R * 0.885 * flat, v.rotated(0.05 * (i % 3 - 1)) * R * (0.95 + 0.02 * (i % 2)) * flat, Color(col, a * 0.55), 1.5, true)
			draw_colored_polygon(PackedVector2Array(range(32).map(func(i): return Vector2.from_angle(i * TAU / 32) * R * flat)), Color(col, a * 0.07))
		"venom": # a pool on the ground; bubbles rise in it and burst
			var a := minf(1, k * 8) * minf(1, (1 - k) * 3); var R := 1.15 * r * (0.5 + 0.5 * minf(1, k * 6)); var P := ellipse(R, 28); P.remove_at(P.size() - 1)
			for i in P.size(): P[i] *= 1 + 0.12 * sin(i * 1.35 + position.x) + 0.04 * sin(age * 3 + i)
			draw_colored_polygon(P, Color(col.darkened(0.55), 0.62 * a)); P.append(P[0]); draw_polyline(P, Color(col, 0.75 * a), 1.8, true)
			for i in 8:
				var f := fmod(age * (0.8 + 0.09 * i) + i * 0.377, 1.0); var c := ActorSprite.iso(Vector2.from_angle(i * 2.4) * R * (0.2 + 0.6 * fmod(i * 0.618, 1.0)))
				if f < 0.8: draw_circle(c - Vector2(0, 3 * f), 5.5 * f, Color(col.lightened(0.25), 0.75 * a), true, -1, true); draw_circle(c - Vector2(1.4 * f, 3 * f + 1.6 * f), 1.6 * f, Color(1, 1, 0.9, 0.8 * a), true, -1, true)
				else: draw_arc(c - Vector2(0, 3), 5 + 18 * (f - 0.8), 0, TAU, 14, Color(col.lightened(0.3), (1 - f) * 4 * a), 1.3, true)
		"charge": # small lightning that will not leave somebody
			var a := minf(1, (1 - k) * 3); var beat := int(age * 16)
			for i in 3:
				var L := PackedVector2Array(); var w := age * 3.2 + i * TAU / 3; var at := Vector2(cos(w) * 15, sin(w) * 6 - 26 + 9 * sin(w * 0.7 + i)) * r
				for j in 5: var q := fmod(sin(beat * 12.9 + i * 78.2 + j * 37.7) * 4375.5, 1.0); L.append(at + Vector2((j - 2) * 3.4, 6 * q * (0.3 if j in [0, 4] else 1.0)).rotated(w * 0.6 + i))
				if (beat / 3 + i) % 3 < 2: draw_polyline(L, Color(col, 0.3 * a), 2.2, true); draw_polyline(L, Color(col.lightened(0.5), 0.6 * a), 0.8, true)
		"cloud": # hangs over the ground and drifts apart
			for i in 9: var w := i * 2.4 + position.x; var q := Vector2(cos(w) * 30, sin(w) * 12) * r * (0.35 + 0.65 * k) * (0.5 + 0.06 * i) + Vector2(sin(age * 1.7 + i) * 4, -10 - k * 16); glow(q, (13 + 4 * sin(i * 1.7)) * r * (0.7 + 0.5 * k), Color(col, 0.3 * minf(1, k * 6) * (1 - k)))
		"rays": # a crown of light behind somebody
			for i in 10: var d := Vector2.from_angle(i * TAU / 10 + age * 0.5); var n := d.orthogonal() * 3.2; var l := (34 + 10 * (i % 2)) * r * minf(1, k * 5); draw_polygon([n, d * l, -n], [Color(col, 0.5 * (1 - k)), Color(col, 0), Color(col, 0.5 * (1 - k))])
		"flakes": # driven snow
			var l := PackedVector2Array(); var lc := PackedColorArray()
			for i in 34:
				var f := fmod(i * 0.618 + age * (0.9 + 0.3 * sin(i)), 1.0); var w := i * 2.4 + age * 5; var q := Vector2(cos(w) * 92 * (0.25 + 0.75 * fmod(i * 0.37, 1.0)), sin(w) * 38 * (0.25 + 0.75 * fmod(i * 0.37, 1.0)) - 80 * (1 - f)) * r; var v := Vector2(-sin(w) * 9, cos(w) * 4 + 5); l.append(q); l.append(q - v); lc.append(Color(col, minf(1, minf(k * 6, (1 - k) * 4)) * sin(PI * f) * 0.9))
			draw_multiline_colors(l, lc, 2.0)
		"text":
			var fs := 26 if big else 18
			var sc := 1.0 + (0.7 if big else 0.5) * maxf(0, 1 - age * 7)
			draw_set_transform(Vector2.ZERO, 0, Vector2(sc, sc) * 0.62 * size)
			var a := minf(1, (1 - k) * 2.2)
			var w := Db.font_text.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string_outline(Db.font_text, Vector2(-w / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, a * 0.85))
			draw_string(Db.font_text, Vector2(-w / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col, a))
