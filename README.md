# Aschenwacht

Ein Idle-RPG für Android und iPhone, gebaut mit Godot 4.5. Bis zu vier von sechs Helden kämpfen von selbst durch sieben Regionen.
Der Spieler entscheidet, wer mitkommt, was sie tragen, welche Talente sie lernen und **nach welcher Taktik sie kämpfen**:
Jede Fähigkeit hat einen Befehl, wann sie eingesetzt wird ("Ab 3 Gegnern", "Ziel geschwächt", "Wächter holt aus" ...).

- **Reaktionen:** Feuer auf Eis wird Dampf, Stahl auf Eis splittert, Blitz auf Feuer überlädt.
- **Wächter** auf jeder zehnten Ebene holen aus; wer sie dabei einfriert, unterbricht sie.
- **Omen** ab Ebene 31 ändern alle zehn Ebenen die Regeln.
- **Beute** in fünf Stufen mit Eigenschaften und legendären Kräften, Schmiede, Reisen, Aufträge.
- **Aschetor:** Neubeginn mit dauerhaften Gaben. Kampf läuft bis zu 8 Stunden ohne den Spieler weiter.

## Aufbau
`src/core.gd` Regeln und Spielstand · `src/stage.gd` Kampfbild · `src/hud.gd` Menüs · `src/main.gd` Takt · `src/snd.gd` Ton und Musik · `src/upd.gd` Updates.
`tools/build_music.py` komponiert und rendert die Musik (braucht fluidsynth, FluidR3 GM, ffmpeg).

## Prüfen
    GFX=--headless tools/run.sh rules                    # Regeln, Spielstand, Taktik
    GFX=--headless tools/run.sh balance hours=8 seed=1   # Spieltempo
    xvfb-run tools/run.sh play state=late monkey=1 time=110   # Oberfläche, zufällige Berührungen
    tools/test_update.sh                                 # Updater gegen einen Ersatzserver

## Updates im Spiel
`src/upd.gd` fragt das neueste GitHub-Release ab, prüft die SHA-256-Summe der APK und übergibt sie an Android.
Das klappt nur, wenn das Repository (`application/config/update_repo` in `project.godot`) öffentlich ist.
Neue Version veröffentlichen: `tools/release.sh` (Anleitung in der Datei). Test: `tools/test_update.sh`.

## Quellen
- Figuren, Porträts, Animationen, Kacheln, Effekte, Geräusche: FLARE (Free/Libre Action Roleplaying Engine), CC-BY-SA 3.0
- Symbole: J. W. Bjerk (eleazzaar), CC-BY 3.0 · Rahmen: Lamoot, CC-BY 3.0 · Schriften: Cinzel, Alegreya Sans (OFL)
- Musik: eigene Komposition, Klänge aus FluidR3 GM von Frank Wen (MIT)

## Prüfen und veröffentlichen

- Jeder Push auf `main` startet die Prüfung (`.github/workflows/test.yml`): Texte, Regeln, Spielstand, Updater, Spieltempo, zufällige Berührungen, APK-Bau.
- Ein Release startet man von Hand: Actions > Release > Run workflow. Einmalig nötig sind die Secrets `ANDROID_KEY_BASE64`, `ANDROID_KEY_USER` und `ANDROID_KEY_PASS`.
- Neue Texte stehen auf Deutsch im Code; die englische Zeile kommt in `tools/en.txt`, danach `python3 tools/build_text.py`.
- [Weg zu 1.0](docs/ROADMAP.md) · [Datenschutz](docs/PRIVACY.md)
