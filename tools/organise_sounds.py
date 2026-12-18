# SPDX-License-Identifier: GPL-2.0-or-later
"""Move built-in sounds into category folders (filenames unchanged). Idempotent:
already-moved files are left alone. Run from the repo root: python3 tools/organise_sounds.py"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sound_folders import FOLDERS

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOUNDS = os.path.join(ROOT, 'Resources', 'Sounds')

def main():
    moved = 0
    for name in sorted(os.listdir(SOUNDS)):
        src = os.path.join(SOUNDS, name)
        if not os.path.isfile(src):
            continue
        stem, ext = os.path.splitext(name)
        folder = FOLDERS.get(stem)
        if not folder:
            continue
        dest_dir = os.path.join(SOUNDS, folder)
        os.makedirs(dest_dir, exist_ok=True)
        os.rename(src, os.path.join(dest_dir, name))
        moved += 1
    os.makedirs(os.path.join(SOUNDS, 'music', 'midi'), exist_ok=True)
    import enhance_sounds
    enhance_sounds.main()
    print(f'moved {moved} sounds into category folders')

if __name__ == '__main__':
    main()
