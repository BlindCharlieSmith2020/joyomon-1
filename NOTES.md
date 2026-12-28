## Version 1.4.20 (build 40), 28 Dec 2026 — doors/beacons perceptibly different
- Fix for Charlie's verdict that pack v2 beacons/doors sounded unchanged: clinic and shop entrances
  were classified healing/shop and sang generic loop_healing/loop_shop, generic door/beacon files were
  identical in packs v1/v2, and per-building beacon pitches were quarter-tone neighbours.
- Every building entrance/exit now sings loop_door_<kind> and warps play door_<kind>_open/close,
  including clinics and shops; healing/shop kinds are preserved for selection, and counters inside
  keep loop_healing/loop_shop. Door-beacon toggle silences building entrances too.
- Generated per-building beacons use a wide two-octave fifths pitch ladder, 1-4 pulse rhythms and
  timbre families. Learn sounds previews all 35 building beacons plus representative door open/close.
- Reload sounds names the exact selected pack folder and counts per-building beacon/open/close
  overrides out of 35, plus generic/healing/shop sources. Preview sounds says exact pack and path.
- Personal Enhancement Pack v3 (import only, never bundled) replaces all 105 per-building files and
  generic door/beacon/healing/shop files with dramatically distinct versions; calls preserved.

## Version 1.4.19 (build 39), 28 Dec 2026 — random day sensations, Reality Portal
- Random sensations arrive through the day while walking: dystonia spasms (leg, hip vice, hand, neck/shoulder),
  UTI urgency and burning, hay fever, fatigue, hunger, thirst, headache, back/scapula ache, heat, chill,
  windy tummy, itchy skin, brain fog, and pleasant warm glow / spring in step / calm breath. Weighted by
  needs, place, warmth and time of day; recent sensations do not repeat; each has rotating concrete
  graphic/ultra/extreme narration with no repeated labels or tails, a halfway reminder, easing narration,
  modest need effects and slower walking during dystonia/UTI. Care choices live in How you're feeling
  (rest, stretch, drinks, toilet, snack, fresh air, wash, quiet, support text, in-game doctor, wait).
  Settings: Random day sensations off/low/normal/frequent (normal default, on for existing saves) and a
  separate Dystonia and UTI sensations on/off. Fictional in-game narration, not medical advice.
- Reality Portal in every Joyomon Clinic waiting area, clearly labelled, beacon singing while walking only
  (loop_reality_portal, ship-empty import slot with generated warm shimmer). Interact or use the game menu
  to step through to Charlie's bedroom recreated inside the game: warm, safe, bed/wardrobe/bookcase/chair/
  basin, rest, save, sit, and the return portal to the same clinic and square. Narrated concretely at every
  description intensity. A door inside the game world, not real-world travel.

## Version 1.4.18 (build 38), 28 Dec 2026 — beyond-realistic sounds, per-building doors
- New generated footstep surfaces, five variants each: footpath (slab + joint tick), kerb (edge, drop,
  landing), asphalt roads (tar-seal grit), puddle, fallen leaves and ice. Learned squares bend by place:
  some hard squares hold puddles, grass near trees drifts with leaves, deep-cold snow glazes to ice.
  A quiet clothing-rustle layer rides under every stride and a cane tap answers on hard ground.
  Sparse place-true life sounds while walking: birds, cicadas, distant traffic and dogs, wind, leaves,
  rain patter, and an indoor clock. Matching haptic textures for the new surfaces.
- Doors change building to building, Manamon-style in behaviour: every building kind has its own door
  beacon loop (loop_door_cafe, loop_door_hospital, ...) singing from the doorway, and its own
  door_<kind>_open / door_<kind>_close (shop bell, hospital slide, hall echo, house creak, bank clunk).
- All 48 walking/life slots and 108 door slots are ship-empty import slots with original procedural
  generated fallbacks. No Manamon or other proprietary samples are bundled. Charlie's personal
  Enhancement pack replaces any slot by name or sound-map.txt; a supplied generic door_open.wav,
  door_close.wav or loop_door.wav stands in for building kinds not supplied specifically.

## Version 1.4.17 (build 37), 26 Dec 2026 — Extreme graphic narration
- Extreme graphic mode above Ultra: concrete per-action unique detail, no repeats or generic tails, across services, Joyomon/pet care (including toilet/defecation, washing, grooming, playing), battles and cutscenes. Worship/medical/family scenes stay dignified and tender.
- Ultra narration concrete-detail fix and iOS/iPadOS 27.4 beta 1 v2 device entries (build 24D5036l).
- Sounds ship empty/CC0 as before; Charlie's personal Enhancement Pack (594 replaced sounds/music, creature calls preserved) is imported by him and is not bundled in the app or repository.

