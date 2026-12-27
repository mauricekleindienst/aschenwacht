class_name Guide
extends RefCounted
## Title, prologue, the hand that points at things, the way of the watch, explanations. Draws on the Hud.

const PROLOGUE := ["Dreihundert Jahre lang brannte auf dem Hügel ein Feuer. Solange die Wacht es hütete, blieben die Toten liegen.",
	"In einer einzigen Nacht ging es aus. Niemand weiß, warum.",
	"Noch vor dem Morgen standen sie auf.",
	"Einst zählte die Wacht hundert Köpfe. Heute steigt einer hinab: Bran.",
	"Tief unten hüten fremde Wächter, was von der Glut übrig ist. Hol sie zurück. Und finde die, die noch kämpfen wollen."]
## What each screen is about: [heading, text]
const AID_TO := 60 # up to this record a defeat by a guardian shows what lies ready
const EXPLAIN := {
	react = ["Reaktionen", [["So geht es", "Feuer, Eis, Blitz und Gift haften am Gegner. Trifft ihn danach eine Fähigkeit mit einem passenden anderen Element, reagieren beide. Stahl haftet nicht, er muss als Zweites treffen. Die Zahl ist der Zusatzschaden, gemessen am Angriff."], ["Gruppe wählen", "Nehmt Helden mit, deren Elemente zusammenpassen, und lasst sie kurz nacheinander zuschlagen."]]],
	guard = ["Wächter", [["Der große Schlag", "Auf jeder zehnten Ebene steht einer. Bevor er zuschlägt, holt er aus. Friert er in diesem Moment ein, fällt der Schlag aus und er steht offen."], ["Zorn", "Ab Ebene 20 kämpft er in der zweiten Hälfte anders."], ["Bollwerk", "Ab Ebene 40 schützt er sich, kurz bevor er fällt. Reaktionen reißen den Schild dreimal so schnell ein, und eure Finger helfen mit."]]],
	omen = ["Omen", [["Die Regel", "Ab Ebene 31 gilt alle zehn Ebenen eine Regel. Sie steht oben im Kampf, tippt darauf."], ["Anpassen", "Manche schwächen ein Element, andere stärken es. Eine andere Gruppe oder Taktik ist oft mehr wert als eine Stufe."]]],
	meet = ["Am Weg", [["Funde", "Truhen, Schreine, Gräber und Fremde. Ihr habt immer zwei Antworten. Sagst du nichts, nehmen sie die linke."], ["Der Weg gabelt sich", "Ab Ebene 31 wählt ihr zwischen einem sicheren und einem schweren Weg. Der schwere bringt mehr."], ["Einer kommt wieder", "Ab Ebene 33 stellt sich euch ein Rivale. Lasst ihr ihn ziehen, wächst er, und sein Preis mit ihm."]]],
	craft = ["Werkstatt", [["Steine", "Sie geben einem Stück Eigenschaften, würfeln sie neu, fügen welche hinzu oder entfernen sie. Tippt einen an, dann steht da, was er tut."], ["Werkbank", "Hier setzt ihr eine Eigenschaft, die ihr selbst wählt, eine je Stück."], ["Runen", "Ab Ebene 18. In einer Fassung verändern sie, wie eine Fähigkeit wirkt. Drei gleiche werden zu einer besseren."]]],
	group0 = ["Ausrüstung", [["Drei Plätze", "Waffe, Rüstung, Ring. Die Waffe erhöht den Angriff, die Rüstung das Leben, der Ring beides."], ["Schmieden", "Tippe auf ein Stück. Jede Stufe kostet Gold und Splitter und macht es 8% stärker."], ["Kraft", "Die goldene Zahl fasst alles zusammen. Steigt sie, kommt ihr tiefer."]]],
	group1 = ["Taktik", [["Drei Fähigkeiten", "Sie öffnen sich auf Stufe 1, 6 und 15 und laden von selbst nach."], ["Einsatz", "Der Knopf rechts legt fest, wann eine Fähigkeit benutzt wird. Spare Starkes für den richtigen Moment."], ["Wächter", "Holt ein Wächter aus, unterbricht ihn eine Frostnova. Dann steht er 5 s offen: Angriffe treffen 50% härter, Fähigkeiten doppelt. Hebe Starkes dafür auf."]]],
	group2 = ["Talente", [["Punkte", "Alle zwei Stufen gibt es einen Punkt für den Talentbaum. „Selbst verteilen“ nimmt dir die Wahl ab."], ["Meisterschaft", "Ab Stufe 40 wählst du eine von zweien. Du kannst jederzeit wechseln."], ["Neuer Durchgang", "Am Aschetor verbrennen die Punkte. Danach verteilst du sie neu."]]],
	loot0 = ["Beute", [["Farben", "Weiß, Blau, Gelb, Lila, Orange: je seltener, desto mehr Eigenschaften."], ["Zeichen", "Grüner Pfeil: besser als das Getragene. Grüner Punkt: Teil eines Sets. Zwei oder drei Teile schalten Kräfte frei."], ["Splitter", "Was du nicht brauchst, zerlegst du. Splitter braucht die Schmiede."], ["Werkstatt", "Jedes Stück trägt bis zu zwei Präfixe und zwei Suffixe in fünf Rängen, T1 ist der beste. Steine würfeln sie neu, fügen hinzu oder entfernen."]]],
	loot1 = ["Händler", [["Ware", "Sechs Dinge, alle für Gold. Neue bringt Skrit nach vier Stunden und nach jedem neu besiegten Wächter."], ["Glücksgriff", "Ihr wählt, was es ist und für wen. Wie gut es ist, zeigt sich erst danach. Auch Legendäres ist dabei."]]],
	loot2 = ["Lager", [["Ausbauen", "Tippt im Bild an, was ihr bauen wollt. Es bleibt für immer, auch nach dem Aschetor."], ["Preise", "Jede Stufe kostet so viel, wie Gegner in einer bestimmten Tiefe fallen lassen. Wartet ihr, bis ihr tiefer seid, wird sie leicht."]]],
	trips0 = ["Unterwegs", [["Reisen", "Wer nicht kämpft, geht auf Reisen und bringt Gold und Funde mit, auch wenn das Spiel zu ist."], ["Aufträge", "Drei kleine Ziele nebenbei. Ist eines erfüllt, kommt ein neues."]]],
	trips5 = ["Karten", [["Öffnen", "Vier Wellen und ein Wächter. Die Karte wird verbraucht. Beendet ihr das Spiel mittendrin, bekommt ihr sie zurück."], ["Gefahren", "Steine geben Karten Gefahren. Jede macht den Kampf schwerer und bringt mehr Beute."], ["Atlas", "Jeder Ort gibt beim ersten Sieg einen Punkt, als seltene Karte zwei."], ["Herrscher", "Vier gleiche Fragmente rufen einen von dreien. Ihre Siegel rufen den Ersten Wächter."]]],
	trips4 = ["Labyrinth", [["Räume", "Neun Räume, vor jedem wählt ihr eine Tür. Eure Wunden bleiben. Gaben gelten bis zum Ende."], ["Baumeister", "Er wartet in Raum drei, sechs und neun und wird jedes Mal stärker."], ["Schlüssel", "Wächter lassen sie fallen. Verliert ihr, zerbricht einer."], ["Aufstieg", "Die ersten beiden Labyrinthe geben jedem Helden je zwei Punkte für seine Klasse."]]],
	trips3 = ["Halle der Wächter", [["Fordern", "Besiegte Wächter warten hier, in jedem Rang zehn Ebenen stärker. Ab Rang 3 haben sie eine Eigenart. Eure Reise steht so lange still."], ["Siegel", "Nur ein Sieg kostet ein Siegel. Jeden Tag kommen drei dazu, sechs könnt ihr aufheben."], ["Relikte", "Jeder Sieg stärkt ein Relikt. Es wirkt für alle Helden und bleibt auch nach dem Aschetor."], ["Wochenprüfung", "Ab Ebene 45: zehn Wächter nacheinander, jede Woche unter einem anderen Gesetz. Versucht es, so oft ihr wollt. Wie tief sie stehen, legt euer erster Versuch der Woche fest."]]],
	"trips-1" = ["Reisen", [["Orte", "Sechs Orte. Unter jedem Bild steht, was dort gerade wartet. Ein roter Punkt heißt: Es gibt etwas zu holen oder zu tun."], ["Mehr", "Je tiefer ihr kommt, desto mehr Orte öffnen sich."]]],
	trips1 = ["Erfolge", [["Ziele", "Zwanzig Reihen mit je fünf Zielen. Sie zählen über das Aschetor hinaus."], ["Lohn", "Leuchtet eine Karte, tippe darauf: Splitter, bei höheren Zielen auch Asche."], ["Orte", "Glänzt etwas am Wegrand, tippe darauf, dann bekommt ihr alles. Im Vorbeigehen ist es nur die Hälfte. Funde heben den Rang des Ortes."]]],
	trips2 = ["Die lange Nacht", [["Stunden", "Jede Stunde hat drei Wellen, in jeder dritten kommt ein Wächter. Eure Wunden bleiben."], ["Der Topf", "Nach jeder Stunde geht ihr heim und behaltet alles, oder ihr bleibt unter einer neuen Last. Fallt ihr, bleibt ein Drittel."], ["Holz", "Einmal je Nacht heilt es alle. Die Stunde danach zahlt nur halb."], ["Für immer", "Jede Stunde, die ihr zum ersten Mal haltet, macht alle stärker. Nach zwanzig wird es Morgen."]]],
	ash = ["Aschetor", [["Neubeginn", "Kommt ihr nicht mehr weiter, geht durch das Tor. Stufen, Talente und Gold verbrennen zu Asche."], ["Asche", "Damit kaufst du Segen, die für immer bleiben. So kommt ihr jedes Mal tiefer."], ["Wann?", "Je tiefer ihr wart, desto mehr Asche. Es lohnt sich, wenn ihr eine Weile feststeckt."]]]}
