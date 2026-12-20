# Contributing to Xenogenesis

Use Godot 4.8 stable and keep the project playable without a native build. Discuss major mechanics or new dependencies in an issue before implementation. Keep changes focused, with a short description of player-facing effects and how you tested them.

## Layout

- `scenes/level.tscn` and `src/game.gd`: scene composition, simulation loop, Stalker decisions and drawing.
- `src/ai/`: perception, memory and pacing. Director hints are not proof of player location.
- `src/world/`: seeded terrain, navigation, collisions and rendering.
- `src/player/`, `src/audio/`, `src/ui/`: explorer, synthesized sound and HUD.
- `src/persistence/`: manual save schema and migration.
- `shaders/`: flashlight and visibility.
- `tests/check.gd`: headless regression suite.

## Engineering

Use GDScript for gameplay. Use tabs, snake_case functions and variables, and explicit types at system boundaries. Profile first: propose C++ via GDExtension for expensive work with a reproducible benchmark and a Linux/Windows build plan. Do not introduce native dependencies speculatively.

Keep `.uid` files with their resources. Do not include `.godot/`, binaries, local saves or credentials. Changes to world generation can invalidate seed-based saves even if the file schema is unchanged. Document compatibility and provide a migration or version check when needed.

Run both commands from the [README](README.md). Include a regression check for behavior changes and screenshots for visual changes. For AI bugs include the seed, lighting, terrain and movement mode. Never run tests against someone's real save.

## Licensing

By contributing you agree to license your contribution under GPL-3.0-only. Submit only work you have the right to distribute on those terms. Include provenance and editable source for artwork and audio. References inform the mood; do not submit extracted assets from other games.
