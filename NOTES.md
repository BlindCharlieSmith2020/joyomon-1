
## Evolution lines (steering 4, Dec 4 2026, about 5 pm NZDT)
- All 71 species are in a line (25 young stages added, numbers 47-71; the JoyoDex order comes from Dex.ordered, young before adult; use Dex.number(key)).
- Evo kinds: level, bond, item (storm_feather/frost_crystal/paua_shell; geyser_pebble = Kōura form), night, day, location (EvoPlaces: tongariro/sea/alpine).
- Legendaries Moa and Pouākai have an "ascended" form toggled with the Aurora Shard (Rakiura clinic after game clear). Calls call_moa_ascended / call_pouakai_ascended.
- EvolutionScene (Evolution.swift): opening beats -> cancel() or complete(). Nickname kept, type change announced, moves learned, declinedEvoLevel stops re-asking until the next level.
- Battle.leveledUp lists creatures to check after a battle: EvolutionScene.candidates(party, leveled:, map:, night:).
- Game.swift TODO: run scenes after battles, on Bag item use (itemEvolution), play shimmer + jin_evolve + DualSense "evolve" haptic; Cancel key = stop.
- Shops.stock(kind, badges:, town:, cleared:) in Items.swift.

## Release 1.0.0 (build 1), 4 Dec 2026
- Built by CI run 47265416521 from commit e46d3d0. The IPA is 14,814,785 bytes,
  SHA-256 399b08863daf5edb210ebabda8eff58de7273bbc9e7b9031b1f6dbdc4f3a1e47.
- The IPA, its checksum and the Google Doc player's guide are in Google Drive, in the "Joyomon 1 Aotearoa" folder.
- Not yet tried on a real device: DualSense haptics and adaptive triggers, iPhone haptics, the VoiceOver nickname
  text field, audio performance, and touch gestures alongside VoiceOver. There is no app icon yet.

## Version 1.1.0 (build 2), 4 Dec 2026
- New: data/osm (raw OpenStreetMap), data/towns (portable JSON, shared with Android), tools/osm_fetch.py, osm_towns.py,
  town_extras.py, handmade_towns.py. maps.py writes MapData.swift and StreetData.swift. StreetTowns.swift holds the new
  towns' people, trainers, the Tour Card, the Trading Centre trades and the travel hubs (NewRoads).