## Version 1.4.16 (build 36), 22 Dec 2026 — massive update, same as Windows 1.0.1
- 54,000 NZ Joyomon types: deterministic catalogue (18,000 families x 3 stages, 20 NZ types, 14 habitats, rarity), DOC 54,000 known-species figure, macron-insensitive encyclopedia search, habitat browse, wild encounters (25 percent of grass/water encounters) and capture/party/storage via nz<id> keys converting on demand. Original species and saves unchanged.
- Pets: adopt dog/cat/rabbit/budgie/guinea pig/axolotl at the Pet Shelter, name, feed/water/groom/bathe/play/pat/rest at full realistic timing, follow companion, happiness/health/bond, saved.
- Voice chat with your character: push-to-talk Speech recognition (on-device where supported), typed fallback, suggested prompts, cast player voice replies, aware of location/party/pets/protected people/villains, transcript saved. No cloud, no cloning; permission failures spoken loudly.
- Four villain factions: Nullwave Syndicate (cyber attackers), Quiet Choir (mind controllers), Gorse Gang (poachers), Silencers (sound thieves); leaders, grunts, hideouts, three-quest chains, badges, status effects and resist actions (encourage/kindness/protected people/pet help), saved progression.
- Sounds/music: generated villain/pet/kindness/voice-chat slots and villain/kindness music themes, ship-empty imports override, Learn sounds entries, no ducking by default. Sonar only while walking, realistic timing, Optislim, Kindness Detector and lock/update fixes preserved.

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

