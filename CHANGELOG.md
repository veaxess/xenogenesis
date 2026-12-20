# Changelog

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