var h: Hud
var steps: Array
var shown := "" # the step on screen
var age := 0.0
const PATIENT := 14.0 # so long a hint may darken the picture, then it waits as a small sign
var rest := "" # the hint that waits
var scene := 0
var scene_t := 0.0
var first := 0 # first row of the way that is shown

func _init(hud: Hud) -> void:
	h = hud
	var party_tab := func(then: Callable) -> String: return "nav_group" if h.tab != "group" else then.call()
	# id, text, when, where to point, whether that spot is to be touched, done when
	steps = [
		["fight", "Deine Helden kämpfen von selbst, auch wenn das Spiel zu ist. Du führst sie: wer mitkommt, was sie tragen, wie sie kämpfen.", func(): return true, func(): return "stage", false, func(): return false],
		["level", "Jede Ebene hat drei Wellen. Auf jeder zehnten wartet ein Wächter, der viel stärker ist.", func(): return true, func(): return "level", false, func(): return false],
		["goal", "Hier steht euer nächstes Ziel. Tippe später darauf: Dann siehst du den ganzen Weg der Wacht und holst Belohnungen ab.", func(): return true, func(): return "goal", false, func(): return false],
		["claim", "Euer erster Meilenstein! Tippe darauf und hol die Belohnung ab.", func(): return Core.goal_ready(), func(): return "goal", true, func(): return Core.goals > 0 or not h.over.is_empty() and h.over.k == "path"],
		["find", "Dein erster Fund! Bran trägt ihn schon. Bessere Stücke legen deine Helden von selbst an.", func(): return Core.worn[0][0] != null and Core.done("kill") < 60, func(): return party_tab.call(func(): return "gear0"), false, func(): return false],
		["edda", "Edda ist dabei! Tippe auf ihr Bild.", func(): return Core.known(1), func(): return party_tab.call(func(): return "face1"), true, func(): return h.tab == "group" and h.sel == 1],
		["tactic", "Unter Taktik bestimmst du, wann sie ihre Fähigkeiten einsetzt.", func(): return Core.known(1), func(): return party_tab.call(func(): return "seg1"), true, func(): return h.tab == "group" and h.page == 1],
		["order", "Feuerball kommt gerade, sobald er bereit ist. Tippe auf den Knopf und sieh dir an, was noch geht.", func(): return Core.known(1), func(): return party_tab.call(func(): return "seg1" if h.page != 1 else "order0"), true, func(): return not h.over.is_empty() and h.over.k == "order"],
		["talent", "Ein Talentpunkt! Gib ihn aus, das macht sofort stärker.", func(): return range(6).any(func(i): return Core.known(i) and Core.points(i) > 0), func(): return party_tab.call(func():
			if Core.points(h.sel) <= 0: return "face%d" % range(6).filter(func(i): return Core.known(i) and Core.points(i) > 0)[0]
			return "seg2" if h.page != 2 else "plus"), true, func(): return Core.tree.any(func(q): return q.size() > 0)],
		["forge", "Ihr habt Gold und Splitter. In der Schmiede wird eure Ausrüstung stärker.", func(): return Core.record >= 4 and Core.gold > 60 and Core.shards > 2, func(): return "nav_loot" if h.tab != "loot" else ("mart0" if h.mart else "forge"), true, func(): return Core.worn.any(func(w): return w.any(func(it): return it != null and it.up > 0))],
		["points", "Schon wieder Talentpunkte! Mit „Selbst verteilen“ gehen alle auf einmal dorthin, wo sie am meisten helfen.", func(): return Core.known(0) and range(6).any(func(i): return many(i)), func(): return party_tab.call(func():
			if not many(h.sel): return "face%d" % range(6).filter(many)[0]
			return "seg2" if h.page != 2 else "share"), true, func(): return Core.done("spread") > 0 or Core.opts.spread],
		["meet", "Etwas liegt am Weg. Ihr habt die Wahl. Sagst du nichts, nehmen sie die linke.", func(): return h.meeting() and not Core.meet.k in ["weg", "feind"], func(): return "pick", true, func(): return Core.meet.is_empty() and Core.done("meet") > 0],
		["more", "Schon wieder Belohnungen! Sie warten immer hier oben, bis du sie abholst.", func(): return Core.goals > 0 and Core.goals + 1 < Core.GOALS.size() and Core.record >= Core.GOALS[Core.goals + 1][0], func(): return "goal", true, func(): return Core.goals > 2],
		["trader", "Ein Händler! Er verkauft Steine, Splitter und Ausrüstung für Gold.", func(): return Core.record >= Core.SHOP_AT and Core.gold >= Core.luck_cost(), func(): return "nav_loot" if h.tab != "loot" else "mart1", true, func(): return h.tab == "loot" and h.mart == 1],
		["camp", "Euer Lager kann wachsen. Was ihr mit Gold baut, bleibt auch nach dem Aschetor.", func(): return Core.record >= Core.CAMP_AT and h.camp.can(), func(): return "nav_loot" if h.tab != "loot" else "mart2", true, func(): return h.tab == "loot" and h.mart == 2],
		["build", "Tippt an, was ihr haben wollt. Das hier könnt ihr euch schon leisten: Baut es!", func(): return h.tab == "loot" and h.mart == 2 and h.camp.sel >= 0 and Core.camp[h.camp.sel] < Core.CAMP[h.camp.sel][2] and Core.gold >= Core.camp_cost(h.camp.sel), func(): return "build", true, func(): return Core.camp.any(func(v): return v > 0)],
		["craft", "Ihr habt Steine gefunden! In der Werkstatt gebt ihr euren Stücken damit neue Eigenschaften.", func(): return Core.stones.values().reduce(func(p, q): return p + q, 0) >= 3 and Core.record >= 9, func(): return "nav_loot" if h.tab != "loot" else ("mart0" if h.mart else "craft"), true, func(): return Core.done("craft") > 0 or not h.over.is_empty() and h.over.k == "craft"],
		["rune", "Eine Rune! Setzt sie in eine Fassung, dann verändert sie eine Fähigkeit. Fassungen schlägt der Bohrstein.", func(): return not Core.runes.is_empty(), func(): return "nav_loot" if h.tab != "loot" else ("mart0" if h.mart else "craft"), true, func(): return not h.over.is_empty() and h.over.k == "craft"],
		["focus", "Ein besonderer Gegner! Tippe auf ihn, dann greifen alle ihn an. Das geht bei jedem Gegner.", func(): return Core.foes.any(func(f): return f.hp > 0 and (f.elite != "" or f.flee > 0)), func(): return "elite", true, func(): return Core.focus >= 0],
		["rival", "Dieser hier vergisst euch nicht. Stellt ihn gleich, oder lasst ihn ziehen: Dann wächst er, und sein Preis mit ihm.", func(): return h.meeting() and Core.meet.k == "feind", func(): return "rival", true, func(): return Core.meet.is_empty() and Core.rival.get("met", 0) > 0],
		["bond", "Zwei Helden können gemeinsam zuschlagen. Leuchtet das Zeichen, dann tippe darauf!", func(): return Core.accord >= Pact.FULL and not h.busy() and Core.front() >= 0, func(): return "bond", true, func(): return Core.done("bond") > 0 or not h.over.is_empty() and h.over.k == "bond"],
		["trips", "Wer gerade nicht kämpft, kann auf Reisen gehen und Beute mitbringen.", func(): return Core.record >= 12 and Core.trips.is_empty() and h.free_heroes().size() > 0, func(): return "nav_trips" if h.tab != "trips" else ("road0" if h.road != 0 else "send"), true, func(): return not Core.trips.is_empty() or not h.over.is_empty() and h.over.k == "trip"],
		["open", "Der Wächter ist zäh? Yrsa unterbricht ihn, dann steht er kurz offen. Hebe dafür starke Fähigkeiten auf: „Wächter steht offen“.", func(): return Core.grudge >= 2 and Core.record >= 38 and 4 in Core.party and 1 in Core.party, func(): return party_tab.call(func(): return "face1" if h.sel != 1 else ("seg1" if h.page != 1 else "order2")), true, func(): return Core.orders.any(func(o): return 8 in o)],
		["gate", "Ihr seid stark genug für das Aschetor. Kommt ihr nicht mehr weiter, beginnt dort neu und werdet für immer stärker.", func(): return Core.reward() > 0 and Core.runs == 0 and (Core.stalled() > 240 or Core.grudge >= 3), func(): return "nav_ash", true, func(): return h.tab == "ash"],
		["hall", "Besiegte Wächter könnt ihr in ihrer Halle erneut fordern. Jeder Sieg stärkt ein Relikt, das auch das Aschetor übersteht.", func(): return Core.record >= Core.HALL_AT and Core.duel.is_empty(), func(): return "nav_trips" if h.tab != "trips" else ("road3" if h.road != 3 else "hall"), true, func(): return not Core.duel.is_empty() or Core.relics.any(func(v): return v > 0)],
		["trial", "Eine Prüfung für jede Woche: zehn Wächter, ein Gesetz, eine Gunst. Wie weit kommt ihr?", func(): return Core.record >= Core.TRIAL_AT and not Core.aside(), func(): return "nav_trips" if h.tab != "trips" else ("road3" if h.road != 3 else ("trial" if h.trials else "half1")), true, func(): return Core.done("trial") > 0],
		["night", "Es wird dunkel. Haltet ein Feuer, solange ihr euch traut, und geht heim, bevor es euch holt.", func(): return Core.record >= Core.NIGHT_AT and not Core.aside() and Core.night_why() == "", func(): return "nav_trips" if h.tab != "trips" else ("road2" if h.road != 2 else "night"), true, func(): return Core.done("night") > 0],
		["lab", "Ein Schlüssel! Damit betretet ihr das Labyrinth. Wer den Baumeister besiegt, darf aufsteigen.", func(): return Core.keys > 0 and Core.record >= Core.LAB_AT and Core.lab.is_empty() and Core.lab_why(1) == "", func(): return "nav_trips" if h.tab != "trips" else ("road4" if h.road != 4 else "lab"), true, func(): return not Core.lab.is_empty() or Core.maze > 0],
		["rise", "Eure Helden können aufsteigen! Wählt für jeden eine von zwei Klassen.", func(): return h.can_rise() and Core.lab.is_empty(), func(): return "nav_trips" if h.tab != "trips" else ("road4" if h.road != 4 else "ascend"), true, func(): return Core.ascent.any(func(q): return q[0] >= 0) or not h.over.is_empty() and h.over.k == "ascend"],
		["maps", "Karten! Jede führt an einen Ort jenseits des Abstiegs. Öffnet eine und seht, was dort liegt.", func(): return not Core.maps.is_empty() and Core.trek.is_empty() and Core.lab.is_empty() and Core.duel.is_empty(), func(): return "nav_trips" if h.tab != "trips" else ("road5" if h.road != 5 else "map0"), true, func(): return Core.done("trek") > 0 or not Core.trek.is_empty() or not h.over.is_empty() and h.over.k == "map"],
		["atlas", "Ein Atlaspunkt! Damit bestimmt ihr, was Karten euch bringen.", func(): return Core.atlas_points() > 0 and Core.trek.is_empty(), func(): return "nav_trips" if h.tab != "trips" else ("road5" if h.road != 5 else "atlas"), true, func(): return not Core.gifts.is_empty() or not h.over.is_empty() and h.over.k == "atlas"],
		["master", "Stufe 40! Wähle eine Meisterschaft. Du kannst jederzeit wechseln.", func(): return range(6).any(func(i): return ripe(i)), func(): return party_tab.call(func():
			if not ripe(h.sel): return "face%d" % range(6).filter(ripe)[0]
			return "seg2" if h.page != 2 else "master"), true, func(): return Core.master.any(func(v): return v >= 0)]]

