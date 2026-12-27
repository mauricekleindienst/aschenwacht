extends Node
## The whole game without pictures: a party that fights by itself, wounds, skills with orders, loot, levels, ash.
## tick() plays a tenth of a second and leaves what happened in `events`; time away simply runs it faster.

const TICK := 0.1
const SAVE := "user://aschenwacht.json"
const HEROES := [
	{n = "Bran", role = "Krieger", el = "stahl", hp = 150.0, atk = 11.0, spd = 1.3, at = 1, back = false, t = ["Schildmeister", "Schildwall hält 0,6 s länger"]},
	{n = "Edda", role = "Feuermagierin", el = "feuer", hp = 80.0, atk = 13.0, spd = 1.6, at = 3, back = true, t = ["Pyromanin", "Brand brennt 20% stärker"]},
	{n = "Tobin", role = "Priester", el = "licht", hp = 100.0, atk = 8.0, spd = 1.7, at = 6, back = true, t = ["Seelsorger", "Heilt 12% mehr"]},
	{n = "Runa", role = "Waldläuferin", el = "holz", hp = 85.0, atk = 12.0, spd = 1.0, at = 11, back = true, t = ["Falkenauge", "Kritische Treffer +15% Schaden"]},
	{n = "Yrsa", role = "Frostmagierin", el = "eis", hp = 80.0, atk = 13.0, spd = 1.6, at = 21, back = true, t = ["Ewiges Eis", "Friert 0,3 s länger ein"]},
	{n = "Tamsin", role = "Sturmruferin", el = "blitz", hp = 85.0, atk = 13.0, spd = 1.4, at = 31, back = true, t = ["Sturmherz", "Fähigkeiten laden 5% schneller"]}]
const EL := {stahl = Color("ffe2b0"), feuer = Color("ff8a3a"), holz = Color("b8e070"), eis = Color("7fd4ff"), blitz = Color("cfa0ff"), licht = Color("ffe27a")}
## Three skills per hero: name, text, cooldown, kind, strength (times attack), extra, first order, icon
const SKILLS := [
	[["Spalter", "Trifft bis zu drei Gegner mit 110%.", 6.0, "wide", 1.1, 3, 0, "whirl"], ["Schildwall", "4 s halber Schaden, zieht alle Angriffe auf sich.", 12.0, "wall", 4.0, 0, 7, "wall"], ["Richtspruch", "320% auf einen, doppelt unter 35% Leben.", 10.0, "one", 3.2, 0, 5, "stahl"]],
	[["Feuerball", "90% auf alle, setzt in Brand.", 5.0, "all", 0.9, 0, 0, "fireball"], ["Entzünden", "150% auf einen, 2,5-fach wenn er brennt.", 9.0, "one", 1.5, 0, 4, "fire"], ["Flammenregen", "200% auf alle, setzt in Brand.", 14.0, "all", 2.0, 0, 1, "meteor"]],
	[["Heilung", "Heilt den Schwächsten um 260%.", 5.0, "heal", 2.6, 0, 2, "wall_k"], ["Segen", "6 s lang 30% mehr Schaden für alle.", 14.0, "bless", 0.3, 6, 0, "orb"], ["Rückruf", "Holt einen Gefallenen mit 40% zurück, sonst Heilung für alle.", 32.0, "revive", 1.4, 0, 2, "shield"]],
	[["Fächerschuss", "Fünf Pfeile mit je 70%.", 6.0, "many", 0.7, 5, 0, "jagd_n"], ["Giftpfeil", "100%, dazu 8 s Gift.", 8.0, "poison", 1.0, 0, 0, "jagd"], ["Gezielter Schuss", "350%, immer kritisch.", 10.0, "aim", 3.5, 0, 0, "jagd_k"]],
	[["Frostnova", "70% auf alle, friert 1,6 s ein. Unterbricht Wächter.", 9.0, "freeze", 0.7, 0, 7, "nova"], ["Eislanze", "200%, 2,5-fach gegen Gefrorene.", 6.0, "one", 2.0, 0, 0, "lance"], ["Blizzard", "220% auf alle, verlangsamt.", 16.0, "all", 2.2, 0, 1, "frost_n"]],
	[["Kettenblitz", "Vier Sprünge mit je 100%, schockt.", 5.0, "many", 1.0, 4, 0, "chain"], ["Sturmsegen", "5 s lang 35% schnellere Angriffe für alle.", 15.0, "haste", 0.35, 5, 0, "cry"], ["Gewitter", "Acht Blitze mit je 110%.", 16.0, "many", 1.1, 8, 1, "storm"]]]
const ORDERS := ["Sofort", "Ab 3 Gegnern", "Gruppe in Not", "Nur Wächter", "Ziel geschwächt", "Ziel unter 35%", "Nie", "Wächter holt aus", "Wächter steht offen"]
const ORDER_TEXT := ["Sobald sie bereit ist", "Wenn mindestens drei Gegner stehen", "Wenn jemand unter die Hälfte fällt oder gefallen ist", "Nur im Kampf gegen Wächter", "Wenn das Ziel brennt, friert, vergiftet oder geschockt ist", "Wenn das Ziel fast besiegt ist", "Fähigkeit bleibt aus", "Kurz bevor ein Wächter zuschlägt, sonst nur ohne Wächter", "Nach einer Unterbrechung, dann treffen Fähigkeiten doppelt; sonst sofort"]
## Two elements that meet on one foe: name, extra damage, hits everyone
const REACT := {"eis+feuer": ["Dampf", 0.9, true], "blitz+feuer": ["Überladung", 1.0, true], "blitz+eis": ["Leitung", 1.4, false], "eis+stahl": ["Splittern", 1.8, false], "feuer+holz": ["Brandpfeil", 0.8, true], "blitz+stahl": ["Entladung", 1.3, false]}
const BIOMES := [
	{n = "Die Katakomben", air = "keller", t = "dungeon", m = "katakomben", amb = Color(0.55, 0.50, 0.66), torch = Color("ff9a48"), sky = Color("0c0914"), foes = ["skeleton_weak", "skeleton", "skeleton_archer"], boss = "skeleton_knight_boss", bn = "Morvath", tx = "Hier begrub die Wacht ihre Toten. Sie liegen nicht mehr still.", say = "Wer hier unten schläft, hat mich zu fürchten. Wer hier unten wacht, erst recht."},
	{n = "Die Bruthöhlen", air = "hoehle", t = "cave", m = "bruthoehlen", amb = Color(0.70, 0.62, 0.84), torch = Color("a08cff"), sky = Color("0e0814"), foes = ["antlion_small", "antlion", "goblin"], boss = "wyvern_adult", bn = "Vyrkath", tx = "Etwas hat Gänge in den Fels gefressen. Es ist noch hungrig.", say = "Meine Kinder haben Hunger."},
	{n = "Das Pestgewölbe", air = "sumpf", t = "dungeon", m = "pestgewoelbe", amb = Color(0.62, 0.74, 0.54), torch = Color("b4e858"), sky = Color("080e06"), foes = ["zombie", "zombie_dark", "skeleton_mage"], boss = "minotaur", bn = "Gorrak", tx = "Die Luft ist grün. Atmet flach und geht schnell.", say = "Fleisch. Warmes Fleisch."},
	{n = "Die Glutminen", air = "glut", t = "cave", m = "glutminen", amb = Color(0.74, 0.50, 0.42), torch = Color("ff6a28"), sky = Color("160604"), foes = ["fire_ant", "goblin_elite", "hobgoblin"], boss = "wyvern_air_boss", bn = "Zharuun", tx = "Hier schmiedete die Wacht. Das Feuer hat die Schmiede überlebt.", say = "Ihr seid nur Zunder."},
	{n = "Die Frostgruft", air = "frost", t = "dungeon", m = "frostgruft", amb = Color(0.46, 0.60, 0.80), torch = Color("78c8ff"), sky = Color("040a14"), foes = ["ice_ant", "skeleton", "wyvern"], boss = "skeleton_mage_high_boss", bn = "Ossarius", tx = "So kalt, dass selbst die Toten langsamer werden. Nur nicht genug.", say = "Jede Wacht endet. Auch eure."},
	{n = "Die Aschefelder", air = "ebene", t = "grassland", m = "aschefelder", amb = Color(0.66, 0.52, 0.56), torch = Color("ffa050"), sky = Color("120c12"), foes = ["goblin_runner", "hobgoblin_archer", "wyvern_fire"], boss = "skeleton_mage_boss", bn = "Malgrin", tx = "Wieder Himmel. Er brennt.", say = "Ich habe sie nur geweckt. Gerufen habt ihr sie."},
	{n = "Der Schneepass", air = "sturm", t = "snowplains", m = "schneepass", amb = Color(0.44, 0.52, 0.76), torch = Color("ffb060"), sky = Color("0a1020"), foes = ["ice_ant", "skeleton_archer", "wyvern_water"], boss = "minotaur", bt = Color(0.62, 0.86, 1.35), bs = 1.6, bn = "Hrungar", tx = "Oben wartet die letzte Glut. Dazwischen liegt nur der Wind.", say = "Der Berg lässt niemanden vorbei."}]
## The second descent: below floor 70 the stairs lead into places that only look familiar. Same ground, other light, other foes; the guardians have come back.
const AGAIN := [
	{n = "Das stille Beinhaus", air = "geister", m = "tiefe", amb = Color(0.42, 0.62, 0.64), torch = Color("5ae0c8"), sky = Color("040e10"), foes = ["skeleton", "zombie_dark", "skeleton_mage"], bt = Color(0.7, 1.25, 1.2), tx = "Hier liegen die, die vor euch hinabstiegen. Sie haben gewartet.", say = "Ihr habt mich einmal erschlagen. Ich habe daraus gelernt."},
	{n = "Die gläserne Brut", m = "glas", amb = Color(0.68, 0.48, 0.62), torch = Color("ff7ac8"), sky = Color("14060f"), foes = ["antlion", "ice_ant", "wyvern"], bt = Color(1.35, 0.8, 1.15), tx = "Die Eier sind durchsichtig. In jedem bewegt sich etwas.", say = "Ihr habt meine Kinder erschlagen. Diese hier sind älter."},
	{n = "Das Blutgewölbe", air = "keller", amb = Color(0.72, 0.44, 0.46), torch = Color("ff5a50"), sky = Color("140405"), foes = ["zombie_dark", "skeleton", "hobgoblin_archer"], bt = Color(1.45, 0.7, 0.65), tx = "Die Rinnen im Boden sind nicht für Wasser gebaut.", say = "Ich rieche euch. Ihr riecht wie beim letzten Mal."},
	{n = "Die erloschene Schmiede", air = "frost", amb = Color(0.46, 0.54, 0.76), torch = Color("6cb4ff"), sky = Color("050a16"), foes = ["hobgoblin", "goblin_elite", "skeleton_mage"], bt = Color(0.7, 0.95, 1.5), tx = "Die Essen brennen kalt. Geschmiedet wird trotzdem.", say = "Mein Feuer ist erloschen. Mein Hunger nicht."},
	{n = "Die Sonnengruft", air = "geister", m = "sonne", amb = Color(0.74, 0.64, 0.44), torch = Color("ffdc64"), sky = Color("120d04"), foes = ["skeleton", "fire_ant", "skeleton_archer"], bt = Color(1.35, 1.15, 0.7), tx = "Jemand hat das Licht mit ins Grab genommen.", say = "Seht, was ich behalten habe, während ihr gefroren habt."},
	{n = "Die Felder des grünen Feuers", air = "glut", amb = Color(0.50, 0.64, 0.50), torch = Color("8cff70"), sky = Color("060f08"), foes = ["goblin_runner", "zombie", "wyvern_water"], bt = Color(0.8, 1.35, 0.75), tx = "Hier brennt, was nicht brennen darf.", say = "Diesmal habe ich sie gerufen."},
	{n = "Der Pass der Nordlichter", m = "nordlicht", amb = Color(0.56, 0.46, 0.80), torch = Color("c890ff"), sky = Color("0c0820"), foes = ["ice_ant", "hobgoblin_archer", "wyvern"], bt = Color(1.05, 0.75, 1.55), tx = "Der Himmel bewegt sich. Seht nicht zu lange hin.", say = "Der Berg erinnert sich an euch."}]
## What a guardian does when he strikes out: name, kind
const MOVES := [["Grabhieb", "slam"], ["Säureatem", "breath"], ["Ruf der Meute", "adds"], ["Feuersturm", "breath"], ["Totenstille", "freeze"], ["Seelenernte", "drain"], ["Lawine", "bury"], ["Seelenketten", "chain"]] # the last one belongs to no place, see CHAIN_AT
## What a guardian becomes below half his life, from floor 20 on: name, what changes, kind
const WRATHS := [["Knochenpanzer", "Normale Angriffe richten nur noch halben Schaden an. Fähigkeiten dringen durch.", "bone"], ["Blutrausch", "Er schlägt ein Drittel schneller zu.", "fast"],
	["Leitstier", "Seine Helfer schützen ihn. Fallen alle, steht er offen!", "pack"], ["Weißglut", "Seine großen Schläge kommen viel schneller.", "often"], ["Grabeskälte", "Eure Fähigkeiten laden langsamer nach.", "cold"],
	["Seelenfluch", "Heilung wirkt nur noch halb so stark.", "curse"], ["Steinhaut", "Er erleidet ein Drittel weniger Schaden, außer er steht offen.", "stone"]]
## What the party comes across between two waves: name, text, two ways to go on (name, what it brings, price in gold per foe). The first one is taken when nobody answers.
const MEET_AT := 4
const MEET_FOR := 20.0
## Something glints beside the way now and then. Whoever reaches for it gets all of it; passed by, the party still picks up half. What it is depends on the kind of place.
const FIND_AT := 6
const FIND_ODDS := 0.06 # for each wave
const PLACES := {gruft = "gold", saeulen = "xp", bibliothek = "xp", kerker = "shards", ritual = "favor", einsturz = "shards", wachstube = "shards", schatz = "gold", stollen = "stone", pilze = "favor", nest = "gold", tropfstein = "stone",
	friedhof = "gold", hain = "xp", felsen = "stone", ruine = "gold", rastplatz = "favor", eis = "shards", thron = "gold", kristall = "stone", steinkreis = "xp"}
const RARE := ["thron", "kristall", "steinkreis"] # where a find is worth more
const RARE_PAY := 3
const PLACE_RANK := [1, 5, 20] # finds in one kind of place
const LORE := 0.005 # gold and experience for each rank, for ever
var places := {} # kind of place -> finds there; 0 = only seen
var find := {} # k = kind of place, n = floor
const FAVOR := 180.0
const MEETS := {
	truhe = ["Verschlossene Truhe", "Schwere Beschläge, Knochen ringsum. Jemand wollte sie nicht teilen.", [["Vorsichtig öffnen", "Gold und ein paar Splitter", 0], ["Aufbrechen", "Ein guter Fund, doch der Lärm weckt etwas", 0]]],
	schrein = ["Vergessener Schrein", "Ein Hirsch aus Stein, älter als die Wacht. Hier brennt noch Licht.", [["Beten", "3 Minuten lang +20% Schaden", 0], ["Opfern", "Gold gegen einen guten Fund", 30]]],
	grab = ["Grab eines Wächters", "Einer von uns. Sein Schwert liegt noch bei ihm.", [["Ehre erweisen", "Erfahrung für alle", 0], ["Schwert nehmen", "Ein guter Fund, kostet die Hälfte eures Lebens", 0]]],
	wanderer = ["Verirrter Wanderer", "„Dort hinten schleppt einer einen Sack voll Gold. Ich schwöre es!“", [["Hinausbegleiten", "Splitter als Dank", 0], ["Dem Hinweis folgen", "Ein Schatzträger taucht auf", 0]]],
	feuer = ["Altes Wachtfeuer", "Unter der Asche ist noch Glut.", [["Rasten", "Alle geheilt, Gefallene stehen auf", 0], ["Entfachen", "3 Minuten lang +20% Schaden, doch ein Anführer sieht das Licht", 0]]],
	schmied = ["Geist eines Schmieds", "Sein Hammer schlägt noch, obwohl niemand mehr Waffen braucht.", [["Arbeiten lassen", "Verstärkt ein Stück eurer Ausrüstung umsonst", 0], ["Um Steine bitten", "Drei Steine für die Werkstatt", 0]]],
	spieler = ["Knochenspieler", "„Ein Wurf, Freund. Was soll schon passieren?“", [["Weitergehen", "Ein paar Splitter, die er verlor", 0], ["Würfeln", "Halbe Chance: das Dreifache zurück", 40]]],
	buch = ["Buch der Namen", "Jeder, der hier hinunterging, steht darin. Die letzte Seite ist leer.", [["Lesen", "Viel Erfahrung für alle", 0], ["Mit Blut unterschreiben", "Eine Rune, kostet die Hälfte eures Lebens", 0]]],
	siegel = ["Wachendes Siegel", "Zwei Schatten gehen darunter im Kreis. Sie haben euch gehört.", [["Den Rand abtragen", "Splitter aus dem Stein", 0], ["Das Siegel brechen", "Zwei Anführer kommen frei, jeder mit Beute", 0]]]}
## The rival: name and body. He crosses their way from RIVAL_AT on. Whoever lets him pass meets a stronger one, for a better prize.
const RIVALS := [ # name, body, what is said at first, later, at the end, his great blow, what breaks it
	["Horngar", "minotaur", "„Ihr steht auf meinem Weg.“", "„Eure Spur riecht nach Asche.“", "„Geht. Der Weg gehört euch.“", "Stierlauf", "eis"],
	["Skarn", "hobgoblin", "„Schöne Klingen. Bald meine.“", "„Skarn vergisst kein Gold.“", "„Nehmt es. Nehmt alles.“", "Beutegriff", "react"],
	["Vethra", "wyvern_adult", "Sein Schatten zieht dreimal über euch.", "Er hat euch die ganze Zeit gesehen.", "Sein letzter Schrei hallt lange nach.", "Sturzflug", "eis"],
	["Aldric", "skeleton_knight_boss", "„Ich trug einst euer Wappen.“", "„Ihr habt also weitergelebt. Schade.“", "„Endlich. Löscht mein Licht.“", "Alter Schwur", "hurt"],
	["Mordun", "zombie_dark", "„Kalt hier. Kommt näher.“", "„Ich warte schon. Ich warte immer.“", "„Jetzt wird mir warm.“", "Grabeshauch", "react"],
	["Kesh", "goblin_elite", "„Zehn gegen einen? Kesh zählt anders.“", "„Kesh hat geübt!“", "„Kesh kommt … gar nicht wieder.“", "Pfiff", "hurt"]]
const RIVAL_AT := 33
const WEAK := {eis = "Kälte", react = "eure Reaktionen", hurt = "rohe Kraft"}
const SIG_WIND := 2.6 # seconds he winds up; within them it can be broken
const SIG_GAP := 6.5
const SIG_TAP := 0.05
const RIVAL_WAIT := 25.0 # seconds to answer
const RIVAL_FOR := 25.0 # seconds he stays in a fight
const RIVAL_GAP := 10 # waves between two meetings
const RIVAL_TOP := 5
const HEADS := [1, 3, 5, 8, 12, 18] # what his fall counts, the more he had grown
const DEEP := {schmied = 30, spieler = 30, buch = 60, siegel = 64} # floor from which these are met
## Behind a guardian the way forks: another sign, another prize. The hard way pays five times as much.
const FORK_AT := 31
const FORK_FOR := 30.0
## An oath, sworn at the ash gate, makes one whole way down harder and worth more ash: name, what it means, what it does, share of ash
const OATHS := {wut = ["Eid des Zorns", "Gegner schlagen 50% härter zu", 0.5, 0.2], zaeh = ["Eid der Geduld", "Gegner haben 60% mehr Leben", 0.6, 0.3], arm = ["Eid der Armut", "Nur halb so viel Gold", 0.5, 0.1]}
const HARD := [0.15, 0.1]
const HARD_PAY := 5 # more life and attack of the foes
const PRIZE := {gold = ["+%d%% Gold", 0.1], xp = ["+%d%% Erfahrung", 0.08], stone = ["+%d%% Steine", 0.2], loot = ["+%d%% Beute", 0.1]}
const STORY := {
	1: [["marta", "Das Feuer der Wacht ist erloschen, Bran. Seitdem kommen sie aus den Gräbern."], ["marta", "Steig hinab und bring uns Glut zurück. Du wirst unterwegs nicht allein bleiben."]],
	11: [["hedda", "Morvath war nur der Türsteher. Unter den Gräbern liegt etwas, das brütet."], ["hedda", "Runa kennt die Höhlen. Lasst sie voran, wenn es eng wird."]],
	21: [["anselm", "Dieses Gewölbe war ein Siechenhaus. Wir haben die Türen damals selbst vernagelt."], ["anselm", "Yrsa hat hier ihren Bruder verloren. Sie kommt mit, ob ihr wollt oder nicht."]],
	31: [["roderik", "Hört ihr die Hämmer? Dort unten schmieden sie aus unserer Glut Waffen."], ["roderik", "Holt sie euch zurück. Und lasst keinen Amboss stehen."]],
	41: [["ysra", "Hier endet jeder Weg. Ossarius war der erste Wächter unserer Flamme."], ["ysra", "Er ließ sie ausgehen, um nicht mehr wachen zu müssen. Weckt ihn."]],
	51: [["marta", "Die Glut brennt wieder. Aber Ossarius hielt etwas zurück, und nun brennen die Felder über uns."], ["marta", "Geht hinauf. Seht zum ersten Mal seit Jahren den Himmel, und dann löscht das Feuer."]],
	61: [["roderik", "Malgrin hat die Toten geweckt. Aber den Weg hierher hat ihnen jemand vom Pass gezeigt."], ["roderik", "Nehmt Mäntel mit. Im Winter ist da oben noch keiner hinübergekommen."]],
	71: [["ysra", "Der Berg schweigt. Doch hinter dem Pass führen Stufen hinab, in neue Gräber."], ["ysra", "Die Tiefe hat kein Ende. Am Aschetor könnt ihr neu beginnen, stärker als zuvor."]]}
const RARITY := [["Gewöhnlich", Color("c9c2b4"), 1.0], ["Magisch", Color("7aa6ff"), 1.15], ["Selten", Color("ffd84a"), 1.35], ["Episch", Color("c67aff"), 1.6], ["Legendär", Color("ff8a2a"), 2.0]]
const SLOTS := ["Waffe", "Rüstung", "Ring"]
const WARES := [
	[["Klinge", "Zweihänder", "Richtschwert"], ["Glutstab", "Feuerzepter", "Flammenstab"], ["Kolben", "Streitkolben", "Weihhammer"], ["Kurzbogen", "Langbogen", "Eibenbogen"], ["Froststab", "Eiszepter", "Gletscherstab"], ["Zauberstab", "Sturmstab", "Donnerzepter"]],
	[["Kettenhemd", "Harnisch", "Plattenpanzer"], ["Robe", "Aschenrobe", "Phönixgewand"], ["Kutte", "Ornat", "Hochornat"], ["Lederwams", "Jagdwams", "Schattenleder"], ["Wollrobe", "Reifrobe", "Gletscherrobe"], ["Mantel", "Sturmmantel", "Donnerkleid"]]]
const RINGS := ["Silberring", "Goldring", "Saphirring", "Smaragdring", "Rubinring"]
## Properties of things: name, the old range (its upper end is the measure), side (0 prefix, 1 suffix), kind, weight, places it may appear
const AFFIX := {atk = ["Angriff", 0.05, 0.10, 0, "kraft", 10, [0, 1, 2]], skill = ["Fähigkeitsschaden", 0.06, 0.13, 0, "kraft", 8, [0, 2]], boss = ["Schaden gegen Wächter", 0.07, 0.15, 0, "kraft", 6, [0, 2]], react = ["Reaktionsschaden", 0.08, 0.18, 0, "kraft", 6, [0, 1, 2]],
	hp = ["Leben", 0.06, 0.12, 0, "leben", 10, [1, 2]], heal = ["Erhaltene Heilung", 0.06, 0.14, 0, "leben", 6, [1, 2]], crit = ["Kritische Chance", 0.02, 0.05, 1, "schaerfe", 8, [0, 2]], critd = ["Kritischer Schaden", 0.10, 0.25, 1, "schaerfe", 8, [0, 2]],
	haste = ["Angriffstempo", 0.04, 0.08, 1, "eile", 8, [0, 1, 2]], cdr = ["Schnellere Fähigkeiten", 0.03, 0.07, 1, "eile", 8, [0, 1, 2]], dr = ["Schadensminderung", 0.02, 0.05, 1, "leben", 8, [1, 2]], gold = ["Gold", 0.05, 0.12, 1, "gier", 5, [0, 1, 2]], xp = ["Erfahrung", 0.05, 0.12, 1, "gier", 5, [0, 1, 2]]}
const SPAN := [0.5, 0.7, 0.9, 1.15, 1.45, 1.8] # borders of the five tiers, in parts of the measure
const TIER_AT := [1, 12, 28, 45, 65] # item level from which a tier can appear, weakest first
const ROOM := [0, 2, 3, 4, 4] # properties by rarity, at most half of them (rounded up) on one side
## Stones of the workshop: name, what it does, how often it is found, icon, colour
const STONES := {funke = ["Funkenstein", "Macht ein gewöhnliches Stück magisch und gibt ihm Eigenschaften.", 20, 71, Color("ffb060")],
	wandel = ["Wandelstein", "Würfelt die Eigenschaften eines magischen Stücks neu.", 26, 68, Color.WHITE],
	krone = ["Kronstein", "Macht ein magisches Stück selten. Alles bleibt, eine Eigenschaft kommt hinzu.", 9, 71, Color("ffe04a")],
	wirr = ["Wirrstein", "Würfelt alle Eigenschaften neu. Ab Selten.", 17, 71, Color("c67aff")],
	fuege = ["Fügestein", "Fügt eine zufällige Eigenschaft hinzu, wenn noch Platz ist.", 5, 69, Color.WHITE],
	tilg = ["Tilgstein", "Entfernt eine zufällige Eigenschaft.", 6, 71, Color("8a94a8")],
	richt = ["Richtstein", "Würfelt nur die Werte neu. Eigenschaften und Ränge bleiben.", 6, 71, Color("ff9ad0")],
	laeuter = ["Läuterstein", "Macht ein seltenes Stück episch. Alles bleibt.", 1.6, 71, Color("6affea")],
	herz = ["Aschenherz", "Verdirbt das Stück: Es kann über alle Grenzen wachsen oder durcheinandergeraten. Danach wirkt kein Stein mehr.", 1.6, 70, Color.WHITE],
	bohr = ["Bohrstein", "Schlägt eine Fassung für eine Rune in das Stück: eine bei magischen, zwei ab Selten.", 5, 71, Color("d08a4a")],
	kraft = ["Essenz der Kraft", "Würfelt neu, mindestens selten. Sicher dabei: Angriff, Fähigkeiten, Wächter oder Reaktionen im höchsten Rang.", 2, 84, Color.WHITE],
	leben = ["Essenz des Lebens", "Würfelt neu, mindestens selten. Sicher dabei: Leben, Heilung oder Schutz im höchsten Rang.", 2, 80, Color.WHITE],
	schaerfe = ["Essenz der Schärfe", "Würfelt neu, mindestens selten. Sicher dabei: etwas Kritisches im höchsten Rang.", 2, 82, Color.WHITE],
	eile = ["Essenz der Eile", "Würfelt neu, mindestens selten. Sicher dabei: Tempo oder schnellere Fähigkeiten im höchsten Rang.", 2, 83, Color.WHITE]}
