extends Node
## Everything that is heard: blows with a place in the room, the hand on the glass, the sound of a region and the music.
## A sound has several takes (name.1, name.2 ...); the same one is never heard twice in a row.

var pool: Array[AudioStreamPlayer] = []
var decks: Array[AudioStreamPlayer] = []
var airs: Array[AudioStreamPlayer] = []
var cache := {}
var last := {}
var takes := {} # name -> its files
var used := {} # name -> the one heard last
var track := ""
var air := ""
var loud := {} # what each file needs to be as loud as the others, in dB
var low := 0.0 # how long the music still steps back
var dip := 0.0
var now := 0.0
var danger := 0.0 # what the fight is like, 0 to 1; the drums and the brass of a piece follow it
var heat := 0.0
var count := {} # how often each was heard, for the tests
var hall := AudioEffectReverb.new()

const SEATS := 5 # places from left to right
const ROOMS := {dungeon = [0.72, 0.45, 0.20], cave = [0.9, 0.3, 0.26], grassland = [0.3, 0.8, 0.05], snowplains = [0.5, 0.85, 0.08]} # how big, how dull, how much

func _ready() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/loud.json")); if d is Dictionary: loud = d
	for f: String in loud:
		var n := f.get_slice(".", 0); if not takes.has(n): takes[n] = []
		takes[n].append(f)
	bus("Room", "Master"); hall.dry = 1.0; hall.hipass = 0.25; AudioServer.add_bus_effect(AudioServer.get_bus_index("Room"), hall); room("dungeon")
	for i in SEATS: bus("Seat%d" % i, "Room"); var p := AudioEffectPanner.new(); p.pan = lerpf(-0.6, 0.6, i / (SEATS - 1.0)); AudioServer.add_bus_effect(AudioServer.get_bus_index("Seat%d" % i), p)
	var l := AudioEffectHardLimiter.new(); l.ceiling_db = -1.0; AudioServer.add_bus_effect(0, l)
	for i in 16: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for i in 4: var p := AudioStreamPlayer.new(); p.volume_db = -80; add_child(p); (decks if i < 2 else airs).append(p)

func bus(n: String, to: String) -> void:
	AudioServer.add_bus(); var i := AudioServer.bus_count - 1; AudioServer.set_bus_name(i, n); AudioServer.set_bus_send(i, to)

func room(t: String) -> void: # stone answers, open land does not
	var R: Array = ROOMS.get(t, ROOMS.dungeon); hall.room_size = R[0]; hall.damping = R[1]; hall.wet = R[2]

## vol is meant against a skill: 0 as loud as one, -7 a blow in passing. What each file needs for that is measured (tools/build_loud.py).
## x is where it happens on the screen, 0 to 1; without it the sound belongs to the interface and stands dry in the middle.
func play(n: String, vol := 0.0, x := -1.0) -> void:
	if Core.opts.sfx <= 0.01 or now - last.get(n, -9.0) < 0.09 or not takes.has(n): return
	var busy := 0; var free: AudioStreamPlayer = null; var least: AudioStreamPlayer = null
	for p in pool:
		if not p.playing: free = p
		else:
			busy += 1; if least == null or p.get_meta("vol") < least.get_meta("vol"): least = p
	if busy >= 10 and vol <= -5: return # in a full fight the small blows are left out
	if free == null:
		if least.get_meta("vol") >= vol: return
		free = least
	last[n] = now; count[n] = count.get(n, 0) + 1
	var T: Array = takes[n]; var k := randi() % T.size(); if T.size() > 1 and k == used.get(n, -1): k = (k + 1) % T.size()
	used[n] = k; var f: String = T[k]
	if not cache.has(f): cache[f] = load("res://assets/sfx/%s.ogg" % f)
	free.set_meta("vol", vol); free.stream = cache[f]; free.volume_db = vol - 4.5 + float(loud.get(f, 0.0)) + linear_to_db(Core.opts.sfx); free.pitch_scale = randf_range(0.95, 1.05) if x >= 0 else randf_range(0.985, 1.015)
	free.bus = "Master" if x < 0 else "Seat%d" % clampi(roundi(x * (SEATS - 1)), 0, SEATS - 1); free.play()

func duck(sec: float) -> void: # the music steps back for a great moment
	low = maxf(low, sec)

func music(n: String, loop := true) -> void:
	if track == n: return
	track = n; decks.reverse()
	var s: AudioStream = load("res://assets/music/%s.ogg" % n); s.loop = loop; var war := "res://assets/music/%s_kampf.ogg" % n
	if loop and ResourceLoader.exists(war): # both layers run together from the first note on, the second one mostly unheard
		var both := AudioStreamSynchronized.new(); both.stream_count = 2; both.set_sync_stream(0, s); var w: AudioStreamOggVorbis = load(war); w.loop = true; both.set_sync_stream(1, w); heat = 0.0; both.set_sync_stream_volume(1, -60); s = both
	decks[0].stream = s; decks[0].volume_db = -80 if loop else -7.0; decks[0].play()

func place(n: String) -> void: # drips, wind, coals: what a region sounds like when nobody fights
	if air == n: return
	air = n; airs.reverse(); if n == "": airs[0].stop(); return
	var s: AudioStreamOggVorbis = load("res://assets/amb/%s.ogg" % n); s.loop = true
	airs[0].stream = s; airs[0].volume_db = -60; airs[0].play(randf() * s.get_length())

func _process(dt: float) -> void:
	dt /= Engine.time_scale; now += dt
	low -= dt; dip = move_toward(dip, 7.0 if low > 0 else 0.0, dt * (40 if low > 0 else 6))
	var goal := danger if Core.opts.tense else 0.0; heat = move_toward(heat, goal, dt * (0.7 if goal > heat else 0.16)) # quick to rise, slow to calm down
	if decks[0].stream is AudioStreamSynchronized: decks[0].stream.set_sync_stream_volume(1, linear_to_db(maxf(0.001, heat)) * 0.8)
	fade(decks, linear_to_db(maxf(0.0001, Core.opts.music)) - 7 - dip, dt * 14, dt * 18)
	fade(airs, linear_to_db(maxf(0.0001, Core.opts.amb)) - 4 - dip * 0.5, dt * 10, dt * 14)

func fade(D: Array[AudioStreamPlayer], v: float, up: float, down: float) -> void:
	D[0].volume_db = minf(v, maxf(D[0].volume_db, v - 26) + up) if D[0].volume_db < v else v
	if D[1].playing:
		D[1].volume_db -= down
		if D[1].volume_db < -50: D[1].stop()