func many(i: int) -> bool: # points that nobody has spent for a while
	return Core.known(i) and Core.points(i) >= 3
func ripe(i: int) -> bool:
	return Core.known(i) and Core.lvl[i] >= Core.MASTER_AT and Core.master[i] < 0

func skip() -> void:
	for S in steps: Core.seen[S[0]] = 1
	Core.save()

func current() -> Array: # the step that is due, or nothing
	for S in steps:
		if Core.seen.has(S[0]): continue
		if S[5].call(): Core.seen[S[0]] = 1; continue
		if S[2].call(): return S
	return []

## Darkens everything but one spot and says what it is for.
func point(dt: float) -> void:
	var S := current()
	if S and rest == S[0]:
		if not h.over: sign_of()
		shown = ""; return
	if S.is_empty() or not Core.opts.hints or h.over or h.spoils.at > 0 or h.finds and not h.busy() or h.ban[3] < 1.6 or h.land[4] < 3.6 or h.game.stage.look > 0 or h.game.stage.fall > 0 or h.game.stage.gate >= 0 or h.rise < 1: shown = ""; return
	var name: String = S[3].call()
	if not h.spots.has(name): return
	if shown != S[0] + name: shown = S[0] + name; age = 0
	age += dt; if age > PATIENT: rest = S[0]; shown = ""; return
	var a := minf(1, minf(age, PATIENT - age) * 4); var r: Rect2 = h.spots[name].grow(6 + 3 * sin(h.t * 5) * float(S[4])); var W := h.room; var dark := Color(0, 0, 0, 0.62 * a)
	for q in [Rect2(0, 0, W.x, r.position.y), Rect2(0, r.end.y, W.x, W.y - r.end.y), Rect2(0, r.position.y, r.position.x, r.size.y), Rect2(r.end.x, r.position.y, W.x - r.end.x, r.size.y)]: if q.size.x > 0 and q.size.y > 0: Ui.fill(h, q, dark)
	var b := Hud.look("card").duplicate(); b.draw_center = false; b.set_border_width_all(3); b.border_color = Color(1, 0.86, 0.45, a); h.draw_style_box(b, r)
	var full := minf(W.x - 28, 692.0) if h.wide else W.x - 28; var tw := full - 130; var hh := maxf(118, Db.font_text.get_multiline_string_size(Db.t(S[1]), HORIZONTAL_ALIGNMENT_LEFT, tw - 22, 24).y + 78)
	var y := r.position.y - hh - 26 if r.get_center().y > W.y * 0.45 and r.position.y > hh + 40 else r.end.y + 26
	if name == "stage": y = r.end.y - hh - 70
	var left := 14.0
	if h.wide: # beside the page, or below what is shown in the fight
		left = maxf(14, h.edge - full - 24) if r.position.x >= h.edge - 10 else clampf(r.get_center().x - full / 2, 14, maxf(14, h.edge - full - 14)); y = clampf(r.get_center().y - hh / 2 if r.position.x >= h.edge - 10 else y, 14, W.y - hh - 24)
	var k := Rect2(left, y + (1 - a) * 14, full, hh); Ui.panel(h, k, 0.5)
	h.draw_texture_rect(Ui.t("por_marta"), Rect2(k.position + Vector2(16, 16), Vector2(96, 96)), false); h.para(k.position + Vector2(130, 42), tw - 22, S[1], 24, Color("fff0d0"))
	h.label(Vector2(k.end.x - 20, k.end.y - 18), "Tippe auf die helle Stelle" if S[4] else "Tippen für weiter", 19, Hud.GOLD, Db.font_text, 2)
	var out := Rect2(k.position + Vector2(118, hh - 46), Vector2(210, 44)); h.label(out.position + Vector2(12, 28), "Überspringen", 19, Hud.DIM)
	if S[4]: # a finger that taps
		var up := r.position.y > W.y * 0.45; var c := Vector2(r.get_center().x, (r.position.y - 12 if up else r.end.y + 12) + (6 * sin(h.t * 6)) * (-1 if up else 1)); var d := -14.0 if up else 14.0
		if absf(c.y - k.get_center().y) > hh / 2: h.draw_colored_polygon([c, c + Vector2(-12, d), c + Vector2(12, d)], Hud.GOLD)
		h.hot = h.hot.filter(func(q): return r.grow(8).encloses(q[0]) or q[0].has_point(r.get_center()) and q[0].size.y < 260)
	else: h.hot = [[Rect2(Vector2.ZERO, W), func(): Core.seen[S[0]] = 1, false, "all"]]
	h.area(out, skip)

