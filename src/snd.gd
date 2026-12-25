extends Node
## Sound effects and the music, which fades from one piece into the next.

var pool: Array[AudioStreamPlayer] = []
var decks: Array[AudioStreamPlayer] = []
var cache := {}
var last := {}
var track := ""

func _ready() -> void:
	var l := AudioEffectHardLimiter.new(); l.ceiling_db = -1.0; AudioServer.add_bus_effect(0, l)
	for i in 12: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for i in 2: var p := AudioStreamPlayer.new(); p.volume_db = -80; add_child(p); decks.append(p)

func play(n: String, vol := 0.0) -> void:
	var now := Time.get_ticks_msec()
	if Core.opts.sfx <= 0.01 or now - last.get(n, -999) < 90: return
	last[n] = now
	if not cache.has(n): cache[n] = load("res://assets/sfx/%s.ogg" % n)
	for p in pool:
		if not p.playing: p.stream = cache[n]; p.volume_db = vol - 5 + linear_to_db(Core.opts.sfx); p.pitch_scale = randf_range(0.94, 1.06); p.play(); return

func music(n: String, loop := true) -> void:
	if track == n: return
	track = n; decks.reverse()
	var s: AudioStreamOggVorbis = load("res://assets/music/%s.ogg" % n); s.loop = loop
	decks[0].stream = s; decks[0].volume_db = -80 if loop else -4.0; decks[0].play()

func _process(dt: float) -> void:
	var v := linear_to_db(maxf(0.0001, Core.opts.music)) - 4
	decks[0].volume_db = minf(v, maxf(decks[0].volume_db, v - 26) + dt * 14) if decks[0].volume_db < v else v
	if decks[1].playing:
		decks[1].volume_db -= dt * 18
		if decks[1].volume_db < -50: decks[1].stop()