const STONES_AT := 8 # floor from which they are found
## Runes sit in sockets and change one skill: that of the weapon the first, of the armour the second, of the ring the third.
## name, what it does (%d = value at its level), value at level 1, colour
const RUNES := {wucht = ["Wucht", "Die Fähigkeit wirkt %d%% stärker.", 15, Color("ffc070")], hast = ["Hast", "Die Fähigkeit lädt %d%% schneller.", 10, Color("fff0a0")], hall = ["Widerhall", "Mit %d%% Chance wirkt die Fähigkeit gleich noch einmal.", 10, Color("c8a0ff")],
	bresche = ["Bresche", "Gegen Wächter wirkt die Fähigkeit %d%% stärker.", 25, Color("ff8a6a")], gabel = ["Gabelung", "Trifft auch alle anderen Gegner mit %d%% Angriff.", 40, Color("a0ffd0")], blut = ["Blut", "Heilt den Anwender um %d%% seines Lebens.", 4, Color("ff5a7a")],
	wall = ["Bollwerk", "Halbiert erlittenen Schaden des Anwenders. Dauer: %s s.", 10, Color("d8d8e8")], glut = ["Glut", "Setzt den vordersten Gegner in Brand. Brandschaden: %d%% Angriff je Sekunde.", 20, Color("ff7a30")],
	frost = ["Frost", "Verlangsamt den vordersten Gegner. Dauer: %s s.", 25, Color("8ad8ff")], sturm = ["Sturm", "Schockt den vordersten Gegner. Dauer: %s s.", 25, Color("b08aff")], gift = ["Gift", "Vergiftet den vordersten Gegner. Giftschaden: %d%% Angriff je Sekunde.", 18, Color("8ae04a")]}
const RUNE_UP := [1.0, 1.4, 1.8, 2.3, 3.0] # three of a level melt into one of the next
const RUNES_AT := 18
const BENCH := {wandel = 4, wirr = 2} # price of a property of your own choice
const HOLD := {fuege = 1, tilg = 1} # price of protecting one side once
const LEGEND := {echo = ["des Widerhalls", "Fähigkeiten wirken mit 20% Chance doppelt."], thorns = ["der Dornen", "Wirft 80% des erlittenen Schadens zurück."], leech = ["des Blutes", "Heilt um 6% des verursachten Schadens."], phoenix = ["des Phönix", "Steht einmal je Ebene mit halbem Leben wieder auf."],
	giant = ["des Riesentods", "60% mehr Schaden gegen Wächter."], swift = ["der Jagd", "Jeder Sieg verkürzt alle Abklingzeiten um 1,5 s, jeder normale Angriff um 0,3 s."], chill = ["des Winters", "Angriffe frieren mit 8% Chance ein."], greed = ["der Gier", "Doppelte Chance auf Beute."],
	beben = ["des Bebens", "Spalter trifft alle Gegner, und ein Nachbeben trifft sie noch einmal mit 60%."], komet = ["des Kometen", "Jeder zweite Feuerball ist ein Komet mit dreifachem Schaden. Eddas Brände brennen doppelt so stark."], morgen = ["des Morgens", "Heilung verbrennt auch den vordersten Gegner mit 250%."],
	falke = ["des Falken", "Fächerschuss verschießt neun Pfeile statt fünf."], gletscher = ["des Gletschers", "Eislanze durchbohrt bis zu drei Gegner. Steht nur einer da, trifft sie ihn 60% härter."], sturm = ["des Sturms", "Kettenblitz springt siebenmal statt viermal und beschleunigt die ganze Gruppe 3 s lang um 35%."],
	knochen = ["des Knochenkönigs", "Jede Fähigkeit schützt die ganze Gruppe kurz mit einem Schild."], glutherz = ["der letzten Glut", "Kritische Treffer entzünden. 25% mehr Schaden gegen Brennende."],
	schweigen = ["der langen Stille", "Jede vierte Fähigkeit friert alle Gegner ein und lädt die anderen zur Hälfte nach."], erster = ["des Ersten Wächters", "Die ganze Gruppe richtet 15% mehr Schaden an und erleidet 10% weniger."],
	keil = ["des Keils", "35% mehr Schaden, solange drei oder mehr Gegner stehen."], rache = ["der Vergeltung", "15% mehr Schaden für jeden gefallenen Gegner der Welle, höchstens 45%."],
	quell = ["der Quelle", "Jede Fähigkeit heilt den Träger um 8% seines Lebens. Kein Fluch und kein Dunst schwächt das."]}
const DEEP_LEG := ["keil", "rache", "quell"] # only in things from below floor 100: each an answer to a sign down there
func any_leg(il: int) -> String:
	var n := rng.randi() % (COMMON + (DEEP_LEG.size() if il > 100 else 0)); return LEGEND.keys()[n] if n < COMMON else DEEP_LEG[n - COMMON]
const COMMON := 8 # so many of them can be found anywhere
const CROWNS := ["knochen", "glutherz", "schweigen", "erster"] # only the lords carry these
const HEIR := ["beben", "komet", "morgen", "falke", "gletscher", "sturm"] # weapons only one hero can carry, by hero: each changes a skill
const COLLECT := 0.02 # damage for everybody and for ever, for each kind of legendary found
## Champions among the common foes: name, what makes them dangerous, colour
const TRAITS := {panzer = ["Gepanzerter", "Normale Angriffe richten nur 40% Schaden an. Fähigkeiten durchdringen die Panzerung.", Color("b8c4d8")],
	raserei = ["Rasender", "Schlägt mehr als doppelt so schnell zu.", Color("ff6a4a")],
	blut = ["Blutsauger", "Heilt sich mit jedem Schlag.", Color("ff4a8a")],
	glut = ["Glutträger", "Zerbirst beim Tod und verbrennt die Gruppe.", Color("ffa03a")],
	ruf = ["Anführer", "Solange er lebt, schlagen die anderen 60% härter zu.", Color("ffe27a")],
	spiegel = ["Spiegelhaut", "Jede Fähigkeit, die ihn trifft, verletzt auch euch.", Color("7af0e0")],
	teilung = ["Gespaltener", "Zerfällt beim Tod in zwei Kleinere.", Color("c78aff")],
	hirte = ["Seelenhirte", "Solange er lebt, erleiden die anderen nur 35% Schaden.", Color("8affb0")],
	zeit = ["Stundendieb", "Jeder Treffer hält jede ladende Fähigkeit 1 Sekunde länger auf.", Color("8ab4ff")]}
const HERD := 0.35
const LATER := {spiegel = 62, teilung = 72, hirte = 82, zeit = 92} # these are met further down only, and no rival has them
const PAIR_AT := 63
func traits(all := true) -> Array:
	return TRAITS.keys().filter(func(k): return not LATER.has(k) or all and stage >= LATER[k])
const FLEES := 14.0 # seconds until a treasure bearer is gone
## Sets, found from stage 25 on: name, with two pieces, with all three
const SETS := {glut = ["der Glutwacht", "Reaktionen richten 50% mehr Schaden an.", "Jede Reaktion verkürzt die eigenen Abklingzeiten um 1 s."],
	eid = ["des Eides", "20% mehr Leben, 8% weniger Schaden.", "Fällt jemand unter 30% Leben, schützt ein Schildwall alle 4 s lang. Einmal je Welle."],
	nacht = ["der Nachtjagd", "+10% kritische Chance, kritische Treffer 30% stärker.", "Kritische Treffer springen mit halber Kraft auf einen zweiten Gegner über. Steht nur einer da, trifft es ihn noch einmal."],
	stille = ["der Stille", "Fähigkeiten laden 12% schneller.", "Nach jeder Fähigkeit trifft der nächste Angriff mit 250%."]}
## One of two masteries per hero, open from level 40, changed at will
const MASTER_AT := 40
const FORGET := 4 # shards for taking back one talent
const MASTERY := [
	[["Bollwerk", "Schildwall heilt Bran um 25% seines Lebens."], ["Henker", "Besiegt Richtspruch einen Gegner, ist er gleich wieder bereit."]],
	[["Weltenbrand", "Brennende explodieren im Tod: 400% Angriff und Brand für alle anderen."], ["Glutlanze", "Feuerball trifft Wächter dreimal so hart."]],
	[["Schutzengel", "Heilung heilt auch alle anderen um ein Drittel."], ["Zorn des Lichts", "Segen gibt 50% statt 30% mehr Schaden."]],
	[["Seuche", "Giftpfeil vergiftet alle Gegner."], ["Meisterschuss", "Gezielter Schuss trifft Wächter 70% härter."]],
	[["Tiefkalt", "Frostnova friert 1 s länger. Gefrorene und Verlangsamte erleiden 35% mehr."], ["Splitterregen", "Auf Frostnova folgt sofort Eislanze auf alle Gefrorenen, halb so stark."]],
	[["Dauerregen", "Gewitter schlägt zwölfmal ein."], ["Überspannung", "Geschockte erleiden 35% statt 20% mehr Schaden."]]]
## Kept through every new beginning: name, text, first price, growth, maximum
const BOONS := {kraft = ["Glutkern", "+20% Schaden", 2, 1.32, 999], herz = ["Herz der Wacht", "+20% Leben", 2, 1.32, 999], gold = ["Opferstock", "+25% Gold", 1, 1.35, 999], xp = ["Alte Lehren", "+20% Erfahrung", 2, 1.4, 999],
	fund = ["Spürsinn", "+10% Chance auf Beute", 3, 1.6, 10], gut = ["Kennerblick", "Beute ist öfter selten", 5, 1.8, 10], pfad = ["Alte Pfade", "Beginne 5 Ebenen tiefer", 4, 1.7, 12], nacht = ["Nachtwache", "+2 Stunden Zeit ohne dich", 3, 1.7, 8]}
## The labyrinth: nine rooms, a door to choose before each, nobody heals in between. The builder stands in every third.
const LAB_AT := 26
const LAB_LEN := 9
const ROOMS := {kampf = ["Grabwache", "Ein Kampf. Bringt Splitter.", "slash"], elite = ["Kerker", "Ein Anführer. Bringt Steine.", "echo"], falle = ["Klingengang", "Im richtigen Moment tippen.", "whirl"], altar = ["Altar", "Eine Gabe fürs Labyrinth.", "t0"],
	rast = ["Quelle", "Heilt alle um 40%.", "orb"], truhe = ["Schatzkammer", "Ein Fund, gut bewacht.", "bounty"], fluch = ["Blutpakt", "Härtere Kämpfe, ein Stück mehr am Ende.", "cry"], esse = ["Geisteresse", "Holt euer ältestes Stück auf eure Tiefe.", "meteor"], boss = ["Der Baumeister", "Er wartet auf euch.", "guard"]}
const PACT := 0.25 # what every pact adds to the blows of the foes
## The builder comes three times, as another man each time: blows by number, colour, size.
const BUILDER := [[[0, 2], Color(1, 1, 1), 1.35], [[5, 3], Color(1.5, 0.7, 0.55), 1.5], [[7, 6, 4], Color(0.95, 0.75, 1.6), 1.7]]
const BLESS := {atk = ["Zorn", "+25% Schaden", 0.25], hp = ["Lebenskraft", "+25% Leben", 0.25], dr = ["Steinhaut", "12% weniger Schaden", 0.12], cdr = ["Klarheit", "Fähigkeiten laden 20% schneller", 0.2], crit = ["Schärfe", "+10% kritische Chance", 0.1]}
const KEYS_MAX := 5
const MAP_AT := 61 # floor from which maps are found
const MAPS_MAX := 24
const RECLASS := 60 # shards for another class
const TRIPS := [["Streifzug", 1800, "Etwas Gold"], ["Erkundung", 7200, "Gold und ein Fund"], ["Weite Reise", 28800, "Viel Gold, seltene Funde"]]
## What each of them is good for on a journey: what it brings, how much, what they say at the gate.
const GIFT := [["Bringt auch Splitter mit", 0, "Alte Schmieden stehen überall. Man muss nur graben."], ["Findet mehr Steine", 1, "Was glüht, will gefunden werden."], ["Bringt 30% mehr Gold", 0.3, "Sie haben mich nicht gehen lassen, ehe ich satt war."],
	["Bringt ein Stück mehr mit", 1, "Es lag nur da. Fast."], ["Findet mehr Runen", 1, "Die Zeichen reden, wenn man ihnen Zeit lässt."], ["Ist ein Viertel schneller", 0.25, "Durch die Schatten ist es kürzer."]]
const TASKS := {kill = ["Besiege %d Gegner", 120], boss = ["Besiege %d Wächter", 1], react = ["Löse %d Reaktionen aus", 40], skill = ["Setze %d Fähigkeiten ein", 100], up = ["Schmiede %d-mal", 5], salvage = ["Zerlege %d Stücke", 8], craft = ["Bearbeite %d-mal ein Stück mit Steinen", 5], brk = ["Unterbrich Wächter %d-mal", 3], heal = ["Heile %d-mal", 25]}
const BAG := 30
## What gold builds in the camp and what stays through the gate: name, what it does, levels, floor whose gold pays the first one, what a level adds.
const CAMP := [["Großer Amboss", "Schmieden bis +%d", 5, 20, 1], ["Übungsplatz", "Wer nicht kämpft, lernt %d%% mit", 4, 12, 10], ["Stall", "Reisen dauern %d%% kürzer", 5, 14, 8],
	["Steinbruch", "%d%% Chance auf einen zweiten Stein", 5, 16, 8], ["Wachturm", "Begegnungen und Schatzträger %d%% häufiger", 5, 18, 20], ["Vorratskeller", "Beute ohne euch hält länger: +%d Std", 4, 13, 1]]
const CAMP_STEP := 16 # floors between two levels
const CAMP_AT := 12
const SHOP_AT := 8 # floor from which the trader is there
const SHOP_FOR := 14400.0 # seconds until new goods come
## Achievements: name, what to do, what is counted, five goals.
const FEATS := [["Grabräuber", "Gegner besiegt", "kill", [100, 1000, 10000, 100000, 1000000]], ["Wächterfall", "Wächter besiegt", "boss", [1, 10, 50, 250, 1000]], ["Tiefgänger", "Tiefste Ebene", "record", [10, 30, 60, 100, 200]],
	["Alchemist", "Reaktionen ausgelöst", "react", [50, 500, 5000, 50000, 500000]], ["Störenfried", "Wächter unterbrochen", "brk", [1, 10, 50, 250, 1000]], ["Meister der Künste", "Fähigkeiten eingesetzt", "skill", [100, 1000, 10000, 100000, 1000000]],
	["Schmiedefeuer", "Stücke geschmiedet", "up", [5, 50, 250, 1000, 5000]], ["Altmetall", "Stücke zerlegt", "salvage", [10, 100, 1000, 10000, 100000]], ["Legendensucher", "Legendäres gefunden", "legend", [1, 5, 20, 60, 200]],
	["Weltenbummler", "Reisen beendet", "trip", [1, 5, 20, 60, 200]], ["Pflichtbewusst", "Aufträge erfüllt", "task", [3, 15, 50, 150, 500]], ["Aus der Asche", "Durch das Tor gegangen", "gate", [1, 3, 8, 20, 50]],
	["Labyrinthläufer", "Labyrinthe besiegt", "maze", [1, 3, 8, 20, 50]], ["Kartograf", "Karten bezwungen", "trek", [1, 10, 50, 250, 1000]], ["Königsmörder", "Herrscher gestürzt", "lord", [1, 3, 10, 30, 100]], ["Steinmetz", "Steine benutzt", "craft", [5, 50, 250, 1000, 5000]],
	["Feuerwächter", "Stunden gehalten", "hour", [3, 20, 80, 250, 800]], ["Runenleser", "Runen gefunden", "rune", [5, 25, 100, 400, 1500]], ["Zweikämpfer", "Zweikämpfe gewonnen", "duel", [1, 10, 40, 120, 400]], ["Gastfreund", "Begegnungen am Weg", "meet", [3, 15, 60, 200, 600]]]
## The bestiary: kind (first word of the animation name), name, picture. Every rank gives 3% more damage against the kind.
const BEASTS := [["skeleton", "Skelette", "skeleton"], ["antlion", "Käfer", "antlion"], ["goblin", "Goblins", "goblin"], ["zombie", "Untote", "zombie"], ["wyvern", "Flugechsen", "wyvern"], ["minotaur", "Minotauren", "minotaur"]]
## What each kind does of its own accord, as the bestiary tells it; from floor HABIT_AT on
const HABIT_AT := 8
const HABITS := {skeleton = "Schützen zielen auf eure hintere Reihe, Magier heilen ihre Gefährten.", antlion = "Platzen im Tod und verletzen, wer vorn steht.", goblin = "Schlagen härter zu, je mehr von ihnen stehen.",
	zombie = "Stehen einmal wieder auf, außer sie brennen.", wyvern = "Jeder dritte Angriff trifft die ganze Gruppe.", minotaur = "Wächter ihrer Art. Sie rufen, stampfen und weichen nicht."}
const KIND := {fire = "antlion", ice = "antlion", hobgoblin = "goblin"}
const RANKS := [50, 500, 5000, 50000, 500000]
## The way of the watch: floor reached, name, what it opens, reward
const GOALS := [[2, "Der erste Schritt", "Die Toten sind zu schlagen", ["shards", 5]], [3, "Edda schließt sich an", "Feuer trifft alle Gegner", ["item", 1]], [5, "Der Weg wird weiter", "Reisen, Aufträge und tägliche Gaben", ["shards", 10]], [6, "Tobin schließt sich an", "Heilung für die Gruppe", ["item", 2]],
	[8, "Die Werkstatt", "Steine für eure Ausrüstung", ["stone", 5]], [11, "Morvath ist gefallen", "Bruthöhlen und Runa", ["item", 2]], [15, "Feste Schritte", "Dritte Fähigkeiten ab Stufe 15", ["shards", 25]], [18, "Zeichen im Stein", "Runen verändern eure Fähigkeiten", ["rune", 3]], [21, "Vyrkath ist gefallen", "Pestgewölbe und Yrsa", ["item", 3]], [25, "Alte Schmiedekunst", "Sets in der Beute", ["shards", 40]], [26, "Das Labyrinth", "Neun Räume und zwölf Aufstiege", ["key", 2]], [30, "Das Aschetor", "Neubeginn mit bleibender Kraft", ["ash", 3]],
	[31, "Gorrak ist gefallen", "Glutminen, Omen und Tamsin", ["item", 3]], [41, "Zharuun ist gefallen", "Frostgruft und Halle der Wächter", ["shards", 80]], [51, "Ossarius ist gefallen", "Hinauf in die Aschefelder", ["item", 4]], [61, "Malgrin ist gefallen", "Karten, Atlas und der Schneepass", ["ash", 15]], [71, "Hrungar ist gefallen", "Neue Gräber, neue Tiefe", ["item", 4]],
	[78, "Die Wartenden", "Sie kennen euch schon", ["rune", 4]], [85, "Kein Zurück", "Tiefer als jede Wacht zuvor", ["ash", 30]], [92, "Wo das Blut fließt", "Das Labyrinth ruft euch wieder", ["key", 2]], [100, "Hundert Ebenen", "Ein Name für die Chronik", ["item", 4]], [111, "Kaltes Feuer", "Die Schmiede liegt hinter euch", ["shards", 600]], [118, "Licht im Grab", "Selbst die Sonne liegt hier begraben", ["item", 4]], [125, "Glutträger", "Die Dunkelheit weicht", ["ash", 80]], [150, "Flammenhüter", "Die Toten kennen euren Namen", ["ash", 150]], [200, "Das ewige Feuer", "Es brennt wieder", ["ash", 400]], [250, "Jenseits der Karte", "Niemand war je hier", ["ash", 900]], [300, "Die Wacht endet nie", "Und beginnt immer neu", ["ash", 2000]]]
## The hall: every beaten guardian can be challenged again, each rank ten floors deeper. A win strengthens his relic for ever.
const RELICS := [["Grabklinge", "Angriff", 0.03], ["Säurepanzer", "Leben", 0.03], ["Beutesack", "Gold", 0.06], ["Feuerherz", "Reaktionen", 0.05], ["Totenkrone", "Kritischer Schaden", 0.05], ["Seelenglas", "Erfahrung", 0.04], ["Gipfelhorn", "Fähigkeiten", 0.03]]
const HALL_AT := 41
const ADDED := [78, 92, 111, 118] # milestones that came in 0.55.0
var trail := 2 # which list of milestones the save counts by
const SEALS := 3 # new ones a day; twice as many can be saved up
## Seven gifts in a row. A missed day takes nothing away.
const GIFTS := [["shards", 10], ["shards", 20], ["item", 2], ["shards", 40], ["shards", 60], ["item", 3], ["item", 4]]
## From stage 31 on every ten stages stand under a sign that changes the rules.
const OMENS := {haut = ["Dicke Haut", "Normale Angriffe richten nur halben Schaden an. Fähigkeiten zählen."], glut = ["Glutfest", "Feuer richtet nur halben Schaden an."],
	raserei = ["Raserei", "Gegner greifen 35% schneller an, haben aber 20% weniger Leben."], sturm = ["Elementarsturm", "Reaktionen sind doppelt so stark, alles andere 15% schwächer."],
	gold = ["Goldrausch", "Gegner lassen doppelt so viel Gold fallen und haben 25% mehr Leben."], frost = ["Tauwetter", "Eis richtet nur halben Schaden an und friert halb so lange ein."],
	reihe = ["Dichte Reihen", "Solange drei oder mehr Gegner stehen, halten sie 30% mehr aus. Die letzten zwei trifft es 30% härter."], blut = ["Blutschwur", "Fällt ein Gegner, schlagen die übrigen 15% härter zu. Sie haben 15% weniger Leben."],
	dunst = ["Grabdunst", "Heilung wirkt 35% schwächer. Gegner haben 20% weniger Leben."]}
const FEW_OMENS := 6 # so many there are down to floor 100, the rest waits below
func signs(n: int) -> Array:
	return OMENS.keys() if n > 100 else OMENS.keys().slice(0, FEW_OMENS)

signal said(lines: Array) # somebody has something to tell
signal found(it: Dictionary)
var gold := 0.0
var shards := 0
var ash := 0
var runes := {} # runes not in use, by kind and level: "wucht1"
var stones := {} # stones of the workshop, by kind
var stage := 1
var best := 1
var record := 1
var runs := 0
var party: Array = [0]
var lvl := [1, 1, 1, 1, 1, 1]
var xp := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var tree: Array = [[], [], [], [], [], []] # learned nodes by hero
var grown: Array = [null, null, null, null, null, null] # what they add up to
var orders: Array = []
var master: Array = [-1, -1, -1, -1, -1, -1] # chosen mastery, -1 = none yet
var worn: Array = [] # per hero: weapon, armour, ring (or null)
var bag: Array = []
var boons := {}
var trips: Array = [] # {h, k, start}
var tasks: Array = [] # {k, n, have}
var tasks_done := 0
var tally := {} # everything ever done, kept through every new beginning
var feats := {} # achievement -> goals already rewarded
var daily := {day = 0, n = 0}
const LESSON := [0.08, 0.2] # what each defeat teaches; the very first guardian is learned faster
var grudge := 0 # fights lost against the guardian ahead
var pity := [0, 0] # finds since the last epic, since the last legendary
var goals := 0 # rewards of the way already taken
var relics: Array = [0, 0, 0, 0, 0, 0, 0] # ranks won in the hall
var seals := {day = 0, n = 0}
var duel := {} # {b, n, back} while a guardian of the hall is challenged
var trial := {} # {n, back, b} while they stand the trial of the week
var weekly := {w = 0, floor = 0, best = 0, paid = 0, top = 0} # which week, how deep it is for them, guardians felled, prizes fetched, most ever
var night := {} # {h, step, from, back, at, t, af, pot, extra, half, wood, offers, b} while they hold the fire
var longest := 0 # the last hour they ever held through
var rival := {} # the one who keeps crossing their way: {k, t, n, hp, met}
var rival_in := 3 # waves until he does
var heads := 0 # what his fall was worth, all together
var torches := {day = 0, n = 2}
var haul := {} # what comes home at this moment, to be shown together
var owed := {} # the pot of a night that ended with the game
var keys := 0 # to the labyrinth
var maze := 0 # the deepest labyrinth won
var lab := {} # {n, step, back, at, doors, t, gift, hits} while the party is inside
var ascent: Array = [[-1, []], [-1, []], [-1, []], [-1, []], [-1, []], [-1, []]] # per hero: class, learned nodes
var maps: Array = [] # {t = tier, r = rarity, af = dangers, sealed}
var atlas: Array = [] # for each place 0, 1 = cleared, 2 = cleared as a rare map
var gifts := {} # talents of the atlas
var frags: Array = [0, 0, 0, 0, 0, 0]
var trophies: Array = [0, 0, 0, 0]
var trek := {} # {m, step, back, lord} while the party is on a map; lord = -1 or whose hall it is
var seen := {} # explanations already given
var broken := "" # why a save could not be read
var blank := {} # the save of a game that has not begun
var heard := {}
## Every setting as it is in a new game. `push`, `fast` and `treks` belong to the course of the game as well.
const PLAIN := {all = 1.0, mute = false, sfx = 0.8, music = 0.7, amb = 0.7, voices = true, tense = true, shake = 1.0, numbers = true, crits = false, fps = 60, glare = true, scenes = true, eco = false, awake = false,
	buzz = true, hints = true, auto = true, scrap = 1, push = true, fast = false, treks = false, spread = false, upd = true}
var opts := PLAIN.duplicate()
func reset_opts(K: Array) -> Dictionary: # gives back what was there before
	var was := {}
	for k in K: if float(opts[k]) != float(PLAIN[k]): was[k] = opts[k]; opts[k] = PLAIN[k]
	return was
