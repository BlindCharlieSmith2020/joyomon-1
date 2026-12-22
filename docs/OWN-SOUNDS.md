# Using your own sounds in Joyomon

Yes: every one of Joyomon's sounds and music tracks can be replaced with your
own files, including from a library of many terabytes. The trick is to copy
only the files you choose (at most a few hundred), never the whole library.

There are three ways, and they can be mixed. A mapped file wins over a
same-named file, which wins over the built-in sound.

## 1. Same name (simplest for a few sounds)

Open Files, then On My iPhone or On My iPad, then Joyomon, then Sounds.
`Sound list.txt` there names every sound, grouped by category folder. Put a
file with that exact name in Sounds or its category folder, for example
`step_grass_0.wav` or `footsteps/step_grass_0.wav`, then choose
Settings > Reload sounds. WAV, M4A, MP3, AAC, CAF, AIFF and FLAC play on iOS;
OGG does not, so convert those first.

### Footstep slots

Built-in footsteps are recorded CC0 steps rebuilt as one physical stride:
clothing rustle, heel strike, sole roll, surface grains (grass blades,
gravel stones, snow crystals, mud suction, water droplets and so on) and a
quieter toe-off. Five variants rotate for every surface, placed slightly
under the left and right foot. No pure sine tone or beep is added; hollow
wood, ramps and metal use noise-excited resonance.

Every variant is still your import slot. Replace any or all of
`step_grass_0.wav` to `step_grass_4.wav`, `step_wood_0.wav`,
`step_gravel_3.wav` and the rest in `Sounds` or `Sounds/footsteps`, use a
sound pack, or map your own recordings in `sound-map.txt`. Reload sounds
reports the heel-toe built-in version, and Preview sounds says for each step
whether it is built-in or yours.

## 2. A sound pack (a folder of your sounds)

Any folder inside Sounds that is not a category folder (music, ambience,
calls, footsteps, battle, ui-and-world, life-and-home, attractions, ipad) is
a sound pack. Choose it in Settings > Sound pack. A pack only needs the files
you want to change; everything else stays built-in.

## 3. Mapping your library without renaming (sound-map.txt)

Make a plain text file named `sound-map.txt` in Sounds, or inside a pack
folder. One line per sound: the Joyomon sound name, an equals sign, then the
path to your file inside Sounds. Your files keep their own names.

```text
# Charlie's pack
step_grass_0 = Footsteps/Grass Walk 01.wav
step_gravel_0 = Footsteps/Gravel Crunch A.wav
door_open = Doors/Old Wooden Door Creak.wav
shop_bell = Bells/Corner Shop Bell.wav
```

Paths are relative to the folder holding `sound-map.txt` and must stay inside
Sounds, because the game cannot reach files outside its own folder. Lines
starting with `#` are comments. Reload sounds reports how many files are
mapped and names any line that could not be used, with its line number and
the reason (unknown sound name, missing file, OGG, path outside Sounds), so
nothing fails silently. Preview sounds and music in Settings is grouped by
category (footsteps, calls, battle, background, music and more) and says
whether each sound is yours, mapped, from a pack, or built-in.

## The mapping tool for a huge library

`tools/sound_map_tool.py` in this repository runs on Windows, macOS and Linux
with Python 3 and nothing else to install. It indexes by file name, size and
guessed category only; it never reads the audio, so indexing 7.75 TB does not
load 7.75 TB.

```text
python3 tools/sound_map_tool.py scan "D:\Sounds" --index library.tsv
python3 tools/sound_map_tool.py suggest --index library.tsv --out suggestions.tsv
```

`scan` walks the library once, printing progress every 10,000 files, and
writes a tab-separated index you can search in any text editor or spreadsheet.
`suggest` scores library files against every Joyomon slot by name and
description words, grouped by category, and lists the top five candidates per
slot. Pick the ones you like into a map file, one per line as
`slot<TAB>path` (or `slot = path`), then:

```text
python3 tools/sound_map_tool.py check --map my-map.tsv --library "D:\Sounds"
python3 tools/sound_map_tool.py build --map my-map.tsv --library "D:\Sounds" --out "Charlie pack"
```

`check` reports every problem by line before anything is copied. `build`
copies only the mapped files (with progress, skipping ones already up to
date; `--dry-run` shows the plan, `--link` hard-links instead of copying
where possible), renames them into category folders under their Joyomon
names, and writes `sound-map.txt` into the pack. Copy that pack folder into
Files > Joyomon > Sounds, choose it in Settings > Sound pack, then Reload
sounds and preview by category.

