# Xenogenesis

You are the last human on a barren planet, a field engineer with a working suit and a failed power network. Cross shale basins and ruined survey sites, strip wreckage for scrap and conserve flashlight power for nightfall.

**0.4.0-alpha** is a single-player exploration prototype. New expeditions span a connected 256 × 256 tile world with no creatures or vegetation. A full day lasts six real minutes, starting at 08:00.

## Run

Use **Godot 4.8 stable**, standard edition, with the Compatibility renderer. Import `project.godot` in the editor and press **F5**, or run `godot --path .` from the repository root. No C++ build is required. Linux and Windows are the target platforms.

| Keys | Action |
| --- | --- |
| Space / C | Start a new expedition / continue a manual save |
| WASD / arrows | Move / aim independently |
| F | Toggle flashlight |
| Shift / Ctrl | Hold to sprint / crouch |
| E | Hold for two seconds while standing still near wreckage to collect materials |
| Tab / 1–5 | Open the pack / jump to a first-row slot |
| Arrows or WASD in pack | Navigate slots |
| Enter or Space in pack | Select a stack, then move, merge or swap it |
| X in pack / R in world | Drop a stack / recover one that fits from your current tile |
| Esc / Tab in pack | Cancel selection or close / close immediately |
| Esc | Pause or resume |
| Enter while paused | Save and return to title, replacing the previous manual save |

The first solar bank is two tiles west of the landing site. It yields 2 metal scrap, 2 copper wire, 1 electronics board and 1 glass. Hatches yield 3 metal and 2 polymer; survey signs yield 1 metal. Each wreck can be dismantled once. None can be repaired or supply power. Yellow cells instantly restore seven seconds of flashlight power.

The pack holds 15 stacks and up to 24 kg. Opening it pauses the simulation. If the full haul won't fit, the wreck stays intact. Drop stacks to leave a green cache on your tile. Stand on it and press R to take back one stack at a time. Crafting is not implemented yet.

The single manual save and survival record live in Godot's `user://` directory. On first launch, missing `expedition.save` and `scores.cfg` files are copied from the sibling `Lights Out` directory if available. Existing Xenogenesis files are never intentionally replaced by migration. Death does not erase the manual save. Versions 1–3 keep their map size, player position and collected cells. Previously repaired banks become wreckage and scrap starts at zero. Version 4 scrap becomes metal, with any excess cached on the player's tile. Saving again writes version 5, including pack layout, dropped stacks and dismantled sites. Back up your save before overwriting it if you plan to return to an older build.

## Development

```sh
godot --headless --import
godot --headless --script tests/check.gd
```

See [design](GAME_DESIGN.md), [contributing](CONTRIBUTING.md), [roadmap](ROADMAP.md) and [changelog](CHANGELOG.md).

## License

All original project code, shaders, artwork, sounds, documentation and other project content are licensed under the **GNU General Public License version 3 only** (`GPL-3.0-only`). See [LICENSE](LICENSE). Contributions are accepted under the same terms.

Godot is a separate MIT-licensed engine. Distributions containing Godot must retain the applicable [engine and third-party notices](https://godotengine.org/license/).
