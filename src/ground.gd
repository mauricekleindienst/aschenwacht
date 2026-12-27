class_name Ground extends RefCounted
## Draws the cells of Land: floors on their levels, the faces between them, bridges, stairs, and whatever fills the deep.
const DEEP := 118.0 # picture points down to where nothing can be seen any more
const POOL_LOW := 9.0 # so far below its level lies the surface
const CHUNK := 7 # columns in one mesh
const L := Vector2(-32, 0)
const T := Vector2(0, -16)
const E := Vector2(32, 0)
const S := Vector2(0, 16)
## Where rock takes its picture from: the solid part of a cliff facing the party: tile, from x, to x, lowest point, height. Halls use the masonry of the pits.
const FACE := {cave = [69, -10, 20, -10, 78], grassland = [53, -12, 14, -12, 50], snowplains = [49, -10, 10, 0, 72]}
## Colours of what lies in the deep, by region: dark, bright, whether it glows by itself
const FLUID := {0: [Color("0d2a33"), Color("4fa3a8"), 0.0], 1: [Color("140c2c"), Color("6f58c8"), 0.25], 2: [Color("12300a"), Color("a6e63c"), 0.55], 3: [Color("5a0c02"), Color("ffb03a"), 1.0], 4: [Color("08233f"), Color("9fe0ff"), 0.15], 5: [Color("4a1004"), Color("ff9a3a"), 0.9], 6: [Color("0a2038"), Color("a8d4ff"), 0.0],
	10: [Color("05302c"), Color("5cf0d0"), 0.45], 11: [Color("40102c"), Color("ff8ad0"), 0.45], 12: [Color("2a0204"), Color("c81c1c"), 0.25], 13: [Color("041a4a"), Color("58c0ff"), 1.0], 14: [Color("4a2c04"), Color("ffdc64"), 0.8], 15: [Color("08300a"), Color("8cff60"), 0.9], 16: [Color("140c3c"), Color("b48cff"), 0.3]}
const LIQUID := """shader_type canvas_item;
render_mode %s;
uniform vec3 dark; uniform vec3 bright; uniform float glow = 0.0;
uniform sampler2D grain : repeat_enable, filter_linear;
float n(vec2 p) { return textureLod(grain, p / 32.0, 0.0).r; }
void fragment() {
	vec2 p = UV * 1.7; p.y -= COLOR.b * TIME * mix(2.6, 0.7, glow); float t = TIME * mix(0.32, 0.10, glow); if (glow > 0.6) p *= 0.6;
	float a = n(p * 1.3 + vec2(t, t * 0.6)); float b = n(p * 2.9 - vec2(t * 0.7, t * 1.1) + a * 1.5);
	float m = abs(a + b - 1.0); vec3 c;
	if (glow > 0.6) { // crusts drift on something molten
		float crack = smoothstep(0.22, 0.0, m); c = mix(dark * (0.35 + 0.5 * b), bright * 0.6, crack * crack * crack); c += bright * 0.16 * smoothstep(0.04, 0.0, m);
	} else { // ripples and what glitters on them
		c = mix(dark, bright, 0.16 + 0.30 * a * b); c += bright * smoothstep(0.045, 0.0, m) * (0.35 + 0.65 * smoothstep(0.5, 0.8, n(p * 0.8 + t)));
	}
	float shore = COLOR.r; float lap = 0.5 + 0.5 * sin(TIME * 1.6 - shore * 9.0 + a * 7.0);
	c += bright * smoothstep(0.62, 1.0, shore) * (0.18 + 0.34 * lap) * mix(1.0, 0.6, glow);
	c += bright * COLOR.b * (0.12 + 0.4 * smoothstep(0.4, 0.8, a) * (1.0 - glow)); // foam
	c *= 1.0 - 0.42 * COLOR.b * glow; // what falls and burns must not outshine the fight
	COLOR = vec4(c * COLOR.g, 1.0);
}"""
static var shaders := {}
static var fluids := {}
static func fluid(region: int, grain: Texture2D) -> ShaderMaterial:
	if fluids.has(region): return fluids[region]
	var Q: Array = FLUID.get(region, FLUID[0]); var lit: bool = Q[2] <= 0.0; if not shaders.has(lit): var sh := Shader.new(); sh.code = LIQUID % ("blend_mix" if lit else "unshaded"); shaders[lit] = sh
	var m := ShaderMaterial.new(); m.shader = shaders[lit]; for i in 2: m.set_shader_parameter(["dark", "bright"][i], Vector3(Q[i].r, Q[i].g, Q[i].b) * (1.0 if lit else 1.25))
	m.set_shader_parameter("glow", Q[2]); m.set_shader_parameter("grain", grain); fluids[region] = m; return m

