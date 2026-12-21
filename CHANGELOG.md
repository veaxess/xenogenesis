# Changelog

## 0.4.1-alpha — Stone Age

- Start new expeditions empty-handed, without industrial sites, batteries or a flashlight.
- Gather stones, knap a hand pick and extract glowstone for short-range light at night.
- Track world type in version 6 saves. Earlier expeditions retain industrial terrain and equipment.

## 0.4.0-alpha — Inventory & Resources

- Salvage five materials into a keyboard-operated field pack with 15 slots and a 24 kg limit.
- Move, merge and swap stacks, or leave stacks on the ground for a return trip.
- Save pack layout and caches in version 5. Convert existing scrap to metal without losing excess cargo.
- Batch terrain details to reduce draw calls and movement stutter.

## 0.3.1-alpha — Salvage

- Add live FPS and scrap totals to the gameplay HUD.
- Replace repairs and station charging with one-time salvage of solar banks, hatches and survey signs.
- Persist scrap and dismantled sites in version 4 saves. Previously repaired banks load as wreckage.

## 0.3.0-alpha — Last Engineer

- Replace active predators, plant life and creature audio with a solitary field engineer, shale, mineral formations and wind.
- Expand new expeditions to 256 × 256 tiles and add daylight, twilight, night and a local clock.
- Restore damaged solar banks with E and use them to recharge the flashlight. Repairs persist in version 3 saves.
- Load older expeditions using their original terrain layout, without combat state.

## 0.2.0-alpha — Foundation

- Move Stalker behavior, animation and perception out of the level controller into a separate actor. Each creature owns its navigation cache.
- Load version 1 expeditions without rewriting the original file. The next manual save writes version 2, with a separate Stalker section.
- Run the Godot 4.8 headless suite on Linux and Windows in CI.

## 0.1.0-alpha — Stranded

- Rename the Lights Out prototype to Xenogenesis and target Godot 4.8.
- Preserve the previous manual expedition and score through a non-destructive import.
- Include seeded wilderness and survey ruins, keyboard movement, flashlight survival, Stalker perception, injuries, stamina and positional audio.
- Organize project sources, document the design and add headless checks for contributions.
- Apply GPL-3.0-only to all original project content.