var persist := true
var tune := {hp = 1.15, atk = 1.13, boss = 26.0, rival = 11.0, wait = 0, early = 1.8, bite = 1.1, wrath = 0.9}
var way := {} # the chosen way: b = ten floors, o = sign, p = prize, hard = 0 or 1
const ANNALS := 20
var oath := "" # sworn for this way down, "" = none
var annals: Array = [] # earlier ways down: f = floor, a = ash, t = seconds, 0 = nobody knows
var meet := {} # what stands in the way right now: k, t
var favor := 0.0 # seconds of blessing left, from a shrine or a fire
var asleep := false # the game was closed: nobody can answer a rival
var quiet := false # nobody is watching: collect no events
# the running fight
var foes: Array = []
var team: Array = [] # {h, hp, max, atk, cd, sk, wall, hastet, froz, up, ...}
var events: Array = []
var wave := 0
var walk := 0.0
var fight := 0.0
var bless := 0.0
var haste := 0.0
var focus := -1 # the foe the player pointed at
var guarded := false # the oath has already saved this wave
var windup := -1.0 # seconds until the guardian strikes, below zero = calm
var next_move := 5.0
var retry := 0.0
var rate := 0.0 # gold per second, smoothed
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	Stars.build()
	rng.randomize(); reset_all(); blank = JSON.parse_string(JSON.stringify(pack(), "", false, true))

func reset_all() -> void:
	team = []; places = {}; find = {}
	way = {}; oath = ""; annals = []; bond = []; accord = 0.0
	duel = {}; lab = {}; trek = {}; night = {}; trial = {}; weekly = {w = 0, floor = 0, best = 0, paid = 0, top = 0}; owed = {}; longest = 0; torches = {day = 0, n = 2}; rival = {}; rival_in = 3; heads = 0; maps = []; atlas = []; for i in Trek.PLACES.size(): atlas.append(0)
	gifts = {}; frags = [0, 0, 0, 0, 0, 0]; trophies = [0, 0, 0, 0]; keys = 0; maze = 0; ascent = [[-1, []], [-1, []], [-1, []], [-1, []], [-1, []], [-1, []]]; relics = [0, 0, 0, 0, 0, 0, 0]; seals = {day = 0, n = 0}
	camp = [0, 0, 0, 0, 0, 0]; shop = {}; gold = 0; shards = 0; ash = 0; stage = 1; best = 1; record = 1; runs = 0; party = [0]; lvl = [1, 1, 1, 1, 1, 1]; xp = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	stones = {}; runes = {}; bag = []; boons = {}; trips = []; tasks = []; tasks_done = 0; tally = {fight = 0}; feats = {}; daily = {day = 0, n = 0}; heard = {}; opts.push = true; seen = {}; goals = 0; grudge = 0; favor = 0; pity = [0, 0]; rate = 0; retry = 0; master = [-1, -1, -1, -1, -1, -1]
	tree = [[], [], [], [], [], []]; grown = [null, null, null, null, null, null]; worn = range(6).map(func(_h): return [null, null, null])
	orders = SKILLS.map(func(s): return s.map(func(k): return k[6]))
	fill_tasks(); begin()

# --- numbers -----------------------------------------------------------------------------------
func boon(k: String) -> int:
	return int(boons.get(k, 0))
func boon_cost(k: String) -> int:
	return int(ceil(BOONS[k][2] * pow(BOONS[k][3], boon(k))))
func known(h: int) -> bool:
	return record >= HEROES[h].at
func away_limit() -> float:
	return (8 + 2 * boon("nacht") + camp[5]) * 3600.0

# --- what gold is for: the trader and the camp ---------------------------------------------------
var camp := [0, 0, 0, 0, 0, 0]
var shop := {} # {t = when the goods came, n = how often new ones were asked for, goods = [{k, n, c, p, it, sold}]}
func coin(kills: float, floor_n: int) -> float: # what so many foes of a floor drop, before any luck
	return kills * 3.0 * pow(1.13, floor_n - 1)
func yard_share() -> float: # what those learn who do not fight
	return 0.6 + 0.1 * camp[1]
func top_up() -> int:
	return 10 + camp[0]
func camp_v(i: int, n: int) -> int: # what the text says at a level
	return n * CAMP[i][4] + [10, 60, 0, 0, 0, 0][i]
func camp_cost(i: int) -> float:
	return coin(400, CAMP[i][3] + CAMP_STEP * camp[i])
func build(i: int) -> bool:
	if record < CAMP_AT or camp[i] >= CAMP[i][2] or gold < camp_cost(i): return false
	gold -= camp_cost(i); camp[i] += 1; did("camp"); refresh(); save(); return true

func shop_floor() -> int: # stones and keys are as good after the gate as before
	return maxi(best, record - 20)
func shop_left() -> float:
	return clampf(SHOP_FOR - (Time.get_unix_time_from_system() - shop.get("t", 0.0)), 0, SHOP_FOR)
func stock() -> void:
	var g: Array = []; var some: Array = STONES.keys()
	for i in 2:
		var it := make(3.0, best)
		while it.r < 2: it = make(3.0, best)
		g.append({k = "gear", n = "", c = 1, p = [0, 0, 40, 150, 800][it.r], it = it, sold = false})
	for i in 2:
		var k: String = some[rng.randi() % some.size()]; some.erase(k); var w: float = STONES[k][2]; var c := 3 if w >= 10 else 1
		g.append({k = "stone", n = k, c = c, p = roundi(clampf(350 / w, 14, 350) * c), sold = false})
	g.append({k = "shards", n = "", c = 8 + record / 3, p = 18, sold = false})
	var rare := ["rune"] if record >= RUNES_AT else []
	if record >= LAB_AT: rare.append("key")
	if record >= MAP_AT: rare.append("map")
	if rare.is_empty(): g.append({k = "stone", n = some[0], c = 1, p = roundi(clampf(350 / STONES[some[0]][2], 14, 350)), sold = false})
	else: var k: String = rare[rng.randi() % rare.size()]; g.append({k = k, n = RUNES.keys()[rng.randi() % RUNES.size()] if k == "rune" else "", c = 1, p = {rune = 80, key = 220, map = 130}[k], sold = false})
	shop = {t = Time.get_unix_time_from_system(), n = 0, goods = g}
func shop_open() -> bool: # brings new goods when it is time
	if record < SHOP_AT: return false
	if shop.is_empty() or shop_left() <= 0: stock()
	return true
func good_cost(i: int) -> float:
	return coin(shop.goods[i].p, best if shop.goods[i].k == "gear" else shop_floor())
func buy(i: int) -> bool:
	if not shop_open() or i >= shop.goods.size(): return false
	var g: Dictionary = shop.goods[i]; var c := good_cost(i)
	if g.sold or gold < c or g.k == "key" and keys >= KEYS_MAX or g.k == "map" and maps.size() >= MAPS_MAX: return false
	gold -= c; g.sold = true; did("buy")
	match g.k:
		"gear": var it: Dictionary = g.it; g.erase("it"); take(it)
		"stone": stones[g.n] = int(stones.get(g.n, 0)) + g.c
		"shards": shards += g.c
		"rune": runes[g.n + "1"] = int(runes.get(g.n + "1", 0)) + 1
		"key": keys += 1
		"map": find_map(0)
	save(); return true
func again_cost() -> float:
	return coin(15 * pow(1.7, shop.get("n", 0)), shop_floor())
func restock() -> bool:
	if not shop_open() or gold < again_cost(): return false
	gold -= again_cost(); var n: int = shop.n + 1; var t0: float = shop.t; stock(); shop.n = n; shop.t = t0; save(); return true
func luck_cost() -> float:
	return coin(12, best)
func try_luck(h: int, s: int) -> Dictionary: # a covered piece of a chosen kind; what it is shows afterwards
	if not shop_open() or gold < luck_cost() or not known(h): return {}
	gold -= luck_cost(); did("luck"); var it := make(1.5, best)
	while it.s != s or s < 2 and it.h != h: it = make(1.5, best)
	take(it); save(); return it
func points(h: int) -> int:
	return lvl[h] / 2 - tree[h].size()
func xp_need(l: int) -> float:
	return 26 * pow(1.145, l - 1) + 8 * l
func omen(n := -1) -> String:
	if n < 0: n = stage
	if n >= FORK_AT and not aside() and way.get("b", -1) == (n - 1) / 10: return way.o
	return usual(n)
func usual(n: int) -> String: # the sign of ten floors if nobody chooses another one
	return "" if n < 31 or aside() else signs(n)[((n - 1) / 10 * 5 + runs) % signs(n).size()]
func on_way() -> bool:
	return not way.is_empty() and not aside() and int(way.b) == (stage - 1) / 10
func hard() -> bool:
	return on_way() and int(way.hard) == 1
func prize(k: String) -> float:
	return PRIZE[k][1] * (HARD_PAY if way.hard else 1) if on_way() and way.p == k else 0.0
func forks() -> bool:
	return stage >= FORK_AT and stage % 10 != 0 and not aside() and (stage - 1) / 10 > int(way.get("b", -1))
func ways() -> Array: # both ways: the usual one and the hard one
	var b := (stage - 1) / 10; var o := usual(stage); var K := signs(stage); var P := PRIZE.keys(); var p := (b + runs) % 4
	return [{b = b, o = o, p = P[p], hard = 0}, {b = b, o = K[(K.find(o) + 1 + (b * 3 + runs) % (K.size() - 1)) % K.size()], p = P[(p + 1 + b % 3) % 4], hard = 1}]
func aside() -> bool: # somewhere else than on the way down
	return not (duel.is_empty() and lab.is_empty() and trek.is_empty() and night.is_empty() and trial.is_empty())
func biome(n := -1) -> int:
	if n < 0 and night: return night.b
	if n < 0 and duel: return duel.b
	if n < 0 and trial: return trial.b
	if n < 0 and trek: return Trek.LORDS[trek.lord].b if trek.lord >= 0 else Trek.PLACES[trek.m.t - 1][1]
	if n < 0 and lab: return [0, 4, 3, 6, 5][(lab.n - 1) % 5]
	return (((stage if n < 0 else n) - 1) / 10) % BIOMES.size()
func deep(n := -1) -> bool: # every other descent of seventy floors is the changed one
	return not (n < 0 and aside()) and ((stage if n < 0 else n) - 1) / 70 % 2 == 1
var lands := {}
func region(n := -1) -> Dictionary: # where floor n lies; without n: where they are now
	var b := biome(n)
	if not deep(n): return BIOMES[b]
	if not lands.has(b): lands[b] = BIOMES[b].merged(AGAIN[b], true)
	return lands[b]
const STALL := 480.0 # seconds without a new floor after which the gate brings more than waiting
func stalled() -> float: # how long this way down has been stuck, in seconds of play
	var T: float = tally.get("time", 0.0)
	if not tally.has("fresh"): tally.fresh = T
	return maxf(0, T - float(tally.fresh))
func gate_time() -> bool: # beginning anew is the best thing to do now
	return reward() > 0 and stalled() >= STALL and boon_reach("kraft", ash + reward()) > 0
func reward() -> int: # ash for walking through the gate now
	return ash_at(best)
func ash_at(n: int) -> int: # what a way down to floor n is worth
	return int(pow(n / 10.0, 2.15) * (1 + (OATHS[oath][3] if oath else 0.0))) if n >= 30 else 0
func sworn(k: String) -> float: # what an oath does in this fight, 0 = nothing
	return OATHS[k][2] if oath == k and not aside() else 0.0
func swear(k: String) -> void: # only at the very beginning of a way down
	if can_swear() and (k == "" or OATHS.has(k)): oath = "" if oath == k else k; refresh(); begin(); save()
func can_swear() -> bool:
	return runs > 0 and tally.get("fight", 1e9) < 60.0
func boon_reach(k: String, have: float) -> int: # how many more levels of a blessing that much ash buys
	var n := 0; var b := boon(k)
	while b + n < BOONS[k][4] and have >= ceil(BOONS[k][2] * pow(BOONS[k][3], b + n)): have -= ceil(BOONS[k][2] * pow(BOONS[k][3], b + n)); n += 1
	return n

func main(it) -> float: # how much an item multiplies its value
	if it == null: return 1.0
	return (pow(1.07, it.il) if it.s < 2 else 1 + 0.03 * sqrt(it.il)) * (1 + (RARITY[it.r][2] - 1) * (1.0 if it.s < 2 else 0.5)) * (1 + 0.08 * it.up)

func aff(h: int, k: String) -> float:
	var v := gain(h, k)
	for it in worn[h]: if it != null: v += it.af.get(k, 0.0)
	return v

func legend(h: int, k: String) -> bool:
	return worn[h].any(func(it): return it != null and it.leg == k)

func suit(h: int, k: String) -> int: # pieces of a set a hero wears
	var n := 0
	for it in worn[h]: if it != null and it.get("set", "") == k: n += 1
	return n
func mastery(h: int) -> int:
	return master[h] if lvl[h] >= MASTER_AT else -1
func fights(h: int, i: int) -> bool: # whether somebody on their feet has this mastery
	for m in team: if m.h == h: return m.up and m.st.mas == i
	return false
func choose_mastery(h: int, i: int) -> bool:
	if not known(h) or lvl[h] < MASTER_AT: return false
	master[h] = i; refresh(); return true

func stats(h: int) -> Dictionary:
	var H: Dictionary = HEROES[h]; var g: float = (1 + 0.1 * (lvl[h] - 1)) * pow(1.028, lvl[h] - 1); var ring: float = main(worn[h][2])
	var S := {}; for k in SETS: S[k] = suit(h, k)
	var st := {rune = [rune_of(h, 0), rune_of(h, 1), rune_of(h, 2)], set = S, mas = mastery(h), fx = {skill = aff(h, "skill"), boss = aff(h, "boss"), react = aff(h, "react"), heal = aff(h, "heal")}, atk = H.atk * g * main(worn[h][0]) * ring * (1 + aff(h, "atk")) * pow(1.2, boon("kraft")) * (1 + relic(0)) * (1 + COLLECT * legends()),
		hp = H.hp * g * main(worn[h][1]) * ring * (1.2 if S.eid > 1 else 1.0) * (1 + aff(h, "hp")) * pow(1.2, boon("herz")) * (1 + relic(1)),
		crit = minf(0.75, 0.05 + (0.1 if S.nacht > 1 else 0.0) + aff(h, "crit")), critd = 1.6 + (0.3 if S.nacht > 1 else 0.0) + relic(4) + aff(h, "critd") + (0.15 * gain(3, "own") if h == 3 else 0.0), spd = H.spd / (1 + aff(h, "haste")),
		dr = minf(0.6, aff(h, "dr") + (0.08 if S.eid > 1 else 0.0) + (0.2 if h == 0 else 0.0)), cdr = 1 / (1 + aff(h, "cdr") + (0.12 if S.stille > 1 else 0.0) + (0.05 * gain(5, "own") if h == 5 else 0.0))}
	st.own = gain(h, "own"); st.plain = 1.0
	for q in party: st.atk *= 1 + gain(q, "schar"); st.dr = 1 - (1 - st.dr) * (1 - gain(q, "hut")); if legend(q, "erster"): st.atk *= 1.15; st.dr = 1 - (1 - st.dr) * 0.9
	if lab: var G: Dictionary = lab.gift; st.atk *= 1 + G.get("atk", 0.0); st.hp *= 1 + G.get("hp", 0.0); st.dr = 1 - (1 - st.dr) * (1 - G.get("dr", 0.0)); st.cdr /= 1 + G.get("cdr", 0.0); st.crit += G.get("crit", 0.0)
	st.atk *= (1 + trophy(1) + trophy(3)) * (1 + WATCH * longest) * (1 + fame()); st.hp *= (1 + trophy(0) + trophy(3)) * (1 + WATCH * longest) * (1 + fame()); st.fx.skill += trophy(2)
	if trial: match str(GRACES[grace()][0]):
		"funken": st.fx.react = (1 + st.fx.react) * 2 - 1
		"lehre": st.cdr /= 1.3
		"klinge": st.plain *= 1.5
		"kunst": st.fx.skill = (1 + st.fx.skill) * 1.35 - 1
		"schild": st.dr = 1 - (1 - st.dr) * 0.75
		"auge": st.crit += 0.25
	st.cdr *= 1 + risk("schwer"); st.fx.react = (1 + st.fx.react) * (1 - risk("stumpf")) - 1
	if gain(h, "wille"): st.dr = 1 - (1 - st.dr) * 0.65; st.plain *= 0.8; st.fx.skill = (1 + st.fx.skill) * 0.8 - 1
	if gain(h, "gabe"): st.plain *= 0.85; st.fx.skill = (1 + st.fx.skill) * 0.85 - 1
	if gain(h, "stille"): st.plain *= 0.4; st.fx.skill = (1 + st.fx.skill) * 1.45 - 1
	if gain(h, "funke"): st.plain *= 0.9; st.fx.skill = (1 + st.fx.skill) * 0.9 - 1; st.fx.react = (1 + st.fx.react) * 3 - 1
	if gain(h, "rast"): st.spd /= 1.5; st.cdr *= 1.15
	if gain(h, "glas"): st.atk *= 1.35; st.hp *= 0.65
	return st

func rune_of(h: int, s: int) -> Dictionary: # what the runes in one piece do
	var o := {}
	if worn[h][s] != null: for r in worn[h][s].get("ru", []): o[r.left(-1)] = rune_value(r)
	return o
func rune_value(r: String) -> float:
	return RUNES[r.left(-1)][2] * RUNE_UP[int(r.right(1)) - 1] / 100.0

func legends() -> int: # how many kinds have been found
	var n := 0
	for k in LEGEND: n += int(tally.has("leg_" + k))
	return n

func strength(h: int) -> float:
	var s := stats(h); return sqrt(s.atk * (1 + s.crit * (s.critd - 1)) / s.spd * s.hp)

func foe_hp(n: int) -> float:
	return 34 * pow(tune.hp, n - 1) * (1 + 0.05 * (n - 1)) * (1 + tune.early * settle(n))
func foe_atk(n: int) -> float:
	return 4.6 * pow(tune.atk, n - 1) * (1 + 0.02 * (n - 1)) * (1 + tune.bite * settle(n))
func settle(n: int) -> float: # the first floors are gentle; the full weight is there from about floor 30 on
	return 1 - exp(-(n - 1) / 11.0)
## Skills grow with their hero: a rank every twelve levels, 8% stronger each.
func skill_rank(h: int, j: int) -> int:
	return clampi(1 + (lvl[h] - [1, 6, 15][j]) / 12, 1, 15)
func skill_power(h: int, j: int) -> float:
	return 1 + 0.08 * (skill_rank(h, j) - 1)
## What a lost fight against a guardian teaches: 8% more damage against it each time, up to 40%.
func lesson() -> float:
	return 1 + LESSON[int(record <= 10)] * mini(grudge, 5) if stage % 10 == 0 and not aside() else 1.0
## After the ash gate they know the way: up to half their record one wave is enough, and it counts for three.
func known_to() -> int:
	return record / 2 if runs > 0 else 0
func known_way() -> bool:
	return stage <= known_to() and stage == best and stage % 10 != 0 and opts.push and not aside()
func foe_xp(n: int) -> float:
	return 4.0 * pow(1.105, n - 1) * (1 + 0.2 * boon("xp")) * (1 + relic(5))
func foe_gold(n: int) -> float:
	return 3.0 * pow(1.13, n - 1) * pow(1.25, boon("gold")) * (1 + relic(2))

static func short(v: float) -> String:
	if v < 1000: return str(int(v))
	var i := int(floor(log(v) / log(1000) + 1e-9)); var m := v / pow(1000, i)
	var suf: Array = ["", "K", " Mio", " Mrd", " Bio", " Brd", " Trio", " Trd"]
	var t: String = suf[i] if i < 8 else " " + char(97 + (i - 8) / 26) + char(97 + (i - 8) % 26)
	return (("%.2f" if m < 10 else ("%.1f" if m < 100 else "%.0f")) % m).replace(".", Db.point) + (Db.t(t) if i > 1 and i < 8 else t)

# --- setting up --------------------------------------------------------------------------------
func say(e: Dictionary) -> void:
	if not quiet: events.append(e)

## A new stage: everybody stands up again.
func begin() -> void:
	var beat := {}; for m in team: beat[m.h] = [m.get("quiet", 0), m.get("shots", 0)] # "every fourth skill" counts on over the floors
	team = []; bless = 0; haste = 0; wave = 0
	for h in party:
		var s := stats(h)
		team.append({h = h, hp = s.hp, max = s.hp, st = s, cd = rng.randf() * s.spd, sk = [1.5, 3.0, 5.0], wall = 0.0, froz = 0.0, up = true, rose = false, calm = false, quiet = beat.get(h, [0, 0])[0], shots = beat.get(h, [0, 0])[1]})
	new_wave()

func refresh() -> void: # something about the heroes changed in the middle of a fight
	for m in team:
		var s := stats(m.h); m.hp = m.hp / m.max * s.hp; m.max = s.hp; m.st = s

func new_wave() -> void:
	take_find(false); meet = {}
	if lab and lab.at != "fight" or night and night.at != "fight": foes = []; return
	if forks():
		foes = []; focus = -1; meet = {k = "weg", t = FORK_FOR, ways = ways()}
		if quiet: choose(0)
		else: say({k = "meet", m = "weg"})
		return
	foes = []; focus = -1; fight = 0; guarded = false; windup = -1; next_move = 5.0; walk = 1.3; if wave == 0: embers = stage >= SPILL_AT and not aside()
	if aside(): embers = false
	var B := region()
	if lab: lab_foes(B)
	elif trek: trek_foes(B)
	elif night: night_foes()
	elif trial: trial_foes()
	elif stage % 10 == 0:
		foes.append(foe(B.boss, tune.boss * (tune.wrath if stage >= 20 else 1.0), 2.0, 2.0, true))
		if duel and duel.n >= 3: # from the third rank on he brings something of his own
			var f: Dictionary = foes[0]; f.elite = ["panzer", "raserei", "blut"][(duel.b + duel.n) % 3]
			if f.elite == "raserei": f.spd /= 2.2; f.atk *= 0.65
	elif crowd() == "horde": # many small ones at once
		for i in 9: var f := foe(B.foes[(i + stage) % 3], rng.randf_range(0.3, 0.42), 0.36, 1.9, false); f.size = 0.82; f.worth = 0.42; foes.append(f)
		foes.sort_custom(func(p, q): return int(far(p.id)) < int(far(q.id))); say({k = "crowd", n = "horde"})
	elif crowd() == "koloss": # a single one, as big as a guardian
		var ids: Array = B.foes.filter(func(q): return not far(q)); var f := foe(ids[-1], 4.0, 2.7, 3.4, false); f.size = 1.35 if "wyvern" in f.id else 2.0; f.worth = 4.4; foes.append(f); say({k = "crowd", n = "koloss"})
	elif crowd() == "paar": # two champions who belong together
		var K := traits(); var a := rng.randi() % K.size()
		for i in 2: var f := foe(B.foes[(i + stage / 5) % 3], 0.8, 0.9, 1.9, false); f.pair = true; crown(f, K[(a + i * (1 + rng.randi() % (K.size() - 1))) % K.size()]); foes.append(f)
		foes.sort_custom(func(p, q): return int(far(p.id)) < int(far(q.id))); say({k = "crowd", n = "paar"})
	else:
		var guest: String = BIOMES[stage / 10 + 1].foes[2 if stage % 2 else 0] if stage < 50 and stage % 10 > 3 and wave == 2 else "" # somebody from further down has come up
		for i in mini(3 + (stage + wave) % 3, 1 + stage): foes.append(foe(guest if guest and i == 1 else B.foes[(i * i + wave + stage) % 3], rng.randf_range(0.85, 1.15), 1.0, 1.9, false))
		foes.sort_custom(func(p, q): return int(far(p.id)) < int(far(q.id))) # bows and staffs stand behind
		var x := rng.randf()
		if stage >= 5 and x < 0.03 * (1 + 0.2 * camp[4]): # somebody with a full sack, in a hurry
			var g := foe("goblin_runner", 2.6, 0.0, 9.0, false); g.flee = FLEES; foes[-1] = g; say({k = "bearer"})
		elif stage >= 7 and x < 0.17: crown(foes[rng.randi() % foes.size()])
	for m in team: m.rose = m.rose and not lab and not trek; m.wall = maxf(m.wall, gain(m.h, "schild"))
	if stage >= FIND_AT and stage % 10 and not aside() and randf() < FIND_ODDS: find = {k = PLACES.keys().slice(0, -RARE.size()).pick_random(), n = stage} # the picture knows better which place it is
	say({k = "wave"})

## Once on each floor the player may tip a fire over the foes.
const SPILL_AT := 7
const SPILL := 1.2 # of what all of them together strike for
var embers := false
func spill() -> bool:
	if not embers or not meet.is_empty() or foes.all(func(f): return f.hp <= 0): return false
	embers = false; did("spill"); var by := 0.0; for m in team: if m.up: by += m.st.atk
	for i in foes.size(): if foes[i].hp > 0: foes[i].burn = 5.0; foes[i].burn_v = maxf(foes[i].burn_v, by * 0.05); hurt(i, by * SPILL, null, "feuer")
	return true

func place_rank(k: String) -> int:
	return PLACE_RANK.filter(func(n): return places.get(k, 0) >= n).size()
func lore() -> float:
	var n := 0; for k in places: n += place_rank(k)
	return n * LORE
func visit(k: String) -> bool: # true the first time
	if not PLACES.has(k) or places.has(k): return false
	places[k] = 0; return true
func take_find(by_hand: bool) -> void:
	if find.is_empty(): return
	var q := find; find = {}; var many := RARE_PAY if q.k in RARE else 1; var full := (1.0 if by_hand else 0.5) * many; var what: String = PLACES[q.k]; var r := place_rank(q.k); var v := 0.0
	if what == "stone" and record < STONES_AT: what = "gold"
	match what:
		"gold": v = foe_gold(q.n) * 7 * full; gold += v
		"xp": for h in 6: if known(h): learn(h, foe_xp(q.n) * 6 * full * (1.0 if h in party else yard_share()))
		"shards": v = maxi(1, roundi((2 + q.n / 25) * full)); shards += int(v)
		"stone": if by_hand or many > 1 or randf() < 0.5: find_stone(many if by_hand else 1)
		"favor": favor = maxf(favor, FAVOR * 0.5 * full)
	places[q.k] = places.get(q.k, 0) + 1; did("find"); say({k = "found", n = q.k, what = what, v = v, hand = by_hand, up = place_rank(q.k) > r})

