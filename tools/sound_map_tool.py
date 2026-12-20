#!/usr/bin/env python3
"""Map a huge personal sound library onto Joyomon's sound slots.

Standard library only; runs on Windows, macOS and Linux. It never reads audio
contents: indexing records names, sizes and a guessed category only, so a
multi-terabyte library can be indexed without loading it. Only the files you
map are copied into the pack.

  python3 sound_map_tool.py scan    "D:\\Sounds" --index library.tsv
  python3 sound_map_tool.py suggest --index library.tsv --out suggestions.tsv
  python3 sound_map_tool.py check   --map my-map.tsv --library "D:\\Sounds"
  python3 sound_map_tool.py build   --map my-map.tsv --library "D:\\Sounds" --out "Charlie pack"

A map file is tab-separated (or "key = path"):  step_grass_0<TAB>Footsteps/Grass Walk 01.wav
Paths are relative to the library root. build copies each mapped file into the
pack under its Joyomon name and writes sound-map.txt, so the pack also works
if you later swap a file. Copy the pack folder into Files > Joyomon > Sounds
and choose it in Settings > Sound pack, then Reload sounds.
"""
import argparse
import os
import re
import shutil
import sys

PLAYABLE = {".wav", ".m4a", ".mp3", ".aac", ".caf", ".aif", ".aiff", ".flac"}
AUDIO = PLAYABLE | {".ogg", ".opus", ".wma", ".mid", ".midi"}

CATEGORY_WORDS = [
    ("footsteps", "footstep footsteps step steps walking walk gravel grass carpet wood tile snow mud sand water splash concrete driveway ramp metal rock tallgrass foley"),
    ("calls", "call cry creature animal bird roar chirp"),
    ("battle", "hit impact punch whoosh sword battle attack explosion thud slap"),
    ("ambience", "ambience ambient background rain wind river ocean forest night room tone loop bus car train ferry flight cabin road rails waves transportation vehicle"),
    ("music", "music theme song loop melody soundtrack"),
    ("ui-and-world", "menu click beep bell door shop till coin ui interface button"),
    ("life-and-home", "kitchen eating drink shower toilet home house cat dog"),
    ("attractions", "ride rollercoaster zoo crowd fairground"),
    ("ipad", "phone tablet notification ringtone keyboard typing"),
]


def tokens(text):
    return [t for t in re.split(r"[^a-z0-9]+", text.lower()) if t and not t.isdigit()]


def guess_category(path):
    words = set(tokens(path))
    best, score = "uncategorised", 0
    for name, vocab in CATEGORY_WORDS:
        s = len(words & set(vocab.split()))
        if s > score:
            best, score = name, s
    return best


def slot_rows(repo=None):
    """Joyomon slots parsed from the generated SoundData Swift files."""
    here = os.path.dirname(os.path.abspath(__file__))
    roots = [repo] if repo else [os.path.dirname(here), os.getcwd()]
    rows = []
    for root in roots:
        if not root:
            continue
        for name in ("SoundData.swift", "SoundData13.swift"):
            path = os.path.join(root, "Core", "Sources", "ManaCore", name)
            if os.path.exists(path):
                with open(path, encoding="utf-8") as fh:
                    for m in re.finditer(r'\["([^"]+)",\s*"([^"]*)",\s*"(loops|once)"', fh.read()):
                        rows.append((m.group(1), m.group(2), m.group(3)))
        # Ship-empty slots defined as SoundRow values (travel, services,
        # phone life, wall sonar): Charlie's own files, for example from
        # the Adobe Audition packs he downloads himself, map onto these.
        for name in ("Realified.swift", "BuildingSounds.swift", "PhoneLife.swift", "Sonar.swift", "BeaconSounds.swift"):
            path = os.path.join(root, "Core", "Sources", "ManaCore", name)
            if os.path.exists(path):
                with open(path, encoding="utf-8") as fh:
                    for m in re.finditer(
                            r'SoundRow\(key:\s*"([^"]+)",\s*desc:\s*"([^"]*)",\s*loops:\s*(true|false)',
                            fh.read()):
                        rows.append((m.group(1), m.group(2),
                                     "loops" if m.group(3) == "true" else "once"))
        seen = set()
        rows = [r for r in rows if not (r[0] in seen or seen.add(r[0]))]
        if rows:
            break
    return rows