var land: Land
var V: Dictionary # the tiles of this place
var big: Vector2
var pt: PackedVector2Array
var uv: PackedVector2Array
var co: PackedColorArray

func _init(l: Land) -> void:
	land = l; V = Db.tiles[l.set_of]; big = Db.size("tiles_" + l.set_of)
func down(x: int, y: int) -> float: # how far below the way the ground of a cell lies, in picture points
	var k := land.kind(x, y)
	if k == Land.VOID: return DEEP
	return -land.level(x, y) * Land.RISE + (low(land.level(x, y)) if k == Land.POOL else 0.0)
func low(level: int) -> float: # sunken water stands high, or a narrow canal would hide behind its own bank
	return -6.0 if level < 0 else POOL_LOW
func high(x: int, y: int) -> bool:
	return land.kind(x, y) == Land.WALL
func quad(P: Array, U: Array, C: Array) -> void:
	for i in 4: pt.append(P[i]); uv.append(U[i]); co.append(C[i])

## The picture of a floor tile, a little inside its edge, so that no seam shines through.
func top(id: int, at: Vector2, C: Array, from := 0.0, to := 1.0) -> void: # from, to: which part along x, for steps
	var a: Array = V[str(id)]; var m := Vector2(a[0] + a[4], a[1] + a[5])
	var g := func(u: float, v: float) -> Vector2: return Vector2((u - v) * 32, (u + v - 1) * 16)
	var whole := from == 0.0 and to == 1.0 # a hair larger than its place, or water glitters through the joints
	var K := [[from, 0.0], [to, 0.0], [to, 1.0], [from, 1.0]]; quad(K.map(func(q): return at + g.call(q[0], q[1]) * (1.02 if whole else 1.0)), K.map(func(q): return (m + g.call(q[0], q[1]) * 0.95) / big), C)

## The upright face at the upper left (side 0) or upper right (side 1) edge of a cell, between two depths.
func face(side: int, at: Vector2, d0: float, d1: float, k: float, dim := 1.0) -> void:
	var p := [L, T] if side == 0 else [T, E]; var tall := d1 - d0; var U: Array
	if land.set_of == "dungeon": # masonry, drawn exactly where it is needed
		var a: Array = V["49" if side == 0 else "50"]; var o := Vector2(a[0] + a[4], a[1] + a[5]); var s := minf(tall, 84.0); U = [o + p[0] + Vector2(0.5 - side, 1), o + p[1] + Vector2(0.5 - side, 1), o + p[1] + Vector2(0.5 - side, s), o + p[0] + Vector2(0.5 - side, s)]
	else: # rock is laid in courses, every second one upside down, so that no seam shows
		var F: Array = FACE[land.set_of]; var a: Array = V[str(F[0])]; var o := Vector2(a[0] + a[4], a[1] + a[5]); var A := o + Vector2(F[1], F[3]); var Z := o + Vector2(F[2], F[3] + (F[2] - F[1]) / 2.0); if side == 0: var w := A; A = Z; Z = w
		var h: float = F[4]; var tile_h := h * 1.25; var d := d0; var turn := false
		while d < d1 - 0.5:
			var e := minf(d1, d + tile_h); var part := (e - d) / 1.25; var v0 := part if turn else h; var v1 := 0.0 if turn else h - part; if turn: v0 = 0.0; v1 = part
			var k0 := k * lerpf(1.0, dim, (d - d0) / tall); var k1 := k * lerpf(1.0, dim, (e - d0) / tall); var c0 := Color(k0, k0, k0); var c1 := Color(k1, k1, k1)
			quad([at + p[0] + Vector2(0, d), at + p[1] + Vector2(0, d), at + p[1] + Vector2(0, e), at + p[0] + Vector2(0, e)], [(A - Vector2(0, v0)) / big, (Z - Vector2(0, v0)) / big, (Z - Vector2(0, v1)) / big, (A - Vector2(0, v1)) / big], [c0, c0, c1, c1])
			d = e; turn = not turn
		return
	var hi := Color(k, k, k); var lo := Color(k * dim, k * dim, k * dim)
	quad([at + p[0] + Vector2(0, d0), at + p[1] + Vector2(0, d0), at + p[1] + Vector2(0, d1), at + p[0] + Vector2(0, d1)], U.map(func(u): return u / big), [hi, hi, lo, lo])