## From here on the last wave of some floors is another kind of fight.
const CROWD_AT := 25
func crowd() -> String:
	if stage < CROWD_AT or wave != 2 or aside(): return ""
	return {2: "koloss", 3: "paar" if stage >= PAIR_AT else "", 4: "horde"}.get(stage % 5, "")

func foe(id: String, hp: float, atk: float, spd: float, boss: bool) -> Dictionary:
	var o := omen(); var v := foe_hp(stage) * hp * ({raserei = 0.8, gold = 1.25, blut = 1.0 if boss else 0.85, dunst = 0.8}.get(o, 1.0) as float); if o == "raserei": spd /= 1.35
	v *= 1 + risk("zaeh"); atk *= 1 + risk("wut"); spd /= 1 + risk("hast"); v *= 1 + sworn("zaeh"); atk *= 1 + sworn("wut"); if hard(): v *= 1 + HARD[0]; atk *= 1 + HARD[1]
	return {id = id, lore = rank(kind(id)), hp = v, max = v, atk = foe_atk(stage) * atk, spd = spd, cd = rng.randf_range(0.5, 1.0) * spd, boss = boss, burn = 0.0, burn_v = 0.0, tox = 0.0, tox_v = 0.0, froz = 0.0, slow = 0.0, shock = 0.0, open = 0.0, wrath = false, phase = 0, struck = 0, blows = 0, rose = false, elite = "", flee = 0.0, gone = false, worth = 1.0, ward = 0.0, ward_max = 0.0, ward_t = 0.0, stood = false, chain = -1, chain_v = 0.0, chain_max = 0.0, chain_t = 0.0}

func far(id: String) -> bool:
	return "archer" in id or "mage" in id
func habit(f: Dictionary) -> String:
	if f.boss or stage < HABIT_AT or f.flee > 0: return ""
	return "archer" if "archer" in f.id else ("mage" if "mage" in f.id else kind(f.id))

func crown(f: Dictionary, k := "") -> void: # makes a champion of a common foe
	f.elite = k if k else traits()[rng.randi() % traits().size()]; f.max *= 3.2; f.hp = f.max; f.atk *= 1.35
	if f.elite == "raserei": f.spd /= 2.2
	say({k = "champion", t = f.elite})
func aim(i: int) -> void: # again on the same one: let them choose for themselves
	focus = -1 if i == focus or i < 0 or i >= foes.size() or foes[i].hp <= 0 else i

func front() -> int:
	if focus >= 0 and focus < foes.size() and foes[focus].hp > 0: return focus
	for i in foes.size(): if foes[i].hp > 0: return i
	return -1
func alive() -> int:
	var n := 0
	for f in foes: if f.hp > 0: n += 1
	return n
func weakest() -> int:
	var b := -1; var v := 9.0
	for i in team.size(): if team[i].up and team[i].hp / team[i].max < v: v = team[i].hp / team[i].max; b = i
	return b
func in_need() -> bool:
	return team.any(func(m): return not m.up or m.hp < m.max * 0.5)
func marked(f: Dictionary) -> String: # the element that clings to a foe
	return "eis" if f.froz > 0 or f.slow > 0 else ("feuer" if f.burn > 0 else ("blitz" if f.shock > 0 else ("holz" if f.tox > 0 else "")))

# --- the fight ---------------------------------------------------------------------------------
func hurt(i: int, v: float, m, el: String, skill := false, sure := false, meets := true) -> void: # meets: may react with what is on the foe
	var f: Dictionary = foes[i]
	if f.hp <= 0: return
	var crit := false; var o := omen()
	if o == "haut" and m != null and not skill or o == "glut" and el == "feuer" or o == "frost" and el == "eis": v *= 0.5
	if o == "sturm" and m != null: v *= 0.85
	if o == "reihe" and not f.boss: v *= 1 / 1.3 if alive() > 2 else 1.3
	if m != null:
		if f.elite == "panzer" and not skill: v *= 0.4
		v *= (1 + 0.03 * f.lore) * ((1.5 if fights(2, 1) else 1.3) if bless > 0 else 1.0) * (1.2 if favor > 0 else 1.0) * rng.randf_range(0.92, 1.08)
		if f.has("rival") and f.open > 0: v *= 1.75 if skill else 1.4
		if f.boss: v *= lesson() * ((2.0 if skill else 1.5) if f.open > 0 else 1.0) # an interrupted guardian stands open
		if f.boss: v *= (1 + m.st.fx.boss) * (1.6 if legend(m.h, "giant") else 1.0)
		v *= 1 + m.st.fx.skill if skill else m.st.plain
		crit = sure or rng.randf() < m.st.crit
		if crit: v *= m.st.critd; hasten(m, gain(m.h, "takt")); if legend(m.h, "glutherz") and not f.gone: ignite(f, m)
		if f.burn > 0 and legend(m.h, "glutherz"): v *= 1.25
		if legend(m.h, "keil") and alive() > 2: v *= 1.35
		if legend(m.h, "rache"): v *= 1 + 0.15 * mini(3, foes.filter(func(q): return q.hp <= 0).size())
		if f.hp < f.max * 0.35: v *= 1 + gain(m.h, "henk")
		elif f.hp > f.max * 0.8: v *= 1 + gain(m.h, "jagd")
		if skill and meets:
			var on := marked(f)
			if on != "" and on != el:
				var key: Array = [on, el]; key.sort(); var r: Array = REACT.get("+".join(key), [])
				if r:
					count("react"); warm(1.6); say({k = "react", i = i, n = r[0], el = el}); crack(f, "react", 0.25)
					if on == "eis": f.froz = 0; f.slow = 0
					elif on == "feuer": f.burn = 0
					elif on == "blitz": f.shock = 0
					if m.st.set.glut > 2: for j in 3: m.sk[j] -= 1.0
					reacting = true
					for j in foes.size(): if j == i or r[2]: hurt(j, m.st.atk * r[1] * (1 + m.st.fx.react) * (1.5 if m.st.set.glut > 1 else 1.0) * (2.0 if o == "sturm" else 1.0) * (1 + relic(3)), null, el)
					reacting = false
	if f.wrath:
		if wrath("bone") and m != null and not skill: v *= 0.5
		elif wrath("pack") and alive() > 1: v *= 0.33
		elif wrath("stone") and f.open <= 0: v *= 0.67
	if f.elite != "hirte" and foes.any(func(q): return q.elite == "hirte" and q.hp > 0): v *= HERD
	if f.shock > 0: v *= 1.35 if fights(5, 1) else 1.2
	if (f.froz > 0 or f.slow > 0) and fights(4, 0): v *= 1.35
	if f.hp <= 0: return
	if f.ward > 0: # the bulwark takes it all, reactions tear it down three times as fast
		f.ward -= v * (WARD_REACT if reacting else 1.0); say({k = "ward", v = v, i = i}); if f.ward <= 0: unward(f)
		return
	if v >= f.hp and habit(f) == "zombie" and not f.rose and f.burn <= 0: # falls, and gets up once more
		f.rose = true; f.hp = f.max * 0.3; say({k = "hit", i = i, v = v, crit = crit, el = el, dead = false}); say({k = "risen", i = i}); return
	f.hp -= v; crack(f, "hurt", v / f.max / 0.16)
	if f.chain >= 0 and m != null:
		f.chain_v -= v
		if f.chain_v <= 0: unbind(f, true)
	if f.elite == "spiegel" and skill and m != null and m.up: say({k = "mirror", i = i, h = m.h}); wound(m, m.max * 0.08, -1)
	say({k = "hit", i = i, v = v, crit = crit, el = el, dead = f.hp <= 0})
	if crit and m.st.set.nacht > 2:
		var to := i
		for j in foes.size(): if j != i and foes[j].hp > 0: to = j; break
		hurt(to, v * 0.5, null, el)
	if m != null and legend(m.h, "leech"): mend(m, v * 0.06, false)
	if m != null and gain(m.h, "saug"): mend(m, v * gain(m.h, "saug"), false)
	if f.hp <= 0 and not f.gone: slain(f, m)

func hasten(m: Dictionary, k: float) -> void: # all skills come sooner by a part of their time
	if k > 0: for j in 3: m.sk[j] -= SKILLS[m.h][j][2] * k

const EARLY := [16, 26, 36, 46, 58, 70, 84, 98] # with these foes the first party finds what it still lacks
func slain(f: Dictionary, m) -> void:
	f.gone = true; unbind(f, false)
	if f.has("rival"): rival_dead()
	if f.elite == "teilung":
		for i in 2: var q := foe(f.id, 0.55, 0.6, 1.7, false); q.size = 0.85; q.worth = 0.3; q.rose = true; foes.append(q)
		say({k = "adds"})
	if omen() == "blut": for q in foes: if q.hp > 0 and not q.boss: q.atk *= 1.15; say({k = "oath", i = foes.find(q)})
	if f.has("pair"): for q in foes: if q.hp > 0 and q.has("pair"): q.atk *= 1.5; q.spd /= 1.25; say({k = "rage", i = foes.find(q)})
	if f.burn > 0 and fights(1, 0): # a burning foe goes off, everywhere they fight
		say({k = "boom", i = foes.find(f)}); var by: float = team.filter(func(q): return q.h == 1)[0].st.atk
		for i in foes.size(): if foes[i].hp > 0: foes[i].burn = 5.0; foes[i].burn_v = maxf(foes[i].burn_v, f.burn_v); hurt(i, by * 4.0, null, "feuer")
	if duel or lab or night or trial: # the hall pays with its relics, the labyrinth after each room, the night when they go home, the trial by the week
		count("kill"); if m != null: hasten(m, gain(m.h, "eile"))
		return
	count("kill"); did("beast_" + kind(f.id)); var x := foe_xp(stage) * (14 if f.boss else 1) * (0.5 if trek else 1.0); var g := foe_gold(stage) * (16 if f.boss else 1) * (2 if omen() == "gold" else 1) * (1 - sworn("arm")); var bonus := 0.0; var luck := 1.0; if known_way(): x *= 3; g *= 3
	x *= f.worth * (1 + prize("xp")) * (1 + lore()); g *= f.worth * (1 + prize("gold")) * (1 + lore())
	for q in team:
		bonus += aff(q.h, "gold"); if legend(q.h, "greed"): luck = 2.0
	g *= 1 + bonus; if trek: g *= map_loot(trek.m)
	gold += g; rate += g / 60.0
	for h in 6: if known(h): learn(h, x * (1.0 if h in party else yard_share()) * (1 + aff(h, "xp")))
	if m != null and legend(m.h, "swift"): for j in 3: m.sk[j] -= 1.5
	if m != null: hasten(m, gain(m.h, "eile"))
	if not f.boss and rng.randf() < 0.025 * (1 + prize("stone")): find_stone()
	if not f.boss and foes[0].boss and foes[0].hp > 0 and alive() == 1 and leads_pack(): # his pack is gone
		foes[0].open = 5.0; say({k = "alone"})
	if habit(f) == "antlion":
		say({k = "burst", i = foes.find(f)}); for q in team: if q.up: wound(q, f.atk * 0.8, -1); break
	if f.elite == "glut": for q in team: wound(q, f.atk * 1.6, -1)
	if f.elite != "":
		count("elite"); gold += foe_gold(stage) * 4; shards += 1 + stage / 25; drop(2.0); if rng.randf() < 0.5: find_stone()
		if rng.randf() < 0.12: find_rune()
		if not trek and record >= MAP_AT and rng.randf() < 0.05: find_map((stage - 58) / 4)
		for h in 6: if known(h): learn(h, foe_xp(stage) * 2.5 * (1.0 if h in party else yard_share()))
	if f.worth > 2: shards += 1 + stage / 20; drop(1.6)
	if f.flee > 0: count("bearer"); gold += foe_gold(stage) * 25; shards += 4 + stage / 12; drop(4.0); find_stone(2)
	if f.boss:
		count("boss"); shards += 3 + stage / 10
		for j in 2 + int(rng.randf() < 0.5): drop(2.5)
		find_stone(2); if rng.randf() < 0.5: find_rune()
		if record >= LAB_AT and keys < KEYS_MAX and rng.randf() < 0.5: keys += 1; say({k = "key"})
		if not trek and record >= MAP_AT and rng.randf() < 0.6: find_map((stage - 58) / 4)
	elif runs == 0 and done("kill") in [1, 5]: # nobody starts with empty hands for long: a blade, then something to wear
		var it := make(1.0); while it.s != (0 if done("kill") == 1 else 1) or it.r != 1: it = make(1.0)
		say({k = "loot", it = it}); take(it)
	elif runs == 0 and done("kill") in EARLY: # and nobody goes without for long
		var gap := []; for s in 3: for h in party: if gap.is_empty() and known(h) and worn[h][s] == null: gap = [h, s]
		if gap:
			var it := make(1.0); while it.s != gap[1] or it.s < 2 and it.h != gap[0] or it.r > 2: it = make(1.0)
			say({k = "loot", it = it}); take(it)
	elif rng.randf() < 0.045 * minf(f.worth, 1) * luck * (1 + 0.1 * boon("fund")) * (1 + prize("loot")): drop(1.0)

func learn(h: int, x: float) -> void:
	xp[h] += x
	while xp[h] >= xp_need(lvl[h]):
		if opts.spread: spread.call_deferred(h)
		xp[h] -= xp_need(lvl[h]); lvl[h] += 1; say({k = "level", h = h}); refresh()
		for j in 3: if lvl[h] > [1, 6, 15][j] and (lvl[h] - [1, 6, 15][j]) % 12 == 0 and skill_rank(h, j) < 15 and h in party: say({k = "rank", h = h, j = j})

func mend(m: Dictionary, v: float, show := true) -> void:
	if not m.up: return
	if wrath("curse"): v *= 0.5
	if omen() == "dunst": v *= 0.65
	v *= 1 - risk("fluch")
	v *= 1 + m.st.fx.heal; m.hp = minf(m.max, m.hp + v)
	if show: count("heal"); say({k = "heal", h = m.h, v = v})

func wound(m: Dictionary, v: float, from: int) -> void:
	if not m.up: return
	v *= (1 - m.st.dr) * (0.5 if m.wall > 0 else 1.0); m.hp -= v
	say({k = "hurt", h = m.h, v = v})
	if legend(m.h, "thorns") and from >= 0: hurt(from, v * 0.8, null, "stahl")
	if gain(m.h, "dorn") and from >= 0: hurt(from, v * gain(m.h, "dorn"), null, "stahl")
	if not guarded and m.hp > 0 and m.hp < m.max * 0.3 and team.any(func(q): return q.up and q.st.set.eid > 2):
		guarded = true; for q in team: if q.up: q.wall = maxf(q.wall, 4.0); say({k = "guard", h = q.h})
	if m.hp <= 0:
		if gain(m.h, "auf") and not m.rose: m.rose = true; m.hp = m.max * gain(m.h, "auf"); say({k = "rise", h = m.h}); return
		if legend(m.h, "phoenix") and not m.rose: m.rose = true; m.hp = m.max * 0.5; say({k = "rise", h = m.h}); return
		m.hp = 0; m.up = false; say({k = "fall", h = m.h})

## Whether a skill may be used now under its order.
func may(o: int, target: Dictionary) -> bool:
	match o:
		0: return true
		1: return alive() >= 3
		2: return in_need()
		3: return target.boss
		4: return marked(target) != ""
		5: return target.hp < target.max * 0.35
		8: return not foes[0].boss or foes[0].open > 0 or not breaker()
		7: return windup >= 0 if foes[0].boss else in_need() or alive() >= 3
	return false

func breaker() -> bool: # whether somebody could interrupt a guardian at all
	return team.any(func(m): return m.up and m.h == 4 and orders[4][0] != 6)

## --- the bond of two heroes ---
var bond: Array = [] # the chosen two
var accord := 0.0 # how full it is
var ready_for := 0.0
func bonded() -> Array: # the two who strike together now: the chosen ones, or the first two
	if record < Pact.AT or party.size() < 2: return []
	var L: Array = bond if bond.size() == 2 and bond[0] in party and bond[1] in party else party.slice(0, 2)
	L = L.duplicate(); L.sort(); return L
func warm(v: float) -> void:
	if record >= Pact.AT and accord < Pact.FULL: accord = minf(Pact.FULL, accord + v); ready_for = 0.0
func unite(touched: bool) -> bool:
	var L := bonded(); if L.is_empty() or accord < Pact.FULL or front() < 0 or walk > 0: return false
	var two: Array = team.filter(func(q): return q.h in L and q.up); if two.size() < 2: return false
	var k := Pact.key(L[0], L[1]); var P: Dictionary = Pact.PAIRS[k][1]; var a: float = (two[0].st.atk + two[1].st.atk) / 2 * (Pact.TOUCH if touched else 1.0); accord = 0.0; count("bond"); say({k = "bond", a = L[0], b = L[1], touched = touched})
	var by := func(i: int) -> Dictionary: return two[i % 2]
	if P.has("all"): for i in foes.size(): hurt(i, a * P.all, by.call(i), HEROES[by.call(i).h].el, true)
	if P.has("one"): var f := front(); hurt(f, a * P.one, two[0], HEROES[two[0].h].el, true, true)
	if P.has("many"):
		for q in P.many:
			var up: Array = range(foes.size()).filter(func(i): return foes[i].hp > 0); if up.is_empty(): break
			hurt(up[q % up.size()], a * P.hit, by.call(q), HEROES[by.call(q).h].el, true)
	for t in foes:
		if t.hp <= 0: continue
		if P.has("burn"): t.burn = maxf(t.burn, P.burn); t.burn_v = maxf(t.burn_v, a * 0.3)
		if P.has("slow"): t.slow = maxf(t.slow, P.slow)
		if P.has("shock"): t.shock = maxf(t.shock, P.shock)
		if P.has("freeze"): chill(t, P.freeze)
	for q in team:
		if P.has("heal"): mend(q, q.max * P.heal)
		if P.has("wall"): q.wall = maxf(q.wall, P.wall)
	if P.has("haste"): haste = maxf(haste, P.haste)
	return true

## What a skill leaves on a foe for whoever strikes next, its own and what the runes in it add. Steel and light leave nothing.
func leaves(h: int, j: int) -> Array:
	var L: Array = {1: ["feuer", "", "feuer"], 3: ["", "holz", ""], 4: ["eis", "", "eis"], 5: ["blitz", "", "blitz"]}.get(h, ["", "", ""]).slice(j, j + 1).filter(func(e): return e != "")
	var R := rune_of(h, j); for q in [["glut", "feuer"], ["frost", "eis"], ["sturm", "blitz"], ["gift", "holz"]]: if R.has(q[0]) and not q[1] in L: L.append(q[1])
	return L
func strikes(h: int, j: int) -> bool:
	return not SKILLS[h][j][3] in ["wall", "heal", "bless", "haste", "revive"]
## The reactions this skill can have with the party as it stands: [pair of elements, the other element, who does it].
func partners(h: int, j: int) -> Array:
	var o := {}; var mine := leaves(h, j)
	for q in party: for k in 3:
		if not unlocked(q, k) or q == h and k == j: continue
		var P: Array = []
		if strikes(h, j): for e in leaves(q, k): P.append([e, HEROES[h].el, e]) # theirs lies there, this one strikes
		if strikes(q, k): for e in mine: P.append([e, HEROES[q].el, HEROES[q].el]) # this one lies there, they strike
		for p in P:
			var key: Array = [p[0], p[1]]; key.sort(); var n: String = "+".join(key)
			if REACT.has(n):
				if not o.has(n): o[n] = [n, p[2], []]
				if not q in o[n][2]: o[n][2].append(q)
	return o.values()

func cast(m: Dictionary, j: int) -> void:
	var R: Dictionary = m.st.rune[j]; var f := front(); act(m, j)
	if gain(m.h, "gabe"): for q in team: mend(q, q.max * 0.03, false)
	if R.is_empty() or f < 0: return
	var t: Dictionary = foes[f]; say({k = "rune", h = m.h, i = f, n = R.keys()})
	if R.has("gabel"): for i in foes.size(): if i != f and foes[i].hp > 0: hurt(i, m.st.atk * R.gabel, m, HEROES[m.h].el, true)
	if R.has("blut"): mend(m, m.max * R.blut)
	if R.has("wall"): m.wall = maxf(m.wall, R.wall * 10)
	if t.hp > 0: # the marks come after the blow, for whoever strikes next
		if R.has("glut"): t.burn = maxf(t.burn, 5.0); t.burn_v = maxf(t.burn_v, m.st.atk * R.glut)
		if R.has("frost"): t.slow = maxf(t.slow, R.frost * 10)
		if R.has("sturm"): t.shock = maxf(t.shock, R.sturm * 10)
		if R.has("gift"): t.tox = maxf(t.tox, 5.0); t.tox_v = maxf(t.tox_v, m.st.atk * R.gift)

func act(m: Dictionary, j: int) -> void:
	var K: Array = SKILLS[m.h][j]; var f := front(); var pw := skill_power(m.h, j) * (1 + relic(6)); var a: float = m.st.atk * K[4] * pw; var el: String = HEROES[m.h].el; var T := gain(m.h, "own"); var M: int = m.st.mas
	if m.st.set.stille > 2: m.calm = true
	var R: Dictionary = m.st.rune[j]; pw *= 1 + R.get("wucht", 0.0); a *= (1 + R.get("wucht", 0.0)) * (1 + R.get("bresche", 0.0) * float(f >= 0 and foes[f].boss))
	m.sk[j] = K[2] * m.st.cdr * (1 - R.get("hast", 0.0)); count("skill"); warm(2.4); say({k = "skill", h = m.h, j = j, i = f})
	if legend(m.h, "knochen"): for q in team: if q.up: q.wall = maxf(q.wall, 1.2)
	if legend(m.h, "quell") and m.hp < m.max: var got: float = minf(m.max - m.hp, m.max * 0.08); m.hp += got; say({k = "heal", h = m.h, v = got})
	if legend(m.h, "schweigen"):
		m.quiet = m.get("quiet", 0) + 1
		if m.quiet % 4 == 0: hasten(m, 0.5); m.sk[j] = K[2] * m.st.cdr; for q in foes: if q.hp > 0: chill(q, 1.2)
	var heir := legend(m.h, HEIR[m.h]) and j == (1 if m.h == 4 else 0)
	if heir and m.h == 1: m.shots = m.get("shots", 0) + 1; heir = m.shots % 2 == 0; a *= 3.0 if heir else 1.0
	if heir: say({k = "heir", h = m.h, i = f})
	match K[3]:
		"one":
			var t: Dictionary = foes[f]
			if heir:
				var n := 0
				for i in foes.size(): if i != f and foes[i].hp > 0 and n < 2: n += 1; hurt(i, a * (2.5 if foes[i].froz > 0 else 1.0), m, el, true)
				if n == 0: a *= 1.6
			if m.h == 0 and t.hp < t.max * 0.35: a *= 2
			if m.h == 1 and t.burn > 0: a *= 2.5
			if m.h == 4 and t.froz > 0: a *= 1.25 if M == 1 else 2.5
			if m.h == 4 and M == 1:
				for i in foes.size(): if i != f and foes[i].froz > 0: hurt(i, m.st.atk * K[4] * pw * 1.25, m, el, true)
			hurt(f, a, m, el, true)
			if m.h == 0 and M == 1 and t.hp <= 0: m.sk[j] = 0.0
		"aim": hurt(f, a * (1.7 if M == 1 and foes[f].boss else 1.0), m, el, true, true)
		"wide":
			var n := 0
			for i in foes.size(): if foes[i].hp > 0 and (n < K[5] or heir): hurt(i, a, m, el, true); n += 1
			if heir: for i in foes.size(): if foes[i].hp > 0: hurt(i, a * 0.6, m, el, true)
		"all", "freeze":
			if m.h == 1 and j == 0 and M == 1 and foes[0].boss: a *= 3
			for i in foes.size():
				hurt(i, a, m, el, true); var t: Dictionary = foes[i]
				if m.h == 1: ignite(t, m)
				elif K[3] == "freeze": chill(t, 1.6 + 0.3 * T + float(M == 0))
				else: t.slow = 5.0
			if K[3] == "freeze" and M == 1: m.sk[1] = 0.0; m.cd = minf(m.cd, 0.4) # while they still stand frozen
		"many":
			if heir and m.h == 5: haste = maxf(haste, 3.0)
			for q in (12 if m.h == 5 and j == 2 and M == 0 else (9 if heir and m.h == 3 else (7 if heir and m.h == 5 else int(K[5])))):
				var up: Array = range(foes.size()).filter(func(i): return foes[i].hp > 0)
				if up.is_empty(): break
				var i: int = up[q % up.size()]; hurt(i, a, m, el, true, false, q < up.size()); if m.h == 5: foes[i].shock = 5.0
		"poison": 
			hurt(f, a, m, el, true)
			for i in foes.size(): if i == f or M == 0: foes[i].tox = 8.0; foes[i].tox_v = m.st.atk * 0.35 * pw
		"wall": 
			m.wall = K[4] * pw + 0.6 * T; if M == 0: mend(m, m.max * 0.25)
		"bless": bless = K[5] * pw
		"haste": haste = K[5] * pw
		"heal":
			var w := weakest()
			if heir and f >= 0: hurt(f, m.st.atk * 2.5 * pw, m, el, true)
			if w >= 0:
				mend(team[w], a * (1 + 0.12 * T))
				if M == 0: for q in team.size(): if q != w: mend(team[q], a * (1 + 0.12 * T) / 3)
		"revive":
			for q in team:
				if not q.up: q.up = true; q.hp = q.max * 0.4; say({k = "rise", h = q.h}); return
			for q in team: mend(q, a * (1 + 0.12 * T))

func ignite(t: Dictionary, m: Dictionary) -> void:
	t.burn = 5.0; t.burn_v = maxf(t.burn_v, m.st.atk * 0.22 * (1 + 0.2 * gain(1, "own")) * (2.0 if m.h == 1 and legend(1, "komet") else 1.0))

func chill(t: Dictionary, s: float) -> void:
	if omen() == "frost": s *= 0.5
	if t.boss:
		if windup >= 0: windup = -1; next_move = 6.0; t.open = 5.0; count("brk"); say({k = "break"})
		t.slow = 3.0; s *= 0.35
	t.froz = maxf(t.froz, s); crack(t, "eis", 0.4)

