extends Node
## Animations, tiles, fonts and textures.
var anims := {}
var tiles := {}
var _tex := {}
var sheets := {} # the fine pictures: how large each one counts
var font_title: Font
var font_text: Font


# --- language: the game is shown in English only. The lines in the code are German keys, data/en.json holds the text for each
var words := {}
var en := {}
var point := "." # decimal mark
var missing := {} # only filled while testing
var testing := false

## On a phone one taps, on a computer one clicks, with a controller one selects.
var plain := {}
func say(verb: String) -> void:
	var big := RegEx.create_from_string("\\bTap(s?)\\b"); var small := RegEx.create_from_string("\\btap(s?)\\b")
	if plain.is_empty(): for k in words: if big.search(words[k]) or small.search(words[k]): plain[k] = words[k]
	for k in plain: words[k] = small.sub(big.sub(plain[k], verb.capitalize() + "$1", true), verb + "$1", true)
func t(s: String) -> String:
	if words.is_empty(): return s
	if words.has(s): return words[s]
	if testing: missing[s] = true
	return s

func item_name(it: Dictionary) -> String:
	var base: String = it.n; var tail := ""
	for q in [Core.SETS[it.set][0] if it.get("set", "") != "" else "", Core.LEGEND[it.leg][0] if it.leg != "" else ""]: # a set piece can gain a power later: the power names it
		if q != "": base = base.trim_suffix(" " + q); tail = q
	return t(base) + (" " + t(tail) if tail else "")

func _ready() -> void:
	en = JSON.parse_string(FileAccess.get_file_as_string("res://data/en.json")); words = en
	anims = JSON.parse_string(FileAccess.get_file_as_string("res://data/anims.json"))
	sheets = JSON.parse_string(FileAccess.get_file_as_string("res://data/sheets.json"))
	tiles = JSON.parse_string(FileAccess.get_file_as_string("res://data/tiles.json"))
	font_title = load("res://assets/fonts/title.woff2"); font_text = load("res://assets/fonts/text.woff2")

func tex(n: String) -> Texture2D:
	if not _tex.has(n):
		var p := "res://assets/gfx/%s.webp" % n if sheets.has(n) else "res://assets/gfx/%s.png" % n; _tex[n] = ResourceLoader.load_threaded_get(p) if asked.erase(n) else load(p)
		if sheets.has(n): RenderingServer.texture_set_size_override(_tex[n].get_rid(), int(sheets[n][0]), int(sheets[n][1])) # finer than it counts: all numbers stay points of the game
	return _tex[n]
var asked := {} # on their way from the disk
func want(L: Array) -> void: # load beside the game, so that nothing stops when they are needed
	for n in L: if sheets.has(n) and not _tex.has(n) and not asked.has(n) and ResourceLoader.load_threaded_request("res://assets/gfx/%s.webp" % n) == OK: asked[n] = true
func tidy(L: Array) -> void: # a phone has little room: what is neither here nor near goes; whoever still shows it keeps it alive
	for n in _tex.keys(): if sheets.has(n) and not n in L and not n.begins_with("fx_"): _tex.erase(n)
	for n in asked.keys(): var p := "res://assets/gfx/%s.webp" % n; if not n in L and ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_LOADED: ResourceLoader.load_threaded_get(p); asked.erase(n)
func size(n: String) -> Vector2: # of a picture, in the measure of data/anims.json and data/tiles.json
	return Vector2(sheets[n][0], sheets[n][1]) if sheets.has(n) else tex(n).get_size()

func icon(i: int) -> AtlasTexture:
	var key := "icon%d" % i
	if not _tex.has(key):
		var o: Array = Ui.sheet.icons; _tex[key] = Ui.piece(Rect2(o[0] + (i % 8) * 64, o[1] + (i / 8) * 64, 64, 64))
	return _tex[key]

const ART := [[[97, 98, 99], [104, 105, 105], [109, 110, 111], [113, 114, 115], [104, 106, 107], [104, 106, 107]], [[153, 161, 161], [193, 193, 193], [137, 137, 137], [145, 145, 145], [185, 185, 185], [185, 185, 185]]]
func item_icon(it: Dictionary) -> AtlasTexture:
	return icon(ART[it.s][it.h][mini(2, it.il / 20)] if it.s < 2 else [198, 199, 204, 205, 207][it.r])
