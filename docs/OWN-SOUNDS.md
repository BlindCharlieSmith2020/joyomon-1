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