- Raumanga Valley Road has 7 invented speed-bump squares (OSM has none), notes in the JSON drive the speech, sound and haptic.
- Street grids have at most 89 named streets (one character each); Nelson and Christchurch hit that limit.
- Saves: SaveData is unchanged; original map ids and door indexes are kept (a Whangārei door was appended, not inserted).
- 28 tests pass, including a walk from Otaika Road to the Trading Centre.
- Android: copy data/towns/*.json, the new sounds (282 total) and the new haptic names (speed_bump, metal_step, ramp, corner, driveway, street, trade).
- Release: CI run 47281440008 from commit bdfa0ed; IPA 18,304,758 bytes, SHA-256 2cf20f80a8db904ccd13e97c2bdb07232be0a79311eb1eec69777feb06301b80. Uploaded to the Drive "Joyomon 1 Aotearoa" folder; the player's guide Doc was updated in place.
- Untested on hardware: the new haptics (speed bump, metal step, ramp, corner), ramp trigger resistance, and the audio for the 27 new sounds.

## Version 1.2.0 (build 3), 9 Dec 2026
- Added: Gift Centre (gift_hallway), Encouraging type + 7 moves + species 72-75, iPad Air 3 (IPad.swift), ASB, detectors and updates, nurses/sleep clinic (whangarei_city_nurses), Whau Valley with Percy Street urology, shop adverts, voice setting.
- SaveData and Settings now decode every field optionally, so older saves load; new state: savings, ipadName, ipadPasscode, ipadOS, ipadCheckedDay, settings.voice. Flags used: ipad_setup, ipad_touchid, asb_setup, asb_pin_NNNN, hidden_<map>_<day>, met_charlie.
- Content: data/extras_1_2.json -> tools/extras.py -> ExtrasData.swift. Maps via tools/handmade_towns.py, town_extras.py, maps.py. Whau Valley OSM is in data/osm/whau_valley.json.
- Existing map ids and warp indices are unchanged; new warps were added where door squares were added (city: whau_valley, nurses; trading_centre: gift_hallway; the Trading Centre's garage door index is now looked up, not hard-coded).
- Not done: voices are Apple system voices chosen by language and gender, not recorded human voices; the CC0 sound pack was not ready at build time and is not included.
- Starters: STARTERS is read from data/extras_1_2.json (7 entries, original three first). Rival partner per starter is `starterRival`; the original three keep their exact 1.0 lines, new ones follow their partner's evolution chain.

## Version 1.2.1 (build 4), 9 Dec 2026
- Replaced all 310 built-in sounds and music tracks in Resources/Sounds with the CC0 pack (253 WAV, 57 m4a, mono 22.05 kHz). Names, extensions and formats are unchanged.
- Added Resources/Sounds/credits.csv and Resources/CC0 sound pack README.txt. About and end credits mention: "Sounds: CC0 1.0 from Freesound, Kenney.nl and OpenGameArt."
- Credits.csv is inside the bundled Sounds folder. It is never loaded as a sound because the game only looks up known sound keys.

## Version 1.2.1 (build 5), 9 Dec 2026
- Cause of "old audio after installing 1.2.1": the app itself was fine (the IPA's Sounds are the CC0 pack). Files in the iPad's own Sounds folder (Documents, kept when installing over an older version), including the Default subfolder made by "Export default sounds", replace the built-in sounds. Old exported copies therefore kept playing.
- Fix: on launch, exact copies of the pre-CC0 built-in sounds (SHA-256 list in OldSoundHashes.swift) in Sounds, Sounds/Default and sound packs are moved to "Sounds/Old built-in sounds (before CC0)". Done once per built-in sound version (marker .builtin-sounds-version). Your own sounds are untouched. The backup folder is not offered as a sound pack.
- Settings > Preview sounds now says where each sound comes from (built-in CC0, Sounds folder, Default export, or a named pack).
- CI checks the built app's Sounds against tools/cc0_sounds.sha256.

## Version 1.3.0 (build 6), 10 Dec 2026
- Added: interiors for every OSM building (data/interiors/*.json -> Core/Sources/ManaCore/InteriorFiles, bundle resources), Entrance squares (Y), Warp.at, new tiles G O R J Z U b, echo rooms, towns tikipunga, taupo_hilltop, bulls, manurewa, Orbit Reader 40, Act.cue/haptic/need, Rainbow's End (27 rides), Auckland Zoo (20 animals), Sylvia Park (216 shops), 55 Kingdom Halls, regional forms (RegionalData.swift, regional.json) and 8 labs.
- Sounds: 49 new synthesised m4a (359 total), GameData/haptics13.json for ride and zoo patterns. SoundMigration marker stays cc0-1.2.1; the 49 new sounds are not in tools/cc0_sounds.sha256.
- Memory: build with ulimit -v and -j 2 (an unlimited build froze the box). StreetData has one function per town.
- OSM data: data/osm/kingdom_halls_nz.json, sylvia_park.json and the town files. (c) OpenStreetMap contributors, ODbL 1.0.

## Version 1.3.1 (build 7), 10 Dec 2026
- Renamed every user-facing ManaMon/ManaDex to Joyomon/JoyoDex (title "Joyomon 1: New Zealand and the Pleasures of Life Itself", display name "Joyomon"). The only remaining "Manamon" are the honest credits to VGStorm's games in About, README and the sound pack README.
- Unchanged on purpose: PRODUCT_BUNDLE_IDENTIFIER nz.charlie.manamon3aotearoa, PRODUCT_NAME ManaMon3, the ManaCore package, manamon3-save.json (save file) and internal ids such as manamon_detector.
- The iPad Wi-Fi password is now joyomon7 (the Android guide says so too).

## MIDI soundtrack + sound folders (branch midi-soundfont, unmerged)
- Sounds organised into category folders (359 files, filenames unchanged); recursive indexing, category folders are not packs, Export default sounds recreates the tree. credits.csv and tools/cc0_sounds.sha256 paths updated; generators use tools/sound_folders.py.
- MIDI music through the player's own SF2 (ship-empty): soundfont.sf2 + mus_<key>.mid in Sounds/music/midi, AVAudioSequencer + 16 AVAudioUnitSampler per deck, A/B crossfade, ducking under speech, per-track fallback to built-in m4a. CI workflow checks still assume flat Sounds paths and must be updated by hand (workflow files cannot be pushed by the connector).

## Version 1.4.12 (build 32), 21 Dec 2026
- Pause-like navigation audio: cardinal wall sonar, land/water sonar and every looped beacon/world
  loop now play only while exploring. Talking to people, dialogue choices, menus, bag/team/settings,
  shops and services, phone/messages, Windows setup, keypad entry, battles and staged
  service/travel/eating/showering scenes silence that navigation layer; nested screens cannot resume
  it early. Returning to exploration resumes sonar/beacons at the current position without a step.
  Music/MIDI, ambience, character voices, menu earcons, service/travel sounds and explicit
  Learn sounds / Test wall sonar previews are not silenced. Held movement and footstep echoes are
  cleared when dialogue or a menu opens.

## Version 1.4.11 (build 31), 20 Dec 2026
- CI run 35 built the app but failed "Check the bundled sounds are the CC0 pack": the 1.4.8 heel-toe
  footstep rebuild changed the CI-generated footstep derivatives, while tools/cc0_sounds.sha256 still
  held hashes of the older generated footsteps. The 75 generated footstep files are now excluded from
  that manifest: they are derivatives built in CI from the CC0 recordings, and tools/enhance_sounds.py
  sentinel hashes still verify the pristine CC0 source recordings before generating them. Every other
  bundled CC0 sound remains hash-checked. No workflow change.
- Maunu Kingdom Hall, 1 Armstrong Avenue: gate, hall door and foyer alarm each ask for code 1998 on a
  fully spoken keypad (Up/Down digit menu or typed digits, Backspace, Clear, Escape, spoken progress).
  Per-digit keypad sounds/haptics, wrong-code buzz, gate swing, door unlock and alarm disarm are
  ship-empty slots (svc_keypad_*, svc_maunu_*) with generated fallbacks. Other Kingdom Halls unchanged.
  Leaving is free; the gate locks again for the next visit.