## How dark a corner of a floor is: higher neighbours take the light away.
func corner(x: int, y: int, cx: int, cy: int, own: float, wide: float) -> float:
	var n := 0.0
	for q in [[cx, 0], [0, cy], [cx, cy]]:
		if high(x + q[0], y + q[1]): n += 1.0
		elif down(x + q[0], y + q[1]) < own - 4: n += 0.7
	return wide * (1.0 - 0.17 * n)
func shine(x: int) -> float: # brightest where they walk
	return clampf(1.0 - 0.07 * maxf(0, -x) - 0.075 * maxf(0, x - 6), 0.42, 1.0) * (0.76 if land.set_of == "snowplains" else 1.0) # snow throws back so much light

func mesh(tex: Texture2D, m: Material, x0: int, y: int, back: float) -> MeshInstance2D:
	if pt.is_empty(): return null
	var ix := PackedInt32Array(); for i in pt.size() / 4: for q in [0, 1, 2, 0, 2, 3]: ix.append(i * 4 + q)
	if back > 0: for i in pt.size(): pt[i].y += back
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = pt; ar[Mesh.ARRAY_TEX_UV] = uv; ar[Mesh.ARRAY_COLOR] = co; ar[Mesh.ARRAY_INDEX] = ix
	var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	var s := MeshInstance2D.new(); s.mesh = me; s.texture = tex; s.material = m; s.position = ActorSprite.iso(Vector2(x0 + 0.5, y + 0.5)) - Vector2(0, back); return s