## Version 1.4.15 (build 35), 22 Dec 2026
- Kindness Detector on the in-game iPhone Home Screen (iPhone only): scans the people
  actually present on the current map, nearest first with steps and bearing, spoken
  progress, gentle chime and haptics (ship-empty svc_kindness_*.wav slots, generated
  fallbacks). Every detected person gets a kindness reading and a kind reason derived
  from their name, role and dialogue; nobody is ever labelled unkind. Add one person,
  add all detected, scan yourself ("Warning, altruism detected, please look after
  yourself for once, you beautiful person you"), and keep them in the saved
  "To be protected people" list (also in the Phone app) with where and when they were
  first detected, dedupe, remove, and clear-with-confirmation. Empty areas say so
  kindly and suggest somewhere busier. Sonar/beacons pause in the phone as before and
  locking still returns to exploring. Supersedes the 1.4.14 workflow if not yet run.
- Full realistic timing everywhere, not just services: showering (15 real minutes),
  Joyomon care (feed 10, water 5, groom 15, bathe 20, play 15, pat 3, rest 30),
  personal care (toilet 5, teeth 3, face 2, hands 1, wardrobe 5), eating and drinking,
  clinic healing, meetings, albatross and all travel, nap and sleep now run
  1 real minute per game minute by default, uncapped, every action described spread
  across the duration with scaled repeat sounds/haptics, spoken progress/percent/real
  time left, Enter to skip, and wall-clock catch-up after backgrounding/screen lock.
  Settings "Realistic timing" Shorter (1 real second per game minute), Quick and
  Instant shorten the lot; existing saves stay realistic unless a shorten was chosen.
  Walking stays at stride pace. Needs/effects apply on completion or skip, once.

## Version 1.4.14 (build 34), 22 Dec 2026
- Fixed the in-game iPhone (and iPad) not locking: Lock now clears every game-menu, shop,
  Settings and app screen above exploration, speaks that the device is locked, and resumes
  map music, wall sonar and looped beacons. Unlocking again with Face ID/Touch ID or passcode
  still works. App and Software Update screens now replace each other instead of stacking.
- Fixed in-game Software Update: installing a beta now genuinely persists the installed
  version and build in the save, the update list and detail say "installed", reinstalling
  says "already installed", Home/Settings/About show the running version, the beta channel
  (developer/public/off) is selectable and saved, and rollback returns to the previous
  version with VoiceOver back first and nothing lost. Storage is checked against the
  device's real in-game free space, so a normal phone is never falsely storage-full.
- Added iOS 28 beta 1, build 25A5734W, 24.40 GB to iPhone Software Update. No iPadOS
  equivalent was invented.

## Version 1.4.13 (build 33), 22 Dec 2026
- Optislim: Chemist Warehouse Optislim department (flavoured sachets and boxes, representative NZ
  cents pricing) adds flavoured servings to the bag; one starter box of 7 chocolate servings is
  seeded once so the kitchen/teleporter work immediately, then Chemist Warehouse is the refill.
  Kitchen food is Optislim instead of generic food (water and tea stay). Optislim teleporter in
  the kitchen and Chemist Warehouse: choose Michael, Mum Mere, Aunty Treena, Nikau, Professor
  Kingi, Tama or Uncle Rewi; uses 1 serving for Charlie, 2 with his lead Joyomon. Michael's shakes
  roll a random texture and a random actual flavour that never matches the pack, disgusting but
  kind, lower mood/happiness, still filling. Everyone else's are smooth, match the pack, and
  nicer than McDonald's shakes. Ship-empty optislim_*.wav slots with generated fallbacks.
- Services in full real time: realistic is 1 real minute per game minute (15-minute haircut 15
  real minutes, 60-minute massage 1 real hour, 4-hour service 4 real hours), services only.
  Shorten-time options in Settings and at service start: Realistic, Shorter (1 real second per
  game minute), Quick, Instant. Skip and progress (current action, percent, real time left)
  always work. Long services spread every-action narration, sounds and haptics kindly; wall-clock
  elapsed means backgrounding/screen lock catches up on return instead of corrupting completion.
- Every action described: services and daily-life actions narrate each distinct step in order
  (arriving, checking in, tools, body areas, sips, shampoo, payment, leaving), compressed
  proportionally at shorter paces. Narration verbosity setting: every action (default) or stage
  summaries. Description intensity gains Ultra graphic, real life as real life (opt-in; existing
  saves keep their intensity). Sickness intensity gains Gentle (existing default), Realistic and
  Punishing (opt-in): longer/stronger sickness, slower shakier walking, faster needs drain,
  harder Joyomon care, relapse if pushing through, recovery by rest/fluids/kai/nice Optislim.
  No game over, no medical advice.
- OSM-inspired realistic layout layer over existing street towns (street/building data derived
  from OpenStreetMap, (c) OpenStreetMap contributors, ODbL 1.0; no Google Maps data/tiles):
  road hierarchy, named intersections, tactile/signalised crossings, bus stops, monotonic street
  numbering, map-real Where-am-I/scan readouts, connectivity audit, ship-empty GeoJSON import
  summary. Existing named places and approved content preserved; full per-town geometry rebuild
  remains future work.
- Traffic lights only where they belong (major intersections and busy school/hospital/shopping
  crossings; quiet streets get give-way/stop/zebra/roundabout), 90-second phases with pedestrian
  walk beeps, locator tick, spoken crossing status, red-crossing warning. Street furniture:
  street lights, power poles, letterboxes, speed bumps near schools/daycare, bins, bus stops.
- Whangārei Hospital modelled from public sources (Health NZ, Healthpoint, Te Kōtuku Extension;
  no Google Maps data): entry gate, driveway loop, ambulance bay, ED and main entrances,
  drop-off, main car park with 33 accessible parks, Maunu Road bus stop, and every public floor
  explorable by lift/stairs (LG Chapel of St Luke, Ground ED/outpatients/radiology/pharmacy/
  orthotics/neurology, L1 Ward 12 and maternity, L2 Ward 14/paediatrics/SCBU, L3 laboratory/
  theatres/ICU, L4 surgical/coronary/dialysis modelled, L5 Ward 16). Sourced floor relationships
  kept; exact internal geometry is modelled, not claimed exact.
- Home scales (bathroom and kitchen): weigh Charlie and/or lead Joyomon, last weights and
  history saved with dates, kind change-since-last wording, no judgement or medical advice.
  In-game starting weight is a neutral game value.
- Kingdom Halls realistic (foyer, auditorium, platform, literature counter, library, mothers'
  room, toilets, cleaning cupboard, kitchenette, noticeboard, sound/AV desk, exits, gardens)
  with every-action meeting narration. Waipapa Kingdom Hall is in Kerikeri up north; a friendly
  albatross flies Charlie and his Joyomon Whangārei to Waipapa/Kerikeri and back with wingbeats,
  wind, coastline, thermals, banking and landing, sonar off in flight. Maunu Kingdom Hall
  Armstrong Avenue keypads preserved exactly.
- Phone keypad with DTMF tones, backspace, clear, extension entry, recent calls and contacts;
  Raumanga Medical Centre and district nurses (with extension) are proper contacts, dialling
  your own number reaches your own voicemail, unknown numbers ring, go to voicemail, are busy,
  wrong or disconnected. Calls from anyone: family, friends, shops, Chemist Warehouse,
  hospital, district nurses, Kingdom Hall, NorthAble Lynkz, One NZ and townspeople, with
  caller ID, answer/decline/voicemail/text-back, missed-call log and voicemail playback.
  Incoming-call frequency setting: off/low/normal/chatty.
- Cyber-attack scene for phone, laptop, tablet and watch, handled kindly: Charlie disconnects,
  restarts, restores from backups, calls One NZ and family, uses his offline sanity list,
  checks neighbours and prays; recovery always possible, nothing permanently lost. Setting
  Off/Rare (default)/Normal, plus a manual drill in Phone so Charlie controls when he faces it.
- Phone and iPad apps: DoorDash (browse, cart, checkout, delivery tracking, Optislim tie-in),
  Noel Leeming (departments, prices, stock, click-and-collect, Tash), Trade Me (listings,
  watchlist, bidding, seller messages, courier), Messenger (chats with anyone, Michael always
  on), Facebook (fictional feed, groups, Marketplace, posts). iOS and iPadOS betas in Settings,
  Software Update with developer/public beta channel, version, build, release notes and file
  size for every update, spoken download progress, storage check, install, restart, VoiceOver
  back first, beta bugs and rollback. App Store updates list file sizes too.
- Includes 1.4.12 sonar/beacons only while walking; one workflow run covers both.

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
