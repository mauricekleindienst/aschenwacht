# Ashwatch

An idle RPG for Android and iPhone, made with Godot 4.5. Up to four of six heroes fight on their own through seven regions.
You decide who comes along, what they wear, which talents they learn and **which tactics they follow**:
every skill has an order that says when to use it ("3 or more foes", "Target afflicted", "Guardian winds up" ...).

- **Reactions:** fire on ice turns to steam, steel shatters ice, lightning overloads fire.
- **Bonds:** two heroes charge up a joint attack; there is one for each of the 15 pairs.
- **Guardians** on every tenth floor wind up for a big blow; freeze them at that moment to interrupt it.
- **Omens** from floor 31 change the rules every ten floors.
- **Loot** in five rarities with properties and legendary powers, a workshop, runes, journeys, a labyrinth and maps.
- **Ash Gate:** start over with lasting boons. The party fights on for up to 8 hours without you.

## Layout
`src/core.gd` rules and save · `src/stage.gd` the fight on screen · `src/hud.gd` menus · `src/main.gd` main loop · `src/snd.gd` sound and music · `src/upd.gd` updates.
`tools/build_music.py` composes and renders the music with a recorded orchestra (`tools/orchestra.py`), `tools/build_sounds.py` mixes the sounds. Where the recordings come from: [docs/SOUNDS.md](docs/SOUNDS.md). `tools/build_sheet.py` puts the small pictures from `art/ui` on one sheet, `tools/build_hd.py` takes the figures, effects and tiles from the HD art of FLARE and packs them tightly, `tools/build_icons.py` frees the icons from their black ground.

## Tests
    GFX=--headless tools/run.sh rules                    # rules, save, tactics
    GFX=--headless tools/run.sh balance hours=8 seed=1   # pacing
    xvfb-run tools/run.sh play state=late monkey=1 time=110   # interface, random touches
    tools/test_update.sh                                 # updater against a stand-in server

## Updates inside the game
`src/upd.gd` asks for the latest GitHub release, checks the SHA-256 of the APK and hands it to Android.
This only works while the repository (`application/config/update_repo` in `project.godot`) is public.
To publish a new version: `tools/release.sh` (instructions in the file). Test: `tools/test_update.sh`.

## Credits
- Figures, portraits, animations, tiles, effects, item icons: FLARE (Free/Libre Action Roleplaying Engine) and its [HD art](https://github.com/flareteam/flare-game-art-src) by Clint Bellanger, Justin Jacobs, Justin Nichol and others, [CC-BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/). The changed pictures in this repository are under the same licence
- Icons: J. W. Bjerk (eleazzaar), CC-BY 3.0 · Frames: Lamoot, CC-BY 3.0 · Fonts: Cinzel, Alegreya Sans (OFL)
- Music: composed for this game. Orchestra: VS Chamber Orchestra CE by Versilian Studios (CC0). Choir, lute, celesta, drums: MuseScore General by S. Christian Collins, after FluidR3 by Frank Wen and FluidR3Mono by Michael Cowgill ([MIT](docs/licenses/MuseScore_General.txt))
- Sounds: mixed for this game from public domain recordings (CC0), listed in [docs/SOUNDS.md](docs/SOUNDS.md)

## Checking and publishing

- Every push to `main` runs the checks (`.github/workflows/test.yml`): texts, rules, save, updater, pacing, random touches, APK build.
- A release is started by hand: Actions > Release > Run workflow. It needs the secrets `ANDROID_KEY_BASE64`, `ANDROID_KEY_USER` and `ANDROID_KEY_PASS` once.
- The game is shown in English only. The lines in the code are German keys; their English text goes into `tools/en.txt`, then run `python3 tools/build_text.py`.
- [Road to 1.0](docs/ROADMAP.md) · [Privacy](docs/PRIVACY.md) · [Play Store and Steam](docs/store/STORE.md)
