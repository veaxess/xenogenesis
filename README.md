# Xenogenesis

Single-player, top-down 2D survival horror on an alien planet. Explore the remains of a human expedition, conserve flashlight power and learn how a light-sensitive predator hunts.

**0.2.0-alpha** is a playable survival prototype. Construction, electrical networks and industrial automation are [planned](ROADMAP.md), not yet playable.

## Run

Use **Godot 4.8 stable**, standard edition, with the Compatibility renderer. Import `project.godot` in the editor and press **F5**, or run `godot --path .` from the repository root. No C++ build is required. Linux and Windows are the target platforms.

| Keys | Action |
| --- | --- |
| Space / C | Start a new expedition / continue a manual save |
| WASD / arrows | Move / aim independently |
| F | Toggle flashlight |
| Shift / Ctrl | Hold to sprint / crouch |
| E | Hold while stationary to patch a wound |
| Esc | Pause or resume |
| Enter while paused | Save and return to title, replacing the previous manual save |

Hold the beam on the Stalker to drive it back. If its frill opens and flashes orange, sidestep. Yellow cells restore flashlight power.

The single manual save and survival record live in Godot's `user://` directory. On first launch, missing `expedition.save` and `scores.cfg` files are copied from the sibling `Lights Out` directory if available. Existing Xenogenesis files are never intentionally replaced by migration. Death does not erase the manual save. Version 0.2 loads 0.1 expeditions in memory. Saving again writes the new format, so keep a copy if you plan to return to 0.1.

## Development

```sh
godot --headless --import
godot --headless --script tests/check.gd
```

See [design](GAME_DESIGN.md), [contributing](CONTRIBUTING.md), [roadmap](ROADMAP.md) and [changelog](CHANGELOG.md).

## License

All original project code, shaders, artwork, sounds, documentation and other project content are licensed under the **GNU General Public License version 3 only** (`GPL-3.0-only`). See [LICENSE](LICENSE). Contributions are accepted under the same terms.

Godot is a separate MIT-licensed engine. Distributions containing Godot must retain the applicable [engine and third-party notices](https://godotengine.org/license/).
