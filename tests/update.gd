extends Node
## Plays through the updater against a small server (tools/test_update.sh) that behaves like GitHub.
func until(st: Array) -> String:
	for i in 400:
		if Upd.state in st: return Upd.state
		await get_tree().process_frame
		OS.delay_msec(5)
	return Upd.state
func _ready() -> void:
	Core.persist = false; var bad := 0; var base: String = OS.get_cmdline_user_args()[0]; Upd.api = base + "/repos/"; Upd.files = base + "/"; Upd.here = "0.3.0"
	for v in [["0.10.0", "0.9.9", true], ["v1.0", "0.9.9", true], ["0.3.0", "0.3.0", false], ["0.2.9", "0.3.0", false], ["v0.3.1", "0.3", true]]: if Upd.newer(v[0], v[1]) != v[2]: bad += 1; print("FEHLER Vergleich ", v)
	for c in [["me/missing", "none"], ["me/old", "latest"], ["me/nofile", "fail"], ["me/foreign", "fail"], ["me/broken", "fail"], ["me/good", "new"], ["me/forged", "new"]]:
		Upd.repo = c[0]; Upd.info = {}; Upd.state = ""; Upd.check(); var got: String = await until(["none", "latest", "new", "fail"])
		print("UPDATE ", c[0], " -> ", got, " | ", Upd.line()); if got != c[1]: bad += 1; print("FEHLER erwartet ", c[1])
		if got == "new":
			Upd.state = "load"; Upd.ask(Upd.info.url, Upd.FILE, func(r, code, h, b): Upd.state = "ready_ok" if r == OK and code == 200 and FileAccess.get_sha256(Upd.FILE) == Upd.info.sha else "x"; if Upd.state == "x": Upd.drop("beschädigt"))
			var end: String = await until(["ready_ok", "fail"]); print("  Download -> ", end, ", Datei bleibt: ", FileAccess.file_exists(Upd.FILE)); if end != ("ready_ok" if c[0] == "me/good" else "fail") or FileAccess.file_exists(Upd.FILE) != (c[0] == "me/good"): bad += 1; print("FEHLER Download")
	DirAccess.remove_absolute(Upd.FILE); print("UPDATE ok" if bad == 0 else "UPDATE %d Fehler" % bad); get_tree().quit(bad)
