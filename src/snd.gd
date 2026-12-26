extends Node
## Sound effects and the music, which fades from one piece into the next.

var pool: Array[AudioStreamPlayer] = []
var decks: Array[AudioStreamPlayer] = []
var cache := {}
var last := {}
var track := ""
var loud := {} # what each file needs to be as loud as the others, in dB
var low := 0.0 # how long the music still steps back
var dip := 0.0

func _ready() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/loud.json")); if d is Dictionary: loud = d
	var l := AudioEffectHardLimiter.new(); l.ceiling_db = -1.0; AudioServer.add_bus_effect(0, l)
	for i in 12: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for i in 2: var p := AudioStreamPlayer.new(); p.volume_db = -80; add_child(p); decks.append(p)

## vol is meant against a skill: 0 as loud as one, -7 a blow in passing. What each file needs for that is measured (tools/build_loud.py).
func play(n: String, vol := 0.0) -> void:
	var now := Time.get_ticks_msec()
	if Core.opts.sfx <= 0.01 or now - last.get(n, -999) < 90: return
	var busy := 0; var free: AudioStreamPlayer = null; var least: AudioStreamPlayer = null
	for p in pool:
		if not p.playing: free = p
		else:
			busy += 1; if least == null or p.get_meta("vol") < least.get_meta("vol"): least = p
	if busy >= 7 and vol <= -5: return # in a full fight the small blows are left out
	if free == null:
		if least.get_meta("vol") >= vol: return
		free = least
	last[n] = now
	if not cache.has(n): cache[n] = load("res://assets/sfx/%s.ogg" % n)
	free.set_meta("vol", vol); free.stream = cache[n]; free.volume_db = vol - 4.5 + float(loud.get(n, 0.0)) + linear_to_db(Core.opts.sfx); free.pitch_scale = randf_range(0.94, 1.06); free.play()

func duck(sec: float) -> void: # the music steps back for a great moment
	low = maxf(low, sec)

func music(n: String, loop := true) -> void:
	if track == n: return
	track = n; decks.reverse()
	var s: AudioStreamOggVorbis = load("res://assets/music/%s.ogg" % n); s.loop = loop
	decks[0].stream = s; decks[0].volume_db = -80 if loop else -7.0; decks[0].play()

func _process(dt: float) -> void:
	dt /= Engine.time_scale
	low -= dt; dip = move_toward(dip, 7.0 if low > 0 else 0.0, dt * (40 if low > 0 else 6))
	var v := linear_to_db(maxf(0.0001, Core.opts.music)) - 7 - dip
	decks[0].volume_db = minf(v, maxf(decks[0].volume_db, v - 26) + dt * 14) if decks[0].volume_db < v else v
	if decks[1].playing:
		decks[1].volume_db -= dt * 18
		if decks[1].volume_db < -50: decks[1].stop()
