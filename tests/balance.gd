extends Node
## The game played by a sensible person, without pictures. args: hours=, seed=, loops=<look at the game every n seconds>
func _ready() -> void:
	var hours := 6.0; var look := 45.0; var lazy := false; Core.rng.seed = 5
	for s in OS.get_cmdline_user_args():
		var v := float(s.get_slice("=", 1))
		match s.get_slice("=", 0):
			"hours": hours = v
			"seed": Core.rng.seed = int(v)
			"look": look = v
			"lazy": lazy = v > 0
			"hp", "atk", "boss", "early", "bite": Core.tune[s.get_slice("=", 0)] = v
	Core.persist = false; Core.quiet = true; Core.reset_all()
	var t := 0.0; var next := 0.0; var last := 1; var last_t := 0.0; var run_t := 0.0; var mark := {}; var wipes := 0; var was := true; var leg := 0; var walls := {}
	while t < hours * 3600:
		Core.tick(); t += Core.TICK
		if was and not Core.opts.push: wipes += 1
		was = Core.opts.push
		if Core.stage % 10 == 0 and Core.stage == Core.best and Core.runs == 0: walls[Core.stage] = 0 + wipes
		if t >= next:
			next = t + look
			if Core.read(JSON.stringify(Core.pack(), "", false, true)).is_empty(): print("FEHLER Spielstand nicht lesbar nach %.0f s: " % t, Core.pack()); get_tree().quit(1); return
			if not lazy: # the lazy player only watches
				for h in 6: Core.spend(h)
				Core.forge_all(); Core.claim_goals()
			for i in 3: if i < Core.tasks.size(): Core.claim(i)
			if Core.best > last: last = Core.best; last_t = t
			for m in [2, 5, 10, 11, 20, 21, 30, 31, 40, 50, 60, 70, 80, 100, 120, 150, 200]:
				if Core.record >= m and not mark.has(m): mark[m] = 1; print("%6.1f min  Ebene %-3d Stufe %d, Gold %s, Splitter %d, Niederlagen %d" % [t / 60, m, Core.lvl[0], Core.short(Core.gold), Core.shards, wipes])
			if t - last_t > (1500 if Core.runs else 1200) and Core.reward() > 0:
				var r := Core.reward(); Core.gate(); print("%6.1f min  Aschetor %d nach %.0f min bei Rekord %d: +%d Asche" % [t / 60, Core.runs, (t - run_t) / 60, Core.record, r]); run_t = t; last = Core.best; last_t = t
				var got := true
				while got:
					got = false
					for k in ["kraft", "herz", "xp", "pfad", "gold", "fund", "gut"]: if Core.buy_boon(k): got = true
	for h in 6: for it in Core.worn[h]: if it != null and it.leg != "": leg += 1
	print("Niederlagen bis zum Waechter: ", walls); print("BALANCE ok: Rekord %d, Neuanfaenge %d, Niederlagen %d, Legendaere getragen %d" % [Core.record, Core.runs, wipes, leg]); get_tree().quit()