func tick() -> void:
	if retry > 0 and not opts.push:
		retry -= TICK
		if retry <= 0: opts.push = true
		elif opts.treks and retry < 86 and not map_lost and not meet and not aside(): go_on() # maps while the way down is blocked
	rate *= 1 - TICK / 60.0
	if meet:
		meet.t -= TICK; if meet.t <= 0: choose(0)
		return
	if tally.has("fight") and not aside(): tally.fight += TICK
	if lab and lab.at != "fight": # a door, a blade or an altar waits
		lab.t -= TICK; if lab.t <= 0: lab_idle()
		return
	if night and night.at != "fight": # nobody answers: they go home with what they have
		night.t -= TICK; if night.t <= 0: go_home()
		return
	favor = maxf(0, favor - TICK)
	if walk > 0: walk -= TICK; return
	fight += TICK; bless -= TICK; haste -= TICK
	if accord >= Pact.FULL and front() >= 0: # nobody touches it: it waits for a good moment, then goes off by itself
		ready_for += TICK; if ready_for >= Pact.WAIT or ready_for > 1.5 and foes[0].boss and foes[0].open > 0: unite(false)
	for i in foes.size():
		var f: Dictionary = foes[i]
		if f.hp <= 0: continue
		f.slow -= TICK; f.shock -= TICK; f.open -= TICK
		if f.burn > 0: f.burn -= TICK; f.hp -= f.burn_v * TICK * float(f.ward <= 0)
		if f.tox > 0: f.tox -= TICK; f.hp -= f.tox_v * TICK * float(f.ward <= 0)
		if f.flee > 0:
			f.flee -= TICK
			if f.flee <= 0 and f.hp > 0: f.hp = 0.0; f.gone = true; say({k = "flee", i = i})
			if f.gone: continue
		if f.has("rival") and f.hp > 0:
			f.rival -= TICK
			if f.rival <= 0: rival_gone(f); say({k = "flee", i = i}); continue
		if f.hp <= 0: say({k = "hit", i = i, v = 0.0, crit = false, el = "feuer", dead = true}); slain(f, null); continue
		if f.froz > 0: f.froz -= TICK; continue
		if f.has("rival") and signature(f): continue
		f.cd -= TICK * (0.6 if f.slow > 0 else 1.0)
		if f.cd <= 0: f.cd += f.spd; strike(i)
	if front() >= 0 and foes[0].boss and foes[0].hp > 0: guardian()
	var cold := wrath("cold")
	for m in team:
		if not m.up: continue
		m.wall -= TICK; if gain(m.h, "quell"): m.hp = minf(m.max, m.hp + m.max * gain(m.h, "quell") * TICK)
		if m.froz > 0: m.froz -= TICK; continue
		for j in 3: m.sk[j] -= TICK * (0.75 if cold else 1.0)
		m.cd -= TICK * (1.35 if haste > 0 else 1.0)
		var f := front()
		if f < 0: break
		if m.cd > 0: continue
		m.cd += m.st.spd; var used := false
		for j in [2, 1, 0]:
			if m.sk[j] <= 0 and unlocked(m.h, j) and may(orders[m.h][j], foes[f]):
				if SKILLS[m.h][j][3] == "heal" and team[weakest()].hp > team[weakest()].max * 0.92: continue
				cast(m, j); used = true
				var again: float = m.st.rune[j].get("hall", 0.0) + (0.2 if legend(m.h, "echo") else 0.0) + gain(m.h, "hall")
				if again > 0 and rng.randf() < again and front() >= 0: cast(m, j)
				break
		if not used:
			say({k = "atk", h = m.h, i = f}); hurt(f, m.st.atk * (2.5 if m.calm else 1.0), m, HEROES[m.h].el); m.calm = false
			if legend(m.h, "swift"): for j in 3: m.sk[j] -= 0.3
			if legend(m.h, "chill") and rng.randf() < 0.08: chill(foes[f], 1.2)
			if foes[f].hp > 0:
				if gain(m.h, "reif") and rng.randf() < gain(m.h, "reif"): chill(foes[f], 1.2)
				if gain(m.h, "m_feuer") and rng.randf() < gain(m.h, "m_feuer"): ignite(foes[f], m)
				if gain(m.h, "m_blitz") and rng.randf() < gain(m.h, "m_blitz"): foes[f].shock = maxf(foes[f].shock, 4.0)
				if gain(m.h, "m_holz") and rng.randf() < gain(m.h, "m_holz"): foes[f].tox = 6.0; foes[f].tox_v = maxf(foes[f].tox_v, m.st.atk * 0.3)
	if front() < 0: cleared()
	elif not team.any(func(m): return m.up): wiped()

func unlocked(h: int, j: int) -> bool:
	return lvl[h] >= [1, 6, 15][j]

func pick_target() -> int:
	var up: Array = range(team.size()).filter(func(i): return team[i].up)
	if up.is_empty(): return -1
	for i in up: if team[i].wall > 0: return i
	return up[0] if rng.randf() < 0.72 else up[rng.randi() % up.size()]

func strike(i: int) -> void:
	var t := pick_target()
	if t < 0 or foes[i].flee > 0: return
	var own := habit(foes[i]); var hard := 1.0; foes[i].blows += 1
	if own == "mage" and foes[i].blows % 2 == 0: # looks after the others
		var low := -1; for j in foes.size(): if foes[j].hp > 0 and foes[j].hp < foes[j].max * 0.85 and (low < 0 or foes[j].hp / foes[j].max < foes[low].hp / foes[low].max): low = j
		if low >= 0: foes[low].hp = minf(foes[low].max, foes[low].hp + foes[i].max * 0.18); say({k = "care", i = i, j = low}); return
	if own == "archer" and team[t].wall <= 0: # shoots over the first one
		var back: Array = range(1, team.size()).filter(func(q): return team[q].up)
		if back and rng.randf() < 0.75: t = back[rng.randi() % back.size()]
	if own == "goblin": hard += 0.1 * mini(4, foes.filter(func(q): return q.hp > 0 and habit(q) == "goblin").size() - 1)
	if own == "wyvern" and foes[i].blows % 3 == 0:
		say({k = "sweep", i = i}); for q in team: wound(q, foes[i].atk * 0.5, i)
		return
	if foes[i].elite == "zeit":
		for j in 3: if team[t].sk[j] > 0 and team[t].sk[j] < 30: team[t].sk[j] += 1.0
		say({k = "stolen", i = i, h = team[t].h})
	if foes[i].elite == "blut": foes[i].hp = minf(foes[i].max, foes[i].hp + foes[i].max * (0.01 if foes[i].boss else 0.05))
	var rage := 1 + maxf(0, fight - 45) * 0.04 # nobody can hold out for ever
	say({k = "foe", i = i, h = team[t].h}); wound(team[t], foes[i].atk * hard * rage * (1.6 if foes.any(func(q): return q.hp > 0 and q.elite == "ruf" and q != foes[i]) else 1.0) * rng.randf_range(0.85, 1.15), i)

func wrath(k: String) -> bool: # does the guardian of this fight rage in this way?
	return foes.size() > 0 and foes[0].wrath and foes[0].hp > 0 and WRATHS[wrath_no()][2] == k

func move_no() -> int: # with which blow the guardian of this fight strikes next
	if trek and trek.lord >= 0 and foes: var L: Array = Trek.LORDS[trek.lord].moves; return L[int(foes[0].get("struck", 0)) % L.size()]
	if lab and lab.get("room", "") == "boss" and foes: var L: Array = BUILDER[lab.step / 3][0]; return L[int(foes[0].get("struck", 0)) % L.size()]
	if stage >= CHAIN_AT and not lab and foes and int(foes[0].get("struck", 0)) % 3 == 1: return MOVES.size() - 1
	if stage > 70 and foes and int(foes[0].get("struck", 0)) % 2 == 1: return (biome() + 3) % BIOMES.size() # those who came back have learned from another
	return biome()
func leads_pack() -> bool:
	return MOVES[move_no()][1] == "adds" or wrath("pack")
func wrath_no() -> int:
	if trek and trek.lord >= 0 and foes: return Trek.LORDS[trek.lord].rage[clampi(int(foes[0].get("phase", 1)) - 1, 0, 1)]
	return biome()

## The last stand: at a fifth of his life he raises a bulwark. Break it in time and he stands open, or the blow of his life follows.
const WARD_AT := 40
const WARD_FOR := 9.0
const WARD_REACT := 3.0
const WARD_TAP := 0.04 # what a touch of the player breaks off
var reacting := false
var taps := 0
func ward_up(b: Dictionary) -> void:
	b.stood = true; b.ward_max = b.max * 0.12; b.ward = b.ward_max; b.ward_t = WARD_FOR; b.froz = 0.0; b.open = 0.0; windup = -1; taps = 0; say({k = "bulwark"})
func unward(b: Dictionary) -> void:
	b.ward = 0.0; b.open = 5.0; next_move = 6.0; count("ward"); say({k = "unward"})
func tap_ward() -> bool: # ten touches help, more do not
	if foes.is_empty() or foes[0].ward <= 0 or taps >= 10: return false
	taps += 1; var b: Dictionary = foes[0]; b.ward -= b.ward_max * WARD_TAP; if b.ward <= 0: unward(b)
	return true

## Soul chains, from floor CHAIN_AT on: he binds one of them and feeds on them until the party, or the player, breaks the chain.
const CHAIN_AT := 101
const CHAIN_FOR := 6.0
const CHAIN_TAP := 0.12
func bind_soul(b: Dictionary) -> void:
	var L := range(team.size()).filter(func(i): return team[i].up); if L.is_empty(): return
	b.chain = L[rng.randi() % L.size()]; b.chain_max = b.max * 0.06; b.chain_v = b.chain_max; b.chain_t = CHAIN_FOR; taps = 0; team[b.chain].froz = CHAIN_FOR; say({k = "chain", h = team[b.chain].h})
func unbind(b: Dictionary, broken: bool) -> void:
	if b.chain < 0: return
	var m: Dictionary = team[b.chain]; b.chain = -1; m.froz = 0.0; if broken: b.open = maxf(b.open, 3.0); count("brk")
	say({k = "unchain", h = m.h, broken = broken})
func tap_chain() -> bool: # five touches help, more do not
	if foes.is_empty() or foes[0].chain < 0 or taps >= 5: return false
	taps += 1; var b: Dictionary = foes[0]; b.chain_v -= b.chain_max * CHAIN_TAP; if b.chain_v <= 0: unbind(b, true)
	return true
func feed(b: Dictionary) -> void: # once a second
	var m: Dictionary = team[b.chain]; var was := ceili(b.chain_t); b.chain_t -= TICK
	if m.up and ceili(b.chain_t) < was: wound(m, m.max * 0.07, -1); b.hp = minf(b.max, b.hp + b.max * 0.006)
	if not m.up or b.chain_t <= 0: unbind(b, false)

func guardian() -> void:
	var b: Dictionary = foes[0]
	if b.chain >= 0: feed(b); return
	if b.ward > 0:
		b.ward_t -= TICK; if b.ward_t > 0: return
		b.ward = 0.0; next_move = 5.0; say({k = "doom"}); for m in team: wound(m, b.atk * 3.2 * (1 + maxf(0, fight - 45) * 0.04), 0)
		return
	if stage >= WARD_AT and not b.stood and not lab and not trek and b.hp < b.max * 0.2: ward_up(b); return
	var turns: bool = trek and trek.lord >= 0 and b.phase < 2 and b.hp < b.max * [0.66, 0.33][b.phase]
	if turns or not b.wrath and stage >= 20 and b.hp < b.max * 0.5 and not (trek and trek.lord >= 0): # the second half of the fight is another one
		b.wrath = true; b.phase += 1; b.froz = 0.0; windup = -1; next_move = 0.6 if wrath("pack") else 3.0; say({k = "wrath"})
		if wrath("fast"): b.spd /= 1.33
	if b.froz > 0: return
	if windup < 0:
		next_move -= TICK
		if next_move <= 0: windup = 1.8; say({k = "windup"})
		return
	windup -= TICK
	if windup > 0: return
	windup = -1; next_move = 4.6 if wrath("often") else 7.0; var mv := move_no(); var M: Array = MOVES[mv]; b.struck += 1; say({k = "move", n = M[0], m = M[1], b = mv}); var rage := 1 + maxf(0, fight - 45) * 0.04
	match M[1]:
		"slam": var t := pick_target(); if t >= 0: wound(team[t], b.atk * 5.6 * rage, 0)
		"breath": for m in team: wound(m, b.atk * (1.5 if not team.any(func(q): return q.wall > 0) else 0.75) * rage, 0)
		"adds":
			if alive() < 5:
				for i in 2: foes.append(foe(region().foes[i], 1.0, 1.0, 1.9, false))
				say({k = "adds"})
		"freeze":
			for m in team: wound(m, b.atk * 1.5 * rage, 0)
			var t := rng.randi() % team.size(); team[t].froz = 3.0; say({k = "froz", h = team[t].h})
		"drain": # what he takes from the party makes him whole again: interrupt him
			for m in team: wound(m, b.atk * 0.95 * rage, 0)
			b.hp = minf(b.max, b.hp + b.max * 0.10); say({k = "hit", i = 0, v = 0.0, crit = false, el = "holz", dead = false})
		"bury": # comes down on those at the back
			for i in team.size(): if i > 0 or team.size() == 1: wound(team[i], b.atk * 1.8 * rage, 0)
			var t := team.size() - 1; team[t].froz = 2.0; say({k = "froz", h = team[t].h})
		"chain": bind_soul(b)

# --- the hall of the guardians -----------------------------------------------------------------
func relic(b: int) -> float:
	return relics[b] * RELICS[b][2]
func beaten(b: int) -> bool:
	return record > 10 * (b + 1)
func duel_floor(b: int, n: int) -> int:
	return 10 * (b + 1 + n)
func seals_left() -> int:
	var d := today(); if d > seals.day: seals = {day = d, n = mini(SEALS * 2, int(seals.n) + SEALS)}
	return seals.n
func challenge(b: int) -> bool:
	if aside() or record < HALL_AT or not beaten(b) or seals_left() < 1: return false
	duel = {b = b, n = int(relics[b]) + 1, back = stage}; stage = duel_floor(b, duel.n); begin(); return true
func leave_hall(won: bool) -> void: # only a win costs a seal
	if not duel: return
	var b: int = duel.b; stage = duel.back; duel = {}
	if won: relics[b] += 1; seals.n = maxi(0, seals_left() - 1); shards += 6 + 2 * relics[b]; did("duel")
	begin(); if won: save()

# --- the labyrinth -----------------------------------------------------------------------------
func lab_floor(n: int) -> int:
	return 28 + 17 * (n - 1)
func lab_why(n: int) -> String: # why this one is closed, "" = open
	if record < LAB_AT or n > maze + 1: return "Besiegt erst das vorige Labyrinth."
	if best < lab_floor(n) - 2: return Db.t("Offen ab Ebene %d") % (lab_floor(n) - 2)
	return "" if keys > 0 else "Ihr braucht einen Schlüssel. Wächter tragen sie bei sich."
func enter(n: int) -> bool:
	if aside() or lab_why(n) != "": return false
	lab = {n = n, step = 0, back = stage, at = "door", doors = [], t = 20.0, gift = {}, hits = 0}; stage = lab_floor(n); begin(); offer(); return true
func lab_boss(k := -1) -> bool:
	return (lab.step if k < 0 else k) % 3 == 2
func offer() -> void: # what lies behind the next doors
	foes = []; focus = -1; windup = -1; lab.at = "door"; lab.t = 20.0
	if lab_boss(): lab.doors = ["boss"]
	else:
		var D: Array = ["kampf", "elite", "falle", "altar", "rast", "truhe", "esse"] + (["fluch"] if lab.n > 1 and lab.get("pact", 0) < 2 else []); lab.doors = []
		for i in 3: var x: String = D[rng.randi() % D.size()]; D.erase(x); lab.doors.append(x)
		if lab.doors[0] == "fluch": lab.doors.reverse() # nobody swears by accident
	say({k = "lab"})
func pick_door(i: int) -> void:
	if not lab or lab.at != "door" or i >= lab.doors.size(): return
	var d: String = lab.doors[i]; lab.room = d; say({k = "room", n = d})
	match d:
		"falle": lab.at = "blade"; lab.t = 6.0; lab.hits = 0; lab.blade = 0
		"altar":
			var D: Array = BLESS.keys(); lab.at = "altar"; lab.t = 20.0; lab.doors = []
			for j in 3: lab.doors.append(str(D.pop_at(rng.randi() % D.size())))
		"fluch": lab.pact = lab.get("pact", 0) + 1; say({k = "pact", n = lab.pact}); next_room()
		"esse":
			var it = oldest()
			if it == null: find_stone(3); say({k = "embers", n = ""})
			else: it.il = best; title(it); refresh(); say({k = "embers", n = it.n, il = it.il, it = it})
			next_room()
		"rast":
			for m in team: m.up = true; m.hp = minf(m.max, m.hp + m.max * 0.4); say({k = "heal", h = m.h, v = m.max * 0.4})
			next_room()
		_: lab.at = "fight"; new_wave()
func take_gift_of(i: int) -> void: # at an altar
	if not lab or lab.at != "altar" or i >= lab.doors.size(): return
	var k: String = lab.doors[i]; lab.gift[k] = lab.gift.get(k, 0.0) + BLESS[k][2]; refresh(); say({k = "blessed", n = k}); next_room()
func blade(ok: bool) -> void: # one of three in the corridor
	if not lab or lab.at != "blade": return
	lab.blade += 1; lab.t = 6.0; say({k = "blade", ok = ok})
	if ok: lab.hits += 1
	else: for m in team: if m.up: m.hp = maxf(1, m.hp - m.max * 0.12); say({k = "hurt", h = m.h, v = m.max * 0.12})
	if lab.blade < 3: return
	if lab.hits == 3: lab.gift.atk = lab.gift.get("atk", 0.0) + 0.1; refresh(); find_stone(2)
	next_room()
func lab_idle() -> void:
	match lab.at:
		"door": pick_door(0)
		"altar": take_gift_of(0)
		"blade": blade(false)
func oldest() -> Variant: # the piece that lags furthest behind, null = all are up to date
	var low = null
	for h in party: for it in worn[h]: if it != null and it.il < best and (low == null or it.il < low.il): low = it
	return low
func lab_foes(B: Dictionary) -> void:
	if lab.room == "boss":
		var p: int = lab.step / 3; var f := foe("skeleton_mage_high_boss", tune.boss * [0.4, 0.55, 0.85][p], 1.7 + 0.3 * p, 2.0, true); f.elite = ["", "panzer", "raserei"][p]; if p == 2: f.spd /= 1.5
		f.hue = BUILDER[p][1]; f.size = BUILDER[p][2]; f.atk *= 1 + PACT * lab.get("pact", 0)
		foes.append(f); return
	for i in 4 + int(lab.step > 4): foes.append(foe(B.foes[(i + lab.step) % 3], 1.9, 1.15 * (1 + PACT * lab.get("pact", 0)), 1.9, false))
	foes.sort_custom(func(p, q): return int(far(p.id)) < int(far(q.id)))
	if lab.room != "kampf": crown(foes[0])
func room_won() -> void:
	match lab.room:
		"kampf": shards += 3 + stage / 12
		"elite": find_stone(3); if rng.randf() < 0.4: find_rune()
		"truhe": drop(5.0)
		"boss": shards += 5 + stage / 8; find_stone(2)
	next_room()
func next_room() -> void:
	for m in team: if not m.up: m.up = true; m.hp = m.max * 0.25
	lab.step += 1
	if lab.step < LAB_LEN: offer(); return
	var n: int = lab.n; var first := n > maze; maze = maxi(maze, n); did("maze"); open_haul(); keys -= 1; shards += 15 + 10 * n; find_rune(2); if first and n > 2: ash += 10 * n
	var more: int = lab.get("pact", 0); say({k = "labwon", n = n, first = first}); leave_lab(); for i in more: take(make_rare(4 if rng.randf() < 0.34 else 3))
	take(make_rare(4 if first or rng.randf() < 0.2 else 3)); close_haul(); save()
func leave_lab() -> void:
	if not lab: return
	stage = lab.back; lab = {}; begin(); say({k = "labout"})
func ascent_points(h: int) -> int:
	return mini(maze, 2) * 2 - ascent[h][1].size()
func choose_class(h: int, c: int) -> bool: # the first choice is free, another one costs shards
	if maze < 1 or not known(h) or ascent[h][0] == c: return false
	if ascent[h][0] >= 0: if shards < RECLASS: return false
	if ascent[h][0] >= 0: shards -= RECLASS
	ascent[h] = [c, []]; grown[h] = null; refresh(); save(); return true
func ascend(h: int, n: int) -> bool:
	var A: Array = ascent[h]
	if A[0] < 0 or n in A[1] or ascent_points(h) < 1 or n % 2 == 1 and not n - 1 in A[1]: return false
	A[1].append(n); grown[h] = null; refresh(); save(); return true

# --- the trial of the week --------------------------------------------------------------------
## Ten guardians, one after the other. Each week has a law that hurts and a grace that helps; as many attempts as they like, every prize once.
const TRIAL_AT := 45
const TRIAL_N := 10
const TRIAL_STEP := 4 # floors from one to the next
const TRIAL_BACK := 20 # so far above their own depth the first one stands
const TRIAL_HEAL := 0.3 # what comes back between two of them
const LAWS := [["wut", 25], ["zaeh", 25], ["hast", 20], ["fluch", 40], ["stumpf", 50], ["schwer", 25]] # dangers of the maps
const GRACES := [["funken", "Reaktionen sind doppelt so stark"], ["lehre", "Fähigkeiten laden 30% schneller"], ["klinge", "Einfache Schläge sind 50% stärker"], ["kunst", "Fähigkeiten sind 35% stärker"], ["schild", "Alle erleiden 25% weniger Schaden"], ["auge", "+25% kritische Chance"]]
const PRIZES := [["shards", 40], ["stone", 5], ["rune", 2], ["item", 3], ["item", 4]] # one for every second guardian
func week() -> int: # a week begins on Monday
	return (today() + 3) / 7
func week_left() -> int: # days, today included
	return 7 - (today() + 3) % 7
func law() -> int:
	return int(weekly.w) % LAWS.size()
func grace() -> int: # over 36 weeks every law meets every grace, but never the one that would cancel it
	var w: int = weekly.w; var g := (w * 5 + w / 6) % 6; return (g + 1) % 6 if [LAWS[law()][0], GRACES[g][0]] in [["stumpf", "funken"], ["schwer", "lehre"]] else g
func trial_biome(i: int) -> int:
	return (int(weekly.w) + i * (1 + int(weekly.w) % 6)) % 7
func trial_floor(i: int) -> int: # set by the first attempt of the week; from then on only they grow
	return (int(weekly.floor) if weekly.floor else maxi(30, maxi(best, record * 3 / 4) - TRIAL_BACK)) + TRIAL_STEP * i
func this_week() -> void: # a new week; what was won and not fetched comes along
	if week() <= weekly.w: return
	if prizes_due() > 0: fetch_prizes()
	weekly = {w = week(), floor = 0, best = 0, paid = 0, top = weekly.top}
func prizes_due() -> int:
	return int(weekly.best) / 2 - int(weekly.paid)
func enter_trial() -> bool:
	if aside() or record < TRIAL_AT: return false
	this_week(); weekly.floor = trial_floor(0); trial = {n = 0, back = stage, b = trial_biome(0)}; stage = trial_floor(0); begin(); did("trial"); save(); return true
func trial_foes() -> void:
	var B: Dictionary = BIOMES[trial.b]; var f := foe(B.boss, tune.boss * 0.75, 1.9, 2.0, true); if B.has("bs"): f.size = B.bs
	if trial.n >= 6: f.elite = ["panzer", "raserei", "blut"][(int(weekly.w) + int(trial.n)) % 3] # the last four bring something of their own
	if f.elite == "raserei": f.spd /= 2.2; f.atk *= 0.65
	foes.append(f)
func trial_on() -> void:
	trial.n += 1; var fresh: bool = trial.n > weekly.best; weekly.best = maxi(weekly.best, trial.n); weekly.top = maxi(weekly.top, trial.n)
	say({k = "clear", boss = true, clean = false, trial = trial.n, fresh = fresh})
	if trial.n >= TRIAL_N: leave_trial(); save(); return
	for m in team: m.hp = minf(m.max, (m.hp if m.up else 0.0) + m.max * TRIAL_HEAL); m.up = true
	trial.b = trial_biome(trial.n); stage = trial_floor(trial.n); new_wave(); save()
func leave_trial() -> void: # what was won stays won
	if not trial: return
	stage = trial.back; trial = {}; begin()
func fetch_prizes() -> void:
	if prizes_due() < 1: return
	open_haul()
	while prizes_due() > 0:
		var P: Array = PRIZES[weekly.paid]; weekly.paid += 1
		match P[0]:
			"shards": shards += P[1]
			"stone": find_stone(P[1])
			"rune": find_rune(P[1])
			"item": var it := make_rare(P[1]); say({k = "loot", it = it}); take(it)
	close_haul(); save()

# --- the long night ----------------------------------------------------------------------------
## They hold one fire, hour after hour. Each hour fills the pot; who falls keeps only a third of it. Since the sun went out a night has twenty hours.
const NIGHT_AT := 51
const DAWN := 20
const TORCHES := 3 # one a day, so many can be saved up
const WATCH := 0.02 # attack and life for ever, for each hour held through
const NIGHT_WAIT := 25.0
const POT := ["ash", "shards", "stone", "rune"]
func hour_floor(n: int) -> int:
	return 40 + 5 * n
func first_hour() -> int: # the early hours are no match for those who have been deep
	return clampi((best - 60) / 5, 1, DAWN - 2)
func torches_left() -> int:
	var d := today(); if d > torches.day: torches = {day = d, n = maxi(torches.n, mini(TORCHES, int(torches.n) + (d - int(torches.day) if torches.day > 0 else 1)))}
	return torches.n
func night_why() -> String: # why they cannot go, "" = they can
	if best < hour_floor(1): return Db.t("Offen ab Ebene %d in diesem Abstieg") % hour_floor(1)
	return "" if torches_left() > 0 else "Morgen gibt es eine neue Fackel"
func light() -> bool:
	if aside() or record < NIGHT_AT or night_why() != "": return false
	torches.n -= 1; did("night"); var n := first_hour()
	night = {h = n, from = n, step = 0, back = stage, at = "fight", t = 0.0, af = {}, pot = {ash = 0, shards = 0, stone = 0, rune = 0}, extra = "", half = false, wood = 1, offers = [], b = n % 7}
	stage = hour_floor(n); begin(); say({k = "night"}); return true
func boss_hour() -> bool:
	return night.h % 3 == 0
