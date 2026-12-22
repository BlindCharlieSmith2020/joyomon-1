# Joyomon 1: New Zealand and the Pleasures of Life Itself

A fan-inspired audio role-playing game for iPad and iPhone (iOS 17 or later), set in Aotearoa New Zealand.
Explore towns and tracks by sound, catch and care for native New Zealand creatures, battle trainers and
gym leaders, and stop the Gorse Syndicate across a story from Whangārei to Rakiura. Version 1.1 adds a tenth chapter, "The Long Way Round": nine real towns with real street names, a Tour Card, two Champion Cups and the Whangārei Trading Centre.

Made for personal use, in the spirit of VGStorm's Manamon audio games. It is not affiliated with VGStorm, and
it contains no VGStorm code, sounds, text, creature names, maps or story. Every creature, character, map,
line of dialogue, sound effect and piece of music is original. The sounds and music are synthesised by
`tools/gen_sounds.py` and `tools/music.py`.

Licence: GPL-2.0-or-later. Uses Apple frameworks only.

## Realistic streets, buildings and DualSense feel (unreleased)

- **Footpaths and kerb crossings.** Streets now have a footpath on the building side of the kerb, and a
  kerb crossing where the footpath meets a corner. Buildings front onto the footpath (in tight city blocks
  the shopfront fronts the street directly, as in a real CBD). Footpath slabs and the kerb drop have their
  own footstep haptics, streets are announced with what sort of street they are ("Bank Street, a main
  road", "Totara Place, a quiet street"), and cul-de-sac ends are spoken.
- **Building layouts.** Interiors are chosen by what the business is — a dairy is long and narrow, a
  pharmacy keeps its prescription counter at the back, cafés and restaurants differ, health centres have
  consulting rooms, motels have a corridor of bedroom doors — varied from building to building, and turned
  so the entrance faces the street you came in from. Shared entrance halls have foyer seating.
- **DualSense, more PS5-like.** Adaptive triggers use the real modes: a weapon-style wall of resistance
  for a pod throw, a rising slope up a ramp, buzzing triggers in a struggle and on gravel, heavy
  resistance in mud. Haptic steps carry fine sharpness (gravel ticks, carpet thuds), footsteps stay
  directional left/right, and the light bar changes colour — teal exploring, red in battle, amber
  throwing a pod. Turn triggers on in Settings, "DualSense adaptive triggers".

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

## Version 1.3.1: renamed to Joyomon

The game is now **Joyomon 1: New Zealand and the Pleasures of Life Itself** (short name **Joyomon**), so it is clearly its own game. Every "ManaMon" in the game, menus, dialogue, item and type text, the About screen and these documents is now "Joyomon", and the ManaDex is the JoyoDex. Nothing else changed: the creatures, maps and story are the same. The bundle ID, Android application ID and save file names are unchanged, so 1.3.1 installs over 1.2.1 or 1.3.0 and your saves carry over. The Files-app folder (iOS) is now called Joyomon, because it takes the app's name; the Sounds folder inside it is the same. Source folders and code names such as ManaCore are internal and kept. The in-game Wi-Fi password in the Gift Centre's iPad setup is now joyomon7. The game is original and is not affiliated with VGStorm (see About).

## Version 1.3.0: every shop and building

- **Every building is a door.** Where OpenStreetMap shows a shop, office, school or church in one of the real-street towns, there is a building square you can walk into (it is named when you are next to it, and the place list can take you there). Each has a small invented interior. The towns have about 4,000 interiors between them; shops follow a few generic layouts by type (dairy, cafe, chemist, hardware and so on).
- **New towns:** Tikipunga (Kamo Road and Boundary Road), Hilltop in Taupō (Arthur Crescent and Crown Road), Bulls and Manurewa (Great South Road and Browns Road). Bulls is a coach stop from Tongariro, Manurewa from Auckland.
- **Places you asked for:** Blind Low Vision NZ at 277 Kamo Road (with a surprise gift, an Orbit Reader 40 braille display, worth about NZ$6000 new), Forget Me Not day centre at 119 Boundary Road over a spoken, felt speed bump (morning tea, indoor bowls, lunch, swing dancing), the Rātana office, Tahara Primary (every class), Clifton School in Bulls, Manurewa High (the visual resource centre in C3, a two-storey C block), BLENNZ on Browns Road over a railway bridge and Manuka hostel (fifteen bedrooms down a cold, echoey tiled hallway).
- **Kingdom Halls:** all 54 found in OpenStreetMap across New Zealand, plus 1 Armstrong Avenue in Whangārei, each in its nearest game town with a generic invented interior. Halls far from any street map are in a hallway for their region and say how far away they really are. Nothing is copied from any official site.
- **Rainbow's End** (south Auckland): 27 rides, each with its own synthesised sound, spoken description and its own vibration pattern (iPhone and iPad Taptic Engine and DualSense on iOS; phone vibrator and controller rumble on Android). Zones: Thrill, Exciting, Fun, Kidz, and food stalls. Ride names are the park's; every description is original. Motion Master is included as a classic from earlier years.
- **Auckland Zoo:** 5 areas and 20 animals with synthesised calls and haptics (the animal list is an approximation).
- **Sylvia Park:** 216 shops from OpenStreetMap, grouped into wings of up to 12 by category, each with a generic interior.
- **Regional Joyomon:** 8 regions, 3 original regional forms each (24 in all). Wild Joyomon in a region appear in its form, and evolve keeping it. Each region's main town has a research lab with a professor. Old saves keep their form numbers.
- **Credits:** Building, shop, hall and street names and positions: (c) OpenStreetMap contributors, ODbL 1.0, https://www.openstreetmap.org/copyright. Nearest-town lookups used Nominatim. Interiors, people, lines, ride sounds and vibration patterns are original (synthesised by tools/rides.py).
- **Data pipeline:** tools/buildings.py, specials.py, attractions.py, regional.py, gen_sounds13.py then maps.py (see the top of each file).

## Version 1.2.1: CC0 sounds

Every built-in sound and music track (310 files, same names and formats) is now from the CC0 1.0 sound pack: recordings and effects from Freesound (CC0), Kenney.nl (CC0) and OpenGameArt (CC0). Sounds: CC0 1.0 from Freesound, Kenney.nl and OpenGameArt. The source, author, licence and edits for each file are in `Resources/Sounds/credits.csv`, and the pack notes are in `Resources/CC0 sound pack README.txt`. The About screen and the end credits say so. You can still replace any sound with your own file of the same name (see Custom sounds).

## Version 1.2: gifts, an iPad and health services

- **Gift Centre.** Down the hallway (east door) of the Trading Centre at 7 Totara Place. Charlie gives gifts with no limit: money, growth tonics that raise a Joyomon's level, pods, medicine, kai, a new Encouraging-type Joyomon, and an iPad Air.
- **Encouraging type.** A new type with seven moves and four new Joyomon (Pīpipi and Tītitipounamu lines). An Encouraging Joyomon cheers on a foe even after it faints, and a cheered-up wild Joyomon may get up and join you.
- **In-game iPad Air (3rd generation).** Open it from the game menu. It has a realistic first-time setup (language, region, Wi-Fi with a password, Touch ID, passcode, Apple ID, terms, Screen Time, naming), ASB banking (PIN, Streamline and Savings Plus transfers), Joyomon Storage, Settings with Software Update, and iPadOS updates every two in-game days that add the Joyomon Detector, Item Detector (hidden items outdoors), a needs widget, a JoyoDex app and Clinic Finder.
- **Commerce Street** (Whangārei city) has the district nurses and the sleep clinic. **Percy Street** (new Whau Valley map, north up Hatea Drive) has the urology centre. Both use real street names from OpenStreetMap.
- **Seven starters.** Professor Kingi now offers seven young Joyomon: Kiwi Pī, Tuatara Hatchling, Hoiho Chick, and new in 1.2 Tūī Fledgling, Pīpipi Chick (Encouraging), Moko Baby and Pīwakawaka Chick, each with a short plain-language description. The rival takes the next partner in `starterRival` in `data/extras_1_2.json`.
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
- `Resources/Sounds/`: built-in sounds in category folders (music, ambience, calls, footsteps, battle, ui-and-world, life-and-home, attractions, ipad); filenames unchanged. Effects are WAV; music and ambience are M4A.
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

In the Files app, open On My iPad (or iPhone) > Joyomon > Sounds. `Sound list.txt` names every sound and
music track, grouped by category folder (music/overworld, music/battle, music/jingles, ambience, calls,
footsteps, battle, ui-and-world, life-and-home, attractions, ipad). A file with the same name, in any
common format, replaces the built-in one, whether it sits in the Sounds folder or a category folder, and
any other subfolder is a sound pack. Use Settings > Export default sounds (which recreates the category
folders), Reload sounds and Preview sounds.

MIDI music: put your own SF2 soundfont as `soundfont.sf2` and MIDI files named like the music tracks
(for example `mus_battle_wild.mid`) in Sounds/music/midi. A MIDI track replaces that music track and
plays through your soundfont, crossfading between overworld and battle (ducking under speech is off by default; turn it on in Settings if you want it); tracks
without a MIDI file keep their built-in music, and with no soundfont the built-in music is used. Nothing
is bundled: the soundfont and MIDI files are yours, imported through Files.

Maunu Kingdom Hall at 1 Armstrong Avenue has a locked gate: walk into it and enter 1998 on the spoken
keypad, then the same code at the hall door and again to disarm the foyer alarm. Digits can be chosen
with Up and Down or typed; Backspace deletes, C clears, Escape steps back. Your own recordings named
`svc_keypad_0.wav` to `svc_keypad_9.wav`, `svc_keypad_prompt.wav`, `svc_keypad_wrong.wav`,
`svc_maunu_gate_open.wav`, `svc_maunu_door_unlock.wav` and `svc_maunu_alarm_disarm.wav` replace the
generated keypad and lock sounds.
