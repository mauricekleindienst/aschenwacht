class_name ActorSprite
extends Node2D
## Draws FLARE frame animations. Several layers (the hero's equipment) share one frame counter.

const ORDER := [["main", "feet", "legs", "hands", "chest", "head", "off"], ["main", "feet", "legs", "hands", "chest", "head", "off"],
	["off", "feet", "legs", "hands", "chest", "head", "main"], ["off", "feet", "legs", "hands", "chest", "head", "main"],
	["off", "feet", "legs", "hands", "chest", "head", "main"], ["feet", "legs", "hands", "chest", "head", "off", "main"],
	["main", "feet", "legs", "hands", "chest", "head", "off"], ["main", "feet", "legs", "hands", "chest", "head", "off"]]

const FLASH := 0.11
const STRIKES := ["swing", "cast", "shoot"]
static var soft := true # poses flow into each other; off to save power
var layers := {} # part -> animation set name; single sprites use "body"
var hold := {} # the pictures it is drawn from stay as long as it does
var anim := ""
var dir := 6
var t := 0.0
var rate := 1.0
var frame := -1
var pos := Vector2.ZERO # in tiles
var lift := 0.0
var ref: Dictionary
var flash := 0.0
var glare := 1.2 # how bright the flash is: a scratch shimmers, a heavy blow blinds
var tint := Color.WHITE
var living := true # effects and echoes have no weight
var now: Array = []
var old: Array = []
var mix := 1.0
var mix_len := 0.08
var age := randf() * 9
var lean := 0.0
var lean_v := 0.0
var sq := 0.0 # above zero = pressed together
var sq_v := 0.0
var go := Vector2.ZERO
var go_v := Vector2.ZERO
var lift_v := 0.0
var hang := 0.0 # seconds in the air before the fall
var landed: Callable

static func iso(p: Vector2) -> Vector2:
	return Vector2((p.x - p.y) * 32, (p.x + p.y) * 16)

static func uniso(p: Vector2) -> Vector2:
	return Vector2(p.x / 64 + p.y / 32, p.y / 32 - p.x / 64)

## Facing (0 = west, clockwise) for a direction in tile space.
static func facing(v: Vector2) -> int:
	return posmod(int(round(iso(v).angle() / (PI / 4))) + 4, 8)

func set_body(n: String) -> void:
	living = not n.begins_with("fx_"); layers = {body = n}; ref = Db.anims[n]; anim = ""

func play(a: String, speed := 1.0, restart := false) -> void:
	if not ref.has(a): a = "stance" if ref.has("stance") else ref.keys()[0]
	rate = speed
	if anim == a and not restart: return
	anim = a; t = 0; frame = -1

func progress() -> float:
	return t / (ref[anim].ms / 1000.0)

func done() -> bool:
	return ref[anim].type == "play_once" and progress() >= 1

func animate(dt: float) -> void:
	t += dt * rate
	var a: Dictionary = ref[anim]
	var n := int(a.n); var p := progress()
	if living and anim in STRIKES: p = pow(clampf(p, 0, 1), 0.8) # quick to the blow, slow afterwards
	var f := int(p * n)
	match a.type:
		"looped": f = f % n
		"back_forth":
			f = f % maxi(1, 2 * n)
			if f >= n: f = 2 * n - 1 - f
		_: f = mini(f, n - 1)
	var key := f * 8 + dir
	if key != frame:
		frame = key; queue_redraw()
	var pose := [anim, f, dir]
	if living and pose != now:
		if now and soft: old = now; mix = 0.0; mix_len = clampf(a.ms / 1000.0 / n / maxf(0.1, rate) * 0.9, 0.04, 0.11)
		now = pose
	if living and dt > 0: move(minf(dt, 0.06))
	if flash > 0:
		flash -= dt
	self_modulate = tint * (1 + glare * clampf(flash / FLASH * 1.6, 0, 1))
	self_modulate.a = tint.a
	position = iso(pos)

# --- weight: the body leans, gives way, springs back and lands ---------------------------------
func side() -> Vector2: # where it looks, on the screen
	return -Vector2.from_angle(dir * PI / 4) * Vector2(1, 0.5)