func sign_of() -> void: # nobody followed the hint: it no longer stands in the way of the fight
	h.zone("page"); h.lay(); var c := Vector2(100, h.y0 - 84); var r := 25.0 + 1.5 * sin(h.t * 3); Ui.spot(h, c, r + 3, Color(1, 0.86, 0.45)); Ui.spot(h, c, r, Color("1a1920"))
	Ui.disc(h, c, r, "por_marta"); var b := c + Vector2(19, -19); Ui.spot(h, b, 11, Color("c8431f")); h.label(b + Vector2(0, 7), "!", 19, Color.WHITE, Db.font_title, 1)
	h.mark("rest", Rect2(c - Vector2(30, 30), Vector2(60, 60))); h.area(Rect2(c - Vector2(27, 34), Vector2(72, 68)), func(): rest = ""; shown = ""; age = 0); h.zone("all"); h.lay()

# --- after a defeat ----------------------------------------------------------------------------
## What makes the party stronger at once: id -> [heading, text, icon, button, what it does]
func aid(k: String) -> Array:
	match k:
		"goal": if Core.goal_ready(): return ["Meilenstein erreicht", "Deine Belohnung liegt noch da.", "Abholen", func(): Core.claim_goals()]
		"points":
			var n := range(6).reduce(func(s, i): return s + (Core.points(i) if Core.known(i) else 0), 0) as int
			if n > 0: return ["Talentpunkte frei", Db.t("%d Punkte warten im Talentbaum.") % n if n > 1 else "Ein Punkt wartet im Talentbaum.", "Verteilen", func(): Core.count("spread"); for i in 6: if Core.known(i): Core.spend(i)]
		"trade":
			var b := bargain()
			if b >= 0: return ["Skrit hat etwas Besseres", Db.t("%s für %s Gold") % [Db.item_name(Core.shop.goods[b].it), Core.short(Core.good_cost(b))], "Kaufen", func(): Core.buy(b)]
		"forge":
			for i in Core.party: for it in Core.worn[i]: if it != null and it.up < Core.top_up() and Core.gold >= Core.upgrade_gold(it) and Core.shards >= Core.upgrade_shards(it): return ["Gold und Splitter übrig", "Die Schmiede macht eure Ausrüstung stärker.", "Verstärken", func(): Core.forge_all()]
		"maps": if not Core.opts.treks and Core.can_map(): return ["Karten statt Warten", "Solange der Weg versperrt ist, sucht ihr Beute.", "Einschalten", func(): Core.opts.treks = true]
		"gate": # nothing else helps any more: beginning anew does
			var g := Core.reward(); var n := Core.boon_reach("kraft", Core.ash + g)
			if (Core.grudge >= 3 or Core.gate_time()) and g > 0 and n > 0: return ["Das Aschetor hilft weiter", Db.t("+%s Asche, genug für +%d%% Schaden, für immer.") % [Core.short(g), roundi((pow(1.2, n) - 1) * 100)], "Ansehen", func(): h.over = {k = "gate"}]
	return []
