# Xenogenesis

You are alone on a barren planet. Start with bare hands, shape a tool from loose rock and find a source of light before sunset.

**0.4.1-alpha** is a single-player exploration prototype. New expeditions span a connected 256 × 256 tile world with no creatures or vegetation. A full day lasts six real minutes, starting at 08:00.

## Run

Use **Godot 4.8 stable**, standard edition, with the Compatibility renderer. Import `project.godot` in the editor and press **F5**, or run `godot --path .` from the repository root. No C++ build is required. Linux and Windows are the target platforms.

| Keys | Action |
| --- | --- |
| Space / C | Start a new expedition / continue a manual save |
| WASD / arrows | Move / aim independently |
| C during play | Knap two stones into a hand-held stone pick |
| Shift / Ctrl | Hold to sprint / crouch |
| E | Hold for two seconds while standing still near loose stones or a blue outcrop to gather materials |
| Tab / 1–5 | Open the pack / jump to a first-row slot |
| Arrows or WASD in pack | Navigate slots |
| Enter or Space in pack | Select a stack, then move, merge or swap it |
| X in pack / R in world | Drop a stack / recover one that fits from your current tile |
| Esc / Tab in pack | Cancel selection or close / close immediately |
| Esc | Pause or resume |
| Enter while paused | Save and return to title, replacing the previous manual save |

Walk two tiles west of spawn and hold **E** to gather two stones. Press **C** outside the pack to knap a pick. Carry it to the blue crystals three tiles east of spawn and hold **E** to chip out glowstone. It passively lights your surroundings at night while carried. Dropping the pick or glowstone removes its benefit. Gathered deposits stay depleted.

The pack holds 15 stacks and up to 24 kg. Opening it pauses the simulation. If the full haul won't fit, the deposit stays intact. Drop stacks to leave a cache on your tile. Stand on it and press R to take back one stack at a time.

The single manual save and survival record live in Godot's `user://` directory. On first launch, missing `expedition.save` and `scores.cfg` files are copied from the sibling `Lights Out` directory if available. Existing Xenogenesis files are never intentionally replaced by migration. Death does not erase the manual save. Versions 1–3 keep their map size, player position and collected cells. Previously repaired banks become wreckage and scrap starts at zero. Version 4 scrap becomes metal, with any excess cached on the player's tile. Existing version 1–5 saves retain industrial terrain, wreck salvage, batteries and the flashlight (F). New games use Stone Age rules. Saving writes version 6, including world type, pack layout, dropped stacks and harvested sites. Back up your save before overwriting it if you plan to return to an older build.

## Development

```sh
godot --headless --import
godot --headless --script tests/check.gd
```

See [design](GAME_DESIGN.md), [contributing](CONTRIBUTING.md), [roadmap](ROADMAP.md) and [changelog](CHANGELOG.md).

## License

All original project code, shaders, artwork, sounds, documentation and other project content are licensed under the **GNU General Public License version 3 only** (`GPL-3.0-only`). See [LICENSE](LICENSE). Contributions are accepted under the same terms.

Godot is a separate MIT-licensed engine. Distributions containing Godot must retain the applicable [engine and third-party notices](https://godotengine.org/license/).
