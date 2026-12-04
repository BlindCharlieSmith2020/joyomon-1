
## Evolution lines (steering 4, Dec 4 2026, about 5 pm NZDT)
- All 71 species are in a line (25 young stages added, numbers 47-71; the ManaDex order comes from Dex.ordered, young before adult; use Dex.number(key)).
- Evo kinds: level, bond, item (storm_feather/frost_crystal/paua_shell; geyser_pebble = Kōura form), night, day, location (EvoPlaces: tongariro/sea/alpine).
- Legendaries Moa and Pouākai have an "ascended" form toggled with the Aurora Shard (Rakiura clinic after game clear). Calls call_moa_ascended / call_pouakai_ascended.
- EvolutionScene (Evolution.swift): opening beats -> cancel() or complete(). Nickname kept, type change announced, moves learned, declinedEvoLevel stops re-asking until the next level.
- Battle.leveledUp lists creatures to check after a battle: EvolutionScene.candidates(party, leveled:, map:, night:).
- Game.swift TODO: run scenes after battles, on Bag item use (itemEvolution), play shimmer + jin_evolve + DualSense "evolve" haptic; Cancel key = stop.
- Shops.stock(kind, badges:, town:, cleared:) in Items.swift.
