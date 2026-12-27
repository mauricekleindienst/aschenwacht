extends Node
## Looks for a newer release on GitHub, loads its APK after the player agrees and hands it to Android.
## Android itself only installs it when it is signed with the same key as the running game.

var repo: String = ProjectSettings.get_setting("application/config/update_repo", "")
var api := "https://api.github.com/repos/"
var files := "https://github.com/"
var here: String = ProjectSettings.get_setting("application/config/version", "0")
var state := "" # "", check, new, load, ready, latest, none, fail
var info := {} # {version, notes, url, size, sha, page}
var why := ""
var http: HTTPRequest
const FILE := "user://update.apk"

func _ready() -> void:
	if FileAccess.file_exists(FILE): DirAccess.remove_absolute(FILE) # installed or given up
	if Core.persist and (OS.has_feature("mobile") or OS.has_feature("pc") and OS.has_feature("template")): get_tree().create_timer(3).timeout.connect(func(): if Core.opts.upd: check())

func ask(url: String, to_file: String, done: Callable) -> void:
	if http: http.queue_free()
	http = HTTPRequest.new(); http.use_threads = true; http.timeout = 0 if to_file else 20; http.download_file = to_file; http.accept_gzip = to_file == ""; add_child(http)
	http.request_completed.connect(done)
	if http.request(url, ["Accept: application/vnd.github+json"] if to_file == "" else []) != OK: failed("Keine Verbindung.")

func failed(tx: String) -> void:
	state = "fail"; why = tx

func newer(a: String, b: String) -> bool:
	var x := a.trim_prefix("v").split("."); var y := b.trim_prefix("v").split(".")
	for i in 3:
		var p := int(x[i]) if i < x.size() else 0; var q := int(y[i]) if i < y.size() else 0
		if p != q: return p > q
	return false

func shop() -> bool: # shops update their games themselves
	return OS.has_feature("store") or "--shop" in OS.get_cmdline_user_args()
func check() -> void:
	if shop(): state = "latest"; return
	if state in ["check", "load"]: return
	state = "check"; ask(api + repo + "/releases/latest", "", answer)

func answer(res: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if res != OK: failed("Keine Verbindung."); return
	if code == 404: state = "none"; return
	var d = JSON.parse_string(body.get_string_from_utf8()) if code == 200 else null
	if not d is Dictionary or not d.get("tag_name") is String: failed("GitHub antwortet gerade nicht. Versuche es später."); return
	if not newer(d.tag_name, here): state = "latest"; return
	if OS.has_feature("template") and OS.has_feature("pc"): info = {version = d.tag_name.trim_prefix("v"), notes = str(d.get("body", "")).strip_edges(), page = files + repo + "/releases/latest"}; state = "new"; return # the player fetches it from there
	for a in d.get("assets", []):
		var sha := str(a.get("digest", ""))
		if str(a.name).ends_with(".apk") and str(a.browser_download_url).begins_with(files + repo + "/releases/download/") and sha.begins_with("sha256:"):
			info = {version = d.tag_name.trim_prefix("v"), notes = str(d.get("body", "")).strip_edges(), url = a.browser_download_url, size = float(a.size), sha = sha.trim_prefix("sha256:"), page = files + repo + "/releases/latest"}
			state = "new"; return
	failed("Dem neuen Release fehlt die Spieldatei.")

func fetch() -> void:
	if not state in ["new", "fail"] or info.is_empty(): return
	if OS.get_name() != "Android": OS.shell_open(info.page); return # only Android installs files itself
	state = "load"; ask(info.url, FILE, loaded)

func loaded(res: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	if res != OK or code != 200: drop("Der Download ist abgebrochen."); return
	if FileAccess.get_sha256(FILE) != info.sha: drop("Die Datei ist beschädigt und wurde gelöscht."); return
	state = "ready"; install()

func drop(tx: String) -> void:
	DirAccess.remove_absolute(FILE); failed(tx)

func cancel() -> void:
	if state == "load": http.cancel_request(); DirAccess.remove_absolute(FILE); state = "new"

func progress() -> float:
	return http.get_downloaded_bytes() / maxf(1, info.size) if state == "load" else 0.0

func install() -> void:
	Core.save()
	if OS.shell_open(ProjectSettings.globalize_path(FILE)) != OK: failed("Android hat die Installation nicht geöffnet.")

func line() -> String:
	return {"": Db.t("Version %s") % here, "check": "Suche ...", "new": Db.t("Version %s ist da") % info.get("version", ""), "load": Db.t("Lade %d%%") % int(progress() * 100), "ready": "Bereit zum Installieren", "latest": Db.t("Version %s ist aktuell") % here, "none": "Noch kein Release veröffentlicht", "fail": why}[state]
