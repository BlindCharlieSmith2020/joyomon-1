ManaMon 3: CC0 / public-domain sound and music pack
===================================================

310 audio files, one for every sound and music slot in ManaMon 3 version 1.2.0 (the game's
SoundData list has 310 entries, not 282). File names are exactly the game's sound names, so
each file replaces the built-in sound with the same name.

Formats (same as the built-in sounds):
  short sounds, creature calls, looping world sounds : WAV, 16-bit PCM, mono, 22.05 kHz
  music (mus_*), jingles (jin_*), ambience (amb_*)   : AAC in .m4a, mono, 22.05 kHz
  No OGG files.

Where to put it
  iPad / iPhone: Files app > On My iPad > ManaMon 3 > Sounds. Put the files straight in Sounds
    to replace the defaults, or put them in a subfolder (for example Sounds/CC0) and choose that
    sound pack in Settings.
  Android: copy the files into the folder you chose for custom sounds (the SAF folder), or into
    a subfolder of it to use as a sound pack.
  For the 1.2.1 build the files can also be copied over Resources/Sounds (iOS repo) and
    app/src/main/assets/Sounds (Android repo). Nothing in either repo has been changed yet.

Licensing
  Every file comes from a CC0 1.0 source: Freesound (filtered to Creative Commons 0), OpenGameArt
  (CC0) and Kenney.nl (CC0). CC0 needs no attribution, but credits.csv lists the source URL,
  author, licence and edits for every file anyway. Nothing from VGStorm's Manamon games or from
  Eloquence, Duxbury, HumanWare, JW, Acapela, Backpack Studio, Apple or Freedom Scientific.

Notes
  - Freesound files are the site's high-quality MP3 previews, converted to the game's format.
  - Music and ambience loops have their start crossfaded with the audio that follows the loop
    end, so the loop point is continuous.
  - Creature calls (call_*): real tui, bellbird/korimako, ruru and kea recordings are used where a
    CC0 one existed. The other calls are CC0 recordings of similar animals (pigeons, robins,
    owls, penguins, seals, crickets and so on), sometimes pitch-shifted. They are stand-ins for
    the fictional ManaMon voices, not necessarily that species.
  - Edits: trimmed, cut to length, pitch-shifted or filtered where noted, made mono, resampled
    to 22.05 kHz and level-normalised.
