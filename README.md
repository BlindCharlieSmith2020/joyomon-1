# ManaMon 3: Aotearoa

A fan-inspired audio role-playing game for iPad and iPhone (iOS 17 or later), set in Aotearoa New Zealand.
Explore towns and tracks by sound, catch and care for native New Zealand creatures, battle trainers and
gym leaders, and stop the Gorse Syndicate across a story from Whangārei to Rakiura. Version 1.1 adds a tenth chapter, "The Long Way Round": nine real towns with real street names, a Tour Card, two Champion Cups and the Whangārei Trading Centre.

Made for personal use, in the spirit of VGStorm's Manamon audio games. It is not affiliated with VGStorm, and
it contains no VGStorm code, sounds, text, creature names, maps or story. Every creature, character, map,
line of dialogue, sound effect and piece of music is original. The sounds and music are synthesised by
`tools/gen_sounds.py` and `tools/music.py`.

Licence: GPL-2.0-or-later. Uses Apple frameworks only.

## Version 1.1: real streets

Whangārei city centre, Raumanga Valley Road, Taupō, Waitahanui, Te Puke, Tauranga, Taihape, Mangaweka, Ōpunake, Nelson
and Christchurch are laid out from OpenStreetMap data. Streets, junctions and landmarks sit where they do in real life,
so PAK'nSAVE is on Bank Street, NorthAble on John Street and Okara Shopping Centre on Port Road. Street names are
announced as you walk, and the place list (brackets, then G) can walk you to any street or landmark.

The Whangārei Trading Centre is at 7 Totara Place. From Otaika Road, walk up Raumanga Valley Road over seven speed bumps
(each one spoken and felt), turn into Totara Place (the last street on the left), go down the long driveway on the right,
through the garage, over the metal step, up the ramp, left around the corner and through the back door. Each part has
its own sound and haptic pattern, for the DualSense and the iPhone.

Chapter 10 starts when you finish the story and visit Professor Kingi: get the Tour Card stamped in all nine towns, find
the last Gorse Syndicate straggler in Christchurch, and win the Mauao Cup and the Ōtautahi Cup.

The street data is portable JSON in `data/towns/*.json` (also used by the Android port). `tools/osm_fetch.py` downloads the
raw data into `data/osm/`, `tools/osm_towns.py` and `tools/handmade_towns.py` build the JSON, and `tools/maps.py`
turns it into Swift.

Street names and layouts: (c) OpenStreetMap contributors, available under the Open Database Licence (ODbL 1.0),
https://www.openstreetmap.org/copyright.

## Version 1.2.1: CC0 sounds

Every built-in sound and music track (310 files, same names and formats) is now from the CC0 1.0 sound pack: recordings and effects from Freesound (CC0), Kenney.nl (CC0) and OpenGameArt (CC0). Sounds: CC0 1.0 from Freesound, Kenney.nl and OpenGameArt. The source, author, licence and edits for each file are in `Resources/Sounds/credits.csv`, and the pack notes are in `Resources/CC0 sound pack README.txt`. The About screen and the end credits say so. You can still replace any sound with your own file of the same name (see Custom sounds).

## Version 1.2: gifts, an iPad and health services

- **Gift Centre.** Down the hallway (east door) of the Trading Centre at 7 Totara Place. Charlie gives gifts with no limit: money, growth tonics that raise a ManaMon's level, pods, medicine, kai, a new Encouraging-type ManaMon, and an iPad Air.
- **Encouraging type.** A new type with seven moves and four new ManaMon (Pīpipi and Tītitipounamu lines). An Encouraging ManaMon cheers on a foe even after it faints, and a cheered-up wild ManaMon may get up and join you.
- **In-game iPad Air (3rd generation).** Open it from the game menu. It has a realistic first-time setup (language, region, Wi-Fi with a password, Touch ID, passcode, Apple ID, terms, Screen Time, naming), ASB banking (PIN, Streamline and Savings Plus transfers), ManaMon Storage, Settings with Software Update, and iPadOS updates every two in-game days that add the ManaMon Detector, Item Detector (hidden items outdoors), a needs widget, a ManaDex app and Clinic Finder.
- **Commerce Street** (Whangārei city) has the district nurses and the sleep clinic. **Percy Street** (new Whau Valley map, north up Hatea Drive) has the urology centre. Both use real street names from OpenStreetMap.
- **Seven starters.** Professor Kingi now offers seven young ManaMon: Kiwi Pī, Tuatara Hatchling, Hoiho Chick, and new in 1.2 Tūī Fledgling, Pīpipi Chick (Encouraging), Moko Baby and Pīwakawaka Chick, each with a short plain-language description. The rival takes the next partner in `starterRival` in `data/extras_1_2.json`.
- **Shops** play a radio advert (made-up brands) and a jingle when you open them.
- **Voices.** Settings, Built-in voice: NZ English or te reo Māori, female or male. The game picks the best installed Apple voice for the choice (premium and enhanced first). It cannot supply voices Apple has not installed; download more in Settings, Accessibility, Spoken Content, Voices.
- Saves from 1.0 and 1.1 still load. New content data is in `data/extras_1_2.json` and `data/towns/*.json` for the Android port. 28 new synthesised sounds were added; no existing sound was renamed.
- Map data: (c) OpenStreetMap contributors, ODbL 1.0.

## Layout

- `Core/`: the `ManaCore` Swift package. It holds the creatures, types, moves, battles, world maps, story,
  life sim, menus, input mapping, haptic patterns and save data. It is plain Swift with no Apple-only frameworks,
  and has unit tests, including a test that plays the whole story through the real screens.
- `App/`: the iOS layer. It handles VoiceOver and speech, the audio engine, the custom Sounds folder,
  DualSense and iPhone haptics, the keyboard, the controller, the touch surface and the text field for nicknames.
- `Resources/Sounds/`: built-in sounds. Effects are WAV; music and ambience are M4A.
- `tools/`: map checker and generator (`maps.py`), sound and music synthesis (`synth.py`, `music.py`,
  `gen_sounds.py`).
- `.github/workflows/ci.yml`: core tests plus an unsigned IPA built on macOS (sideload it with Sideloadly or
  a similar tool).

## Building

    swift test --package-path Core          # logic tests (Linux or macOS)
    python3 tools/maps.py                   # check maps, regenerate MapData.swift
    python3 tools/gen_sounds.py             # regenerate every sound and SoundData.swift (needs numpy and ffmpeg)
    xcodegen generate && open ManaMon3.xcodeproj

## Custom sounds

In the Files app, open On My iPad (or iPhone) > ManaMon 3 > Sounds. `Sound list.txt` names every sound and
music track. A file with the same name, in any common format, replaces the built-in one, and a subfolder is a
sound pack. Use Settings > Export default sounds, Reload sounds and Preview sounds.
