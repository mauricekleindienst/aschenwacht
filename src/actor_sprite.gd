class_name ActorSprite
extends Node2D
## Draws FLARE frame animations. Several layers (the hero's equipment) share one frame counter.

const ORDER := [["main", "feet", "legs", "hands", "chest", "head", "off"], ["main", "feet", "legs", "hands", "chest", "head", "off"],
	["off", "feet", "legs", "hands", "chest", "head", "main"], ["off", "feet", "legs", "hands", "chest", "head", "main"],
	["off", "feet", "legs", "hands", "chest", "head", "main"], ["feet", "legs", "hands", "chest", "head", "off", "main"],
	["main", "feet", "legs", "hands", "chest", "head", "off"], ["main", "feet", "legs", "hands", "chest", "head", "off"]]

var layers := {} # part -> animation set name; single sprites use "body"
var anim := ""
var dir := 6
var t := 0.0
var rate := 1.0
var frame := -1
var pos := Vector2.ZERO # in tiles
var lift := 0.0
var ref: Dictionary
var flash := 0.0
var tint := Color.WHITE

static func iso(p: Vector2) -> Vector2:
	return Vector2((p.x - p.y) * 32, (p.x + p.y) * 16)

static func uniso(p: Vector2) -> Vector2:
	return Vector2(p.x / 64 + p.y / 32, p.y / 32 - p.x / 64)

## Facing (0 = west, clockwise) for a direction in tile space.
static func facing(v: Vector2) -> int:
	return posmod(int(round(iso(v).angle() / (PI / 4))) + 4, 8)

func set_body(n: String) -> void:
	layers = {body = n}; ref = Db.anims[n]; anim = ""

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
	var n := int(a.n)
	var f := int(progress() * n)
	match a.type:
		"looped": f = f % n
		"back_forth":
			f = f % maxi(1, 2 * n)
			if f >= n: f = 2 * n - 1 - f
		_: f = mini(f, n - 1)
	var key := f * 8 + dir
	if key != frame:
		frame = key; queue_redraw()
	if flash > 0:
		flash -= dt
	self_modulate = tint * (2.2 if flash > 0 else 1.0)
	self_modulate.a = tint.a
	position = iso(pos)

func _draw() -> void:
	if frame < 0: return
	if layers.has("body"):
		_blit(layers.body)
	else:
		for part in ORDER[dir]:
			if layers.get(part, "") != "": _blit(layers[part])

## The current picture of a single sprite: [texture, region].
func still() -> Array:
	var a: Dictionary = Db.anims[layers.body].get(anim, {})
	if a.is_empty(): return []
	var dirs: Array = a.f[mini(frame / 8, a.f.size() - 1)]; var r: Array = dirs[dir % dirs.size()]
	return [Db.tex(layers.body), Rect2(r[0], r[1], r[2], r[3])]

func _blit(n: String) -> void:
	var a: Dictionary = Db.anims[n].get(anim, {})
	if a.is_empty(): return
	var dirs: Array = a.f[mini(frame / 8, a.f.size() - 1)]
	var r: Array = dirs[dir % dirs.size()]
	draw_texture_rect_region(Db.tex(n), Rect2(-r[4], -r[5] - lift, r[2], r[3]), Rect2(r[0], r[1], r[2], r[3]))
