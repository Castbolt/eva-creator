# Editor icons

All SVG files in this folder come from **Lucide** (https://lucide.dev), an open-source icon set.

- Package: `lucide-static` **1.89.0**, downloaded from the official npm registry:
  `https://registry.npmjs.org/lucide-static/-/lucide-static-1.89.0.tgz`
  (integrity `sha512-bYYyGCTr49WMpv920sv8hs1YyQquQBi5gnNMfozJXJaSl4N2K7Qa0VYgOYXgar2rqZuIVy3vwB+JY7hXSOXmqw==`)
- License: **ISC** (some glyphs are derived from Feather, MIT). Full text: [`LICENSE-lucide.txt`](LICENSE-lucide.txt).
- Copyright (c) 2026 Lucide Icons and Contributors.

## Modifications

Only two mechanical changes were made, so that Godot can tint the icons through the theme
(`icon_normal_color`, `icon_hover_color`, `icon_disabled_color`, ...):

1. `stroke="currentColor"` replaced with `stroke="#ffffff"` (Godot's SVG importer has no `currentColor`).
2. The `<!-- @license ... -->` comment line was removed; this file and `LICENSE-lucide.txt` carry the notice instead.

Geometry, viewBox (24x24), stroke width (2) and caps are unchanged.

## Files

| File | Lucide name | Used for |
|---|---|---|
| `menu.svg` | menu | Main menu |
| `file-plus.svg` | file-plus | New project |
| `folder-open.svg` | folder-open | Open project |
| `save.svg` | save | Save / Save as |
| `undo-2.svg` | undo-2 | Undo |
| `redo-2.svg` | redo-2 | Redo |
| `circle-check-big.svg` | circle-check-big | Validate |
| `play.svg` | play | Run simulator, play voice clip |
| `languages.svg` | languages | Translatable field tag, translation issues, Project languages menu item |
| `chevron-down.svg` | chevron-down | Dropdown arrow (OptionButton / MenuButton) |
| `square-plus.svg` | square-plus | Add node |
| `trash-2.svg` | trash-2 | Delete node / item |
| `unlink.svg` | unlink | Disconnect links |
| `network.svg` | network | Auto layout |
| `scan.svg` | scan | Fit all |
| `hand.svg` | hand | Hand (pan) mode |
| `zoom-in.svg` | zoom-in | Zoom in |
| `zoom-out.svg` | zoom-out | Zoom out |
| `map.svg` | map | Minimap toggle |
| `magnet.svg` | magnet | Snap to grid |
| `clapperboard.svg` | clapperboard | Episodes tab |
| `users.svg` | users | Actors tab |
| `variable.svg` | variable | Variables tab |
| `square-terminal.svg` | square-terminal | Commands tab |
| `triangle-alert.svg` | triangle-alert | Issues tab, warnings |
| `circle-x.svg` | circle-x | Errors |
| `rotate-ccw.svg` | rotate-ccw | Simulator: restart |
| `step-back.svg` | step-back | Simulator: step back |
| `step-forward.svg` | step-forward | Simulator: next |
| `audio-lines.svg` | audio-lines | Simulator: auto voice |
| `volume-2.svg` | volume-2 | Voice clip present |
| `square.svg` | square | Stop playback |
| `x.svg` | x | Remove option / branch, close |
| `plus.svg` | plus | Add option / branch / item |
| `plug.svg` | plug | MCP server off |
| `plug-zap.svg` | plug-zap | MCP server on |
| `settings.svg` | settings | Settings dialog entry |
| `circle-help.svg` | circle-help | Help entries |
| `info.svg` | info | About |
| `keyboard.svg` | keyboard | Keyboard and gestures |
| `book-open.svg` | book-open | Open demo |
| `file-input.svg` | file-input | Import (CSV, Voice Pack) |
| `file-output.svg` | file-output | Export (scenario/, Voice Job) |
| `history.svg` | history | Open recent |
| `copy.svg` | copy | Copy version info |
| `external-link.svg` | external-link | Links to the repository |
| `command.svg` | command | Command palette (later phase) |
| `refresh-cw.svg` | refresh-cw | Launcher: check for updates |
| `download.svg` | download | Launcher: install / update |
| `check.svg` | check | Checked menu items |
| `lock.svg` | lock | Read-only fields |
| `wifi-off.svg` | wifi-off | Offline notice |
| `loader-circle.svg` | loader-circle | MCP starting state |

## Added in 0.4.0 (spec §15)

From `lucide-static` **1.90.0**, same licence and the same two mechanical changes as above.
The original addendum notice is kept in [`NOTICE-040.md`](NOTICE-040.md).

| File | Lucide name | Used for |
|---|---|---|
| `scroll-text.svg` | scroll-text | Scenario language select |
| `mouse-pointer-click.svg` | mouse-pointer-click | Inspector empty state |
| `crosshair.svg` | crosshair | Inspector: Show on canvas |
| `folder.svg` | folder | FileDialog folders |
| `file.svg` | file | FileDialog files |
| `arrow-up.svg` | arrow-up | FileDialog: parent folder |
| `chevron-left.svg` | chevron-left | FileDialog: previous folder |
| `eye.svg` | eye | FileDialog: toggle hidden files |
| `folder-plus.svg` | folder-plus | FileDialog: create folder |

## Added in 0.4.0 (spec §15.18)

From `lucide-static` **1.89.0**, same licence and the same two mechanical changes as above.

| File | Lucide name | Used for |
|---|---|---|
| `grip-vertical.svg` | grip-vertical | Project languages: drag handle |
| `arrow-down.svg` | arrow-down | Project languages: move language down |