func bargain() -> int: # what the trader sells that is better than what somebody of the party wears, -1 = nothing
	if not Core.shop_open(): return -1
	for i in Core.shop.goods.size():
		var g: Dictionary = Core.shop.goods[i]; if g.k != "gear" or g.sold or Core.gold < Core.good_cost(i): continue
		var who: int = g.it.h if g.it.s < 2 else maxi(0, Core.wearer(g.it))
		if who in Core.party and Core.worth(g.it) > Core.worth(Core.worn[who][g.it.s]) * 1.05: return i
	return -1
func might() -> float: # of the whole party
	return Core.party.reduce(func(s, i): return s + Core.strength(i), 0.0)
func offer_aid() -> bool: # only if there is something to do
	var rows: Array = ["goal", "points", "trade", "forge", "maps", "gate"].filter(func(k): return not aid(k).is_empty() and not (k == "maps" and Core.seen.has("treks")))
	if "maps" in rows: Core.seen["treks"] = 1 # said once
	if rows.is_empty(): return false
	h.over = {k = "fallen", rows = rows, was = might(), t = h.t}; return true

func fallen() -> void:
	var L: Array = h.over.rows; var r := h.card(306 + 104 * L.size(), "Ihr könnt stärker werden"); var x := r.position.x + 24; var w := r.size.x - 48; var now := might(); var left := 0
	h.label(Vector2(r.get_center().x, r.position.y + 86), "Das liegt schon bereit:", 21, Hud.DIM, Db.font_text, 1)
	for i in L.size():
		var A := aid(L[i]); var q := Rect2(x, r.position.y + 106 + i * 104, w, 94); var done := A.is_empty(); Ui.skin(h, "card", q)
		if done: h.over[L[i]] = h.over.get(L[i], ["Erledigt", ""])
		else: h.over[L[i]] = [A[0], A[1]]; left += 1
		var tx: Array = h.over[L[i]]; h.label(q.position + Vector2(18, 38), tx[0], 23, Hud.DIM if done else Color("fff0d0"), Db.font_title, 0, w - 210); h.label(q.position + Vector2(18, 70), tx[1], 19, Hud.DIM, Db.font_text, 0, w - 210)
		var c := Vector2(q.end.x - 92, q.get_center().y)
		if done: h.draw_polyline([c + Vector2(-16, 0), c + Vector2(-4, 12), c + Vector2(18, -14)], Hud.GOOD, 6, true)
		else:
			if left == 1: h.mark("aid", Rect2(q.end.x - 180, q.position.y + 14, 166, 66))
			h.button(Rect2(q.end.x - 180, q.position.y + 14, 166, 66), A[2], true, func(): 
				A[3].call()
				if L[i] != "gate": Snd.play("level_up", -6); h.cheer(Hud.GOLD, 24); Core.save())
	var y := r.end.y - 176; var up: bool = now > h.over.was * 1.001
	h.label(Vector2(r.get_center().x, y + 34), Db.t("Kraft der Gruppe: %s") % Core.short(h.over.was) if not up else "%s  >  %s   (+%d%%)" % [Core.short(h.over.was), Core.short(now), roundi((now / h.over.was - 1) * 100)], 28, Hud.GOOD if up else Hud.GOLD, Db.font_title, 1)
	if left == 0: h.mark("aid", Rect2(r.position.x + 24, r.end.y - 100, w, 74))
	var again: bool = left == 0 and not Core.opts.push
	h.button(Rect2(x, r.end.y - 100, w, 74), "Noch einmal zum Wächter" if again else "Später", true, func():
		if again: Core.opts.push = true
		h.over = {})

