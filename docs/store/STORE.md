# Play Store and Steam: what is done and what is missing

As of 0.77.0, 27 December 2026. The stores change their rules; read the linked page again before sending anything in.

## Decide first (cannot be changed later)

- [ ] **Package name** `com.ashwatch.game` in the Play Store. Fixed for good after the first upload. The APK from GitHub keeps its old internal name, so that installed games can still be updated.
- [ ] **Name of the game.** Ashwatch. A web search found no finished game of that name on Steam or Google Play, but two small projects on GitHub ([a browser survival game](https://github.com/Kazjk/Ashwatch), [a tactics game](https://github.com/zenryumaken/best-turn-based-tactics-game-20261213-1600)). The trademark registers (DPMA, EUIPO, USPTO) have **not** been searched.
- [ ] **Price.** The game has no ads and no purchases. On Google Play an app that was free cannot become paid later.
- [ ] **Name of the publisher** shown in the store, and a **contact address** (better a new one than a private one).

## Play Store

### Done
- [x] A version of its own without the updater, without internet access and without the right to install apps. Google [forbids that right for self-updates](https://support.google.com/googleplay/android-developer/answer/12085295).
- [x] App bundle for Android 16 (API 36), [required since 31 August 2026](https://support.google.com/googleplay/android-developer/answer/11926878)
- [x] 64 bit and [16 KB memory pages](https://developer.android.com/guide/practices/page-sizes)
- [x] An upload key of its own (not in the repository). `tools/store.sh` builds, `tools/check_aab.py` checks.
- [x] In the game: privacy and sources under More > Credits, no look-out for updates in the store version
- [x] Icon 512x512, feature graphic 1024x500, five phone pictures 1080x1920 in `play/`, after [Google's rules](https://support.google.com/googleplay/android-developer/answer/9866151)
- [x] Texts in [TEXTS.md](TEXTS.md)

### Missing: only the owner can do this
- [ ] Open a Play Console account, pay the fee, confirm the identity
- [ ] **Closed test:** a personal account opened after 13 November 2023 needs [at least 12 testers for 14 days in a row](https://support.google.com/googleplay/android-developer/answer/14151465). This takes longest, so start early.
- [ ] Accept Play App Signing at the first upload; keep the upload key in two places
- [ ] Put a contact address into `docs/PRIVACY.md` and give its public address in the console
- [ ] Fill in the forms, see the answers below
- [ ] Play the game on at least one real phone

### Answers for the forms
- **Data safety:** no data collected, none shared. The store version cannot go online.
- **Ads:** no. **Purchases:** no. **Sign-in needed:** no.
- **Content rating:** fantasy violence against undead and monsters, dark mood. No gambling for money, no chat. Loot is random but cannot be bought.
- **Target audience:** 13 and older. Naming children under 13 brings further duties.

### Good to know
The APK from GitHub and the version from the Play Store are two different apps and cannot update each other. Players take their save along as a code (More > Save).

## Steam

### Done
- [x] Windows and Linux versions without the updater: `tools/steam.sh`. Template for the upload: `steam/app_build.vdf`
- [x] Wide layout, mouse, keys, fullscreen (F11), "Quit game", the window is remembered
- [x] **Controller:** playable without mouse and keyboard, button names on screen (Xbox, Deck, PlayStation, Nintendo). A test checks that every button on the five main pages can be reached.
- [x] Laid out for 1280x800, the size of the Steam Deck, where the game starts in fullscreen (not yet tried on a Deck)
- [x] Pictures for the store and the library in `steam/`, six screenshots 1920x1080, after the rules for the [store](https://partner.steamgames.com/doc/store/assets/standard) and the [library](https://partner.steamgames.com/doc/store/assets/libraryassets)

### Missing: only the owner can do this
- [ ] Steamworks account, tax and bank details, [100 dollars per game](https://partner.steamgames.com/doc/gettingstarted/appfee)
- [ ] Put the app and depot numbers into `steam/app_build.vdf`
- [ ] Plan the time: a wait after paying (Valve names 21 or 30 days, depending on the page), the page [at least two weeks as "Coming Soon"](https://partner.steamgames.com/doc/store/coming_soon), [review 3 to 5 business days](https://partner.steamgames.com/doc/store/review_process)
- [ ] **Disclose AI.** Steam asks about [content made with AI](https://partner.steamgames.com/doc/gettingstarted/contentsurvey) that players see or hear. Music, texts, translation, app icon and parts of the interface were made with AI, the figures and tiles by FLARE were not. A draft is in TEXTS.md.
- [ ] Start the Windows version on a real PC
- [ ] Test on a Steam Deck and ask for the "Deck Verified" review ([conditions](https://partner.steamgames.com/doc/steamhardware/compat))

### Missing: still to be built
- [ ] Steam achievements from the feats (needs the app number and the GodotSteam extension)
- [ ] Steam Cloud: Auto-Cloud for `aschenwacht.json` in `Godot/app_userdata/Ashwatch` (Windows: AppData/Roaming, Linux: ~/.local/share)
- [x] A trailer of 48 seconds, 1920x1080, joined by `tools/trailer.sh` (the film itself is not in the repository)
- [ ] A save code can only be pasted, not typed with a controller. Steam Cloud will make this unnecessary on Steam.

### Costs money, not required
- [ ] Sign the Windows file. Without a signature Windows may warn when it is started outside Steam.

## Both stores

- [ ] **Settle the licence of the figures.** Figures, tiles and effects by FLARE are under [CC-BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/): selling is allowed, naming the authors is required (done in the game), changed pictures stay under the same licence, and technical protection must not restrict those rights. So no DRM on Steam. Whether the stores' own encryption is a problem is disputed; have it checked by a lawyer before selling.
- [ ] Real devices: battery, heat, legibility, sound, pace over several days
- [ ] Imprint, if offered commercially from Germany (have it checked by a lawyer)
- [ ] iPhone: needs a Mac, an Apple developer account and the same licence question settled

## Making the pictures again
`tools/store_art.py <folder with scenes> docs/store`; the scenes come from `tests/play.tscn` with `win=1920x1080`.