def folder_for(key):
    k = key.lower()
    if k.startswith("mus_battle") or k in ("mus_gym", "mus_cup", "mus_gorse"):
        return "music/battle"
    if k.startswith("mus_"):
        return "music/overworld"
    if k.startswith("jin_") or k == "advert_jingle":
        return "music/jingles"
    if k.startswith("loop_"):
        return "ambience/loops"
    if k.startswith("amb_"):
        return "ambience"
    if k.startswith("call_"):
        return "calls"
    if k.startswith("step_"):
        return "footsteps"
    if k.startswith("ride_"):
        return "attractions/rides"
    if k.startswith("zoo_"):
        return "attractions/zoo"
    if k.startswith(("ipad_", "asb_", "touch_id_")) or k == "update_done":
        return "ipad"
    if k.startswith(("move_", "hit_", "status_", "stat_", "pod_", "switch_")) or k in (
            "crit", "miss", "faint", "encounter_sting", "encourage", "evolve_shimmer",
            "learn", "level_up", "run_away", "type_change", "xp_tick"):
        return "battle"
    if k.startswith(("menu_", "item_", "gift_")) or k in ("buy", "dialog_next", "shop_bell", "poi_ping"):
        return "ui-and-world"
    return "life-and-home"


def cmd_scan(args):
    root = os.path.abspath(args.library)
    n = skipped = 0
    total = 0
    with open(args.index, "w", encoding="utf-8", newline="\n") as out:
        out.write("path\tsize\tcategory\n")
        for dirpath, dirnames, filenames in os.walk(root):
            dirnames[:] = [d for d in dirnames if not d.startswith(".")]
            for name in filenames:
                ext = os.path.splitext(name)[1].lower()
                if ext not in AUDIO:
                    skipped += 1
                    continue
                full = os.path.join(dirpath, name)
                try:
                    size = os.path.getsize(full)  # metadata only; audio is never read
                except OSError:
                    skipped += 1
                    continue
                rel = os.path.relpath(full, root).replace(os.sep, "/")
                out.write(f"{rel}\t{size}\t{guess_category(rel)}\n")
                n += 1
                total += size
                if n % 10000 == 0:
                    print(f"indexed {n} files...", file=sys.stderr)
    print(f"Indexed {n} audio files ({total / 1e9:.2f} GB) by name only; "
          f"{skipped} non-audio or unreadable files skipped. Index: {args.index}")


def read_index(path):
    rows = []
    with open(path, encoding="utf-8") as fh:
        header = fh.readline()
        if not header.startswith("path\t"):
            fh.seek(0)
        for line in fh:
            parts = line.rstrip("\n").split("\t")
            if len(parts) >= 3 and parts[0]:
                rows.append((parts[0], int(parts[1] or 0), parts[2]))
    return rows


def cmd_suggest(args):
    slots = slot_rows(args.repo)
    if not slots:
        sys.exit("Could not find Joyomon's SoundData.swift; run from the repository or pass --repo.")
    index = [(p, s, c, set(tokens(p))) for p, s, c in read_index(args.index)
             if os.path.splitext(p)[1].lower() in PLAYABLE]
    print(f"{len(index)} playable files in the index; suggesting for {len(slots)} slots...",
          file=sys.stderr)
    with open(args.out, "w", encoding="utf-8", newline="\n") as out:
        out.write("slot\tcategory\tdescription\trank\tscore\tsuggested file\n")
        for key, desc, _loops in slots:
            want = set(tokens(key)) | set(tokens(desc))
            want.discard("version")
            scored = []
            for path, _size, cat, words in index:
                score = len(want & words)
                if score:
                    if cat == folder_for(key).split("/")[0]:
                        score += 2
                    scored.append((score, path))
            scored.sort(key=lambda t: (-t[0], t[1].lower()))
            for rank, (score, path) in enumerate(scored[:args.top], 1):
                out.write(f"{key}\t{folder_for(key)}\t{desc}\t{rank}\t{score}\t{path}\n")
    print(f"Suggestions written to {args.out}. Copy the lines you like into a map file "
          f"as: slot<TAB>path, then run build.")


def read_map(path):
    entries, problems = [], []
    with open(path, encoding="utf-8") as fh:
        for i, raw in enumerate(fh, 1):
            line = raw.strip()
            if not line or line.startswith(("#", "//")):
                continue
            if "=" in line:
                key, rel = line.split("=", 1)
            elif "\t" in line:
                key, rel = line.split("\t", 1)
            elif "," in line:
                key, rel = line.split(",", 1)
            else:
                problems.append(f"line {i}: no equals sign or tab")
                continue
            entries.append((key.strip().lower(), rel.strip().strip('"'), i))
    return entries, problems