## Everything flat of one row, from left to right.
func row(y: int, R: RandomNumberGenerator, rock: Material, wet: Material) -> Array:
	var out := []; var a := land.at(y); var P: Dictionary = a[0]; var r: int = a[1]; var worn: float = 0.45 if P.n in ["einsturz", "kerker"] else 0.08
	for x0 in range(Land.X0, Land.X1 + 1, CHUNK):
		pt = PackedVector2Array(); uv = PackedVector2Array(); co = PackedColorArray() # what is liquid
		for x in range(x0, mini(x0 + CHUNK, Land.X1 + 1)):
			var k := land.kind(x, y); if k != Land.POOL and (k != Land.BRIDGE or P.has("dry") or P.n == "tor"): continue
			var at := ActorSprite.iso(Vector2(x - x0, 0)) + Vector2(0, (Land.RISE + low(-1) if k == Land.BRIDGE else down(x, y))); var C := []
			for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var near := 0.0; for w in [[q[0], 0], [0, q[1]], [q[0], q[1]]]: if not land.kind(x + w[0], y + w[1]) in [Land.POOL, Land.BRIDGE, Land.VOID]: near = 1.0
				C.append(Color(near, 0.45 if k == Land.BRIDGE else maxf(0.55, shine(x)), 0))
			if k == Land.POOL: for side in 2: # it falls from a higher level
				var nx := x - 1 if side == 0 else x; var ny := y if side == 0 else y - 1; if land.kind(nx, ny) != Land.POOL or down(nx, ny) >= down(x, y) - 4: continue
				var tall := down(x, y) - down(nx, ny); var p := [L, T] if side == 0 else [T, E]; var u := y if side == 0 else x; var sh := maxf(0.6, shine(x)); var hi := Color(0.75, sh, 1); var lo := Color(1, sh, 1)
				quad([at + p[0] - Vector2(0, tall), at + p[1] - Vector2(0, tall), at + p[1], at + p[0]], [Vector2(u * 2, 0), Vector2(u * 2 + 2, 0), Vector2(u * 2 + 2, tall / 60.0), Vector2(u * 2, tall / 60.0)], [hi, hi, lo, lo])
			quad([at + T, at + E, at + S, at + L], [Vector2(x, y), Vector2(x + 1, y), Vector2(x + 1, y + 1), Vector2(x, y + 1)], C)
		var w := mesh(null, wet, x0, y, 0.5); if w: out.append(w)
		pt = PackedVector2Array(); uv = PackedVector2Array(); co = PackedColorArray()
		for x in range(x0, mini(x0 + CHUNK, Land.X1 + 1)):
			var k := land.kind(x, y)
			if k == Land.WALL: # the ground reaches under the foot of a wall
				var l := -9
				for q in [[1, 0], [0, 1], [1, 1]]: if land.kind(x + q[0], y + q[1]) in [Land.FLOOR, Land.STAIR]: l = maxi(l, land.level(x + q[0], y + q[1]))
				if l > -9: var g := shine(x) * 0.62; var c := Color(g, g, g); top(Land.FLOORS[land.set_of][0], ActorSprite.iso(Vector2(x - x0, 0)) - Vector2(0, l * Land.RISE), [c, c, c, c])
				continue
			var own := down(x, y); var at := ActorSprite.iso(Vector2(x - x0, 0)); var b := shine(x)
			if k == Land.BRIDGE: own = Land.RISE + low(-1)
			for side in 2: # the faces of whatever stands higher behind this cell
				var nx := x - 1 if side == 0 else x; var ny := y if side == 0 else y - 1; var nk := land.kind(nx, ny)
				if nk == Land.WALL and own <= 0: continue
				var over := 0.0 if nk == Land.WALL else down(nx, ny)
				if nk == Land.BRIDGE and k != Land.BRIDGE: face(side, at, 0, 9, b * 0.95); face(side, at, 9, minf(own, 60.0) if k != Land.VOID else 9.5, b * 0.22, 0.4)
				elif over < own - 1 and not (nk == Land.POOL and k == Land.POOL) and not (nk == Land.BRIDGE or k == Land.BRIDGE and side == 1 and nk == Land.BRIDGE): face(side, at, over, own, b * (0.92 if side == 0 else 0.74), 0.0 if k == Land.VOID else 0.6)
			if k == Land.VOID or k == Land.POOL: continue
			if k == Land.BRIDGE: own = 0.0
			var way := x >= 1 and x <= 5; var pave: Array = P.way if way and (land.set_of == "dungeon" or x >= 2 and x <= 4 and R.randf() < 0.82) else Land.FLOORS[land.set_of]; var id: int = pave[posmod(x + y * 3, pave.size())] if way and P.n == "ritual" else pave[R.randi() % pave.size()]
			if R.randf() < worn and k == Land.FLOOR: var W: Array = Land.WORN[land.set_of]; id = W[R.randi() % W.size()]
			if k == Land.BRIDGE: id = {dungeon = 32 + posmod(x, 4), cave = 234 + posmod(x + y, 2), grassland = 201 + 2 * posmod(x + y, 2), snowplains = 301 + 2 * posmod(x + y, 2)}[land.set_of]
			var C := []; for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var v := corner(x, y, q[0], q[1], own, b); var c := Color(v, v, v)
				if cloth(x, y): c = Color(v * P.rug.r, v * P.rug.g, v * P.rug.b)
				C.append(c)
			if k == Land.STAIR: # three steps up to the left
				for i in 3:
					var h := own - Land.RISE * (3 - i) / 3.0; var u0 := i / 3.0; var u1 := (i + 1) / 3.0; top(16 if land.set_of == "dungeon" else id, at + Vector2(0, h), C.map(func(c): return c * (1.12 - 0.06 * i)), u0, u1)
					var e := at + Vector2(u1 * 32 - 0, u1 * 16 - 16); step(e, h, h + Land.RISE / 3.0, b * 0.62)
				if land.kind(x, y + 1) != Land.STAIR: cheek(at + Vector2(0, own), b * 0.7)
			else: top(id, at + Vector2(0, own), C)
			if cloth(x, y): hem(x, y, at, P.rug, b)
			if k == Land.FLOOR and land.set_of != "dungeon": for side in 2: # nature draws no straight shore
				var nx := x - 1 if side == 0 else x; var ny := y if side == 0 else y - 1
				if land.kind(nx, ny) in [Land.POOL, Land.VOID] and down(nx, ny) > own - 4: shore(side, x, y, at + Vector2(0, own), id, C)
			if k == Land.FLOOR: # a lighter line where the ground ends
				for side in 2:
					var nx := x + 1 if side == 0 else x; var ny := y if side == 0 else y + 1
					if land.kind(nx, ny) != Land.WALL and land.kind(nx, ny) != Land.STAIR and down(nx, ny) > own + 4: rim(side, at + Vector2(0, own), id, b)
		var m := mesh(Db.tex("tiles_" + land.set_of), rock, x0, y, 0.0); if m: out.append(m)
	return out