func night_foes() -> void:
	var B: Dictionary = BIOMES[night.b]
	if night.step == 2 and boss_hour():
		var f := foe(B.boss, tune.boss * 0.75 * (1 + risk("wucht")), 1.9, 2.0, true); if B.has("bs"): f.size = B.bs
		foes.append(f); return
	for i in 3 + int(night.h > 8) + int(night.af.get("horde", 0)): foes.append(foe(B.foes[(i + night.step) % 3], rng.randf_range(1.0, 1.25), 1.0, 1.9, false))
	foes.sort_custom(func(p, q): return int(far(p.id)) < int(far(q.id)))
	if night.step < int(night.af.get("banner", 0)) or night.step == 2: crown(foes[rng.randi() % foes.size()])
func night_loot() -> float: # what the burdens add, 1 = nothing
	var v := 0.0; for k in night.af: v += night.af[k] * Trek.RISKS[k][3] / 100.0
	return 1 + v
func hour_pay() -> Dictionary: # what this hour brings if they hold it
	var n: int = night.h; var L := night_loot() * (0.5 if night.half else 1.0); var P := {ash = roundi((1 + n * 0.5) * L), shards = roundi((4 + n * 1.5) * L), stone = 0, rune = 0}
	match night.extra:
		"ash", "shards": P[night.extra] *= 2
		"stone": P.stone += 3 + n / 5
		"rune": P.rune += 1 + n / 8
	return P
func promise(i: int) -> Dictionary: # what the next hour brings with this answer
	var was := night; night = night.duplicate(true); take_on(i); night.h += 1; var P := hour_pay(); night = was; return P
func take_on(i: int) -> void:
	night.half = i > 1; night.extra = ""
	if i < 2:
		var o: Dictionary = night.offers[i]; var top := 80 if o.k in ["fluch", "stumpf"] else 200; night.af[o.k] = mini(top, int(night.af.get(o.k, 0)) + o.v); night.extra = o.p
func night_on() -> void:
	for m in team: if m.up: m.hp = minf(m.max, m.hp + m.max * 0.12)
	night.step += 1
	if night.step < 3: new_wave(); return
	var P := hour_pay(); for k in P: night.pot[k] += P[k]
	var n: int = night.h; var fresh := n > longest; longest = maxi(longest, n); say({k = "hour", h = n, fresh = fresh}); did("hour")
	if fresh:
		refresh(); for i in range(5, n + 1, 5): if done("vigil") < i: tally.vigil = i; var it := make_rare(4); say({k = "loot", it = it}); take(it)
	if n >= DAWN: did("dawn"); go_home(true); return
	night.at = "choice"; night.t = NIGHT_WAIT; night.offers = burdens(); foes = []; focus = -1; windup = -1; save()
func burdens() -> Array: # two to choose from: a danger that stays, and what the next hour brings more of
	var K: Array = Trek.RISKS.keys().filter(func(k): return not night.af.has(k)); if K.size() < 2: K = Trek.RISKS.keys()
	var P := POT.duplicate(); var L: Array = []
	for i in 2:
		var k := str(K.pop_at(rng.randi() % K.size())); L.append({k = k, v = mini(rng.randi_range(Trek.RISKS[k][1], Trek.RISKS[k][2]), 2 if k == "banner" else 200), p = str(P.pop_at(rng.randi() % P.size()))})
	return L
func next_hour(i: int) -> void: # 0 and 1 = under that burden, 2 = first the wood goes on the fire
	if not night or night.at != "choice" or i == 2 and night.wood < 1: return
	take_on(i)
	if i == 2: night.wood -= 1; for m in team: m.up = true; m.hp = m.max; m.rose = false
	night.h += 1; night.step = 0; night.at = "fight"; night.b = night.h % 7; stage = hour_floor(night.h); refresh(); say({k = "burden", i = i}); new_wave()
func bank(P: Dictionary) -> void:
	ash += int(P.get("ash", 0)); shards += int(P.get("shards", 0)); if int(P.get("stone", 0)): find_stone(int(P.stone))
	if int(P.get("rune", 0)): find_rune(int(P.rune))
func go_home(dawn := false) -> void: # with everything in the pot
	if not night or night.at != "choice" and not dawn: return
	var P: Dictionary = night.pot; var n: int = night.h; say({k = "home", h = n, pot = P, dawn = dawn}); leave_night(); open_haul(); bank(P); close_haul(); save()
func lose_night() -> void:
	var P: Dictionary = night.pot; for k in P: P[k] = int(P[k]) / 3
	say({k = "wipe", boss = false, n = 0, night = night.h, pot = P}); leave_night(); open_haul(); bank(P); close_haul(); save()
func leave_night() -> void:
	stage = night.back; night = {}; begin()
func break_night() -> void: # something else ends it: nothing is lost that was theirs already
	if not night: return
	if night.at == "choice": go_home()
	else: torches.n += 1; leave_night()

# --- maps and atlas ----------------------------------------------------------------------------
func risk(k: String) -> float: # a danger of the map they are on
	if trial: return LAWS[law()][1] / 100.0 if LAWS[law()][0] == k else 0.0
	return (night.af if night else trek.m.af).get(k, 0) / 100.0 if night or trek and trek.lord < 0 else 0.0
func atl(k: String) -> int:
	return int(gifts.get(k, 0))
func trophy(k: int) -> float:
	return trophies[k] * Trek.LORDS[k].v
func map_loot(m: Dictionary) -> float: # 1 = as always
	var v := 0.0; for k in m.af: v += m.af[k] * Trek.RISKS[k][3] / 100.0
	return 1 + v * (1 + atl("wagnis") * 0.1) + atl("fund") * 0.08
func danger(m: Dictionary, n: int) -> void: # up to n dangers, those that are there stay
	while m.af.size() < n:
		var ks: Array = Trek.RISKS.keys().filter(func(k): return not m.af.has(k)); if ks.is_empty(): return
		var k := str(ks[rng.randi() % ks.size()]); m.af[k] = rng.randi_range(Trek.RISKS[k][1], Trek.RISKS[k][2])
func make_map(t: int) -> Dictionary:
	var x := rng.randf(); var m := {t = clampi(t, 1, Trek.PLACES.size()), r = 0 if x < 0.5 else (1 if x < 0.8 else (2 if x < 0.97 else 3)), af = {}}
	danger(m, maxi(m.r, Trek.ROOM[m.r] - rng.randi() % 2)); return m
func find_map(t: int) -> void:
	var m := make_map(t)
	if maps.size() >= MAPS_MAX: # the lowest one makes room
		var low := 0; for i in maps.size(): if maps[i].t < maps[low].t: low = i
		if maps[low].t >= m.t: shards += 3; return
		maps.remove_at(low); shards += 3
	maps.append(m); sort_maps(); did("map"); say({k = "mapfound", t = m.t, r = m.r})
func sort_maps() -> void:
	maps.sort_custom(func(a, b): return a.t > b.t or a.t == b.t and a.r > b.r)
func first_maps() -> void:
	if record < MAP_AT or done("map") > 0: return
	find_map(1); find_map(1); find_map(2)
func open_map(i: int) -> bool:
	if aside() or record < MAP_AT or i < 0 or i >= maps.size(): return false
	trek = {m = maps.pop_at(i), step = 0, back = stage, lord = -1}; stage = map_floor(trek.m.t); begin(); say({k = "trek"}); return true
func can_map() -> bool: # is there one they can go on by themselves?
	return record >= MAP_AT and maps.any(func(m): return map_floor(m.t) + m.af.size() <= best)
func map_floor(t: int) -> int: # the deepest maps keep up with the record, the first ones stay as they are
	return Trek.floor_of(t) + maxi(0, record - 126) * t / Trek.PLACES.size()
func lord_floor(k: int) -> int:
	return Trek.LORDS[k].f + 4 * mini(trophies[k], 20)
func can_call(k: int) -> bool:
	var C := Trek.cost(k); return record >= MAP_AT and C.keys().all(func(q): return frags[q] >= C[q])
func call_lord(k: int) -> bool:
	if aside() or not can_call(k): return false
	var C := Trek.cost(k); for q in C: frags[q] -= C[q]
	trek = {m = {t = 1, r = 0, af = {}}, step = 0, back = stage, lord = k}; stage = lord_floor(k); begin(); say({k = "trek"}); return true
func trek_foes(B: Dictionary) -> void:
	if trek.lord >= 0:
		var L: Dictionary = Trek.LORDS[trek.lord]; var f := foe(B.boss, tune.boss * 1.5, 2.1, 1.9, true); f.tint = L.tint; f.size = L.s; foes.append(f); return
	if trek.step == 4: foes.append(foe(B.boss, tune.boss * 0.8 * (1 + risk("wucht")), 2.0, 2.0, true)); return
	for i in 3 + int(trek.m.af.get("horde", 0)): foes.append(foe(B.foes[(i + trek.step) % 3], rng.randf_range(1.0, 1.3), 1.0, 1.9, false))
	foes.sort_custom(func(p, q): return int(far(p.id)) < int(far(q.id)))
	if trek.step < int(trek.m.af.get("banner", 0)) or rng.randf() < 0.1 + atl("banner") * 0.08: crown(foes[rng.randi() % foes.size()])
func trek_on() -> void:
	for m in team: if m.up: m.hp = minf(m.max, m.hp + m.max * 0.12)
	trek.step += 1
	if trek.lord >= 0: win_lord()
	elif trek.step > 4: win_map()
	else: new_wave()
func win_map() -> void:
	var m: Dictionary = trek.m; var t: int = m.t; var L := map_loot(m); var worth_it := 2 if m.r >= 2 else 1; var fresh: bool = atlas[t - 1] < worth_it; atlas[t - 1] = maxi(atlas[t - 1], worth_it); did("trek"); open_haul()
	for i in 1 + int(L - 1 + rng.randf()): drop(3.0)
	if rng.randf() < atl("beute") * 0.1: take(make_rare(3))
	find_stone(int(L * 0.7 + rng.randf())); shards += int((3 + t) * L); ash += int((1 + t / 4.0) * L * (1 + atl("glut") * 0.2))
	var got := -1; if rng.randf() < (0.14 + 0.006 * t) * L * (1 + atl("splitter") * 0.15): got = Trek.OF[biome()]; frags[got] += 1
	var n := 0; if maps.is_empty() or rng.randf() < 0.8: n = 1
	if rng.randf() < (L - 1) * 0.5: n += 1
	say({k = "mapwon", t = t, fresh = fresh, frag = got}); leave_trek(false); close_haul()
	for i in n: var x := rng.randf(); var up := 0.35 + atl("karten") * 0.06; find_map(t + 1 if x < up else (t if x < up + 0.5 else t - 1))
	save()
var map_lost := false # they lost a map since the last fall, so no more of them for now
func go_on() -> void: # the strongest map that is not deeper than they have come
	for i in maps.size(): if map_floor(maps[i].t) + maps[i].af.size() <= best: open_map(i); return
func win_lord() -> void:
	var k: int = trek.lord; trophies[k] += 1; did("lord"); open_haul(); shards += 40 + 10 * k; ash += 15 + 10 * k; find_rune(3); find_stone(4); if k < 3: frags[3 + k] += 1
	var it := make_rare(4); it.leg = CROWNS[k]; title(it); say({k = "lordwon", n = k}); leave_trek(false); say({k = "loot", it = it}); take(it); close_haul(); refresh(); save()
func lose_trek() -> void: # the map is gone; of the fragments a part comes back
	var k: int = trek.lord; if k >= 0 and k < 3: frags[k] += Trek.NEED / 2
	if k == 3: var q := rng.randi() % 3; for i in 3: if i != q: frags[3 + i] += 1
	map_lost = true; say({k = "wipe", boss = k >= 0, n = 0, trek = trek.step, lord = k}); leave_trek(false)
func leave_trek(back: bool) -> void: # back = nothing is lost
	if not trek: return
	if back:
		if trek.lord < 0: maps.append(trek.m); sort_maps()
		else: var C := Trek.cost(trek.lord); for q in C: frags[q] += C[q]
	stage = trek.back; trek = {}; begin(); say({k = "labout"})
func atlas_points() -> int:
	var n := 0; for v in atlas: n += int(v)
	for k in gifts: n -= int(gifts[k])
	return n
func learn_gift(k: String) -> bool:
	if atlas_points() < 1 or atl(k) >= Trek.GIFTS[k][3]: return false
	gifts[k] = atl(k) + 1; save(); return true
func reset_gifts() -> bool:
	if gifts.is_empty() or shards < Trek.RESET: return false
	shards -= Trek.RESET; gifts = {}; save(); return true
const FOR_MAPS := ["funke", "wandel", "krone", "wirr", "fuege", "tilg", "richt", "laeuter", "herz"]
func map_no(k: String, m: Dictionary) -> String: # why this stone does nothing to a map, "" = it works
	if stones.get(k, 0) < 1: return "Davon habt ihr keinen."
	if m.get("sealed", false): return "Diese Karte ist verdorben. Kein Stein wirkt mehr."
	if k == "funke" and m.r != 0: return "Nur für gewöhnliche Karten."
	if k in ["wandel", "krone"] and m.r != 1: return "Nur für magische Karten."
	if k == "wirr" and m.r < 2: return "Erst ab seltenen Karten."
	if k == "laeuter" and m.r != 2: return "Nur für seltene Karten."
	if k == "fuege" and m.af.size() >= Trek.ROOM[m.r]: return "Kein Platz für eine weitere Gefahr."
	if k in ["tilg", "richt"] and m.af.is_empty(): return "Die Karte hat keine Gefahren."
	return ""
func stone_on_map(k: String, i: int) -> bool:
	if i < 0 or i >= maps.size() or not k in FOR_MAPS or map_no(k, maps[i]) != "": return false
	var m: Dictionary = maps[i]; stones[k] -= 1; did("craft")
	match k:
		"funke": m.r = 1; danger(m, 1 + rng.randi() % 2)
		"wandel": m.af = {}; danger(m, 1 + rng.randi() % 2)
		"krone": m.r = 2; danger(m, m.af.size() + 1)
		"wirr": m.af = {}; danger(m, Trek.ROOM[m.r] - rng.randi() % 2)
		"fuege": danger(m, m.af.size() + 1)
		"tilg": m.af.erase(m.af.keys()[rng.randi() % m.af.size()])
		"richt": for q in m.af: m.af[q] = rng.randi_range(Trek.RISKS[q][1], Trek.RISKS[q][2])
		"laeuter": m.r = 3
		"herz":
			m.sealed = true; var x := rng.randf()
			if x < 0.25: m.t = mini(Trek.PLACES.size(), m.t + 1)
			elif x < 0.5: for q in m.af: m.af[q] = ceili(m.af[q] * 1.3)
			elif x < 0.75: m.r = 3; m.af = {}; danger(m, 6)
	save(); return true
func melt_maps(i: int) -> bool: # three of a tier become one of the next
	var t: int = maps[i].t; var L: Array = maps.filter(func(m): return m.t == t)
	if L.size() < 3 or t >= Trek.PLACES.size(): return false
	var out: Array = [maps[i]]; for m in L: if out.size() < 3 and not is_same(m, maps[i]): out.append(m)
	maps = maps.filter(func(m): return not out.any(func(q): return is_same(q, m))); maps.append(make_map(t + 1)); sort_maps(); save(); return true
func tear_map(i: int) -> void:
	shards += 2 + maps[i].r * 2 + maps[i].t / 3; maps.remove_at(i); save()

## How long the party has fought on this way down when a guardian falls for the first time, and how much faster that is than ever before.
func timed() -> Dictionary:
	if stage < best or not tally.has("fight"): return {}
	var k := "par%d" % stage; var t: float = tally.fight; var par: float = tally.get(k, 0.0); tally[k] = minf(par, t) if par > 0 else t
	return {t = t, saved = par - t} if par > 0 else {t = t, saved = 0.0}
func cleared() -> void:
	if lab: room_won(); return
	if trek: trek_on(); return
	if night: night_on(); return
	if trial: trial_on(); return
	if duel: say({k = "clear", boss = true, clean = false, duel = duel.b}); leave_hall(true); return
	wave += 1
	for m in team: if m.up: m.hp = minf(m.max, m.hp + m.max * 0.12)
	if stage % 10 != 0 and wave < (1 if known_way() else 3):
		if rival_due(): encounter("feind")
		elif stage >= MEET_AT and (done("meet") == 0 or rng.randf() < 0.05 * (1 + 0.2 * camp[4])): encounter("truhe" if done("meet") == 0 else some_meet())
		else: new_wave()
		return
	var clean: bool = stage % 10 == 0 and stage >= best and team.all(func(m): return m.up)
	var e := {k = "clear", boss = stage % 10 == 0, clean = clean}; if e.boss: e.merge(timed())
	say(e)
	if stage % 10 == 0: grudge = 0; tally["fell%d" % ((stage - 1) / 10 % 14)] = done("fell%d" % ((stage - 1) / 10 % 14)) + 1
	if stage % 10 == 0 and hard() and stage >= best: var n := 10 + stage / 4; shards += n; tally.mastered = done("mastered") + 1; say({k = "mastered", n = n}); drop(6.0)
	if stage % 10 == 0 and stage >= best and record >= SHOP_AT: stock() # word gets around
	if clean: shards += 5 + stage / 5 # nobody fell: twice the spoils
	if opts.push or (stage + 1) % 10 != 0: stage += 1
	if stage > best: tally.fresh = tally.get("time", 0.0)
	best = maxi(best, stage)
	if best > record:
		record = best
		for G in GOALS: if G[0] == record: say({k = "goal", n = G[1]})
		for h in 6: if HEROES[h].at == record: join(h)
		if STORY.has(record) and not heard.has(record): heard[record] = true; if not quiet: said.emit(STORY[record])
	first_maps(); begin()

var met_last := "" # not the same encounter twice in a row
func some_meet() -> String:
	var L: Array = MEETS.keys().filter(func(k): return stage >= DEEP.get(k, 0) and k != met_last); met_last = L[rng.randi() % L.size()]; return met_last
func encounter(k: String) -> void:
	did("meet"); foes = []; focus = -1; meet = {k = k, t = MEET_FOR if k != "feind" else RIVAL_WAIT}
	if quiet: choose(int(k == "feind" and rival.n < tune.wait)) # the simulation may let him grow
	else: say({k = "meet", m = k})

func price(i: int) -> float:
	return MEETS[meet.k][2][i][2] * foe_gold(stage) if not meet.k in ["weg", "feind"] else 0.0

func choose(i: int) -> void:
	if meet.is_empty() or gold < price(i): return
	if meet.k == "weg": way = meet.ways[i]; did("hard" if i else "safe"); say({k = "way", i = i}); new_wave(); save(); return
	if meet.k == "feind": face(i); return
	var k: String = meet.k; gold -= price(i); say({k = "fate", m = k, i = i})
	match [k, i]:
		["truhe", 0]: gold += foe_gold(stage) * 15; shards += 2 + stage / 20
		["truhe", 1], ["schrein", 1]: drop(5.0)
		["schrein", 0], ["feuer", 1]: favor = FAVOR
		["grab", 0]: for h in 6: if known(h): learn(h, foe_xp(stage) * 14 * (1.0 if h in party else yard_share()))
		["grab", 1]:
			drop(5.0); for m in team: m.hp = maxf(1, m.hp * 0.5) if m.up else m.hp
		["schmied", 0]:
			var L: Array = []; for h in party: for it in worn[h]: if it != null and it.up < top_up(): L.append(it)
			if L: var it = L[rng.randi() % L.size()]; it.up += 1; count("up"); refresh(); say({k = "forged", it = it})
			else: shards += 5 + stage / 10
		["schmied", 1]: find_stone(3)
		["spieler", 0]: shards += 3 + stage / 15
		["spieler", 1]:
			var won := rng.randf() < 0.5; if won: gold += 120 * foe_gold(stage)
			say({k = "dice", won = won})
		["buch", 0]: for h in 6: if known(h): learn(h, foe_xp(stage) * 20 * (1.0 if h in party else yard_share()))
		["buch", 1]:
			find_rune(); for m in team: m.hp = maxf(1, m.hp * 0.5) if m.up else m.hp
		["siegel", 0]: shards += 4 + stage / 12
		["wanderer", 0]: shards += 3 + stage / 15
		["feuer", 0]: for m in team: m.up = true; m.hp = m.max
	new_wave()
	if [k, i] == ["wanderer", 1]: # he was right
		var g := foe("goblin_runner", 2.6, 0.0, 9.0, false); g.flee = FLEES; foes[-1] = g; say({k = "bearer"})
	elif [k, i] == ["siegel", 1]:
		var free := foes.filter(func(f): return f.elite == "" and f.flee <= 0); for f in free.slice(-2): crown(f)
	elif [k, i] in [["truhe", 1], ["feuer", 1]] and foes.all(func(f): return f.elite == "") and foes[0].flee <= 0: crown(foes[0])

# --- the rival ---------------------------------------------------------------------------------
func rival_due() -> bool:
	if record < RIVAL_AT or tune.rival <= 0 or stage < 20 or asleep: return false
	rival_in -= 1; if rival_in > 0: return false
	rival_in = RIVAL_GAP
	if rival.is_empty(): new_rival()
	rival.met += 1; return true
func new_rival() -> void: # never the same one twice in a row
	var k := rng.randi() % RIVALS.size(); if rival and k == rival.k: k = (k + 1) % RIVALS.size()
	rival = {k = k, t = traits(false)[rng.randi() % traits(false).size()], n = 0, hp = 1.0, met = 0}
func fame(more := 0) -> float: # attack and life for ever: every head counts a little less than the last
	return 0.5 * (heads + more) / (heads + more + 150.0)
func fame_text(n: int) -> String: # what his fall would add now
	return "%.1f" % ((fame(HEADS[n]) - fame()) * 100)
func rival_rare(n: int) -> int:
	return [2, 3, 3, 3, 4, 4][n]
func rival_pay(n: int) -> Dictionary: # besides one good piece
	return {ash = 2 + 2 * n if runs > 0 or ash > 0 else 0, shards = roundi((8 + stage / 3.0) * pow(1.45, n)), stone = 2 + n, rune = (n + 1) / 2}
func face(i: int) -> void: # 0 = now, 1 = let him pass, and he grows
	if i == 1 and rival.n >= RIVAL_TOP: return
	say({k = "fate", m = "feind", i = i})
	if i == 1: rival.n += 1; rival.hp = 1.0; new_wave(); save(); return
	new_wave(); var f := foe(RIVALS[rival.k][1], tune.rival * pow(1.27, rival.n), 1.5 * pow(1.17, rival.n), 2.2, false); f.elite = rival.t; f.size = 1.0 if "wyvern" in f.id else (1.35 if "minotaur" in f.id else 1.6); f.size += 0.05 * rival.n; f.worth = 2.0
	if f.elite == "raserei": f.spd /= 2.2; f.atk *= 0.65
	f.hp = f.max * rival.hp; f.rival = RIVAL_FOR; f.sig = 4.0; f.wind = 0.0; f.crack = 0.0; foes = [f] + foes.slice(-2).filter(func(q): return q.flee <= 0 and q.elite == ""); focus = 0
func signature(f: Dictionary) -> bool: # his great blow: he winds up, and whoever finds his weakness in time breaks it
	if f.wind <= 0:
		f.sig -= TICK; if f.sig > 0 or f.open > 0: return false
		f.wind = SIG_WIND; f.crack = 0.0; say({k = "sig", b = rival.k}); return true
	f.wind -= TICK; if f.wind > 0: return true
	f.sig = SIG_GAP; var took := 0.0; var up := team.filter(func(q): return q.up)
	match int(rival.k):
		0: var t := pick_target(); if t >= 0: wound(team[t], f.atk * 3.4, 0)
		1:
			took = minf(gold * 0.05, foe_gold(stage) * 40); gold -= took; rival.purse = rival.get("purse", 0.0) + took
			for m in up: wound(m, f.atk * 0.6, 0)
		2: for m in up: if m != up[0] or up.size() == 1: wound(m, f.atk * 1.5, 0)
		3: f.hp = minf(f.max, f.hp + f.max * 0.1); for m in up: wound(m, f.atk * 0.5, 0)
		4: for m in up: wound(m, f.atk * 0.8, 0); for j in 3: m.sk[j] += 2.0
		5:
			for i in 2: if alive() < 5: foes.append(foe("goblin_runner", 0.8, 0.8, 1.7, false))
			say({k = "adds"})
	did("sighit"); say({k = "sighit", b = rival.k, gold = took}); return true
func crack(f: Dictionary, how: String, v: float) -> void: # what he is weak to counts more than twice
	if f.get("wind", 0.0) <= 0 or f.hp <= 0 or v <= 0: return
	f.crack += v * (2.5 if how == RIVALS[rival.k][6] else 1.0)
	if f.crack >= 1: f.wind = 0.0; f.crack = 0.0; f.sig = SIG_GAP; f.open = 4.0; did("sigbrk"); say({k = "sigbrk", b = rival.k})
func tap_rival() -> bool:
	if foes.is_empty() or foes[0].get("wind", 0.0) <= 0: return false
	crack(foes[0], "tap", SIG_TAP); return true
func rival_gone(f: Dictionary) -> void: # the wounds stay, most of them; next time he comes with another trick
	did("rival_gone"); rival.hp = minf(1, f.hp / f.max + 0.1); f.hp = 0.0; f.gone = true; var K: Array = traits(false).filter(func(q): return q != rival.t); rival.t = K[rng.randi() % K.size()]; focus = -1; say({k = "rival", what = "gone"})
func rival_dead() -> void:
	var n: int = rival.n; var up := fame_text(n); heads += HEADS[n]; did("rival"); refresh(); say({k = "rival", what = "dead", up = up, who = rival.k, name = RIVALS[rival.k][0]})
	if rival.get("purse", 0.0) > 0: gold += rival.purse * 1.5; say({k = "purse", v = rival.purse * 1.5})
	open_haul(); bank(rival_pay(n)); var it := make_rare(rival_rare(n)); say({k = "loot", it = it}); take(it); close_haul(); new_rival(); save()

func join(h: int) -> void:
	lvl[h] = maxi(lvl[h], lvl[party[0]] - 1); say({k = "join", h = h})
	if party.size() < 4 and not h in party: party.append(h); sort_party()

func sort_party() -> void: # Bran leads unless the player decides otherwise
	party.sort_custom(func(a, b): return int(HEROES[a].back) < int(HEROES[b].back))

func wiped() -> void:
	if duel: say({k = "wipe", boss = true, n = 0, duel = duel.b}); leave_hall(false); return
	if trek: lose_trek(); return
	if night: lose_night(); return
	if trial: say({k = "wipe", boss = false, n = 0, trial = trial.n}); leave_trial(); return
	if lab: keys -= 1; say({k = "wipe", boss = false, n = 0, lab = lab.step}); leave_lab(); return
	if foes.any(func(f): return f.has("rival") and f.hp > 0): did("rival_won"); rival.n = maxi(0, rival.n - 2); rival.hp = 1.0; say({k = "rival", what = "won"})
	did("wipe")
	if stage % 10 == 0: grudge += 1
	say({k = "wipe", boss = stage % 10 == 0, n = roundi(LESSON[int(record <= 10)] * mini(grudge, 5) * 100)}); stage = maxi(1, stage - 1); if stage % 10 == 0: stage -= 1
	opts.push = false; retry = 90.0; map_lost = false; begin()

