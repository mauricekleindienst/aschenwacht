class_name Trek
## The maps of the endgame: places by tier, dangers and what they bring, the talents of the atlas, and the lords behind the fragments.
## name, biome, where it lies on the atlas (0..1)
const PLACES := [["Versunkene Krypta", 0, 0.09, 0.86], ["Käferschlund", 1, 0.24, 0.72], ["Rostige Stollen", 3, 0.12, 0.55], ["Fauliger Garten", 2, 0.27, 0.42], ["Aschehügel", 5, 0.11, 0.26], ["Eiskeller", 4, 0.28, 0.13], ["Grat der Raben", 6, 0.46, 0.22], ["Verbrannter Hain", 5, 0.42, 0.42],
	["Knochenmühle", 0, 0.44, 0.63], ["Brutkammer", 1, 0.40, 0.87], ["Seuchenhof", 2, 0.58, 0.78], ["Glasöfen", 3, 0.62, 0.56], ["Frostgalerie", 4, 0.61, 0.34], ["Sturmpass", 6, 0.68, 0.13], ["Thron der Asche", 5, 0.85, 0.27], ["Letzte Wacht", 0, 0.86, 0.55]]
## text, lowest, highest, percent of loot for each point
const RISKS := {wut = ["Gegner richten %d%% mehr Schaden an", 10, 40, 0.6], zaeh = ["Gegner haben %d%% mehr Leben", 20, 60, 0.4], hast = ["Gegner greifen %d%% schneller an", 10, 30, 0.7], fluch = ["Heilung wirkt %d%% schwächer", 20, 50, 0.35], stumpf = ["Reaktionen sind %d%% schwächer", 20, 50, 0.25],
	schwer = ["Fähigkeiten laden %d%% langsamer", 10, 30, 0.5], horde = ["Zusätzliche Gegner je Welle: %d", 1, 2, 10.0], banner = ["Wellen mit einem Anführer: %d", 1, 4, 7.0], wucht = ["Der Wächter hat %d%% mehr Leben", 30, 80, 0.3]}
const ROOM := [0, 2, 4, 6] # dangers by rarity
## name, what one rank does (%d = value), value, ranks
const GIFTS := {fund = ["Spürsinn", "+%d%% Beute auf Karten", 8, 5], karten = ["Kartenkunde", "+%d%% Chance auf eine höhere Karte", 6, 5], splitter = ["Bruchstücke", "+%d%% Chance auf Fragmente", 15, 5], wagnis = ["Wagemut", "Gefahren bringen %d%% mehr Beute", 10, 5],
	banner = ["Kopfgeld", "+%d%% Chance auf einen Anführer je Welle", 8, 5], glut = ["Aschesammler", "+%d%% Asche aus Karten", 20, 4], beute = ["Trophäenjäger", "+%d%% Chance auf ein episches Stück vom Wächter", 10, 3]}
const RESET := 30 # shards for spending the points of the atlas anew
## Each needs what it says and fights with several blows. Moves and rages are those of the guardians, by number.
const LORDS := [
	{n = "Eschgard", w = "Der Knochenkönig", b = 0, f = 90, moves = [0, 2, 5], rage = [0, 6], tint = Color(1.25, 1.1, 0.75), s = 1.75, g = "hp", v = 0.05, say = "Jeder Knochen hier gehört mir. Eure bald auch.", tx = "+%d%% Leben"},
	{n = "Ignaroth", w = "Die letzte Glut", b = 3, f = 94, moves = [3, 0, 3], rage = [3, 5], tint = Color(1.45, 0.8, 0.6), s = 1.6, g = "atk", v = 0.05, say = "Die Sonne ist erloschen. Ich nicht.", tx = "+%d%% Angriff"},
	{n = "Nivhar", w = "Die lange Stille", b = 4, f = 98, moves = [4, 6, 5], rage = [4, 5], tint = Color(0.7, 0.95, 1.5), s = 1.75, g = "skill", v = 0.06, say = "Hört ihr das? Genau.", tx = "+%d%% Fähigkeitsschaden"},
	{n = "Der Erste Wächter", w = "Der das Feuer verriet", b = 5, f = 106, moves = [3, 4, 0, 5, 6], rage = [6, 3], tint = Color(1.3, 1.0, 1.3), s = 2.0, g = "all", v = 0.05, say = "Ich habe gewacht, als es noch Sterne gab. Es hat nichts genützt.", tx = "+%d%% Angriff und Leben"}]
const SHARDS := ["Knochenfragment", "Glutfragment", "Frostfragment", "Siegel des Königs", "Siegel der Glut", "Siegel der Stille"]
const OF := [0, 1, 0, 1, 2, 1, 2] # which fragment the guardian of a biome carries
const NEED := 4

static func floor_of(t: int) -> int:
	return 58 + 4 * t
static func text(k: String, v: int) -> String:
	return Db.t(RISKS[k][0]) % v
static func cost(k: int) -> Dictionary: # fragment -> how many
	return {k: NEED} if k < 3 else {3: 1, 4: 1, 5: 1}