def validate(entries, library, slots):
    problems = []
    known = {k for k, _d, _l in slots}
    root = os.path.abspath(library)
    for key, rel, line in entries:
        if known and key not in known:
            problems.append(f"line {line}: {key} is not a Joyomon sound name")
            continue
        ext = os.path.splitext(rel)[1].lower()
        if ext not in PLAYABLE:
            problems.append(f"line {line}: {key} file type {ext or '(none)'} cannot play on iOS; "
                            f"use WAV, M4A, MP3, AAC, CAF, AIFF or FLAC")
            continue
        full = os.path.normpath(os.path.join(root, rel))
        if not full.startswith(root + os.sep):
            problems.append(f"line {line}: {key} path escapes the library folder")
        elif not os.path.isfile(full):
            problems.append(f"line {line}: {key} file not found: {rel}")
    return problems


def cmd_check(args):
    entries, problems = read_map(args.map)
    problems += validate(entries, args.library, slot_rows(args.repo))
    for p in problems:
        print(p)
    print(f"{len(entries)} mapped, {len(problems)} problem(s).")
    return 1 if problems else 0


def cmd_build(args):
    entries, problems = read_map(args.map)
    problems += validate(entries, args.library, slot_rows(args.repo))
    if problems:
        for p in problems:
            print(p)
        sys.exit(f"{len(problems)} problem(s); nothing copied. Fix the map and run again.")
    root = os.path.abspath(args.library)
    copied = skipped = 0
    total = 0
    map_lines = ["# Joyomon sound pack built by tools/sound_map_tool.py",
                 "# Only these mapped files were copied; the rest of the library stayed put."]
    for key, rel, _line in entries:
        src = os.path.join(root, rel)
        ext = os.path.splitext(rel)[1].lower()
        dest_rel = f"{folder_for(key)}/{key}{ext}"
        dest = os.path.join(args.out, *dest_rel.split("/"))
        size = os.path.getsize(src)
        total += size
        map_lines.append(f"{key} = {dest_rel}")
        if args.dry_run:
            print(f"would copy {rel} -> {dest_rel} ({size} bytes)")
            copied += 1
            continue
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        if os.path.exists(dest) and os.path.getsize(dest) == size and not args.force:
            skipped += 1
            continue
        if args.link:
            try:
                if os.path.exists(dest):
                    os.remove(dest)
                os.link(src, dest)
            except OSError:
                shutil.copy2(src, dest)
        else:
            shutil.copy2(src, dest)
        copied += 1
        if copied % 50 == 0:
            print(f"copied {copied} of {len(entries)}...", file=sys.stderr)
    if not args.dry_run:
        os.makedirs(args.out, exist_ok=True)
        with open(os.path.join(args.out, "sound-map.txt"), "w", encoding="utf-8", newline="\n") as fh:
            fh.write("\n".join(map_lines) + "\n")
    print(f"{'Would copy' if args.dry_run else 'Copied'} {copied} mapped files "
          f"({total / 1e6:.1f} MB), {skipped} already up to date. Pack: {args.out}")
    print("Copy that pack folder into Files > Joyomon > Sounds, choose it in "
          "Settings > Sound pack, then Reload sounds. Preview by category in "
          "Settings > Preview sounds and music.")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("scan", help="index a library by name only")
    p.add_argument("library")
    p.add_argument("--index", default="library-index.tsv")
    p.set_defaults(fn=cmd_scan)
    p = sub.add_parser("suggest", help="suggest library files for each Joyomon slot")
    p.add_argument("--index", default="library-index.tsv")
    p.add_argument("--out", default="suggestions.tsv")
    p.add_argument("--top", type=int, default=5)
    p.add_argument("--repo")
    p.set_defaults(fn=cmd_suggest)
    for name, fn, help_text in (("check", cmd_check, "validate a map"),
                                ("build", cmd_build, "copy only the mapped files into a pack")):
        p = sub.add_parser(name, help=help_text)
        p.add_argument("--map", required=True)
        p.add_argument("--library", required=True)
        p.add_argument("--repo")
        if name == "build":
            p.add_argument("--out", required=True)
            p.add_argument("--dry-run", action="store_true")
            p.add_argument("--force", action="store_true")
            p.add_argument("--link", action="store_true", help="hard-link instead of copying where possible")
        p.set_defaults(fn=fn)
    args = ap.parse_args()
    return args.fn(args) or 0


if __name__ == "__main__":
    sys.exit(main())
