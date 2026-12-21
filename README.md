# Xenogenesis

You are the last human on a barren planet, a field engineer with a working suit and a failed power network. Cross shale basins and ruined survey sites, repair solar banks and plan your route home before dark.

**0.3.0-alpha** is a single-player exploration prototype. New expeditions span a connected 256 × 256 tile world with no creatures or vegetation. A full day lasts six real minutes, starting at 08:00.

## Run

Use **Godot 4.8 stable**, standard edition, with the Compatibility renderer. Import `project.godot` in the editor and press **F5**, or run `godot --path .` from the repository root. No C++ build is required. Linux and Windows are the target platforms.

| Keys | Action |
| --- | --- |
| Space / C | Start a new expedition / continue a manual save |
| WASD / arrows | Move / aim independently |
| F | Toggle flashlight |
| Shift / Ctrl | Hold to sprint / crouch |
| E | Hold still for two seconds near a broken solar bank to restore it |
| Esc | Pause or resume |
| Enter while paused | Save and return to title, replacing the previous manual save |

The first solar bank is two tiles west of the starting point. Restored banks recharge your flashlight while you stand nearby, even at night. Yellow cells restore seven seconds of power. Grid coordinates are relative to the landing site.

The single manual save and survival record live in Godot's `user://` directory. On first launch, missing `expedition.save` and `scores.cfg` files are copied from the sibling `Lights Out` directory if available. Existing Xenogenesis files are never intentionally replaced by migration. Death does not erase the manual save. Older saves keep their 128 × 128 layout, player position and collected cells, without creatures or combat wounds. Saving again writes version 3. Back up your save before overwriting it if you plan to return to an older build.

## Development

```sh
godot --headless --import
godot --headless --script tests/check.gd
```

See [design](GAME_DESIGN.md), [contributing](CONTRIBUTING.md), [roadmap](ROADMAP.md) and [changelog](CHANGELOG.md).

## License

All original project code, shaders, artwork, sounds, documentation and other project content are licensed under the **GNU General Public License version 3 only** (`GPL-3.0-only`). See [LICENSE](LICENSE). Contributions are accepted under the same terms.

Godot is a separate MIT-licensed engine. Distributions containing Godot must retain the applicable [engine and third-party notices](https://godotengine.org/license/).
