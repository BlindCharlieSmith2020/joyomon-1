# ManaMon 3: Aotearoa

A fan-inspired audio role-playing game for iPad and iPhone (iOS 17 or later), set in Aotearoa New Zealand.
Explore towns and tracks by sound, catch and care for native New Zealand creatures, battle trainers and
gym leaders, and stop the Gorse Syndicate across a nine-chapter story from Whangārei to Rakiura.

Made for personal use, in the spirit of VGStorm's Manamon audio games. It is not affiliated with VGStorm, and
it contains no VGStorm code, sounds, text, creature names, maps or story. Every creature, character, map,
line of dialogue, sound effect and piece of music is original. The sounds and music are synthesised by
`tools/gen_sounds.py` and `tools/music.py`.

Licence: GPL-2.0-or-later. Uses Apple frameworks only.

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