# --- title and prologue ------------------------------------------------------------------------
func title() -> void:
	var W := h.room; var c := W.x / 2; var y := W.y * 0.2; var fresh: bool = h.over.get("fresh", false)
	shade(0.0, W.y * 0.42, 0.85); shade(W.y, W.y * 0.7, 0.9)
	var f := Db.font_title; var fs := 104
	while f.get_string_size("ASHWATCH", 0, -1, fs).x > W.x - 60: fs -= 1
	var w := f.get_string_size("ASHWATCH", 0, -1, fs).x
	for i in 3: h.draw_string_outline(f, Vector2(c - w / 2, y), "ASHWATCH", 0, -1, fs, 26 - i * 8, Color(1, 0.35, 0.08, 0.10 + 0.03 * sin(h.t * 2.3)))
	h.draw_string_outline(f, Vector2(c - w / 2, y), "ASHWATCH", 0, -1, fs, 8, Color("1a0d06")); h.draw_string(f, Vector2(c - w / 2, y), "ASHWATCH", 0, -1, fs, Color("ffdf9a"))
	for s in [-1, 1]: h.draw_polygon([Vector2(c, y + 27), Vector2(c + s * 210, y + 28), Vector2(c, y + 29)], [Color("ffb45a"), Color(1, 0.6, 0.3, 0), Color("ffb45a")])
	h.label(Vector2(c, y + 62), "Bring die Glut zurück", 26, Color("e8c79a"), Db.font_text, 1)
	h.label(Vector2(c, W.y * 0.84), "Tippen zum Beginnen" if fresh else "Tippen zum Weiterspielen", 30, Color(1, 0.94, 0.8, 0.6 + 0.4 * sin(h.t * 2.6)), Db.font_title, 1)
	if not fresh: h.label(Vector2(c, W.y * 0.84 + 40), Db.t("Ebene %d  ·  Rekord %d") % [Core.stage, Core.record], 22, Hud.DIM, Db.font_text, 1)
	h.label(Vector2(c, W.y - h.inset.w - 26), Db.t("Version %s") % Upd.here, 18, Hud.DIM, Db.font_text, 1)
	h.prime = h.game.enter; h.area(h.everywhere(), h.game.enter)

func shade(from: float, to: float, a: float) -> void: # dark towards the edge of the picture
	h.draw_polygon([Vector2(0, from), Vector2(h.room.x, from), Vector2(h.room.x, to), Vector2(0, to)], [Color(0, 0, 0, a), Color(0, 0, 0, a), Color(0, 0, 0, 0), Color(0, 0, 0, 0)])

func begin_prologue() -> void:
	h.over = {k = "intro"}; scene = 0; scene_t = 0; h.game.stage.picture(1)

func next_scene() -> void:
	if scene_t < 0.5: return
	scene += 1; scene_t = 0
	if scene >= PROLOGUE.size(): h.game.leave_prologue()
	else: h.game.stage.picture(scene + 1)

func prologue(dt: float) -> void:
	scene_t += dt; var W := h.room; var bar := W.y * 0.09
	Ui.fill(h, Rect2(0, 0, W.x, bar), Color.BLACK); shade(W.y * 0.78, W.y * 0.55, 1.0); Ui.fill(h, Rect2(0, W.y * 0.78, W.x, W.y * 0.22), Color.BLACK)
	var tx := Db.t(PROLOGUE[scene]); var n := int(scene_t * 42); var hh := Db.font_text.get_multiline_string_size(tx, HORIZONTAL_ALIGNMENT_CENTER, W.x - 90, 31).y
	h.draw_multiline_string(Db.font_text, Vector2(45, W.y * 0.79 - hh / 2 + 24), tx.left(n), HORIZONTAL_ALIGNMENT_CENTER, W.x - 90, 31, -1, Color("f2e4c8"))
	for i in PROLOGUE.size(): Ui.spot(h, Vector2(W.x / 2 + (i - 2) * 22, W.y * 0.93), 5, Hud.GOLD if i <= scene else Color(1, 1, 1, 0.2))
	h.area(Rect2(Vector2.ZERO, W), next_scene if n >= tx.length() else func(): scene_t = 99.0)
	h.chip(Rect2(W.x - 186, h.inset.y + 14, 172, 46), "Überspringen", false, h.game.leave_prologue)
	if scene_t > 7.5 + tx.length() / 42.0 and scene_t < 90: next_scene()