func cloth(x: int, y: int) -> bool: # a carpet begins and ends before the next place does
	var a := land.at(y); return x >= 2 and x <= 4 and a[0].has("rug") and not a[0].has("round") and a[1] >= 1 and a[1] <= 8 and land.kind(x, y) == Land.FLOOR
func hem(x: int, y: int, at: Vector2, c: Color, k: float) -> void: # a dark edge and a golden band along it
	var id: int = Land.FLOORS[land.set_of][0]; var a: Array = V[str(id)]; var m := Vector2(a[0] + a[4], a[1] + a[5]); var g := func(q: Vector2) -> Vector2: return Vector2((q.x - q.y) * 32, (q.x + q.y - 1) * 16)
	for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		if cloth(x + d.x, y + d.y): continue
		for b in [[0.0, 0.07, c.darkened(0.55)], [0.13, 0.22, Color(1.0, 0.84, 0.5)], [0.27, 0.30, c.darkened(0.45)]]:
			var lo := 0.0; var hi := 1.0; var K := []; var e: Color = b[2] * k; e.a = 1.0
			var side := Vector2i(d.y, d.x).abs(); if not cloth(x - side.x, y - side.y): lo = b[0] # bands meet in the corners
			if not cloth(x + side.x, y + side.y): hi = 1.0 - b[0]
			for q in [[lo, b[0]], [hi, b[0]], [hi, b[1]], [lo, b[1]]]:
				var w: float = q[1] if d.x + d.y < 0 else 1.0 - q[1]; K.append(Vector2(w, q[0]) if d.x != 0 else Vector2(q[0], w))
			quad(K.map(func(q): return at + g.call(q)), K.map(func(q): return (m + g.call(q) * 0.95) / big), [e, e, e, e])
