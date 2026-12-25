extends Node
## Animations, tiles, fonts and textures.
var anims := {}
var tiles := {}
var _tex := {}
var font_title: Font
var font_text: Font


# --- language: the game is written in German, data/en.json holds the English text for each line
var words := {}
var en := {}
var point := "," # decimal mark
var missing := {} # only filled while testing
var testing := false

func speak(lang: String) -> void:
	if lang == "": lang = "de" if OS.get_locale_language() == "de" else "en"
	if en.is_empty(): en = JSON.parse_string(FileAccess.get_file_as_string("res://data/en.json"))
	words = en if lang == "en" else {}; point = "." if lang == "en" else ","

func t(s: String) -> String:
	if words.is_empty(): return s
	if words.has(s): return words[s]
	if testing: missing[s] = true
	return s

func item_name(it: Dictionary) -> String:
	if it.leg == "" and it.get("set", "") == "": return t(it.n)
	var tail: String = Core.LEGEND[it.leg][0] if it.leg != "" else Core.SETS[it.set][0]; return t(it.n.trim_suffix(" " + tail)) + " " + t(tail)

func _ready() -> void:
	anims = JSON.parse_string(FileAccess.get_file_as_string("res://data/anims.json"))
	tiles = JSON.parse_string(FileAccess.get_file_as_string("res://data/tiles.json"))
	font_title = load("res://assets/fonts/title.woff2"); font_text = load("res://assets/fonts/text.woff2")

func tex(n: String) -> Texture2D:
	if not _tex.has(n): _tex[n] = load("res://assets/gfx/%s.png" % n)
	return _tex[n]

func icon(i: int) -> AtlasTexture:
	var key := "icon%d" % i
	if not _tex.has(key):
		var a := AtlasTexture.new(); a.atlas = tex("icons"); a.region = Rect2((i % 8) * 32, (i / 8) * 32, 32, 32); _tex[key] = a
	return _tex[key]

const ART := [[[97, 98, 99], [104, 105, 105], [109, 110, 111], [113, 114, 115], [104, 106, 107], [104, 106, 107]], [[153, 161, 161], [193, 193, 193], [137, 137, 137], [145, 145, 145], [185, 185, 185], [185, 185, 185]]]
func item_icon(it: Dictionary) -> AtlasTexture:
	return icon(ART[it.s][it.h][mini(2, it.il / 20)] if it.s < 2 else [198, 199, 204, 205, 207][it.r])