# --- the way of the watch ----------------------------------------------------------------------
## The strip above the panel: what comes next, or a reward that waits.
func strip() -> void:
	var r := Rect2(14, h.y0 - 54, h.room.x - 28, 44); h.mark("goal", r); var i := Core.goals; var G: Array = Core.GOALS[mini(i, Core.GOALS.size() - 1)]
	var ready := Core.goal_ready(); Ui.skin(h, "lit" if ready else "card", r)
	if ready:
		var n := 0; while i + n < Core.GOALS.size() and Core.record >= Core.GOALS[i + n][0]: n += 1
		var p := Rect2(r.end.x - 160, r.position.y + 5, 152, 34); h.plate(p, "main"); h.label(Vector2(p.get_center().x, p.position.y + 24), "Abholen" if n == 1 else Db.t("%d abholen") % n, 20, Color("fff4dc"), Db.font_text, 1, p.size.x - 14)
		h.label(r.position + Vector2(16, 30), Db.t("Meilenstein erreicht: %s") % Db.t(G[1]), 21, Hud.GOLD.lerp(Color.WHITE, 0.3 + 0.3 * sin(h.t * 5)), Db.font_text, 0, r.size.x - 190)
	elif i >= Core.GOALS.size(): h.label(Vector2(r.get_center().x, r.position.y + 30), Db.t("Rekord: Ebene %d") % Core.record, 21, Hud.INK, Db.font_text, 1)
	else:
		var from: int = Core.GOALS[i - 1][0] if i else 1
		h.label(r.position + Vector2(14, 29), Db.t("Ebene %d: %s") % [G[0], Db.t(G[1])], 21, Hud.INK, Db.font_text, 0, r.size.x - 220)
		Ui.meter(h, Rect2(r.end.x - 186, r.position.y + 15, 120, 14), float(Core.record - from + 1) / (G[0] - from + 1), Color("e0a030")); h.label(Vector2(r.end.x - 12, r.position.y + 29), "%d/%d" % [Core.record, G[0]], 19, Hud.GOLD, Db.font_text, 2)
	h.area(r, func(): look = -1; h.over = {k = "path"}; first = clampi(Core.goals - 1, 0, Core.GOALS.size() - 7))

func path() -> void:
	var r := h.card(900, "Der Weg der Wacht"); var told: int = h.over.get("p", 0); var half := (r.size.x - 54) / 2
	for i in 2: h.chip(Rect2(r.position.x + 22 + i * (half + 10), r.position.y + 74, half, 50), ["Meilensteine", "Chronik"][i], told == i, func(): h.over.p = i)
	if told: chronicle(r); return
	first = clampi(first, 0, Core.GOALS.size() - 7)
	for j in 7:
		var i := first + j; var G: Array = Core.GOALS[i]; var q := Rect2(r.position.x + 22, r.position.y + 136 + j * 84, r.size.x - 44, 78); var got := i < Core.goals; var there: bool = Core.record >= G[0]
		Ui.skin(h, "lit" if there and not got else "card", q); var c := q.position + Vector2(40, 39)
		if j < 6: h.draw_line(c + Vector2(0, 28), c + Vector2(0, 56), Hud.GOLD if there else Color("3a3844"), 4)
		Ui.spot(h, c, 27, Hud.GOLD if there else Color("3a3844")); Ui.spot(h, c, 24, Color("2a1d10") if not got else Color("7a5a1c"))
		h.label(c + Vector2(0, 8), str(G[0]), 23, Color("fff0d0") if there else Hud.DIM, Db.font_text, 1)
		h.label(q.position + Vector2(82, 32), G[1], 22, Color("fff0d0") if there else Hud.INK, Db.font_title, 0, q.size.x - 200); h.label(q.position + Vector2(82, 60), G[2], 19, Hud.DIM, Db.font_text, 0, q.size.x - 200)
		var p := Vector2(q.end.x - 54, q.position.y + 30); var R: Array = G[3]
		if got: h.draw_polyline([p + Vector2(-14, 8), p + Vector2(-4, 18), p + Vector2(16, -6)], Hud.GOOD, 5, true)
		else:
			if R[0] == "ash": h.draw_texture_rect(Ui.t("sp_fire"), Rect2(p - Vector2(20, 22), Vector2(40, 40)), false)
			else: h.draw_texture_rect(Db.icon(71 if R[0] == "shards" else 30), Rect2(p - Vector2(20, 22), Vector2(40, 40)), false, Color.WHITE if R[0] == "shards" else Core.RARITY[R[1]][1] if R[0] == "item" else Hud.GOLD)
			h.label(p + Vector2(0, 38), Core.RARITY[R[1]][0] if R[0] == "item" else str(R[1]), 18, Hud.INK, Db.font_text, 1, 100)
	var y := r.end.y - 134
	h.button(Rect2(r.position.x + 22, y + 34, 84, 70), "<", first > 0, func(): first -= 7); h.button(Rect2(r.end.x - 106, y + 34, 84, 70), ">", first < Core.GOALS.size() - 7, func(): first += 7)
	h.mark("reward", Rect2(r.position.x + 118, y + 34, r.size.x - 236, 70))
	if Core.goal_ready(): h.button(Rect2(r.position.x + 118, y + 34, r.size.x - 236, 70), "Belohnung abholen", true, func():
		var n := Core.claim_goals(); Snd.play("erfolg"); h.cheer(Hud.GOLD, 46); h.juice.rain(Color("ffc860"), 40); h.note(Db.t("%d Belohnungen abgeholt") % n if n > 1 else "Belohnung abgeholt", Hud.GOLD); first = Core.goals - 1)
	else: h.button(Rect2(r.position.x + 118, y + 34, r.size.x - 236, 70), "Weiter", true, func(): h.over = {})