func cheek(at: Vector2, k: float) -> void: # the open side of a flight of steps, without it one looks underneath
	var A: Vector2; var Z: Vector2; var up := -1.0
	if land.set_of == "dungeon": var a: Array = V["50"]; var o := Vector2(a[0] + a[4], a[1] + a[5]); A = o + T + Vector2(0, 6); Z = o + E + Vector2(0, 6); up = 1.0
	else: var F: Array = FACE[land.set_of]; var a: Array = V[str(F[0])]; var o := Vector2(a[0] + a[4], a[1] + a[5]); A = o + Vector2(F[1], F[3]); Z = o + Vector2(F[2], F[3] + (F[2] - F[1]) / 2.0)
	for i in 3:
		var tall := Land.RISE * (3 - i) / 3.0; var u0 := i / 3.0; var u1 := (i + 1) / 3.0; var p := at + L.lerp(S, u0); var q := at + L.lerp(S, u1); var a := A.lerp(Z, u0); var z := A.lerp(Z, u1); var h := Vector2(0, tall * (1.0 if up > 0 else 0.8)); var c := Color(k, k, k); var d := Color(k * 0.7, k * 0.7, k * 0.7)
		if up > 0: quad([p - Vector2(0, tall), q - Vector2(0, tall), q, p], [a / big, z / big, (z + h) / big, (a + h) / big], [c, c, d, d])
		else: quad([p - Vector2(0, tall), q - Vector2(0, tall), q, p], [(a - h) / big, (z - h) / big, z / big, a / big], [c, c, d, d])
func step(e: Vector2, d0: float, d1: float, k: float) -> void: # the front of a step: from its far end to the near one
	var a: Array = V[str(16)]; var m := (Vector2(a[0] + a[4], a[1] + a[5])) / big; var c := Color(k, k, k); var lo := Color(k * 0.8, k * 0.8, k * 0.8); var p := e; var q := e + Vector2(-32, 16)
	quad([q + Vector2(0, d0), p + Vector2(0, d0), p + Vector2(0, d1), q + Vector2(0, d1)], [m + Vector2(-14, 2) / big, m + Vector2(10, -4) / big, m + Vector2(10, 0) / big, m + Vector2(-14, 6) / big], [c, c, lo, lo])
## The ground runs out over the edge towards what lies behind it, uneven and wet at its end.
func shore(side: int, x: int, y: int, at: Vector2, id: int, C: Array) -> void:
	var a: Array = V[str(id)]; var m := Vector2(a[0] + a[4], a[1] + a[5]); var N := 9; var g := func(u: float, v: float) -> Vector2: return Vector2((u - v) * 32, (u + v - 1) * 16)
	var out := func(i: int) -> float: # how far, 0 at both ends so that neighbours meet
		var f := i / float(N); var h := sin(x * 12.9 + y * 78.2 + side * 37.7 + i * 4.1) * 43758.5; return sin(PI * f) * 0.09 + (h - floorf(h)) * 0.13 * minf(1, minf(f, 1 - f) * 5) if i % N else 0.0
	for i in N:
		var P := []; var U := []; var K := []
		for q in [[i, 0.0], [i + 1, 0.0], [i + 1, 1.0], [i, 1.0]]:
			var f: float = q[0] / float(N); var w: float = out.call(q[0]) * q[1]; var c: Color = (C[0] as Color).lerp(C[3] if side == 0 else C[1], f)
			P.append(at + (g.call(-w, f) if side == 0 else g.call(f, -w))); U.append((m + (g.call(w, f) if side == 0 else g.call(f, w)) * 0.95) / big); var d := 0.42 if q[1] > 0 else 1.0; K.append(Color(c.r * d, c.g * d, c.b * d))
		quad(P, U, K)
func rim(side: int, at: Vector2, id: int, k: float) -> void:
	var a: Array = V[str(id)]; var m := Vector2(a[0] + a[4], a[1] + a[5]) / big; var p := [E, S] if side == 0 else [S, L]; var c := Color(k * 1.55, k * 1.5, k * 1.4); var n := Vector2(-3.2, -1.6) if side == 0 else Vector2(3.2, -1.6)
	quad([at + p[0], at + p[1], at + p[1] + n, at + p[0] + n], [m + Vector2(-6, 0) / big, m + Vector2(6, 0) / big, m + Vector2(6, 2) / big, m + Vector2(-6, 2) / big], [c, c, c, c])