func move(dt: float) -> void:
	mix = minf(1, mix + dt / mix_len); age += dt; queue_redraw()
	var s := side(); var to_lean := 0.0; var to_go := Vector2.ZERO
	if anim == "run": to_lean = s.x * 0.10
	elif anim in STRIKES and not done(): # draws back, then throws itself into the blow
		var p := progress(); var k := -1.0 if p < 0.22 else (1.4 if p < 0.6 else 0.3); to_lean = s.x * 0.12 * k; to_go = s * 5.0 * k
	var steps := ceili(dt / 0.012); var h := dt / steps
	for i in steps:
		lean_v += ((to_lean - lean) * 420 - lean_v * 24) * h; lean += lean_v * h
		sq_v += (-sq * 520 - sq_v * 17) * h; sq += sq_v * h
		go_v += ((to_go - go) * 420 - go_v * 26) * h; go += go_v * h
	sq = clampf(sq, -0.3, 0.4); lean = clampf(lean, -0.5, 0.5)
	if hang > 0: hang -= dt; return
	if lift > 0 or lift_v > 0:
		lift_v -= 900 * dt; lift += lift_v * dt
		if lift <= 0:
			var v := -lift_v; lift = 0; lift_v = v * 0.22 if v > 260 else 0.0; sq_v += minf(7, v * 0.016)
			if landed.is_valid(): var f := landed; landed = Callable(); f.call()

func struck(force: float) -> void: # 0 to 1
	flash = FLASH; glare = lerpf(0.3, 1.5, clampf(force, 0, 1))

func knock(v: Vector2, k: float) -> void: # a blow from the side
	go_v += v * 130 * k; lean_v += v.x * 4.5 * k; sq_v += 2.2 * k

func hop(v: float) -> void:
	if lift <= 0 and hang <= 0: lift_v = v; lift = 0.01; sq_v -= v * 0.012

## A pale copy of this moment that stays behind and fades.
func echo(c: Color) -> ActorSprite:
	var g := ActorSprite.new(); g.living = false; g.layers = layers; g.ref = ref; g.anim = anim; g.dir = dir; g.frame = frame; g.lean = lean; g.sq = sq; g.lift = lift; g.go = go; g.position = position; g.scale = scale; g.modulate = c; g.material = Spark.additive; return g

func _draw() -> void:
	if frame < 0: return
	if lift > 3: # the ground knows who hangs in the air
		var k := clampf(1 - lift / 320, 0.25, 1); draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.5)); draw_circle(Vector2.ZERO, 20 * k, Color(0, 0, 0, 0.45 * k)); draw_set_transform(Vector2.ZERO)
	var q := sq + (0.012 * sin(age * 2.6) if anim == "stance" else 0.0)
	if living or lift > 0 or lean != 0: draw_set_transform_matrix(Transform2D(Vector2(1 + q * 0.5, 0), Vector2(-lean, 1 - q), go - Vector2(0, lift)))
	if mix < 1 and old: # one pose flows into the next
		pose_of(old[0], old[1], old[2], minf(1, 2 - 2 * mix), mix < 0.5); pose_of(anim, frame / 8, dir, minf(1, 2 * mix), mix >= 0.5)
	else: pose_of(anim, frame / 8, dir, 1.0)

## Cloth may flow from one pose into the next; a blade seen twice looks like two blades, so only one pose holds it.
func pose_of(an: String, f: int, d: int, al: float, armed := true) -> void:
	if layers.has("body"): _blit(layers.body, an, f, d, al)
	else:
		for part in ORDER[d]: if layers.get(part, "") != "" and (armed or not part in ["main", "off"]): _blit(layers[part], an, f, d, 1.0 if part in ["main", "off"] else al)

func _blit(n: String, an: String, f: int, d: int, al: float) -> void:
	var a: Dictionary = Db.anims[n].get(an, {})
	if a.is_empty(): return
	var dirs: Array = a.f[mini(f, a.f.size() - 1)]
	var r: Array = dirs[d % dirs.size()]
	hold[n] = Db.tex(n); draw_texture_rect_region(hold[n], Rect2(-r[4], -r[5], r[2], r[3]), Rect2(r[0], r[1], r[2], r[3]), Color(1, 1, 1, al))

## The current picture of a single sprite: [texture, region].
func still() -> Array:
	var a: Dictionary = Db.anims[layers.body].get(anim, {})
	if a.is_empty(): return []
	var dirs: Array = a.f[mini(frame / 8, a.f.size() - 1)]; var r: Array = dirs[dir % dirs.size()]
	return [Db.tex(layers.body), Rect2(r[0], r[1], r[2], r[3])]
