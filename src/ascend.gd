class_name Ascend
## Two classes for each hero, won in the labyrinth. Each has three branches: a small node, then a big one that changes the fight.
const WHAT := {dorn = "Wirft %d%% des erlittenen Schadens zurück.", saug = "Heilt sich um %d%% des verursachten Schadens.", hall = "Fähigkeiten wirken mit %d%% Chance doppelt.", reif = "Angriffe frieren mit %d%% Chance ein.",
	henk = "%d%% mehr Schaden gegen Gegner unter 35%% Leben.", jagd = "%d%% mehr Schaden gegen Gegner über 80%% Leben.", schar = "Die ganze Gruppe richtet %d%% mehr Schaden an.", hut = "Die ganze Gruppe erleidet %d%% weniger Schaden.",
	auf = "Steht einmal je Kampf mit %d%% Leben wieder auf.", eile = "Jeder eigene Sieg lädt alle Fähigkeiten um %d%% auf.", takt = "Kritische Treffer laden alle Fähigkeiten um %d%% auf.", schild = "Beginnt jeden Kampf %d Sekunden lang mit einem Schild.",
	quell = "Heilt sich jede Sekunde um %d%% des Lebens.", m_feuer = "Angriffe entzünden mit %d%% Chance.", m_blitz = "Angriffe schocken mit %d%% Chance.", m_holz = "Angriffe vergiften mit %d%% Chance."}
## hero -> [name, what for, [small, big name, big] x 3]
const C := [
	[["Wächter", "Hält für alle stand.", [["hp", 0.12], "Schutzwall", ["hut", 0.08]], [["dr", 0.04], "Dornenpanzer", ["dorn", 0.8]], [["heal", 0.15], "Erster im Kampf", ["schild", 4]]],
	["Berserker", "Wird im Blut stärker.", [["atk", 0.1], "Schnitter", ["henk", 0.4]], [["hp", 0.12], "Blutdurst", ["saug", 0.05]], [["haste", 0.06], "Kampfrausch", ["schar", 0.07]]]],
	[["Aschenhexe", "Alles soll brennen.", [["react", 0.15], "Ewige Glut", ["m_feuer", 0.3]], [["skill", 0.12], "Lauffeuer", ["eile", 0.15]], [["atk", 0.1], "Erstes Licht", ["jagd", 0.35]]],
	["Glutweberin", "Ein Zauber kommt selten allein.", [["cdr", 0.06], "Doppelflamme", ["hall", 0.15]], [["atk", 0.1], "Fackelträgerin", ["schar", 0.08]], [["crit", 0.04], "Funkenschlag", ["takt", 0.15]]]],
	[["Heiliger", "Niemand bleibt liegen.", [["heal", 0.2], "Lebensquell", ["quell", 0.02]], [["hp", 0.12], "Heiliger Boden", ["hut", 0.08]], [["dr", 0.04], "Wiederkehr", ["auf", 0.5]]],
	["Inquisitor", "Licht, das richtet.", [["atk", 0.1], "Letztes Urteil", ["henk", 0.5]], [["skill", 0.12], "Kreuzzug", ["schar", 0.1]], [["cdr", 0.06], "Zweites Gebet", ["hall", 0.25]]]],
	[["Scharfschützin", "Ein Pfeil genügt.", [["critd", 0.15], "Aus dem Hinterhalt", ["jagd", 0.4]], [["crit", 0.04], "Ruhige Hand", ["takt", 0.08]], [["boss", 0.12], "Gnadenschuss", ["henk", 0.35]]],
	["Giftmischerin", "Jeder Kratzer zählt.", [["react", 0.15], "Vipernzahn", ["m_holz", 0.35]], [["hp", 0.12], "Zehrendes Gift", ["saug", 0.05]], [["haste", 0.06], "Rasche Jagd", ["eile", 0.15]]]],
	[["Winterkönigin", "Vor ihr steht alles still.", [["skill", 0.12], "Eiskalter Hauch", ["reif", 0.1]], [["hp", 0.12], "Eismantel", ["hut", 0.07]], [["cdr", 0.06], "Wintersturm", ["hall", 0.15]]],
	["Splitterweberin", "Eis, das zerspringt.", [["critd", 0.15], "Erster Frost", ["jagd", 0.35]], [["atk", 0.1], "Lawine", ["eile", 0.15]], [["crit", 0.04], "Kristallklar", ["takt", 0.15]]]],
	[["Donnerfürstin", "Der Himmel gehört ihr.", [["react", 0.15], "Aufgeladen", ["m_blitz", 0.35]], [["crit", 0.04], "Gewitterfront", ["takt", 0.07]], [["atk", 0.1], "Blitzschlag", ["jagd", 0.35]]],
	["Windtänzerin", "Schneller als der Sturm.", [["haste", 0.06], "Rückenwind", ["eile", 0.18]], [["atk", 0.1], "Sturmschar", ["schar", 0.08]], [["dr", 0.04], "Windschild", ["schild", 4]]]]]

static func node(h: int, c: int, n: int) -> Array: # [key, value]
	var B: Array = C[h][c][2 + n / 2]; return B[0] if n % 2 == 0 else B[2]
static func text(g: Array) -> String: # only for the big ones
	return Db.t(WHAT[g[0]]) % (g[1] if g[0] == "schild" else roundi(g[1] * 100))