# --- party -------------------------------------------------------------------------------------
func away(h: int) -> bool:
	return trips.any(func(t): return t.h == h)

func toggle_party(h: int) -> String:
	if lab: return "Im Labyrinth bleibt die Gruppe zusammen."
	if trek: return "Auf einer Karte bleibt die Gruppe zusammen."
	if trial: return "In der Prüfung bleibt die Gruppe zusammen."
	if not known(h): return Db.t("%s ist noch nicht dabei.") % HEROES[h].n
	if h in party:
		if party.size() == 1: return "Einer muss kämpfen."
		party.erase(h)
	else:
		if away(h): return Db.t("%s ist unterwegs.") % HEROES[h].n
		if party.size() >= 4: return "Die Gruppe ist voll. Nimm erst jemanden heraus."
		party.append(h)
	begin(); say({k = "party"}); return ""

func lead(h: int) -> void:
	if h in party and not lab and not trek and not trial: party.erase(h); party.push_front(h); begin(); say({k = "party"})

## The tree of talents. Learning a far node learns the way to it.
func learned(h: int) -> Dictionary:
	var o := {}
	for n in tree[h]: o[n] = true
	return o
func gain(h: int, k: String) -> float:
	if grown[h] == null:
		var o := {}
		for n in tree[h]:
			for g in Stars.N[n].g: o[g] = o.get(g, 0.0) + Stars.N[n].g[g]
			if Stars.N[n].has("key"): o[Stars.N[n].key] = 1.0
		for n in ascent[h][1]: var g := Ascend.node(h, ascent[h][0], n); o[g[0]] = o.get(g[0], 0.0) + g[1]
		grown[h] = o
	return grown[h].get(k, 0.0)
func learn_node(h: int, n: int) -> bool:
	var w := Stars.way(learned(h), h, n)
	if w.is_empty() or w.size() > points(h): return false
	tree[h] += w; grown[h] = null; refresh(); return true
func can_forget(h: int, n: int) -> bool: # nothing may lose its way back to the start
	if not n in tree[h]: return false
	if n == 0 and tree[h].count(0) > 1: return true
	var have := learned(h); have.erase(n); var seen_n := {}; var q: Array = [Stars.starts[h]]
	while q:
		for m in Stars.L[q.pop_back()]: if have.has(m) and not seen_n.has(m): seen_n[m] = true; q.append(m)
	return seen_n.size() == have.size()
func forget(h: int, n: int) -> bool: # costs a few shards
	if not can_forget(h, n) or shards < FORGET: return false
	shards -= FORGET; tree[h].erase(n); grown[h] = null; refresh(); return true
func forget_all(h: int) -> bool:
	if tree[h].is_empty() or shards < FORGET * 5: return false
	shards -= FORGET * 5; tree[h] = []; grown[h] = null; refresh(); return true

const WEIGHT := {atk = 1.0, hp = 0.85, skill = 0.6, boss = 0.3, react = 0.3, heal = 0.15, crit = 1.0, critd = 0.35, haste = 0.9, cdr = 0.8, dr = 1.3, own = 0.03}
func advise(h: int) -> Array: # the way that brings most for each point, empty = nothing new in reach
	var pts := points(h)
	var have := learned(h); var best_n := 0; var best_v := -1.0; var from := {}; var val := {}; var far_n := {}; var q: Array = have.keys(); q.append(Stars.starts[h])
	for n in q: from[n] = -1; val[n] = 0.0; far_n[n] = 0
	while q:
		var n: int = q.pop_front()
		for m in Stars.L[n]:
			if from.has(m) or Stars.N[m].k == Stars.TURN: continue
			var v := 0.0; for g in Stars.N[m].g: v += Stars.N[m].g[g] * WEIGHT[g] * (4.0 if g == "heal" and h == 2 else 1.0)
			from[m] = n; far_n[m] = far_n[n] + 1; val[m] = val[n] + v; q.append(m)
			if far_n[m] <= pts and val[m] / far_n[m] > best_v: best_v = val[m] / far_n[m]; best_n = m
	var w: Array = []; if best_v < 0: return w
	var n := best_n
	while from[n] != -1: w.push_front(n); n = from[n]
	return w
func spread(h: int) -> void: # new points find their place by themselves, the mastery stays a choice
	if opts.spread and (lvl[h] < MASTER_AT or master[h] >= 0): spend(h)
func spend(h: int) -> void: # sensible for everybody: always the way that brings most for each point; turning points are left to the player
	if lvl[h] >= MASTER_AT and master[h] < 0: choose_mastery(h, 0)
	var pts := points(h)
	while pts > 0:
		var have := learned(h); var w := advise(h)
		if w.is_empty(): # nothing new in reach
			if not have.has(0): return
			for i in pts: tree[h].append(0)
			break
		tree[h] += w; pts -= w.size()
	grown[h] = null; refresh()

# --- things ------------------------------------------------------------------------------------
func make(luck: float, il := -1) -> Dictionary:
	if il < 0: il = stage if trek else base()
	var x := rng.randf() / (luck * (1 + 0.15 * boon("gut"))); var r := 4 if x < 0.006 else (3 if x < 0.03 else (2 if x < 0.13 else (1 if x < 0.42 else 0)))
	var s := rng.randi() % 3; var here: Array = range(6).filter(known); var h: int = here[rng.randi() % here.size()] if s < 2 else -1
	var it := {s = s, h = h, il = il, r = r, up = 0, af = {}, leg = "", set = "", n = "", id = rng.randi()}
	for i in r: roll(it)
	if r == 4: it.leg = HEIR[h] if s == 0 and rng.randf() < 0.45 else any_leg(il)
	elif r >= 2 and il >= 25 and rng.randf() < 0.3: it.set = SETS.keys()[rng.randi() % SETS.size()]
	if r >= 2 and il >= 20 and rng.randf() < 0.25: it.so = 1
	title(it)
	return it

func worth(it) -> float:
	if it == null: return 0.0
	var a := 0.0
	for k in it.af: a += it.af[k] * {crit = 1.2, critd = 0.35, dr = 1.3, gold = 0.3, xp = 0.3, skill = 0.6, boss = 0.35, react = 0.35, heal = 0.25}.get(k, 1.0)
	return main(it) * (1 + a) * (1.3 if it.leg != "" else (1.12 if it.get("set", "") != "" else 1.0))

## A piece that would tear a working set apart must be much better to be put on unasked.
func breaks(it: Dictionary, h: int) -> bool:
	var old = worn[h][it.s]; if old == null: return false
	var k: String = old.get("set", ""); return k != "" and k != it.get("set", "") and suit(h, k) > 1 and worth(it) < worth(old) * 1.6

func wearer(it: Dictionary) -> int: # for whom an item would help most, -1 = nobody
	if it.s < 2: return it.h if worth(it) > worth(worn[it.h][it.s]) * 1.001 and not breaks(it, it.h) else -1
	var b := -1; var bv := 1.001
	for h in 6:
		if known(h):
			var q := worth(it) / maxf(worth(worn[h][2]), 1.0 if worn[h][2] != null else 0.9) * (1.15 if h in party else 1.0)
			if worth(it) > worth(worn[h][2]) and q > bv and not breaks(it, h): bv = q; b = h
	return b

## What would change for a hero: [name, now, then, is it a share].
func compare(it: Dictionary, h: int) -> Array:
	var old = worn[h][it.s]; var a := stats(h); worn[h][it.s] = it; var b := stats(h); worn[h][it.s] = old
	return [["Angriff", a.atk, b.atk, false], ["Leben", a.hp, b.hp, false], ["Kritisch", a.crit, b.crit, true], ["Schutz", a.dr, b.dr, true]].filter(func(q): return absf(q[2] - q[1]) > (0.0005 if q[3] else 0.001 * q[1]))

func better() -> Array: # what lies in the bag and would help somebody
	return bag.filter(func(it): var h := wearer(it); return h >= 0 and not (worn[h][it.s] != null and worn[h][it.s].get("keep", false)))
func wear_best() -> int: # one touch, and everybody wears the best there is
	var n := 0
	while n < 60:
		var L := better(); if L.is_empty(): break
		L.sort_custom(func(p, q): return worth(p) > worth(q)); put_on(L[0], wearer(L[0])); n += 1
	if n: save()
	return n

func drop(luck: float) -> void:
	var it := make(luck); pity[0] += 1; pity[1] += 1 # bad luck ends: epic after 25, legendary after 100 finds without one
	if pity[1] >= 100: it = make_rare(4)
	elif pity[0] >= 25 and it.r < 3: it = make_rare(3)
	if it.r >= 3: pity[0] = 0
	if it.r == 4: pity[1] = 0
	say({k = "loot", it = it}); take(it)

var gain_now := 0.0 # how much stronger the last find made its bearer
func take(it: Dictionary) -> void:
	if haul: haul.items.append(it)
	if it.r == 4:
		did("legend"); did("leg_" + it.leg)
		if done("leg_" + it.leg) == 1: refresh(); say({k = "relict", n = it.leg})
	if opts.auto and it.r < 3:
		for w in ([worn[it.h]] if it.s < 2 else party.map(func(q): return worn[q])): # a deeper find is melted into the piece that was worked on
			var own = w[it.s]
			if own != null and own.get("keep", false) and own.il < it.il: own.il = it.il; title(own); scrap_it(it); refresh(); say({k = "grown", n = own.n}); return
	var h := wearer(it)
	if opts.auto and h >= 0 and not (worn[h][it.s] != null and worn[h][it.s].get("keep", false)):
		var was := strength(h); put_on(it, h); gain_now = strength(h) / maxf(was, 1) - 1
	elif it.r < opts.scrap and h < 0: scrap_it(it)
	else: bag.append(it)
	if not quiet and it.r >= 3: found.emit(it)
	gain_now = 0.0
	while bag.size() > BAG: # full: the least useful piece goes to the forge
		var w := 0
		var use := func(q: Dictionary) -> float: return q.r * 100 + q.il + (1e6 if q.get("keep", false) else 0.0)
		for i in bag.size(): if use.call(bag[i]) < use.call(bag[w]): w = i
		scrap_it(bag[w]); bag.remove_at(w)

func put_on(it: Dictionary, h: int) -> void:
	var old = worn[h][it.s]; worn[h][it.s] = it; bag.erase(it)
	if old != null:
		if it.up == 0 and old.up > 0: shards += upgrade_shards(old) * old.up / 3
		if opts.auto and old.r < 4 and old.r <= opts.scrap and not old.get("keep", false): scrap_it(old)
		else: bag.append(old)
	refresh()

## The two choices on an item card. The piece may have left the bag while the card was open.
func wear(it: Dictionary, h: int) -> bool:
	if not it in bag or it.s < 2 and it.h != h: return false
	put_on(it, h); return true
func salvage(it: Dictionary) -> bool:
	if not it in bag: return false
	bag.erase(it); scrap_it(it); return true

func scrap_it(it: Dictionary) -> void:
	shards += [1, 2, 5, 14, 40][it.r]; count("salvage"); for r in it.get("ru", []): runes[r] = int(runes.get(r, 0)) + 1
	if rng.randf() < [0.0, 0.02, 0.12, 0.5, 1.0][it.r]: find_stone(2 if it.r == 4 else 1)

func upgrade_gold(it: Dictionary) -> float:
	return 26 * pow(1.13, it.il) * (1 + 0.03 * it.il) * pow(1.42, it.up)
func upgrade_shards(it: Dictionary) -> int:
	return ceili((it.r + 1) * (it.up + 1) * 0.6)
func upgrade(it: Dictionary) -> bool:
	if it.up >= top_up() or gold < upgrade_gold(it) or shards < upgrade_shards(it): return false
	gold -= upgrade_gold(it); shards -= upgrade_shards(it); it.up += 1; count("up"); refresh(); return true

## Spends gold and shards on whatever the party wears, cheapest first.
func forge_all() -> int:
	var n := 0
	while n < 200:
		var b = null
		for h in party: for it in worn[h]: if it != null and it.up < top_up() and gold >= upgrade_gold(it) and shards >= upgrade_shards(it) and (b == null or upgrade_gold(it) < upgrade_gold(b)): b = it
		if b == null or not upgrade(b): break
		n += 1
	return n

# --- the workshop ------------------------------------------------------------------------------
## Every property sits on one of two sides and in one of five tiers. The tier follows from the value alone, so old finds have one too.
func tier(k: String, v: float) -> int: # 1 = best
	var t := 0
	for i in range(1, 5): if v / AFFIX[k][2] >= SPAN[i] - 0.001: t = i
	return 5 - t
func top_tier(il: int) -> int: # index of the best tier an item level allows, 0 = weakest
	var t := 0
	for i in 5: if il >= TIER_AT[i]: t = i
	return t
func value(k: String, t: int) -> float:
	return clampf(snappedf(AFFIX[k][2] * rng.randf_range(SPAN[t], SPAN[t + 1]), 0.001), AFFIX[k][2] * SPAN[t], AFFIX[k][2] * (SPAN[t + 1] - 0.002))
func side(it: Dictionary, s: int) -> int: # how many properties are on a side
	return it.af.keys().filter(func(k): return AFFIX[k][3] == s).size()
func room(it: Dictionary, s: int) -> bool:
	return it.af.size() < ROOM[it.r] and side(it, s) < ceili(ROOM[it.r] / 2.0)
func fits(it: Dictionary, k: String) -> bool:
	return it.s in AFFIX[k][6]

func roll(it: Dictionary, tag := "") -> bool: # one more property, if there is room
	var ks: Array = AFFIX.keys().filter(func(k): return not it.af.has(k) and fits(it, k) and room(it, AFFIX[k][3]) and (tag == "" or AFFIX[k][4] == tag))
	if ks.is_empty(): return false
	var sum := 0.0; for k in ks: sum += AFFIX[k][5]
	var x := rng.randf() * sum; var got: String = ks[-1]
	for k in ks:
		x -= AFFIX[k][5]
		if x <= 0: got = k; break
	var best_t := top_tier(it.il); var t := best_t
	if tag == "": # the better the rarer
		var w := 0.0; for i in best_t + 1: w += 6 - i
		w *= rng.randf(); t = 0
		while t < best_t and w > 6 - t: w -= 6 - t; t += 1
	it.af[got] = value(got, t); return true

func held(it: Dictionary, k: String) -> bool:
	return it.get("hold", "") == ["pre", "suf"][AFFIX[k][3]]
func reroll(it: Dictionary, tag := "") -> void:
	for k in it.af.keys(): if not held(it, k): it.af.erase(k)
	if not it.af.has(it.get("bench", "")): it.erase("bench")
	if tag: roll(it, tag)
	var n: int = ROOM[it.r] - int(it.r < 4 and rng.randf() < 0.5)
	while it.af.size() < n and roll(it): pass
	it.erase("hold")

func title(it: Dictionary) -> void:
	it.n = WARES[it.s][it.h][mini(2, it.il / 20)] if it.s < 2 else RINGS[it.r]
	if it.leg != "": it.n += " " + LEGEND[it.leg][0]
	elif it.get("set", "") != "": it.n += " " + SETS[it.set][0]

## Between these two calls everything that is found is written down and shown as one.
func open_haul() -> void:
	haul = {ash = ash, shards = shards, stones = stones.duplicate(), runes = runes.duplicate(), frags = frags.duplicate(), items = []}
func close_haul() -> void:
	var W := haul; haul = {}; if W.is_empty(): return
	var Q := {k = "spoils", ash = ash - W.ash, shards = shards - W.shards, stones = {}, runes = {}, frags = {}, items = W.items}
	for k in stones: if int(stones[k]) > int(W.stones.get(k, 0)): Q.stones[k] = int(stones[k]) - int(W.stones.get(k, 0))
	for k in runes: if int(runes[k]) > int(W.runes.get(k, 0)): Q.runes[k] = int(runes[k]) - int(W.runes.get(k, 0))
	for i in frags.size(): if int(frags[i]) > int(W.frags[i]): Q.frags[i] = int(frags[i]) - int(W.frags[i])
	if Q.items or Q.ash > 0 or Q.shards > 0 or Q.stones or Q.runes or Q.frags: say(Q)
func find_stone(n := 1) -> void:
	if record < STONES_AT: return
	var sum := 0.0; for k in STONES: sum += STONES[k][2]
	for i in n: if rng.randf() < 0.08 * camp[3]: n += 1
	for i in n:
		var x := rng.randf() * sum
		for k in STONES:
			x -= STONES[k][2]
			if x <= 0: stones[k] = int(stones.get(k, 0)) + 1; did("stone"); if haul.is_empty(): say({k = "stone", n = k})
			if x <= 0: break
func find_rune(n := 1) -> void:
	if record < RUNES_AT: return
	for i in n:
		var r: String = RUNES.keys()[rng.randi() % RUNES.size()] + ("2" if record > 60 and rng.randf() < 0.25 else "1")
		runes[r] = int(runes.get(r, 0)) + 1; did("rune"); if haul.is_empty(): say({k = "runefound", n = r})
func set_rune(it: Dictionary, r: String) -> bool:
	if not mine(it) or runes.get(r, 0) < 1 or it.get("ru", []).size() >= it.get("so", 0) or it.get("ru", []).any(func(q): return q.left(-1) == r.left(-1)): return false
	runes[r] -= 1; it.ru = it.get("ru", []) + [r]; worked(it); return true
func free_rune(it: Dictionary, i: int) -> bool: # costs nothing
	if not mine(it) or i >= it.get("ru", []).size(): return false
	var r: String = it.ru[i]; it.ru.remove_at(i); runes[r] = int(runes.get(r, 0)) + 1; refresh(); save(); return true
func melt_rune(k: String) -> int: # three of a level become one of the next: the new level, or 0
	for l in range(1, 5):
		var r := k + str(l)
		if runes.get(r, 0) >= 3: runes[r] -= 3; runes[k + str(l + 1)] = int(runes.get(k + str(l + 1), 0)) + 1; count("craft"); save(); return l + 1
	return 0
func best_rune(k: String) -> int: # highest level at hand
	for l in range(5, 0, -1): if runes.get(k + str(l), 0) > 0: return l
	return 0
func swap_stones(k: String) -> String: # three alike for a random other one
	if stones.get(k, 0) < 3: return ""
	stones[k] -= 3; var ks: Array = STONES.keys().filter(func(q): return q != k); var sum := 0.0; for q in ks: sum += STONES[q][2]
	var x := rng.randf() * sum; var got: String = ks[-1]
	for q in ks:
		x -= STONES[q][2]
		if x <= 0: got = q; break
	stones[got] = int(stones.get(got, 0)) + 1; save(); return got

## Goes on with one stone until the property is there in this tier or better. Returns [stones used, found].
func roll_until(k: String, it: Dictionary, want: String, t: int, most := 50) -> Array:
	var n := 0; var keep_p := persist; persist = false
	while n < most and refuses(k, it) == "" and use_stone(k, it) != "":
		n += 1
		if it.af.has(want) and tier(want, it.af[want]) <= t: break
	persist = keep_p; if n: save()
	return [n, it.af.has(want) and tier(want, it.af[want]) <= t]
func has_all(cost: Dictionary) -> bool:
	return cost.keys().all(func(k): return stones.get(k, 0) >= cost[k])
func pay(cost: Dictionary) -> void:
	for k in cost: stones[k] -= cost[k]
func mine(it) -> bool: # still in the bag or worn
	return it != null and (it in bag or worn.any(func(w): return it in w))

## Why a stone does not work on a piece, or nothing.
func refuses(k: String, it: Dictionary) -> String:
	if it.get("sealed", false): return "Verdorbene Stücke nehmen keinen Stein mehr an."
	if stones.get(k, 0) < 1: return "Davon hast du keinen."
	var free: Array = it.af.keys().filter(func(a): return not held(it, a))
	match k:
		"funke": if it.r != 0: return "Nur für gewöhnliche Stücke."
		"wandel": if it.r != 1: return "Nur für magische Stücke."
		"krone": if it.r != 1: return "Nur für magische Stücke."
		"laeuter": if it.r != 2: return "Nur für seltene Stücke."
		"wirr", "herz": if it.r < 2: return "Erst ab Selten."
		"fuege": if not (room(it, 0) or room(it, 1)): return "Hier ist kein Platz mehr."
		"bohr":
			if it.r < 1: return "Erst ab Magisch."
			if it.get("so", 0) >= (1 if it.r == 1 else 2): return "Mehr Fassungen trägt das Stück nicht."
		"tilg": if free.is_empty(): return "Hier gibt es nichts zu entfernen."
		"richt": if it.af.is_empty(): return "Hier gibt es keine Werte."
		_:
			if it.r < 1: return "Erst ab Magisch."
			if not AFFIX.keys().any(func(a): return AFFIX[a][4] == k and fits(it, a) and it.get("hold", "") != ["pre", "suf"][AFFIX[a][3]]): return "Diese Essenz passt nicht zu diesem Stück."
	return ""

func use_stone(k: String, it: Dictionary) -> String: # what happened: "" = refused
	if not mine(it) or refuses(k, it) != "": return ""
	stones[k] -= 1; var out := "neu"
	match k:
		"funke": it.r = 1; reroll(it)
		"wandel", "wirr": reroll(it)
		"krone": it.r = 2; roll(it)
		"fuege": roll(it)
		"laeuter": it.r = 3
		"bohr": it.so = it.get("so", 0) + 1
		"tilg":
			var free: Array = it.af.keys().filter(func(a): return not held(it, a)); var a: String = free[rng.randi() % free.size()]
			it.af.erase(a); it.erase("hold"); if it.get("bench", "") == a: it.erase("bench")
		"richt": for a in it.af: it.af[a] = maxf(it.af[a], value(a, 4)) if it.af[a] > AFFIX[a][2] * SPAN[5] else value(a, 5 - tier(a, it.af[a]))
		"herz": out = corrupt(it)
		_: it.r = maxi(2, it.r); reroll(it, k)
	worked(it); return out

func corrupt(it: Dictionary) -> String:
	it.sealed = true; it.erase("hold"); var x := rng.randf()
	if x < 0.25: # one more than there is room for
		var ks: Array = AFFIX.keys().filter(func(k): return not it.af.has(k) and fits(it, k)); var k: String = ks[rng.randi() % ks.size()]
		it.af[k] = value(k, top_tier(it.il)); return "mehr"
	if x < 0.5: for k in it.af: it.af[k] = snappedf(it.af[k] * 1.3, 0.001)
	elif x < 0.6 and it.leg == "": it.leg = HEIR[it.h] if it.s == 0 else any_leg(it.il); did("leg_" + it.leg); return "macht"
	elif x < 0.8: return "nichts"
	else: reroll(it); return "wirr"
	return "stark"

func worked(it: Dictionary) -> void:
	it.keep = true; title(it); count("craft"); refresh(); save()

## A property of your own choice: one tier below the best, and only one on each piece.
func bench_why(it: Dictionary, k: String) -> String:
	if it.get("sealed", false): return "Verdorbene Stücke nehmen keinen Stein mehr an."
	if it.r < 1: return "Erst ab Magisch."
	if it.af.has(k): return "Hat das Stück schon."
	var q := it.duplicate(true); q.af.erase(q.get("bench", ""))
	if not room(q, AFFIX[k][3]): return "Kein Präfix mehr frei." if AFFIX[k][3] == 0 else "Kein Suffix mehr frei."
	return "" if has_all(BENCH) else "Dafür fehlen Steine."
func bench(it: Dictionary, k: String) -> bool:
	if not mine(it) or not fits(it, k) or bench_why(it, k) != "": return false
	pay(BENCH); it.af.erase(it.get("bench", "")); it.bench = k; it.af[k] = value(k, maxi(0, top_tier(it.il) - 1)); worked(it); return true
func hold_side(it: Dictionary, s: String) -> bool: # the next stone leaves this side alone
	if not mine(it) or it.get("sealed", false) or it.r < 2 or it.get("hold", "") != "" or side(it, int(s == "suf")) == 0 or not has_all(HOLD): return false
	pay(HOLD); it.hold = s; worked(it); return true

## Brings a beloved piece up to the depth already reached, for a third of what forging it anew would cost.
func raise_gold(it: Dictionary) -> float:
	var q := {il = best, up = 0}; var g := 0.0
	for u in it.up + 1: q.up = u; g += upgrade_gold(q)
	return g * 0.3
func raise_shards(it: Dictionary) -> int:
	return ceili((it.r + 1) * maxi(0, best - it.il) * 0.2)
func raise(it: Dictionary) -> bool:
	if not mine(it) or it.il >= best or gold < raise_gold(it) or shards < raise_shards(it): return false
	gold -= raise_gold(it); shards -= raise_shards(it); it.il = best; it.keep = true; title(it); did("raise"); refresh(); save(); return true

# --- journeys and tasks ------------------------------------------------------------------------
func trip_len(k: int, h := -1) -> float:
	return TRIPS[k][1] * (1 - 0.08 * camp[2]) * (1 - GIFT[5][1] if h == 5 else 1.0)
func trip_slots() -> int:
	return 1 if record < 31 else 2
func send_off(h: int, k: int) -> bool:
	if h in party or not known(h) or away(h) or trips.size() >= trip_slots(): return false
	trips.append({h = h, k = k, start = Time.get_unix_time_from_system()}); save(); return true
func trip_left(t: Dictionary) -> float:
	return maxf(0, trip_len(t.k, t.h) - (Time.get_unix_time_from_system() - t.start))
func come_home(t: Dictionary) -> Dictionary: # {gold, items, shards, stones, runes}
	if not t in trips or trip_left(t) > 0: return {}
	var k: int = t.k; var h: int = t.h; var g: float = foe_gold(maxi(1, record - 3)) * [150, 700, 3200][k] * (1 + GIFT[2][1] if h == 2 else 1.0); gold += g; did("trip"); trips.erase(t); var got: Array = []
	for i in [0, 1, 3][k] + int(h == 3):
		var it := make([1, 2, 3][k], record)
		if k == 2 and i == 0: for n in 60: if it.r < 2: it = make(3, record) # the long way is always worth it
		got.append(it); take(it)
	var s0 := stones.duplicate(); var r0 := runes.duplicate(); var sh: int = [4, 14, 45][k] * (1 + record / 30) if h == 0 else 0; shards += sh
	learn(h, foe_xp(record) * [40, 160, 600][k]); find_stone([1, 3, 8][k] + (k + 1 if h == 1 else 0)); find_rune([0, 1, 2][k] + (maxi(1, k) if h == 4 else 0)); save()
	var more := func(now: Dictionary, was: Dictionary) -> Dictionary:
		var d := {}
		for n in now: if now[n] > was.get(n, 0): d[n] = now[n] - was.get(n, 0)
		return d
	return {gold = g, items = got, shards = sh, stones = more.call(stones, s0), runes = more.call(runes, r0)}

