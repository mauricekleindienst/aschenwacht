class_name Juice
extends Control
## Sparks and flying coins above the menus: what makes a reward feel like one.

const COIN := 88
const SHARD := 71
static var flow := 1.0 # the menus do not slow down with the world
var bits: Array = [] # [place, speed, age, life, colour, size]
var rings: Array = [] # [place, age, colour, size]
var fly: Array = [] # [from, bend, to, age, life, icon]
var pulse := 0.0 # the gold counter jumps when a coin arrives
var pulse_s := 0.0 # and the shards
var coins: Node2D

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; material = Spark.make("ring", Vector2.ZERO, 1, Color.WHITE).material
	coins = Node2D.new(); add_child(coins); coins.draw.connect(draw_coins)

func burst(p: Vector2, c: Color, n := 18, force := 260.0) -> void:
	if Core.opts.eco: n /= 3
	for i in n: bits.append([p, Vector2.from_angle(randf() * TAU) * force * randf_range(0.25, 1.0) - Vector2(0, force * 0.35), 0.0, randf_range(0.45, 0.95), c.lerp(Color.WHITE, randf() * 0.5), randf_range(2, 5)])
	rings.append([p, 0.0, c, force * 0.4])
	if bits.size() > 260: bits = bits.slice(-260)

func rain(c: Color, n := 60) -> void: # falls over the whole picture after a great victory
	for i in (n / 3 if Core.opts.eco else n): bits.append([Vector2(randf() * size.x, -20 - randf() * 160), Vector2(randf_range(-30, 30), randf_range(60, 220)), 0.0, randf_range(1.4, 2.6), c.lerp(Color.WHITE, randf() * 0.4), randf_range(2, 5)])

func send(from: Vector2, to: Vector2, icon: int, n := 1) -> void:
	for i in n: if fly.size() < 36: fly.append([from + Vector2(randf_range(-14, 14), randf_range(-14, 14)), Vector2(randf_range(-130, 130), randf_range(20, 130)), to, -0.05 * i, randf_range(0.6, 0.85), icon])

func _process(dt: float) -> void:
	dt /= flow
	pulse = maxf(0, pulse - dt * 5); pulse_s = maxf(0, pulse_s - dt * 5)
	for b in bits: b[2] += dt; b[0] += b[1] * dt; b[1].y += 520 * dt; b[1] *= 1 - 1.6 * dt
	for r in rings: r[1] += dt
	for f in fly:
		f[3] += dt
		if f[3] >= f[4]: pulse = 1.0 if f[5] == COIN else pulse; pulse_s = 1.0 if f[5] == SHARD else pulse_s; if randf() < 0.5: Snd.play("inventory_coins", -16)
	bits = bits.filter(func(b): return b[2] < b[3]); rings = rings.filter(func(r): return r[1] < 0.45); fly = fly.filter(func(f): return f[3] < f[4])
	queue_redraw(); coins.queue_redraw()

func _draw() -> void:
	for b in bits:
		var k: float = 1 - b[2] / b[3]; draw_line(b[0], b[0] - b[1] * 0.035, Color(b[4], k * 0.8), b[5] * k + 0.5); draw_circle(b[0], b[5] * k, Color(b[4], k))
	for r in rings:
		var k: float = r[1] / 0.45; draw_arc(r[0], r[3] * (1 - pow(1 - k, 3)), 0, TAU, 40, Color(r[2], (1 - k) * 0.7), 5 * (1 - k) + 1, true)

func draw_coins() -> void:
	for f in fly:
		if f[3] < 0: continue
		var k: float = f[3] / f[4]; var e := k * k * (3 - 2 * k); var p: Vector2 = f[0].lerp(f[2], e) + f[1] * sin(PI * k) * (1 - k * 0.5); var s := 30.0 - 8 * k
		coins.draw_texture_rect(Db.icon(f[5]), Rect2(p - Vector2(s, s) / 2, Vector2(s, s)), false)