## Where the watch has been: fourteen regions, what waits there, and the earlier ways down.
var look := -1 # the region the words are about
func chronicle(r: Rect2) -> void:
	var here := (Core.base() - 1) / 10 % 14; var at := here if look < 0 else look; var w := (r.size.x - 44) / 7; var x := r.position.x + 22; var y := r.position.y + 146
	for i in 14:
		var B := Core.region(i * 10 + 1); var c := Vector2(x + w * (i % 7 + 0.5), y + 38 + 104 * (i / 7)); var seen: bool = Core.record > i * 10; var fell: bool = Core.record > i * 10 + 10; var q := Rect2(c - Vector2(w / 2, 38), Vector2(w, 102)).grow(-1); h.dip(q)
		Ui.spot(h, c, 33, Color(B.torch.darkened(0.45 if fell else 0.7), 1) if seen else Color("1c1a24"))
		if seen: h.beast(B.boss, c + Vector2(0, 27), 52)
		else: h.label(c + Vector2(0, 9), "?", 27, Color("5a5668"), Db.font_title, 1)
		h.draw_arc(c, 34, 0, TAU, 48, Hud.GOLD if fell else (B.torch.darkened(0.3) if seen else Color("33303e")), 4, true)
		if i == at: h.draw_arc(c, 40, 0, TAU, 48, Color(1, 0.93, 0.78, 0.9), 2.5, true)
		h.label(c + Vector2(0, 58), "%d-%d" % [i * 10 + 1, i * 10 + 10], 17, Color("fff0d0") if i == here else Hud.DIM, Db.font_text, 1, w - 4); h.lay(h.lay_o, h.lay_z)
		h.area(q, func(): look = i)
	var D := Core.region(at * 10 + 1); var known: bool = Core.record > at * 10; y += 220; var b := Rect2(x, y, r.size.x - 44, 146); h.box(b); var n := Core.done("fell%d" % at)
	h.label(b.position + Vector2(18, 36), D.n if known else "Unbekanntes Land", 25, D.torch.lerp(Color.WHITE, 0.35) if known else Hud.DIM, Db.font_title, 0, b.size.x - 170)
	if at == here: h.label(Vector2(b.end.x - 18, y + 35), "Ihr seid hier", 19, Hud.GOLD, Db.font_text, 2)
	h.para(b.position + Vector2(18, 66), b.size.x - 36, Db.t(D.tx) if known else Db.t("Erreicht Ebene %d, um es zu sehen.") % (at * 10 + 1), 20, Hud.INK, 2)
	if known: h.label(b.position + Vector2(18, 128), Db.t("%s: %d-mal besiegt") % [D.bn, n] if n > 1 else (Db.t("%s ist gefallen") if Core.record > at * 10 + 10 else Db.t("%s wartet noch")) % D.bn, 19, Hud.GOOD if Core.record > at * 10 + 10 else Hud.DIM, Db.font_text)
	var par: float = Core.tally.get("par%d" % (at * 10 + 10), 0.0)
	if par > 0: h.label(Vector2(b.end.x - 18, y + 128), Db.t("Bestzeit %s") % h.mins(par), 19, Hud.GOLD, Db.font_text, 2)
	y += 182; h.label(Vector2(x + 4, y), "Eure Abstiege", 24, Hud.GOLD, Db.font_title); var m := Core.done("mastered")
	if m: h.label(Vector2(b.end.x - 4, y), Db.t("Gefährliche Wege gemeistert: %d") % m, 18, Hud.DIM, Db.font_text, 2)
	var L: Array = [{f = Core.best, a = -1, t = int(float(Core.tally.get("time", 0.0)) - float(Core.tally.get("since", 0.0))) if Core.runs == 0 or Core.tally.has("since") else 0}]; var old := Core.annals.duplicate(); old.reverse(); L += old.slice(0, 4); var top := 1
	for e in L: top = maxi(top, e.f)
	for i in L.size():
		var e: Dictionary = L[i]; var q := Rect2(x, y + 14 + i * 43, r.size.x - 44, 39); Ui.skin(h, "card", q)
		h.label(q.position + Vector2(14, 26), "Jetzt" if i == 0 else Db.t("Abstieg %d") % (Core.runs + 1 - i), 19, Color("fff0d0") if i == 0 else Hud.INK, Db.font_text, 0, 120)
		Ui.meter(h, Rect2(q.position.x + 136, q.position.y + 13, 130, 13), float(e.f) / top, Color("e0a030")); h.label(q.position + Vector2(280, 26), Db.t("Ebene %d") % e.f, 19, Hud.INK, Db.font_text)
		if e.t > 0: h.label(q.position + Vector2(470, 26), h.clock(e.t), 18, Hud.DIM, Db.font_text, 2)
		if e.a >= 0: h.label(Vector2(q.end.x - 14, q.position.y + 26), Db.t("+%d Asche") % e.a, 19, Color("ffb07a"), Db.font_text, 2)
	h.mark("reward", Rect2(r.position.x + 118, r.end.y - 88, r.size.x - 236, 66)); h.button(Rect2(r.position.x + 118, r.end.y - 88, r.size.x - 236, 66), "Weiter", true, func(): h.over = {})

func explain() -> void:
	var E: Array = EXPLAIN[h.over.p]; var w := h.room.x - 72 - 72; var hh := 190.0
	for L in E[1]: hh += 50 + Db.font_text.get_multiline_string_size(Db.t(L[1]), HORIZONTAL_ALIGNMENT_LEFT, w, 23).y
	var pairs: bool = h.over.p == "react"; if pairs: hh += 232
	var r := h.card(hh, E[0]); var y := r.position.y + 104
	if pairs: # every pair there is, straight from the rules
		var no := 0; var pic := {feuer = "fire", eis = "frost", blitz = "blitz", stahl = "stahl", holz = "jagd"}; var half := (r.size.x - 52) / 2
		for key in Core.REACT:
			var X: Array = Core.REACT[key]; var L: PackedStringArray = str(key).split("+"); var q := Rect2(r.position.x + 26 + half * (no % 2), r.position.y + 78 + 72 * (no / 2), half, 72).grow(-3); h.box(q)
			for i in 2: h.pages.medal(Vector2(q.position.x + 32 + 38 * i, q.get_center().y), 19, "sp_" + str(pic[L[i]]), true, Core.EL[L[i]])
			h.label(Vector2(q.position.x + 100, q.get_center().y - 3), X[0], 22, Color("fff0d0"), Db.font_text, 0, q.size.x - 106)
			h.label(Vector2(q.position.x + 100, q.get_center().y + 20), Db.t("%d%%, alle Gegner" if X[2] else "%d%%, ein Gegner") % roundi(X[1] * 100), 18, Hud.GOLD if X[2] else Hud.DIM, Db.font_text, 0, q.size.x - 106); no += 1
		y += 232
	for L in E[1]: h.label(Vector2(r.position.x + 36, y), L[0], 24, Color("ffcf80"), Db.font_title); y += 50 + h.para(Vector2(r.position.x + 36, y + 32), w, L[1], 23, Hud.INK)
	h.button(Rect2(h.room.x / 2 - 150, r.end.y - 90, 300, 66), "Verstanden", true, func(): h.over = {})
