# Xenogenesis

You are the last human on a barren planet, a field engineer with a working suit and a failed power network. Cross shale basins and ruined survey sites, strip wreckage for scrap and conserve flashlight power for nightfall.

**0.3.1-alpha** is a single-player exploration prototype. New expeditions span a connected 256 × 256 tile world with no creatures or vegetation. A full day lasts six real minutes, starting at 08:00.

## Run

Use **Godot 4.8 stable**, standard edition, with the Compatibility renderer. Import `project.godot` in the editor and press **F5**, or run `godot --path .` from the repository root. No C++ build is required. Linux and Windows are the target platforms.

| Keys | Action |
| --- | --- |
| Space / C | Start a new expedition / continue a manual save |
| WASD / arrows | Move / aim independently |
| F | Toggle flashlight |
| Shift / Ctrl | Hold to sprint / crouch |
| E | Hold for two seconds while standing still near wreckage to collect scrap |
| Esc | Pause or resume |
| Enter while paused | Save and return to title, replacing the previous manual save |

The first solar bank is two tiles west of the landing site. Solar banks yield 5 scrap, hatches 3 and survey signs 1. Each wreck can be dismantled once. None can be repaired or supply power. Yellow cells restore seven seconds of flashlight power.

The HUD shows scrap beside your landing-relative coordinates and live FPS in the upper right. Scrap has no spending mechanic yet.

The single manual save and survival record live in Godot's `user://` directory. On first launch, missing `expedition.save` and `scores.cfg` files are copied from the sibling `Lights Out` directory if available. Existing Xenogenesis files are never intentionally replaced by migration. Death does not erase the manual save. Versions 1–3 keep their map size, player position and collected cells. Previously repaired banks become wreckage and scrap starts at zero. Saving again writes version 4, including scrap and dismantled sites. Back up your save before overwriting it if you plan to return to an older build.

## Development

```sh
godot --headless --import
godot --headless --script tests/check.gd
```

See [design](GAME_DESIGN.md), [contributing](CONTRIBUTING.md), [roadmap](ROADMAP.md) and [changelog](CHANGELOG.md).

## License

All original project code, shaders, artwork, sounds, documentation and other project content are licensed under the **GNU General Public License version 3 only** (`GPL-3.0-only`). See [LICENSE](LICENSE). Contributions are accepted under the same terms.

Godot is a separate MIT-licensed engine. Distributions containing Godot must retain the applicable [engine and third-party notices](https://godotengine.org/license/).