func fill_tasks() -> void:
	while tasks.size() < 3:
		var ks: Array = TASKS.keys().filter(func(k): return not tasks.any(func(t): return t.k == k))
		ks = ks.filter(func(k): return record >= {"boss": 8, "react": 14, "craft": 14, "brk": 21, "heal": 6}.get(str(k), 0)) # only what can be done already
		var k: String = ks[rng.randi() % ks.size()]
		tasks.append({k = k, n = int(TASKS[k][1] * (1 + 0.1 * mini(tasks_done, 30))), have = 0})
func did(k: String, n := 1) -> void:
	tally[k] = int(tally.get(k, 0)) + n
func done(k: String) -> int:
	return record if k == "record" else int(tally.get(k, 0))
func kind(id: String) -> String:
	var k := id.get_slice("_", 0); return KIND.get(k, k)
func rank(k: String) -> int:
	var n := done("beast_" + k); var r := 0
	while r < 5 and n >= RANKS[r]: r += 1
	return r

func feat_ready(i: int) -> bool:
	var g: int = feats.get(FEATS[i][2], 0); return g < 5 and done(FEATS[i][2]) >= FEATS[i][3][g]
func feat_gift(i: int) -> Array: # shards, ash
	var g: int = mini(4, feats.get(FEATS[i][2], 0)); return [[10, 25, 60, 150, 400][g], [0, 1, 3, 8, 20][g]]
func claim_feat(i: int) -> bool:
	if not feat_ready(i): return false
	var r := feat_gift(i); shards += r[0]; ash += r[1]; feats[FEATS[i][2]] = int(feats.get(FEATS[i][2], 0)) + 1; save(); return true

func goal_ready() -> bool:
	return goals < GOALS.size() and record >= GOALS[goals][0]
func claim_goals() -> int:
	var n := 0
	while goal_ready():
		goals += 1; n += 1; award(GOALS[goals - 1][3])
	if n: save()
	return n
func award(R: Array) -> void:
	match R[0]:
		"shards": shards += R[1]
		"ash": ash += R[1]
		"stone": find_stone(R[1])
		"rune": find_rune(R[1])
		"key": keys += R[1]
		"item": take(make_rare(R[1]))
func make_rare(r: int) -> Dictionary: # a piece of a given rarity
	var il := maxi(base(), best); var it := make(1.0, il); while it.r != r: it = make(30.0 if r > 2 else 3.0, il)
	return it

func today() -> int: # days by the clock of the player
	return int((Time.get_unix_time_from_system() + Time.get_time_zone_from_system().bias * 60) / 86400)
func gift_ready() -> bool: # a clock set back brings nothing
	return record >= 5 and today() > daily.day
func take_gift():
	if not gift_ready(): return null
	var g: Array = GIFTS[daily.n % 7]; daily = {day = today(), n = daily.n + 1}
	if g[0] == "shards": shards += g[1] + record / 4; save(); return g[1] + record / 4
	var it := make_rare(g[1]); take(it); save(); return it

func count(k: String) -> void:
	did(k)
	for t in tasks: if t.k == k and t.have < t.n: t.have += 1
func task_reward() -> Array: # gold, shards
	return [foe_gold(best) * 60, 6 + record / 8]
func claim(i: int) -> bool:
	if tasks[i].have < tasks[i].n: return false
	var r := task_reward(); gold += r[0]; shards += r[1]; tasks_done += 1; did("task"); find_stone(); tasks.remove_at(i); fill_tasks(); save(); return true

# --- the gate of ash ---------------------------------------------------------------------------
func buy_boon(k: String) -> bool:
	if boon(k) >= BOONS[k][4] or ash < boon_cost(k): return false
	ash -= boon_cost(k); boons[k] = boon(k) + 1; refresh(); save(); return true

## Levels, talents, gold and depth burn away. What is worn stays, but only as strong as the new beginning.
func gate() -> void:
	leave_hall(false); leave_lab(); leave_trek(true); break_night()
	var T: float = tally.get("time", 0.0); var known_time := runs == 0 or tally.has("since"); annals.append({f = best, a = reward(), t = int(T - float(tally.get("since", 0.0))) if known_time else 0})
	if annals.size() > ANNALS: annals.pop_front()
	tally.since = T; tally.fresh = T; did("gate"); way = {}; ash += reward(); oath = ""; tally.fight = 0; runs += 1; gold = 0; shop = {}; lvl = [1, 1, 1, 1, 1, 1]; xp = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]; tree = [[], [], [], [], [], []]; grown = [null, null, null, null, null, null]
	stage = 1 + 5 * boon("pfad"); best = stage; opts.push = true; retry = 0; grudge = 0
	for h in 6: lvl[h] = maxi(1, stage / 2)
	for h in 6: for it in worn[h]: if it != null: it.il = mini(it.il, stage + 4 + it.r * 3)
	for it in bag: it.il = mini(it.il, stage + 4 + it.r * 3)
	begin(); save()

# --- time without the player -------------------------------------------------------------------
## Plays up to twenty minutes for real, then adds the rest at the measured pace.
func catch_up(sec: float) -> Dictionary:
	leave_hall(false); leave_lab(); leave_trek(true); break_night(); leave_trial(); sec = minf(sec, away_limit()); var total := int(sec / TICK); var n := mini(total, 12000); quiet = true; asleep = true
	var g := gold; var s := stage; var l: int = lvl[party[0]]; var b := bag.size(); var half := 0.0; var xh := 0.0; var got := 0.0
	for i in n:
		if i == n / 2: half = gold; xh = lvl[party[0]]
		tick()
	if total > n:
		got = maxf(0, gold - half) / (n - n / 2) * (total - n) * 0.75; gold += got # playing yourself pays more
		var x := foe_xp(stage) * (total - n) * TICK * 0.45
		for h in 6: if known(h): learn(h, x * (1.0 if h in party else yard_share()))
		for i in mini(40, int((total - n) * TICK / 240)): take(make(1.0)); find_stone()
		for i in mini(4000, (total - n) / 40): tick() # with the new strength
	quiet = false; asleep = false; events = []
	return {sec = sec, gold = gold - g, stages = stage - s, levels = lvl[party[0]] - l, items = bag.size() - b}

const KEYS := ["places", "trail", "rival", "rival_in", "heads", "stones", "runes", "gold", "shards", "ash", "stage", "best", "record", "runs", "party", "lvl", "xp", "tree", "master", "orders", "worn", "bag", "boons", "trips", "tasks", "tasks_done", "opts", "retry", "tally", "feats", "daily", "goals", "favor", "seen", "grudge", "pity", "relics", "seals", "keys", "maze", "ascent", "maps", "atlas", "gifts", "frags", "trophies", "camp", "shop", "bond", "way", "annals", "oath", "longest", "torches", "owed", "weekly"]
func base() -> int: # the floor of the descent, wherever they fight right now
	return duel.back if duel else (lab.back if lab else (trek.back if trek else (night.back if night else (trial.back if trial else stage))))
func pack() -> Dictionary:
	var d := {v = 1, time = Time.get_unix_time_from_system(), heard = heard.keys()}
	for k in KEYS: d[k] = get(k)
	if aside(): d.stage = base()
	if night: # between two hours the pot is theirs; in the middle of one the torch comes back
		if night.at == "fight": d.torches = {day = torches.day, n = torches.n + 1}
		else: d.owed = night.pot
	if trek: # closing the game in the middle of a map costs nothing
		if trek.lord < 0: d.maps = maps + [trek.m]
		else: d.frags = frags.duplicate(); for k in Trek.cost(trek.lord): d.frags[k] += Trek.cost(trek.lord)[k]
	return d

## Written beside the old file first, and the last good one stays as a second copy.
func save() -> void:
	if not persist: return
	var f := FileAccess.open(SAVE + ".tmp", FileAccess.WRITE)
	if f == null: return
	var ok := f.store_string(JSON.stringify(pack(), "", false, true)); f.close()
	if not ok: return # the disk is full: keep what is there
	if FileAccess.file_exists(SAVE): DirAccess.rename_absolute(SAVE, SAVE + ".bak")
	DirAccess.rename_absolute(SAVE + ".tmp", SAVE)

## The save as text the player can keep or carry to another device.
func to_code() -> String:
	var raw := JSON.stringify(pack(), "", false, true).to_utf8_buffer(); var z := raw.compress(FileAccess.COMPRESSION_GZIP)
	return "AW1:%s:%s" % [raw.get_string_from_utf8().md5_text().left(8), Marshalls.raw_to_base64(z)]
func from_code(tx: String) -> Dictionary:
	var p := tx.strip_edges().split(":")
	if p.size() != 3 or p[0] != "AW1" or p[2].length() > 400000: return {}
	var z := Marshalls.base64_to_raw(p[2]); if z.size() < 20 or z[0] != 0x1f or z[1] != 0x8b: return {}
	var raw := z.decompress_dynamic(4000000, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
	if raw.md5_text().left(8) != p[1]: return {}
	return read(raw)

func read(tx: String) -> Dictionary: # {} unless the text is a save that this version understands
	var j := JSON.new()
	if j.parse(tx) != OK or not j.data is Dictionary: return {}
	return j.data if sound(j.data) else {}

## Every value must have the shape the game relies on; a damaged or tampered save is refused as a whole.
func sound(d: Dictionary) -> bool:
	for k in ["gold", "shards", "ash", "stage", "best", "record", "runs", "tasks_done", "retry", "time"]: if not d.get(k) is float or is_nan(d[k]) or is_inf(d[k]) or d[k] < (-10.0 if k == "retry" else 0.0) or k in ["stage", "best", "record"] and d[k] > 1e5: return false
	for k in ["party", "lvl", "xp", "orders", "worn", "bag", "trips", "tasks", "heard"]: if not d.get(k) is Array: return false
	for k in ["boons", "opts"]: if not d.get(k) is Dictionary: return false
	var num := func(v, lo: float, hi: float) -> bool: return v is float and v >= lo and v <= hi
	if d.has("favor") and not num.call(d.favor, 0, FAVOR): return false
	var rune_ok := func(r) -> bool: return r is String and RUNES.has(r.left(-1)) and r.right(1) in ["1", "2", "3", "4", "5"]
	if d.has("stones") and not (d.stones is Dictionary and d.stones.keys().all(func(k): return STONES.has(k) and num.call(d.stones[k], 0, 1e9))): return false
	if d.has("runes") and not (d.runes is Dictionary and d.runes.keys().all(func(k): return rune_ok.call(k) and num.call(d.runes[k], 0, 1e9))): return false
	if d.has("tree") and not (d.tree is Array and d.tree.size() == 6 and d.tree.all(func(q): return q is Array and q.size() < 1e5 and q.all(func(n): return num.call(n, 0, Stars.N.size() - 1) and n == floorf(n)))): return false
	for k in ["keys", "maze"]: if d.has(k) and not num.call(d[k], 0, 1e4): return false
	if d.has("maps") and not (d.maps is Array and d.maps.size() <= MAPS_MAX + 1 and d.maps.all(func(m): return m is Dictionary and num.call(m.get("t"), 1, Trek.PLACES.size()) and num.call(m.get("r"), 0, 3) and m.get("af") is Dictionary and m.af.keys().all(func(k): return Trek.RISKS.has(k) and num.call(m.af[k], 0, 200)))): return false
	if d.has("atlas") and not (d.atlas is Array and d.atlas.size() == Trek.PLACES.size() and d.atlas.all(func(v): return num.call(v, 0, 2))): return false
	if d.has("gifts") and not (d.gifts is Dictionary and d.gifts.keys().all(func(k): return Trek.GIFTS.has(k) and num.call(d.gifts[k], 0, Trek.GIFTS[k][3]))): return false
	for k in ["frags", "trophies"]: if d.has(k) and not (d[k] is Array and d[k].size() == (6 if k == "frags" else 4) and d[k].all(func(v): return num.call(v, 0, 1e6))): return false
	if d.has("ascent") and not (d.ascent is Array and d.ascent.size() == 6 and d.ascent.all(func(q): return q is Array and q.size() == 2 and num.call(q[0], -1, 1) and q[1] is Array and q[1].size() <= 4 and (q[0] >= 0 or q[1].is_empty()) and q[1].all(func(n): return num.call(n, 0, 5) and n == floorf(n)))): return false
	if d.has("bond") and not (d.bond is Array and d.bond.size() in [0, 2] and d.bond.all(func(q): return num.call(q, 0, 5))): return false
	if d.has("oath") and not (d.oath is String and (d.oath == "" or OATHS.has(d.oath))): return false
	if d.has("annals") and not (d.annals is Array and d.annals.size() <= ANNALS and d.annals.all(func(v): return v is Dictionary and num.call(v.get("f"), 1, 1e6) and num.call(v.get("a"), 0, 1e12) and num.call(v.get("t"), 0, 1e12))): return false
	if d.has("way") and not (d.way is Dictionary and (d.way.is_empty() or num.call(d.way.get("b"), 0, 1e5) and OMENS.has(d.way.get("o")) and PRIZE.has(d.way.get("p")) and num.call(d.way.get("hard"), 0, 1))): return false
	if d.has("grudge") and not num.call(d.grudge, 0, 1e6): return false
	if d.has("pity") and not (d.pity is Array and d.pity.size() == 2 and d.pity.all(func(v): return num.call(v, 0, 1000))): return false
	if d.has("relics") and not (d.relics is Array and d.relics.size() == 7 and d.relics.all(func(v): return num.call(v, 0, 1000))): return false
	if d.has("seals") and not (d.seals is Dictionary and num.call(d.seals.get("day"), 0, 1e9) and num.call(d.seals.get("n"), 0, SEALS * 2)): return false
	if d.has("torches") and not (d.torches is Dictionary and num.call(d.torches.get("day"), 0, 1e9) and num.call(d.torches.get("n"), 0, TORCHES + 1)): return false
	if d.has("heads") and not num.call(d.heads, 0, 1e6) or d.has("rival_in") and not num.call(d.rival_in, 0, 100): return false
	if d.has("rival") and not (d.rival is Dictionary and (d.rival.is_empty() or num.call(d.rival.get("k"), 0, RIVALS.size() - 1) and TRAITS.has(d.rival.get("t")) and num.call(d.rival.get("n"), 0, RIVAL_TOP) and num.call(d.rival.get("hp"), 0, 1) and num.call(d.rival.get("met"), 0, 1e6) and num.call(d.rival.get("purse", 0.0), 0, 1e300))): return false
	if d.has("weekly") and not (d.weekly is Dictionary and ["w", "floor"].all(func(k): return num.call(d.weekly.get(k), 0, 1e6)) and ["best", "top"].all(func(k): return num.call(d.weekly.get(k), 0, TRIAL_N)) and num.call(d.weekly.get("paid"), 0, PRIZES.size())): return false
	if d.has("longest") and not num.call(d.longest, 0, DAWN): return false
	if d.has("owed") and not (d.owed is Dictionary and d.owed.keys().all(func(k): return k in POT and num.call(d.owed[k], 0, 1e7))): return false
	if d.has("places") and not (d.places is Dictionary and d.places.keys().all(func(k): return PLACES.has(k) and num.call(d.places[k], 0, 1e7))): return false
	if d.has("trail") and not num.call(d.trail, 2, 99): return false
	if d.has("goals") and not (d.goals is float and d.goals >= 0 and d.goals <= GOALS.size()): return false
	for k in ["tally", "feats", "daily", "seen"]: if d.has(k) and not d[k] is Dictionary: return false
	if d.stage < 1 or d.best < d.stage and d.best < 1 or d.party.is_empty() or d.party.size() > 4: return false
	if d.has("master") and not (d.master is Array and d.master.size() == 6 and d.master.all(func(v): return num.call(v, -1, 1))): return false
	for h in d.party: if not num.call(h, 0, 5) or d.party.count(h) > 1: return false
	for k in ["lvl", "xp", "orders", "worn"]: if d[k].size() != 6: return false
	var item := func(it) -> bool:
		if not it is Dictionary: return false
		if not (num.call(it.get("s"), 0, 2) and num.call(it.get("r"), 0, 4) and num.call(it.get("il"), 0, 1e6) and num.call(it.get("up"), 0, 15) and num.call(it.get("h"), -1, 5) and (it.s == 2 or it.h >= 0)): return false
		if not (it.get("af") is Dictionary and it.get("leg") is String and it.get("n") is String and (it.leg == "" or LEGEND.has(it.leg)) and it.get("set", "") is String and (it.get("set", "") == "" or SETS.has(it.set))): return false
		if not (it.get("keep", false) is bool and it.get("sealed", false) is bool and it.get("hold", "") in ["", "pre", "suf"] and (it.get("bench", "") is String and (it.get("bench", "") == "" or AFFIX.has(it.bench)))): return false
		if not (num.call(it.get("so", 0.0), 0, 2) and it.get("ru", []) is Array and it.get("ru", []).size() <= it.get("so", 0.0) and it.get("ru", []).all(rune_ok)): return false
		for a in it.af: if not AFFIX.has(a) or not num.call(it.af[a], 0, 5): return false
		return true
	if d.has("camp") and not (d.camp is Array and d.camp.size() == 6 and range(6).all(func(i): return num.call(d.camp[i], 0, CAMP[i][2]))): return false
	if d.has("shop") and not (d.shop is Dictionary and (d.shop.is_empty() or num.call(d.shop.get("t"), 0, 1e12) and num.call(d.shop.get("n"), 0, 1000) and d.shop.get("goods") is Array and d.shop.goods.size() <= 8 and d.shop.goods.all(func(g): return g is Dictionary and g.get("k") in ["gear", "stone", "shards", "rune", "key", "map"] and g.get("sold") is bool and num.call(g.get("c"), 1, 1e6) and num.call(g.get("p"), 1, 1e5) and g.get("n") is String and (g.k != "stone" or STONES.has(g.n)) and (g.k != "rune" or RUNES.has(g.n)) and (g.k != "gear" or g.sold or item.call(g.get("it")))))): return false
	for h in 6:
		if not num.call(d.lvl[h], 1, 1e6) or not num.call(d.xp[h], 0, 1e300): return false
		for part in [["orders", 3, 8]]:
			if not d[part[0]][h] is Array or d[part[0]][h].size() != part[1]: return false
			for v in d[part[0]][h]: if not num.call(v, 0, part[2]): return false
		if not d.worn[h] is Array or d.worn[h].size() != 3: return false
		for it in d.worn[h]: if it != null and not item.call(it): return false
	for it in d.bag: if not item.call(it): return false
	for t in d.trips: if not (t is Dictionary and num.call(t.get("h"), 0, 5) and num.call(t.get("k"), 0, 2) and t.get("start") is float): return false
	for t in d.tasks: if not (t is Dictionary and TASKS.has(t.get("k")) and num.call(t.get("n"), 1, 1e9) and num.call(t.get("have"), 0, 1e9)): return false
	for k in d.boons: if not BOONS.has(k) or not num.call(d.boons[k], 0, 1e6): return false
	for k in d.get("tally", {}): if not num.call(d.tally[k], 0, 1e18): return false
	for k in d.get("feats", {}): if not num.call(d.feats[k], 0, 5): return false
	for k in ["day", "n"]: if d.has("daily") and not num.call(d.daily.get(k), 0, 1e9): return false
	for k in d.heard: if not k is float: return false
	for k in d.opts: if opts.has(k) and not (d.opts[k] is String if opts[k] is String else (d.opts[k] is bool or d.opts[k] is float)): return false
	return true

## A damaged save is taken over piece by piece: whatever is sound stays, only the rest begins anew.
func rescue(tx: String) -> Dictionary:
	var j := JSON.new(); if j.parse(tx) != OK or not j.data is Dictionary: return {}
	var d: Dictionary = j.data; for k in ["stage", "best", "record"]: if not d.get(k) is float or not d[k] >= 1 or d[k] > 1e5: return {}
	var gear: Array = (d.bag if d.get("bag") is Array else []).duplicate(); if d.get("worn") is Array: for q in d.worn: if q is Array: gear.append_array(q)
	for it in gear:
		if not it is Dictionary or not it.get("af") is Dictionary: continue
		for a in it.af.keys(): if not AFFIX.has(a): it.af.erase(a)
		for q in [["leg", LEGEND], ["set", SETS], ["bench", AFFIX]]: if it.has(q[0]) and not (it[q[0]] is String and q[1].has(it[q[0]])): it[q[0]] = ""
	var w: Dictionary = blank.duplicate(true)
	for k in ["record", "best", "stage"] + w.keys(): if d.has(k): graft(w, w, k, d[k], 3)
	return w if sound(w) else {}
func graft(w: Dictionary, into, k, v, deep: int) -> void:
	var old = into[k]; if old != null and typeof(old) != typeof(v): return
	into[k] = v; if sound(w): return
	into[k] = old; if deep == 0: return
	if v is Dictionary and old is Dictionary:
		for q in v:
			if old.has(q): graft(w, old, q, v[q], deep - 1)
			else:
				old[q] = v[q]; if not sound(w): old.erase(q)
	elif v is Array and old is Array:
		if old.size() == v.size(): for i in v.size(): graft(w, old, i, v[i], deep - 1)
		if old.size() == v.size() and not str(k) == "party": return
		var l := []; into[k] = l
		for q in v: l.append(q); if not sound(w): l.pop_back()
		if not sound(w): into[k] = old

## JSON knows only floats: whole numbers become ints again, except where fractions belong.
func whole(v, keep := false):
	if v is float and not keep and v == floorf(v) and absf(v) < 1e15: return int(v)
	if v is Array: return v.map(func(x): return whole(x, keep))
	if v is Dictionary:
		var o := {}
		for k in v: o[k] = whole(v[k], k in ["af", "start"])
		return o
	return v

## Returns the seconds since the last save, or -1 without a usable save.
const OLD := "user://../Aschenwacht/aschenwacht.json" # on a computer the folder is named after the game, and that had another name until 0.75
func load_save() -> float:
	broken = ""; var old := ProjectSettings.globalize_path(OLD).simplify_path()
	if persist and OS.has_feature("pc") and not FileAccess.file_exists(SAVE) and FileAccess.file_exists(old): DirAccess.copy_absolute(old, SAVE)
	for p in [SAVE, SAVE + ".bak", SAVE + "+", SAVE + ".bak+"]: # both copies as they are, then both again with what can be repaired
		var fix: bool = p.ends_with("+"); p = p.trim_suffix("+"); if not FileAccess.file_exists(p): continue
		var d := rescue(FileAccess.get_file_as_string(p)) if fix else read(FileAccess.get_file_as_string(p))
		if d: if fix: broken = "Der Spielstand war beschädigt und wurde repariert."
		if d: return apply(d)
		if fix: continue
		broken = "Der Spielstand war beschädigt. Die letzte Sicherung wurde geladen." if p == SAVE else "Der Spielstand war beschädigt."
		DirAccess.copy_absolute(p, SAVE + ".kaputt") # kept in case it can still be saved by hand
	return -1

func apply(d: Dictionary) -> float:
	places = {}; find = {}
	duel = {}; lab = {}; trek = {}; night = {}; trial = {}; weekly = {w = 0, floor = 0, best = 0, paid = 0, top = 0}; owed = {}; longest = 0; torches = {day = 0, n = 2}; rival = {}; rival_in = 3; heads = 0; maps = []; atlas = []; for i in Trek.PLACES.size(): atlas.append(0)
	gifts = {}; frags = [0, 0, 0, 0, 0, 0]; trophies = [0, 0, 0, 0]; keys = 0; maze = 0; ascent = [[-1, []], [-1, []], [-1, []], [-1, []], [-1, []], [-1, []]]; relics = [0, 0, 0, 0, 0, 0, 0]; seals = {day = 0, n = 0}
	way = {}; oath = ""; annals = []; bond = []; accord = 0.0; camp = [0, 0, 0, 0, 0, 0]; shop = {}; stones = {}; runes = {}; tally = {}; feats = {}; daily = {day = 0, n = 0}; seen = {}; goals = 0; grudge = 0; favor = 0; pity = [0, 0]
	for k in KEYS:
		if not d.has(k) or k in ["gold", "opts", "xp", "retry", "favor"]: continue
		set(k, whole(d[k]))
	favor = d.get("favor", 0.0); gold = d.gold; xp = d.xp; retry = d.retry
	for k in d.opts: if opts.has(k): opts[k] = whole(d.opts[k], k in ["all", "sfx", "music", "amb", "shake"]) if not (k == "shake" and d.opts[k] is bool) else float(d.opts[k])
	opts.fps = 30 if opts.fps < 45 else (60 if opts.fps < 90 else 120)
	if not d.has("seen") and record >= 10: for k in ["fight", "level", "edda", "tactic", "order", "talent", "forge"]: seen[k] = 1 # played before there was a guide
	grown = [null, null, null, null, null, null]
	if not d.has("maze") and goals > 10: goals += 1; keys = 2 # a milestone was added in between
	if not d.has("tree"): tree = [[], [], [], [], [], []]; for h in 6: spend(h) # talents from before there was a tree
	if not d.has("master"): master = [-1, -1, -1, -1, -1, -1]
	for it in bag: if not it.has("set"): it.set = ""
	for h in 6: for it in worn[h]: if it != null and not it.has("set"): it.set = ""
	heard = {}
	for k in d.heard: heard[int(k)] = true
	for k in STORY: if k > 51 and k <= record: heard[k] = true # was deeper before these were told
	if not d.has("tally"): tally = {task = tasks_done, gate = runs} # saves from before 0.5
	for it in bag + worn[0] + worn[1] + worn[2] + worn[3] + worn[4] + worn[5]: if it != null and it.leg != "" and not tally.has("leg_" + it.leg): tally["leg_" + it.leg] = 1 # found before there was a collection
	if not d.has("trail") and goals > 0: # counted by the shorter list: whoever is past the new ones gets their rewards at once
		var old := GOALS.filter(func(G): return not G[0] in ADDED); var far: int = old[mini(goals, old.size()) - 1][0]; goals = GOALS.filter(func(G): return G[0] <= far).size()
		for G in GOALS: if G[0] in ADDED and G[0] < far: award(G[3])
	trail = 2; first_maps(); fill_tasks(); begin()
	if owed: bank(owed); owed = {}
	return maxf(0, Time.get_unix_time_from_system() - d.time)