## Large-library safety

The game scans file names only, never decodes a file to index it, and stops
the name scan at 50,000 entries, saying so in Reload sounds. Mapped files are
looked up by their exact path, so the limit never hides them. If a whole
library is copied into Sounds by mistake, the game still starts; delete the
extra folders and keep only the pack.

Music works the same way, and MIDI music through your own soundfont is
separate: see `docs/MIDI-TRACKS.md`. Haptics are separate and keep working
with your own sounds.


### Beacon loop slots (Manamon-style)

People, doors, chests and hidden treasures, healing places, shops and
useful objects sing continuously from where they stand, panning towards
them, swelling as you approach and fading as you leave. Settings >
**Learn sounds** teaches each loop by ear, and Settings controls beacon
sounds on/off, volume and range. The ship-empty slots are
`loop_npc.wav`, `loop_door.wav`, `loop_chest.wav`, `loop_healing.wav`,
`loop_shop.wav` and `loop_object.wav`; until you supply your own, the
game generates a distinct seamless loop for each kind. Imported loops
get a head/tail crossfade baked in, so repeats have no gap or click.

### Travel and sleep slots

Coach, car, train, ferry and flight journeys run in realistic time with
boarding, bumps, speedbumps, stops, halfway and arrival stages. Their
sounds are ship-empty import slots: `amb_bus.wav`, `amb_car.wav`,
`amb_train.wav`, `amb_ferry.wav`, `amb_flight.wav`, `travel_bump.wav`,
`travel_speedbump.wav`, `travel_train_rails.wav`,
`travel_ferry_waves.wav` and friends, all listed in `Sound list.txt`.
Until you supply your own, the game generates physical filtered-noise
models: engine and road rumble, rail clickety-clack, waves against the
hull, cabin air and slow sleeping breaths (`amb_sleep.wav`,
`sleep_breath.wav`). No sine beeps.


### Adobe Audition free sound effects (your own download)

Adobe offers thousands of royalty-free sound effects as free ZIP packs
at <https://www.adobe.com/products/audition/offers/adobeauditiondlcsfx.html>
— Foley Footsteps (128 MB), Foley, Transportation (1.4 GB), Ambience,
Liquid and Water, Weather, Animals and more.

Licence, checked 2026-12-20: Adobe's page says download and use are
governed by the Adobe Software License Agreement (EULA) for Audition;
you may use, display, modify, reproduce and distribute the content,
but **you may not distribute it on a standalone basis** (where the
sound files themselves are the primary value), and you may not claim
trademark rights in it. The EULA's Content Files clause grants a
personal, non-exclusive, non-sublicensable, non-transferable licence
to embed the files in your own end use, and forbids distributing them
stand-alone outside that end use.

That is why no Adobe files are bundled in Joyomon: the game is open
source, its sounds can be exported and previewed as files, and
committing Adobe WAVs to the repository would hand them out raw.
Instead, every slot is ready for your own download:

1. Download the packs you want from Adobe's page yourself (Foley
   Footsteps first for footsteps; Transportation for coach, car,
   train, ferry and plane; Ambience and Liquid and Water for places).
2. Unzip them on your computer. Do not copy a whole pack into the
   game's Sounds folder, and do not share the raw files or zips on.
3. Pick the files you like and either rename copies to Joyomon slot
   names (`step_wood_0.wav`, `amb_bus.wav`, `travel_bump.wav` — see
   `Sound list.txt`) in Files > Joyomon > Sounds, or keep their names
   and map them with `sound-map.txt` / `tools/sound_map_tool.py`
   (its suggestions now cover the travel, service and sonar slots).
4. Choose Settings > Reload sounds. Preview sounds then says each
   sound is yours, and your recordings replace the built-in CC0 and
   generated sounds one for one.

### Charlie's Enhancement Kit

The Enhancement Kit's original filenames are recognised directly:
`DoorOpen.wav`, `fs_grass_hard1.wav`, `Whangarei.mp3`, clinic and
Kingdom Hall doors, NestPod wobbles, gold, stadium cheers and the rest
map onto their Joyomon slots when the kit folder is chosen as a sound
pack, and the same names work as keys in `sound-map.txt`. A renamed,
import-ready personal pack (242 slots) is prepared separately for
Charlie; his files are never bundled in this repository.
