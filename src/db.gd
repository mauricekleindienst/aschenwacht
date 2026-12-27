extends Node
## Animations, tiles, fonts and textures.
var anims := {}
var tiles := {}
var _tex := {}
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
	tiles = JSON.parse_string(FileAccess.get_file_as_string("res://data/tiles.json"))
	font_title = load("res://assets/fonts/title.woff2"); font_text = load("res://assets/fonts/text.woff2")

func tex(n: String) -> Texture2D:
	if not _tex.has(n): _tex[n] = load("res://assets/gfx/%s.png" % n)
	return _tex[n]

func icon(i: int) -> AtlasTexture:
	var key := "icon%d" % i
	if not _tex.has(key):
		var o: Array = Ui.sheet.icons; _tex[key] = Ui.piece(Rect2(o[0] + (i % 8) * 32, o[1] + (i / 8) * 32, 32, 32))
	return _tex[key]

const ART := [[[97, 98, 99], [104, 105, 105], [109, 110, 111], [113, 114, 115], [104, 106, 107], [104, 106, 107]], [[153, 161, 161], [193, 193, 193], [137, 137, 137], [145, 145, 145], [185, 185, 185], [185, 185, 185]]]
func item_icon(it: Dictionary) -> AtlasTexture:
	return icon(ART[it.s][it.h][mini(2, it.il / 20)] if it.s < 2 else [198, 199, 204, 205, 207][it.r])
