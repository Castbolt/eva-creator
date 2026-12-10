# Eva Creator 0.4.x: UI pass 3 (local polish on top of pass 2)

**Status:** Pass 3 design ready. This is local polish, not a redesign. Items marked **[approval]** wait for the operator (§13.2). · **Date:** 2026-12-10 · **Target:** editor 0.4.x, launcher 1.2.x

**Input:**
- Pass 2 of this spec (§1–§17 below; the history is in §19);
- the operator review of Pass 2, with its checklist and the decisions on A1–A9.

**Pass 3 is authoritative.** Where a Pass 2 paragraph is marked *Superseded by §0.x*, §0 wins.

**Process.** The work moves through four stages: system → mockups → implementation → acceptance. Pass 3 closes the first two. §18 lists what still needs implementation screenshots.

**Mockups:**
- Pass 3: [`mockups-pass3/`](mockups-pass3/), PNG at 1:1 logical pixels;
- Pass 2: [`mockups/`](mockups/), kept for history.

**Sources:** [`src/`](src/) (`pass3.py`, `mockups.py`, `build.py`, `contrast_check.py`)

**Contrast report:** [`mockups-pass3/contrast-report.txt`](mockups-pass3/contrast-report.txt)

**Rebuild** (both need `chromium`):
- Pass 3: `python3 docs/design/2026-12-10-ui-pass2/src/build.py --set pass3`. Add `--only <substring>` to build one page.
- Pass 2: `--set pass2`.

`python3 docs/design/2026-12-10-ui-pass2/src/contrast_check.py` re-checks contrast. It runs offline with the standard library only and exits 0 when there are no unexpected WCAG failures.

**Out of scope (unchanged since Pass 2):**
- the palette: no new colours; three candidates are listed for decision only, §0.1;
- the snap step: 20 px;
- the Bolt Notch drawings;
- functionality, data structures, and the `settings.cfg` / `*.story.json` formats.

Anything that would touch these is marked as a proposal in §13.2.

### Pass 3 mockups

| # | Mockup | Shows |
|---|---|---|
| 01 | `01_contrast_fixes.png` | P0 contrast fixes before and after: Primary hover, error message, scrollbar, border on raised, muted text on selected, candidates |
| 02 | `02_component_sheet.png` | Component Sheet: states on real surfaces, focus as a separate column, disabled vs read-only, long EN/RU labels, popup and tooltip |
| 03 | `03_ports_controlled.png` | Controlled graph: every filled port has a visible wire. Port states, link creation and deletion, invalid drop, one-out / many-in |
| 04 | `04_hit_area_zoom.png` | Port hit area at zoom 40/80/100/150/200 %, variants A (theme only) and B (hotzone override) |
| 05 | `05_node_state_combos.png` | Node with selected, LIVE and MCP in every combination, with a long ID |
| 06 | `06_rec_contract.png` | Voice Asset Maker REC contract: idle / recording / mic error, side by side in normal, deut, prot, trit and grayscale |
| 07 | `07_inspector_ab_1280.png` | Inspector variant A (flat) vs B (groups) at 1280×800, long RU text, counters |
| 08–10 | `08_editor_1440x960_en.png`, `09_…_ru.png`, `10_editor_1280x800_en.png` | Editor with the Pass 3 rules: left panel with 34 episodes and a tooltip, inspector B, controlled wires |
| 11 | `11_settings_states.png` | Settings: On/Off principle, MCP Off / Starting / Running / Error, keyboard focus |
| 12 | `12_settings_ru_scale150_1280x800.png` | Settings in RU at UI scale 1.5 on 1280×800, body scrolls, visible grabber |
| 13 | `13_about.png` | About: link row, long dev version, tab order |
| 14a–14i | `14a_launcher_quick_update.png` … `14i_launcher_long_changelog.png` | Launcher scenario matrix (§0.8): quick, full/dev, critical (concept), downloading, network error, offline, up to date, rollback confirmation, long changelog |
| 15 | `15_grid_dots.png` | Grid dots 1×1 / 2×2 / 3×3 at zoom 40–200 %, plus a magnified HiDPI crop |
| 16 | `16_dense_graph_80.png` | Dense graph, 42 nodes at 80 %, with selected, LIVE and MCP |
| 17 | `17_dense_graph_80_cvd.png` | The same graph at 80 %, cropped to columns 3–5, in normal, deut, prot and grayscale |
| 18 | `18_dense_graph_40_cvd.png` | The same graph at 40 % in normal, deut, prot and grayscale |
| 19 | `19_icon_dock_1x_2x.png` | Bolt Notch in a simulated dock, 1× and 2×, dark and light (reference; a real dock is an implementation item) |

### Pass 2 mockups (history)

| # | Mockup | Shows |
|---|---|---|
| 01 | `01_component_sheet.png` | Component Sheet: 12 components × 5 states, EN/RU type scale |
| 02 | `02_node_ports.png` | Node anatomy, port states, hit area, wire docking, 7 node types |
| 03–05 | `03_editor_1440x960_en.png`, `04_…_ru.png`, `05_editor_1280x800_en.png` | Editor |
| 06 | `06_surface_roles_1440x960.png` | The five surface roles |
| 07 | `07_grid_options.png` | Grid options A / B / C |
| 08–09 | `08_settings_en.png`, `09_settings_ru.png` | Settings |
| 10 | `10_about.png` | About |
| 11–12 | `11_launcher_960x640_update.png`, `12_…_uptodate.png` | Launcher |
| 13 | `13_cvd_check.png` | CVD check |
| 14 | `14_icon_sizes.png` | Bolt Notch 16–128 px |

---

## 0. Pass 3 changes (authoritative)

**How to read §0.** Each change lists:
- **Token**: the constant or alias in `editor_theme.gd` and its synced copy `launcher_theme.gd`;
- **Files**: where it is implemented;
- **Check**: the IDs in `contrast-report.txt` and the mockup;
- **Risk**: what stays open until implementation screenshots.

No hex value changes. New aliases point to existing colours.

### 0.1 P0 contrast

**WCAG vs CVD.** WCAG (normal vision) and the internal Castbolt CVD criterion are now separate columns in the report:
- WCAG reads PASS, FAIL, FORBIDDEN, exempt or n/a deco;
- CVD reads OK, or BELOW plus the non-colour channel that carries the meaning;
- every exception carries its reason in the report.

Result: 0 unexpected WCAG failures.

| # | Change | Token | Files | Check | Residual risk |
|---|---|---|---|---|---|
| C1 | **Primary hover** = `ACCENT_FILL` + 1 px inset border `ACCENT_HOVER`. The label stays on the default fill. `ACCENT_FILL_HOVER` #497269 is no longer used for Primary. | `PRIMARY_HOVER_BORDER := ACCENT_HOVER` | `editor_theme.gd`, `launcher_theme.gd` (`PrimaryButton/hover`, `hover_pressed`) | T06 5.81 (prot 5.55); U11 outer edge 6.81; U12 inner edge 2.72 is decorative. The old T07 was 4.70 (prot 4.48). Mockups 01 and 02. | Hover differs from default only by the border (pointer feedback). The candidate #456D64 is in §13.2. |
| C2 | **Error message** = ivory text + 16/12 px `circle-x` in `TEXT_ERROR` + `TEXT_ERROR` field border. Error-coloured text is no longer used. `#D6635B` stays for borders and icons. | rule; no new token | `node_inspector_panel.gd`, `settings_dialog.gd`, `launcher_main.gd` (error card) | T17 14.56; U19 border and icon 4.61 (3:1 non-text, prot 3.72 OK). The old T18 was 4.61 text (prot 3.72). Mockups 01, 07 and 14e. | Only if coloured text is ever required: candidate #EA8179 (6.30, minimum CVD 5.35), §13.2. |
| C3 | **Scrollbar grabber**: idle `TEXT_FAINT` #828078, hover `TEXT_MUTED`, drag `ACCENT`. | `SCROLL_GRABBER := TEXT_FAINT`, `SCROLL_GRABBER_HOVER := TEXT_MUTED` | `editor_theme.gd`, `launcher_theme.gd` (`VScrollBar`/`HScrollBar` grabber*) | U23–U26: surface 4.22, deep 4.78, raised 3.79, base 4.58. U27 5.71, U28 5.40. The old U29 was 1.34. Mockups 01, 07, 12 and 14i. | Painted width (4 px) at UI scale 1.25/1.5 is verified on implementation screenshots. |
| C4 | **Border on raised**: `BORDER_STRONG` on raised (2.76) is **forbidden**. Where a bordered control cannot leave a raised layer (popup search field, tooltip-anchored input), use `BORDER_ON_RAISED`. | `BORDER_ON_RAISED := TEXT_FAINT` (contextual alias) | `editor_theme.gd` (popup / raised variations), and the tree-walk test in §14 step 3 | U04 FORBIDDEN 2.76; U05 3.79. Candidate #77766D: raised 3.28, surface 3.66, base 3.97, deep 4.14. Mockups 01 and 02. | Two border colours exist (strong / faint by context) until the operator picks a global value (§13.2). |
| C5 | **Muted on selected**: `TEXT_MUTED` on `SURFACE_SELECTED` (4.27) is forbidden. Use `TEXT_MUTED_SELECTED` for counters, IDs and hints in hovered and selected rows and on the selected node header. | rule; `TEXT_MUTED_SELECTED` exists | `left_browser_panel.gd` (row counters), `eva_graph_node.gd` (`NodeIdLabel` when selected), `PopupMenu` shortcut colour | T13 FORBIDDEN 4.27; T14 5.25. Mockups 01, 05 and 08. | Godot `ItemList` draws one `font_color` per state, so `font_hovered_color` / `font_selected_color` must be set for secondary columns too. |
| C6 | **Launcher footer** moves from raised to base, so footer checkboxes keep `BORDER_STRONG` at 3.33. | `BG_FOOTER := BG_BASE` | `launcher_main.gd`, `launcher_theme.gd` | U02 3.33. Mockups 14a–14i. | None. |
| C7 | **Accent only where it works** (A7): <ul><li>PREVIEW chip becomes neutral (`BORDER_SUBTLE` + `TEXT_MUTED`);</li><li>"Update available" tag uses `TEXT_INFO`;</li><li>tags are Mono 11;</li><li>accent is kept for focus, selection, the Primary fill, links and active REC.</li></ul> | rule | `node_inspector_panel.gd`, `launcher_main.gd` | T20 6.06. Mockups 07 and 14. | — |
| C8 | **Text counters**: `TEXT_MUTED` normally; `TEXT_WARN` at ≥ 90 % of the limit; over the limit, `circle-x` + ivory number + error field border. The Pass 2 green "under limit" counter is removed. | rule | `node_inspector_panel.gd` | T09 5.71, T21 7.10, T17. Mockup 07. | — |

### 0.2 Component states (A1, A2, A7 approved)
Mockup 02.

**Button state ladders:**

| Variant | Default | Hover | Pressed |
|---|---|---|---|
| Primary | fill | fill + accent_h inset | `ACCENT_FILL_PRESSED` |
| Secondary | raised + strong border | selected + text2 border | deep + accent border |
| Destructive | surface + error border | selected | deep |
| Ghost | transparent | selected | deep |

Distinguishability (CIEDE2000):
- Secondary raised → selected: ΔE 4.1, gray ΔL* 6.0;
- selected → deep: ΔE 10.9.

**Focus** is a 2 px `ACCENT` ring with 2 px offset, drawn **on top of** whatever state the control is in:
- it is a separate column on the sheet;
- it shows for keyboard focus only;
- every container that hosts focusable controls needs ≥ 4 px inner padding, so a `ScrollContainer` does not clip the ring;
- *Files:* `editor_theme.gd` `focus_ring()`, plus container margins in `settings_dialog.gd`, `node_inspector_panel.gd` and `left_browser_panel.gd`;
- *Risk:* clipping in `ScrollContainer` is only provable on screenshots.

**Read-only vs disabled:**
- **Read-only** = base fill, `BORDER_SUBTLE`, ivory text, text selectable, 14 px Lucide `lock` at the right, tooltip "Read-only". D05 1.32 is decorative; T02 is 15.79.
- **Disabled** = raised fill, `BG_DISABLED_BORDER`, faint text (T24 exempt).

**Long labels:** the EN/RU long-label rows show that buttons grow to fit and fields use ellipsis plus a tooltip.

### 0.3 Nodes: state combinations
Mockup 05; dense views in 16–18.

**Rules:**
- **Border priority:** LIVE `#E0A444` > MCP `#6CC4BC` > selected `ACCENT`.
- **Selection** always shows as:
  - the header in `SURFACE_SELECTED`;
  - a 2 px `ACCENT` bar directly under the header (U47 4.04);
  - the ID in `TEXT_MUTED_SELECTED`.

  So selection never depends on the border.
- **Tags:** LIVE and MCP are always shown when active, LIVE first. When space runs out, the ID truncates first; the tags never truncate.

*Files:* `eva_graph_node.gd` (`_current_outer_border_*`, `_draw()` for the bar, title hbox order).

*Check:* U44–U49. LIVE vs MCP is ΔE 37.9 normal but gray ΔL* 2.3, so the tags carry it.

*Risk:* in grayscale, three of the borders look alike (mockup 17, gray panel). The state is still readable through the tags and the header. This is approval item 7.

### 0.4 Ports, links and hit area (A3 approved: 8×8)
Mockups 03 and 04.

**Controlled graph.** Every filled (connected) port in every mockup has a visible wire. Every unconnected port is drawn as an outline.

**States:**
- **free:** outline;
- **connected:** solid;
- **hover / drag source / valid target:** ivory 14×14 ring. A free port keeps its outline under the ring;
- **invalid:** error outline + ×. This stays in the spec even if implementation moves to 0.5 (A3).

**Multiplicity:** an output holds exactly one link; an input accepts many. This is the existing data rule.

**Link deletion** uses existing behaviour only:
- drag the link end off the input (`right_disconnects = true` in `editor_main.gd`) and release on empty canvas;
- or use the Disconnect tool, which removes all links of the selected node.

Both ports update immediately and the output returns to the outline state. The optional "Drag to connect" hover tooltip (mockup 03, frame 1) is a new string; it can be dropped without loss. *Check:* the free vs connected pixel test in §14 step 2.

**Hit area (A4 is preliminary until checked at zoom).** Godot computes `port_hotzone_*_extent` in **graph units**, so the on-screen zone scales with zoom:

| Zoom | 40 % | 80 % | 100 % | 150 % | 200 % |
|---|---|---|---|---|---|
| A: theme 12 / 16 (on-screen width) | 11.2 | 22.4 | 28 | 42 | 56 |
| B: override (on-screen width) | 21.6 | 28 | 28 | 42 | 56 |

How variant B works:
- it overrides the `GraphEdit` virtuals `EvaGraphEdit._is_in_input_hotzone(in_node, in_port, mouse_position)` / `_is_in_output_hotzone(...)`;
- outer = `min(16 / min(z, 1), 24)` and inner = `min(12 / min(z, 1), 40)` graph units;
- height = row pitch; when zones of neighbouring rows touch, the nearest port centre wins;
- at 40 % the zone is capped at 21.6 px so it does not swallow the Choice labels and node body.

*Files:* `eva_graph_edit.gd` (B), `editor_theme.gd` (A).

*Recommendation:* **B**. The final numbers are set after implementation screenshots at all five zoom levels (§14 step 2).

*Risk:* at zoom below 100 %, the 2 px on-screen wire width also needs a check (Godot scales `connection_lines_thickness` with zoom).

### 0.5 Voice Asset Maker: REC contract
Mockup 06. This is a contract for the future product; no Eva Creator code is affected.

| State | Look | Non-colour channels |
|---|---|---|
| Idle | `ACCENT_FILL` button, round ivory dot, "RECORD TAKE", timer 00:00.00 in text2, input level meter idle. No red. | label, dot shape |
| Recording | <ul><li>Accent body with a 32 px `#D94B3D` module holding a 10×10 deep stop square; 1 px #161614 seam between module and body.</li><li>"STOP RECORDING" bold Mono in #161614 (T22 5.86).</li><li>Ivory running timer, accent waveform, level meter with a −6 dB peak line.</li><li>Above the button: red square + "RECORDING" in accent_h.</li></ul> | stop square, label, running timer, waveform |
| Mic error | <ul><li>Surface card with 1 px error border.</li><li>`mic-off` + "Microphone disconnected" (ivory) + "The take was saved up to 00:09.40." (muted).</li><li>Actions: Retry (Secondary) and "Choose input…" (Ghost).</li></ul> | icon, text, border |

- **Keyboard:** one button toggles record / stop and keeps focus; Esc does not stop recording.
- **Check:** U51 4.52 (prot 3.39); U52 5.40; U53 4.00 is BELOW under prot (2.99), carried by U52, the glyph and the label; U54, U55.
- **Distinguishability:** module vs body ΔE 46.3; idle vs active ΔE 21.6.
- **Risk:** red module edge under protanopia (accepted, multi-channel).

### 0.6 Inspector A/B, left panel, editor
Mockups 07–10.

**Inspector**
- Same fields in both variants, same order.
- Variant **B** adds three group headers: Identity (ID, Rename, Actor, Emotion), Dialogue (Text RU / EN with counters, PREVIEW chip) and Metadata (Notes, Voice).
- Group headers are Mono 11 caps text2 with a subtle rule. At 1280×800 B costs 2 × 28 px and keeps every field visible without horizontal clipping.
- Long RU text (160 chars) wraps; over-limit EN shows the C8 counter.
- **Recommendation: B.** *Files:* `node_inspector_panel.gd`. *Risk:* height on short screens; the panel scrolls (visible grabber, C3).

**Left panel**
- Icon tabs have tooltips with full names: Episodes, Actors, Variables, Commands, Issues.
- No shortcuts are shown, because none exist. Adding them is a functionality change (§13.2, item 11).
- 34 episodes scroll with a visible grabber. Long names truncate with ellipsis and show a tooltip with the full name.
- Counters use `TEXT_MUTED_SELECTED` in hovered and selected rows (C5).
- *Files:* `left_browser_panel.gd`.

**Editor 1280×800:** two node columns stay visible. The inspector keeps Rename, and the ID field keeps a minimum width of 120.

### 0.7 Settings, About
Mockups 11–13.

**Toggle principle**
- Every toggle row has an On/Off label: Mono 12, text2 when Off, ivory when On, faint when disabled. The MCP row is the only exception.
- The MCP row shows **runtime** state in the hint instead.

**MCP row states:**

| State | Toggle | Hint | Port field | Status bar |
|---|---|---|---|---|
| Off | Off | `plug` + "Off" | editable | — |
| Starting | On at once | `loader-circle` + "Starting…" | read-only | "MCP starting…" |
| Running | On | `plug-zap` in ok + "Running on 127.0.0.1:18765" | read-only | MCP state |
| Error | stays On | `circle-x` + ivory "Error: port 18765 is busy" | error border; gets focus | "MCP error" |

Retry means toggling Off/On or changing the port. *Files:* `settings_dialog.gd` (`McpStateLabel`), `editor_main.gd` status bar.

**RU at UI scale 1.5 on 1280×800**
- The window is capped at the viewport and the body scrolls with a visible grabber.
- The footer stays pinned.
- The focus ring is not clipped (4 px padding).

**About**
- The repository is public (MIT), so the Source link stays.
- A long dev version gets ellipsis + tooltip, and Copy copies the full string.
- The neutral "dev" tag uses `BORDER_SUBTLE` + text2.
- Tab order: Source → Copy version info → Close. Esc closes.
- After Copy, a "Copied" tooltip shows for 1.5 s and focus stays on the button.
- If the repository ever becomes private, hide the row by leaving `REPO_URL` empty in `about_dialog.gd`.

### 0.8 Launcher scenarios (A8 refined: hierarchy depends on the scenario)
Mockups 14a–14i. Scenarios use existing data: the release `prerelease` flag and `LauncherConfig.KIND_PCK` (quick update) vs a full build.

| Scenario | Primary | Second action | Card |
|---|---|---|---|
| Quick PCK update | Update to vX (`download`) | Launch vY (Secondary) | launcher notice, when one exists |
| Full or dev build available | Launch vY | Download vX (Secondary) | — |
| Critical update (**concept**) | Update to vX | "Launch vY anyway" (Ghost) | warn stripe + reason. Needs a `critical` flag in release metadata, which is a data change (§13.2) |
| Downloading | Launch disabled | Cancel download (Secondary, focused) | progress card: name, MB, %, time left; track `BORDER_SUBTLE`, fill accent (U56) |
| Network error | Launch vY | Retry (Secondary) | error card (C2): "Could not reach the release server" + reason |
| Offline | Launch vY | Retry (Ghost) | info notice, `wifi-off`: "Offline. Showing the last known release." |
| Up to date | Launch vX | Roll back to vY (Ghost) | — |
| Rollback confirmation | modal: Roll back (Primary, focused), Cancel (Ghost) | — | "Projects and settings are not changed. You can update again at any time." |
| Long changelog | as the scenario | — | notes box capped at 240 px, scrolls, visible grabber (C3) |

- The channel row uses a toggle with an On/Off label instead of a checkbox.
- *Files:* `launcher_logic.gd` (a scenario → hierarchy mapping function that is unit-testable), `launcher_main.gd`, `launcher_theme.gd`.
- *Risk:* the critical row cannot ship without the metadata flag.

### 0.9 Grid dots and dense graph
Mockups 15–18.

**Godot 4.7 DOTS**
- Dots are hard-coded 3×3 **screen** px.
- Minor dots fade with alpha `clamp(zoom − 0.4)`: invisible at 40 %, 60 % alpha at 100 %.
- 1×1 or 2×2 dots need a custom `_draw` on `EvaGraphEdit` with `show_grid = false`.

**Mockups** use the unchanged colours:
- minor `GRID_MINOR` #1C1C19;
- major `BORDER_SUBTLE` #33332E every 5 steps;
- minor dots are hidden when the screen step is under 12 px.

**Recommendation: 2×2 logical** (4×4 device px on 2×). Dots scale with the UI scale factor, not with zoom.
- 1×1 minor dots are practically invisible at 1.11:1.
- 3×3 reads as texture at 80 %.
- The final choice comes after screenshots at 1× and 2×.

*Files:* `eva_graph_edit.gd`. *Risk:* redraw cost on pan; HiDPI shimmer.

**Dense graph: 42 nodes at 80 % and 40 %, in CVD and grayscale.**
- At 80 % everything is readable.
- At 40 % node text is illegible, which is expected. Type stripes, markers and wires still show the structure.
- In grayscale, LIVE / MCP / selected borders look alike; the tags and the selected header carry the state.
- BRANCH vs SPEECH under deut (ΔE 1.5) and SPEECH vs SET_VAR in gray (ΔL* 0.8) rely on the marker glyph and type word, as approved.
- Possible later proposal: header-only level of detail below 50 % zoom. This is a functionality change (§13.2, item 11).

### 0.10 Bolt Notch in a dock
Mockup 19. The approved drawings are unchanged: 16 = micro16, 24–32 = small, 48+ = master. On 2×, the drawing is chosen by **device** size.

Real dock and taskbar screenshots are an implementation acceptance item (§18).

---

## 1. Decisions D01–D10 (summary)

Pass 2 baseline. Where a Pass 3 change applies, the row says so.

| ID | Decision | Main files |
|---|---|---|
| D01 | Square 8×8 ports drawn in `_draw_port`: outline when free, filled when connected, ivory 14×14 ring on hover and drag, error × when incompatible (P2). Hotzone is 28 px wide × the row height. Wires are 2 px and dock in the port centre. *Hit area superseded by §0.4.* | `eva_graph_node.gd`, `editor_theme.gd`, `editor_main.gd` |
| D02 | Bolt Notch replaces the old icon everywhere: window icon, launcher project icon, hicolor and `.desktop` PNGs 16–512, About (64 px), launcher header (32 px). Sizes 16, 24–32 and ≥48 each have their own drawing. | `assets/icon/*`, `tools/render_icons.sh`, `about_dialog.gd`, `launcher_main.gd` |
| D03 | Five surfaces with fixed roles: L1 deep = canvas and input wells; L2 base = insets and footers; L3 surface = panels and node bodies; L4 raised = chrome, headers and popups; L5 selected = state only. 1 px seams in deep between levels. | `editor_theme.gd`, `editor_main.gd`, panels |
| D04 | Six-step type scale (20/16/14/12/12 mono/11 mono caps). Labels drop to 12 muted. IDs, versions and counters use Mono. The badge minimum rises from 10 to 11. | `editor_theme.gd`, `node_inspector_panel.gd`, `left_browser_panel.gd`, dialogs |
| D05 | Component Sheet: Primary, Secondary, Ghost, Destructive, Toolbar, Input, Select, Toggle, Checkbox and Tab, with five states each. Height is 32 px. Every focus stylebox becomes a 2 px accent ring with a 2 px offset. Toggle is 36×20 with a flat off state and a knob that changes position. | `editor_theme.gd`, `launcher_theme.gd` |
| D06 | Node header: 3 px stripe + 29 px row + 1 px deep seam. The type label (Mono 11 caps, primary) and the ID (Mono 11, muted, ellipsis) are separate labels. The body has 8/12/10 padding and Speech gets a speaker line. Selection is a 2 px accent border; sim and MCP states also get a tag. | `eva_graph_node.gd` |
| D07 | Grid becomes Godot `DOTS`: minor every 20 px, major every 100 px in `border_subtle` **[approval]**. Scrollbars: 8 px hit area, 4 px square grabber, no track. *Grid size and grabber colour superseded by §0.9 / §0.1 C3.* | `editor_theme.gd`, `eva_graph_edit.gd` |
| D08 | Settings: width 640, 16 SemiBold section titles, 56 px rows with title + hint on the left and a 240 px control column on the right. On/Off labels sit next to the toggles. Base-coloured footer with the save path and Close. | `settings_dialog.gd` |
| D09 | About: 64 px Bolt Notch + name + description, a 7-row metadata table on base, and a footer with Castbolt on the left and Copy version info / Close on the right. | `about_dialog.gd` |
| D10 | Launcher: one What's New header with the duplicate H1 removed, notes card sized to its content, versions in a table with a status tag. The footer has exactly one Primary (Update when one exists, otherwise Launch). The idle status row is hidden. *Button hierarchy superseded by §0.8; footer surface by §0.1 C6.* | `launcher_main.gd`, `launcher_logic.gd`, `launcher_theme.gd` |

Phases and the work estimate are in §14.

---

## 2. Tokens (Godot `Theme`, `EvaEditorTheme`)

### 2.1 Colours (unchanged values)
All colours already exist in `editor_theme.gd`. This pass changes only **where they are used**.

| Role | Constant | Hex |
|---|---|---|
| L1 deep | `BG_DEEP` | #11110F |
| L2 base | `BG_BASE` | #161614 |
| L3 surface | `SURFACE` | #1E1E1B |
| L4 raised | `SURFACE_RAISED` | #272723 |
| L5 selected | `SURFACE_SELECTED` | #34342F |
| pressed | `BG_PRESSED` | #2E2E29 |
| disabled border | `BG_DISABLED_BORDER` | #2C2C27 |
| border subtle | `BORDER_SUBTLE` | #33332E |
| border strong | `BORDER_STRONG` | #6B6A61 |
| text / muted / muted on selected / faint | `TEXT_PRIMARY` / `TEXT_MUTED` / `TEXT_MUTED_SELECTED` / `TEXT_FAINT` | #F3EFE6 / #99978E / #AAA89F / #828078 |
| icon / disabled icon | `ICON_NORMAL` / `ICON_DISABLED` | #C7C4B9 / #56554E |
| accent / accent hover | `ACCENT` / `ACCENT_HOVER` | #709B91 / #83AEA4 |
| fill / hover / pressed | `ACCENT_FILL*` | #3F635B / #497269 / #32514A |
| status | `TEXT_OK/WARN/ERROR/INFO` | #7DB06A / #E09B3E / #D6635B / #8298AA |

Alias changes:
- `BG_CANVAS := BG_DEEP` (was `BG_BASE`). **[approval]**
- `BG_CANVAS_TOOLBAR := SURFACE_RAISED`, opaque.
- `BG_STATUS := SURFACE_RAISED` (was deep).
- `GRID_MAJOR` stays defined. The canvas uses `BORDER_SUBTLE` for major dots (§8).

Pass 3 aliases (no new colours, §0.1):
- `SCROLL_GRABBER := TEXT_FAINT`, `SCROLL_GRABBER_HOVER := TEXT_MUTED`;
- `BORDER_ON_RAISED := TEXT_FAINT`;
- `PRIMARY_HOVER_BORDER := ACCENT_HOVER`;
- `BG_FOOTER := BG_BASE` (launcher).

All Pass 3 aliases are **[approval]** item 10.

### 2.2 Spacing and size **[approval: 4 px step]**
- Spacing scale: `SP_4 = 4, SP_8 = 8, SP_12 = 12, SP_16 = 16, SP_24 = 24, SP_32 = 32`. Every padding, gap and separation in this spec comes from this scale. The exceptions are the node header's 6 px bottom inset (it completes the 32 px header) and the 10 px row paddings, which centre 14/20 + 12/16 text in a 56 px row.
- Control heights: `CONTROL_H = 32` (buttons, inputs, selects, top-bar tools), `CONTROL_H_SMALL = 28` (canvas toolbar, inline tools, status items).
- Bars: `TOPBAR_H = 44` (unchanged), `TABSTRIP_H = 40`, `STATUSBAR_H = 28` (was 26).
- Radius: `RADIUS = 2` for buttons, fields, toggle track and checkbox. Everything else is 0.
- Focus ring: `FOCUS_W = 2`, `FOCUS_OFFSET = 2`.

### 2.3 Type scale **[approval: sizes]**

| Token | Size/line | Font | Use |
|---|---|---|---|
| `FONT_TITLE` | 20/28 | Plex Sans SemiBold | App name in About, empty-state titles |
| `FONT_SECTION` | 16/24 | Plex Sans SemiBold | Settings section titles, launcher app name |
| `FONT_BODY` (`FONT_SIZE`) | 14/20 | Plex Sans Regular | Values, buttons, list items, node body text, dialog titles (SemiBold) |
| `FONT_LABEL` (`FONT_SIZE_SMALL`) | 12/16 | Plex Sans Regular, `TEXT_MUTED` | Field labels, hints, footers |
| `FONT_DATA` | 12/16 | Plex Mono Medium | IDs in inputs, versions, counters (107 / 200), paths |
| `FONT_CAPS` (`FONT_SIZE_CAPS`) | 11/16 | Plex Mono Medium, caps, +0.06 em | Panel section headers, node type, tags, table keys in the launcher |

- `FONT_SIZE_BADGE` (10) is removed. Badges and tags use 11. Mono 10 Cyrillic (e.g. "ПРЕВЬЮ") is too small on 1.0 DPI.
- Godot has no letter-spacing on `Label`. For +0.06 em, use `FontVariation.spacing_glyph = 1` (11 px × 0.06 ≈ 0.66, rounded to 1). Create it once as `EvaEditorTheme.caps_font()`.
- Font import check: antialiasing grayscale, hinting light, subpixel positioning auto. Do not use LCD subpixel AA, which produces colour fringes on the warm palette.
- RU check: mockup 04 shows that Cyrillic at 11 caps and 12/14 Regular keeps its width. The one tight spot is "Переименовать" next to the inspector ID field. The ID field keeps `SIZE_EXPAND_FILL` with a minimum width of 120, and the button `SIZE_SHRINK_END`.

---

## 3. Surface roles (D03)
See mockup 06.

| Level | Colour | Role | Nodes |
|---|---|---|---|
| L1 deep | #11110F | Work field and input wells | `GraphEdit.panel` and `panel_focus`; `LineEdit` / `TextEdit` / `SpinBox` normal; toggle track off; port fill when free |
| L2 base | #161614 | Inset blocks inside a surface | Left panel edit form (`EpisodeForm` area under the list), dialog footers, About metadata table, launcher info table and notes card, read-only fields |
| L3 surface | #1E1E1B | Panels and content bodies | `SidePanel` body (left browser, inspector, simulator), `GraphNode.panel`, dialog body (`Window.panel`), launcher body |
| L4 raised | #272723 | Chrome, headers and floating layers | `TopBarPanel`, panel tab strips (40), `StatusBarPanel` (28), floating canvas toolbar (`GraphEdit.menu_panel`), `GraphNode.titlebar`, `PopupMenu.panel`, `TooltipPanel`, dialog title bar, Secondary button fill, launcher header and footer |
| L5 selected | #34342F | State only | Hover and selected list rows, toolbar hover, selected node header, toolbar toggle on. Never a resting surface. |

Rules:
1. **Seams.** Two adjacent levels are separated by a 1 px `BG_DEEP` line, not a light line. Examples: top bar | workspace, tab strip | panel body, node header | node body, split handles. Use `HSplitContainer` `split_bar_background` = deep 1 px, `minimum_grab_thickness` 8, `separation` 1. `BORDER_SUBTLE` is used only **inside** one surface, for row separators and the card outline.
2. **Bordered controls never sit on raised.** `BORDER_STRONG` on raised is 2.76:1 and fails WCAG 1.4.11. On raised strips, use only Toolbar, Ghost, ToolbarSelect or Primary. *Pass 3:* where it cannot be avoided, use `BORDER_ON_RAISED` (§0.1 C4).
5. *Pass 3:* never use `TEXT_MUTED` on L5 selected; use `TEXT_MUTED_SELECTED` (§0.1 C5).
3. The canvas is the darkest large area, so nodes (surface + raised header) read as objects on it. The empty canvas is not filled with decoration.
4. `Background` ColorRect in `editor_main.gd::_build_layout` becomes `BG_DEEP`, which also provides the seams.

---

## 4. Component Sheet (D05)
*Pass 3: the hover/pressed ladders, focus, read-only and scrollbar rows below are superseded by §0.2 and §0.1 (C1, C2, C3); the mockup is `mockups-pass3/02`.*

See mockup 01. Every value below is a `StyleBoxFlat` (`make_flat_box(bg, border, width, radius, pad_x, pad_y)`).

**Common rules:**
- height 32;
- content margin 0 / 12 (buttons) or 0 / 8 (fields);
- icon 16, icon–text gap 8 (`h_separation`);
- radius 2, border 1;
- text 14 Regular.

**Focus** (meant for keyboard navigation. Godot 4.5+ hides the focus stylebox after a mouse or touch press unless `gui/common/show_focus_state_on_pointer_event` is on. Keep that setting off and verify on 4.7.2):
- `StyleBoxFlat`, `draw_center = false`, border 2 `ACCENT`, `expand_margin_* = 4`, radius 4 on buttons and fields;
- define it **once** as `focus_ring()` and assign it to `Button`, `OptionButton`, `MenuButton`, `CheckBox`, `CheckButton`, `LineEdit`, `TextEdit`, `SpinBox`, `TabBar` (`tab_focus`), `ItemList` (`focus`), and every button variation;
- all `StyleBoxEmpty` focus styles in `editor_theme.gd` (lines ~340, 363, 459, 482, 503, 650) are replaced;
- inputs keep their accent border on focus **and** get the ring.

| Component (variation) | Default | Hover | Pressed / open | Disabled | Extra |
|---|---|---|---|---|---|
| **Primary** (`PrimaryButton`) | fill #3F635B, border none, text primary | fill #497269 | fill #32514A | fill raised, border 1 #2C2C27, text faint | One per dialog or footer. Enter triggers it. Min width 88. |
| **Secondary** (`Button`, default) | fill raised, border 1 strong, text primary | fill selected, border text2 #99978E | fill pressed #2E2E29, border accent | fill raised, border #2C2C27, text faint | Neutral, not accent-bordered **[approval]** |
| **Ghost** (`GhostButton`, new in the editor, exists in the launcher) | transparent, no border, text primary | fill selected | fill pressed | text faint | Cancel, Roll back, low-priority actions |
| **Destructive** (`DestructiveButton`, new) | transparent, border 1 error #D6635B, text primary, icon `trash-2` in error | fill selected, same border | fill pressed | border #2C2C27, icon disabled, text faint | Never a red fill. Always confirmed by a dialog (existing behaviour). |
| **Toolbar** (`ToolButton` 32, `CanvasToolButton` 28, `InlineToolButton` 28) | transparent, icon #C7C4B9 | fill selected, icon primary | fill pressed | icon #56554E | Toggle on: fill selected + border 1 accent + icon accent_h #83AEA4. Icon 18 (top bar) / 16 (canvas, inline). Square: min size = height. |
| **Input** (`LineEdit`, `TextEdit`, `SpinBox`) | fill deep, border 1 strong, pad 8 | border text2 | focus: border accent + ring | fill raised, border #2C2C27, text faint | Read-only: fill base, border subtle, text primary. Error: border error, plus a 12 px `circle-x` icon + 12 px error-coloured message below (4 px gap). Mono 12 for IDs. Placeholder text2. |
| **Select** (`OptionButton`) | field look (fill deep, border strong), chevron 16 `chevron-down` at the right, 8 px from the edge | border text2 | open: border accent, popup on raised with border subtle, rows 28 h, check 16 on the current item | as Input disabled | `fit_to_longest_item = false`, `text_overrun_behavior = ELLIPSIS`, `clip_text = true` |
| **ToolbarSelect** (`ToolbarSelect`, new) | transparent, icon + caps label + chevron 12 | fill selected | fill pressed | icon disabled | Top-bar interface language (`languages` icon + "EN") |
| **Toggle** (`CheckButton`) | track 36×20 radius 2, fill deep, border 1 strong; knob 12×12 square #C7C4B9 on the left (4 px inset) | border text2, knob primary | on: fill #3F635B, border accent, knob primary on the right; on-hover: fill #497269, border accent_h | fill base, border #2C2C27, knob #56554E | State label to the left: Mono 12 "On" / "Off" in text2, 8 px gap. Knob position is the non-colour channel. |
| **Checkbox** (`CheckBox`) | 16×16 radius 2, fill deep, border 1 strong | border text2 | checked: fill #3F635B, border accent, 12 px `check` glyph primary (stroke 2.5) | border #2C2C27, glyph faint | Label 14 primary, 8 px gap. The label is part of the hit area (default CheckBox). Row min height 28. |
| **Tab** (`TabBar`/`TabContainer` on a raised 40 px strip) | text2, no fill, pad 0 / 12 | fill selected | selected: text primary + 2 px accent bar at the bottom | text faint | Icon tabs (`IconTabs`) are 40 wide, icon 18. The focus ring goes inside the tab (`expand_margin = 0`, inset 2). |
| **Scrollbar** (§9) | grabber 4 px selected | grabber border strong | dragging: accent | — | No track, no arrows |

### 4.1 Toggle and Checkbox textures
Godot `CheckButton` and `CheckBox` draw icons (`checked`, `unchecked`, `checked_disabled`, `unchecked_disabled`, plus `*_mirrored` for CheckButton). They cannot change the icon on hover.

- **Generation:** build the icons at runtime with `Image.create_empty` + `fill_rect` at the **effective UI scale** (`int(round(36 * scale))` × `int(round(20 * scale))`), not as SVGs. Square geometry stays pixel-exact; SVG rasterisation at fractional scale blurs the 1 px border. One helper: `_make_toggle_icon(on: bool, disabled: bool, scale: float) -> ImageTexture`, and `_make_check_icon(...)` likewise.
- **Hover:** Godot uses the same icon for hover, so the hover border and knob change come from `hover` / `hover_pressed` styleboxes behind the icon. The stylebox has transparent fill and only provides the focus ring and row hover background. Toggle hover is therefore a **P2** nicety. Default, on, off and disabled are P1.
- The check glyph is the Lucide `check` path, rasterised once at 12 px via `icon_sized("check", 12)` and blitted onto the 16 px box image.

### 4.2 Keyboard
- Dialog controls: `focus_mode = FOCUS_ALL` (About's `CopyVersionButton` and `RepoLink` are currently `FOCUS_NONE`; change both).
- Tab order = visual order (top → bottom, left → right). Dialogs open with focus on the Primary button (About, launcher) or on the first control (Settings).
- Enter = Primary, Esc = Close or Cancel (AcceptDialog default).
- Toolbar buttons stay `FOCUS_NONE` (the canvas keeps keyboard focus for shortcuts). That is the only exception.

---

## 5. Node anatomy (D06)
See mockup 02, left half. *Pass 3: selected / LIVE / MCP rows superseded by §0.3.*

```
┌───────────────────────────── 228 ─────────────────────────────┐
│███████████████ 3 px category stripe (category colour) ████████│  ← titlebar border_width_top = 3
│ [■] SPEECH  s1_open_01…                         [voice] │ 29  │  ← raised #272723; selected: #34342F
├─────────────────────── 1 px BG_DEEP seam ─────────────────────┤
│  Narrator                      (12 SemiBold, text2)           │  ← body: surface #1E1E1B
◧  Evening mist settles over the cape. The heavy              ◧  │     pad 8 top · 12 sides · 10 bottom
│  lighthouse door creaks open for a late visitor.  (14/20)     │
└───────────────────────────────────────────────────────────────┘
```

| Part | Spec | Godot |
|---|---|---|
| Width | 228 (unchanged) | `custom_minimum_size.x` |
| Titlebar | height 32 = 3 stripe + 8 top + 16 content + 5 bottom (use `content_margin_top = 8`, `bottom = 6` with the 3 px border included in the top). Pad left 12, right 8. | `titlebar` / `titlebar_selected` styleboxes in `_apply_node_style()` |
| Stripe | 3 px, category colour, full width | `border_width_top = 3`, `border_color = category` |
| Marker | 16×16 square, category fill, 12 px glyph `#161614` (was 11) | `ICON_SIZE_NODE_MARKER = 12` |
| Type label | Mono 11 caps, `TEXT_PRIMARY`, gap 8 after the marker | the existing title Label (`GraphNode.title` = type label only, e.g. "SPEECH") |
| ID label | Mono 11, `TEXT_MUTED` (`TEXT_MUTED_SELECTED` when selected), gap 8, `SIZE_EXPAND_FILL`, `text_overrun_behavior = ELLIPSIS` | **new** `Label` named `NodeIdLabel` added to `get_titlebar_hbox()` after the title |
| Seam | 1 px `BG_DEEP` under the header | `GraphNode.panel` `border_width_top = 1`, border colour deep. Sides and bottom are `BORDER_SUBTLE` (StyleBoxFlat allows only one border colour, so draw the seam in `_draw()` as `draw_line` at y = titlebar height, colour `BG_DEEP`, width 1). |
| Body | surface fill, pad 8 top / 12 sides / 10 bottom, row separation 4 | `panel` stylebox `content_margin_*`, `separation` constant |
| Speech body | Speaker line 12 SemiBold `TEXT_MUTED` (omitted when there is no actor), then text 14/20 primary, max 3 lines, ellipsis | Two labels. `get_summary_text()` must still return the combined text it returns today (the tests read it). |
| Choice / Branch rows | 14 primary, right-aligned, row min height 24 | existing port labels |
| Set var / Command body | Mono 12 primary | existing summary label + mono font |
| Border | 1 px `BORDER_SUBTLE` | `panel` |
| Selected | 2 px `ACCENT` outer border, header fill selected | `_current_outer_border_*` |
| Sim active | 2 px `#E0A444` + tag "LIVE" (Mono 11 caps, `play` icon 12) at the header's right edge | tag is a non-colour channel (CVD) |
| MCP pulse | 2 px `#6CC4BC` + tag "MCP" while the pulse runs | |
| Hover | no change (avoids flicker while dragging wires) | |

Code impact in `eva_graph_node.gd`:
- `_format_title(nd)` now returns only the type label.
- `setup_from_def()` / `update_in_place()` set `NodeIdLabel.text = nd.id`.
- Update the test `test_editor_scene_smoke.gd:301` (`_scan_text(GraphNode.title …)`) to also scan `NodeIdLabel`. The glyph-coverage intent stays.

---

## 6. Ports and wires (D01)
See mockup 02.

### 6.1 States (100 % zoom)

| State | Visual | Size |
|---|---|---|
| Free | 1 px outline in the port colour, fill `BG_DEEP` | 8×8 |
| Connected | solid fill in the port colour | 8×8 |
| Hover, drag source, valid drop target | port as above + 1 px ivory `#F3EFE6` ring with a 2 px gap | ring 14×14 outer |
| Incompatible (while dragging, P2) | 1 px `#D6635B` outline, fill deep, 1 px × inside in error; no snap | 8×8 |
| Category marker (not a port) | 16×16 solid square with a glyph, in the header | do not confuse; ports are always on the body edge |

- Port colour: `PORT_COLOR_FLOW` for inputs and single outputs; the category colour for Choice and Branch outputs (unchanged logic in `_port_color_for_type`).
- Position: the square is centred on the card edge (`port_h_offset = 0`), half outside the card, vertically centred on its row.
- Zoom: the square scales with the graph. The outline stroke is `max(1.0, 1.0 / zoom)` so it never disappears below 100 %.

### 6.2 Implementation
1. Theme `GraphNode.port` icon: 8×8 transparent `ImageTexture`. This sets the hotzone height: Godot uses max(icon height, slot row height), and rows are 24 or more, so the hit height = row height. It also stops Godot drawing its round default.
2. Override `EvaGraphNode._draw_port(slot_index: int, position: Vector2i, left: bool, color: Color)`. Draw:
   - `draw_rect(Rect2(position - Vector2(4, 4), Vector2(8, 8)), BG_DEEP)`;
   - then either the outline `draw_rect(..., color, false, stroke)` or the fill `draw_rect(..., color)`;
   - and the ring when the port is in `_hot_ports`.
3. State source: new API on `EvaGraphNode`:
   - `set_port_connected(left: bool, port: int, connected: bool)`;
   - `set_port_hot(left: bool, port: int, hot: bool)`;
   - `set_port_invalid(left: bool, port: int, invalid: bool)`.

   Each calls `queue_redraw()` only when the value changed. Add the read-only getter `is_port_connected(left, port) -> bool` for tests.
4. `editor_main.gd`: new `_refresh_port_states()` builds two sets from `_graph_edit.get_connection_list()` (from: node+port, to: node+port) and pushes them to every `EvaGraphNode`. Call it at the end of `_rebuild_graph()`, `_on_connection_request()`, `_on_disconnection_request()` and `_sync_port_connections_visual()`.
5. Hover and drag (P1): `EvaGraphEdit` handles `connection_drag_started(from_node, from_port, is_output)` and `connection_drag_ended`. It marks the source port hot. On mouse motion during a drag, it marks the port under the cursor hot when `is_valid_connection_type` and `EvaGraphEdit._is_node_hover_valid(...)` both pass. Use the same validity check `connection_request` uses today. Do not duplicate the rule.
6. Incompatible (P2): when the port under the cursor fails that check, mark it invalid instead of hot. If mirroring the validity rule turns out to need new data, drop it from 0.4.x and keep it for 0.5.

### 6.3 Hit area **[approval]**
*Superseded by §0.4. The fixed 28 px holds at 100 % zoom only, because Godot hotzones are in graph units. The text below is the Pass 2 history.*

- Theme `GraphEdit.port_hotzone_inner_extent = 12`, `port_hotzone_outer_extent = 16`. This gives a 28 px wide hit zone (12 inside the card, 16 outside) × the row height (≥24). It is about 28×24, which meets the 28 px desktop minimum.
- The current 22 / 26 (48 px wide) overlaps the row labels of Choice and Branch. It also catches clicks meant for the node body.
- Acceptance test: a click 13 px outside the card edge at port height starts a drag; a click 18 px inside does not (it selects the node).

### 6.4 Wires
- `GraphEdit.connection_lines_thickness = 2.0` (set explicitly in `EvaGraphEdit._ready`), `connection_lines_antialiased = true`, curvature 0.5 (unchanged).
- The wire ends exactly at the port centre. Godot does this by default when `port_h_offset = 0`. The 8×8 square is drawn **after** wires, so the wire end hides under the port.
- Theme colours on `GraphEdit`:
  - `connection_rim_color = BG_DEEP`, a 1 px dark rim that separates crossing wires;
  - `connection_hover_tint_color = Color(1,1,1,0.15)`;
  - `connection_valid_target_tint_color = Color(ACCENT, 0.6)`;
  - `connection_hover_thickness = 0` (no extra thickness).
- Wire colour: gradient from the source port colour to the target port colour (Godot default, unchanged).

---

## 7. Editor composition
See mockups 03–05.

| Area | Size | Surface | Content |
|---|---|---|---|
| Top bar | 44 h, pad 0/8 | raised | menu, file group, undo group, validate/run · centred project title (14 SemiBold) + file name (Mono 12 muted) + unsaved dot · ToolbarSelect language, `Settings` / `Help` as Ghost text buttons |
| Left panel | min 260 at 1440, min 232 at 1280 | surface; tabs strip raised 40 | icon tabs (episodes, characters, variables, commands, issues) · `EPISODES` caps header 32 h with ghost `+` (28) · list rows 32 h, counter Mono 12 muted at the right · edit form on **base**, 12 pad, labels 12 muted, Apply (Primary) + Destructive icon button |
| Canvas | fill | deep | floating toolbar on raised (28 buttons, 1 px border subtle, 8 from the top-left), dot grid, minimap bottom-right when on |
| Right panel | 360 at 1440, 320 at 1280 | surface; tab strip raised 40 | Inspector / Simulator text tabs · type tag + ID (Mono 12) · labels 12 muted with 4 px gap to the field, 12 px between groups · counter Mono 12 (*Pass 3: §0.1 C8*; groups: §0.6) |
| Status bar | 28 h, pad 0/12 | raised | message 12 muted · right: error and warning counters (icon 14 + Mono 12), MCP state, version Mono 12 |

At 1280×800 the canvas shows two full node columns. The third is clipped by the inspector, which is expected; the canvas scrolls. The inspector keeps the Rename button, and the ID field stays at least 120 px wide.

---

## 8. Grid options (D07)
*Pass 3: option C stays approved (A5). Dot size and the Godot DOTS limits are in §0.9.*

See mockup 07. The snap step is unchanged (20 px, Settings → Snap step). In all three options the grid step follows `snapping_distance`.

| | A, current | B, two-level lines | C, dots (recommended) |
|---|---|---|---|
| Godot | `grid_pattern = LINES`, minor #1C1C19 every 20, major #252521 every 10 steps = 200 | lines every 20 + every 100 | `grid_pattern = GRID_PATTERN_DOTS` |
| Look | minor lines almost invisible (1.11:1 on deep). Only the 200 px lattice reads, which looks coarse and fights the 228 px nodes | clean 100 px rhythm, but the canvas looks like graph paper and is the busiest option | minor dots are a quiet texture; major dots every 100 px give rhythm without lines; nodes read as objects |
| Cost | none | custom `_draw` on `EvaGraphEdit` (Godot draws majors only every 10 steps), with redraw on pan and zoom | built in. Godot draws majors every 5 steps (= 100 px at snap 20) and fades minor dots below ~40 % zoom |
| Colours | unchanged | unchanged | minor `GRID_MINOR` #1C1C19, major **`BORDER_SUBTLE` #33332E** (1.49:1, decorative) |

**Recommendation: C.**
- No new colour: an existing token is reused for `grid_major`. **[approval]**
- Code: `EvaGraphEdit._ready()` → `grid_pattern = GraphEdit.GRID_PATTERN_DOTS`; theme `grid_major` = `BORDER_SUBTLE`.
- B is the fallback if the operator prefers lines.

---

## 9. Scrollbars (D07)
- `VScrollBar` / `HScrollBar`: hit thickness 8 (`scroll` stylebox content min size 8), no track (`scroll` and `scroll_focus` = `StyleBoxEmpty` with `content_margin` 4 on the long axis' sides).
- Grabber visual 4 px, radius 0. Implement as `StyleBoxFlat` with `bg = colour`, `expand_margin_left/right = -2` for a vertical bar, or `content_margin` with transparent borders 2 px on the cross axis: `border_width_left/right = 2`, `border_color = Color.TRANSPARENT`, `border_blend = false`. Verify in a headless screenshot that only 4 px are painted. If not, fall back to a 6 px grabber.
- Colours: ~~`grabber` = selected #34342F, `grabber_highlight` = border strong #6B6A61~~ *superseded by §0.1 C3: `grabber` = `SCROLL_GRABBER` (faint), `grabber_highlight` = text2*, `grabber_pressed` = accent #709B91.
- Icons `increment`, `decrement` and their highlight/pressed variants = 1×1 transparent texture (no arrows).
- `ScrollContainer.scroll_deadzone` unchanged. Touchpad scrolling is unchanged.
- The canvas scrollbars (GraphEdit `HScrollBar` / `VScrollBar` children) use the same theme.

---

## 10. Settings (D08)
See mockups 08 (EN, focus on "Show minimap on wide canvas") and 09 (RU).

```
Window 640 × content height (max 760, then the body scrolls)
├ title bar 40, raised: "Settings" 14 SemiBold centred · Close ✕ (Toolbar 28) at the right
├ body, surface, pad 24, VBox separation 0
│  ├ Section title (16/24 SemiBold), 24 above (0 for the first), 8 below, 1 px border subtle under it
│  ├ Row × n: HBox, min height 56, pad 10/0, 1 px border subtle below
│  │   ├ VBox (EXPAND_FILL): title 14 primary · hint 12 muted (autowrap, 2 lines max)
│  │   └ control column 240, SHRINK_END, right-aligned
│  │        Select 240 · SpinBox 120 (stacked ▲▼ arrows, Mono 12 value, suffix "px") ·
│  │        Toggle: "On"/"Off" Mono 12 muted + 8 + 36×20 toggle
│  └ …
└ footer 56, base, pad 0/24, 1 px deep seam above
     "Saved automatically to user://settings.cfg" (path in Mono 12) · ghost link "Open folder ↗" (`external-link` 12)
     ·································································· Close (Primary, min 88)
```

- Sections and rows are unchanged in content and order. General: Interface language, Interface scale, On startup. Canvas: Snap step, Show minimap on wide canvas. MCP: Local MCP server, Port, Start with editor.
- The control column grows from 200 to 240 because "Открыть последний проект" overflowed at 200.
- *Pass 3: the On/Off principle and the MCP Starting / Running / Error states are in §0.7.* The MCP server row: the hint already shows the state ("Off" with a `plug` icon, or "Running on 127.0.0.1:18765"), so it has **no** On/Off label. The other toggles have one.
- The `On` / `Off` label is a plain `Label` next to the CheckButton (`CheckButton.text` stays empty). Update it in the `toggled` handler.
- Focus: first control on open. Esc closes. Ctrl+, opens (unchanged).
- `settings_dialog.gd` names stay: `Section_<key>`, `McpStateLabel`, `OpenFolderButton`. New label nodes are `ToggleState_minimap` and `ToggleState_autostart`.

---

## 11. About (D09)
See mockup 10.

```
AcceptDialog, content width 480, title "About Eva Creator"
├ body, pad 24
│  ├ HBox gap 20: Bolt Notch 64×64 (TextureRect) · VBox gap 4: "Eva Creator" 20 SemiBold · description 14 muted
│  └ metadata table, 16 below: PanelContainer base, border 1 subtle; rows 32 h, pad 0/12, separators subtle
│       key 96 px, 12 muted | value: Mono 12 primary (Version, Engine, Platform) or Sans 12 primary
│       Version   0.4.0
│       Engine    Godot 4.7.2
│       Platform  Linux · GL Compatibility
│       License   MIT
│       Fonts     IBM Plex, Archivo Black · SIL OFL 1.1
│       Icons     Lucide · ISC
│       Source    github.com/Castbolt/eva-creator ↗   (LinkTextButton, accent_h, FOCUS_ALL)
└ footer 56, base, 1 px deep seam above
     Castbolt mark 24 + "CASTBOLT" Archivo Black 14 + "GAMES & DEV TOOLS" Mono 11 caps muted
     ················································ Copy version info (Secondary, `copy` 16) · Close (Primary, focused)
```

- App icon: import `assets/icon/eva-creator.svg` (master) with `svg/scale = 0.25` → 128 px, mipmaps on, filter linear, and show it at 64. Or load `assets/icon/eva-creator-128.png`. Either way it is the master drawing, not `small`.
- Footer: AcceptDialog puts its buttons in an internal HBox. Insert the `BrandAnchor` row as its first child (`get_ok_button().get_parent()`), followed by a `Control` spacer with `SIZE_EXPAND_FILL`. The existing nodes `BrandAnchor`, `CastboltMark`, `CastboltWordmark` and `CastboltTagline` move there unchanged.
- Value labels named `VersionValue`, `EngineValue`, `PlatformValue`. `version_info()` stays the same (Copy version info output unchanged).
- Tests: `test_v040_ui_suite.gd:208` checks `get_text_content()` for "Version 0.4.0" and `:1088` for "IBM Plex / Archivo (OFL)". Update them to check `VersionValue.text == APP_VERSION` and that `get_text_content()` contains "SIL OFL 1.1". This is an approved test change, not a regression.

---

## 12. Launcher (D10)
*Pass 3: the footer hierarchy is per scenario (§0.8, A8 refined), the footer is base (§0.1 C6), and the "update available" tag is info, not accent (§0.1 C7). The layout below stays.*

See mockups 11 (update available) and 12 (up to date). Window 960×640.

```
Header 64, raised, pad 0/24, 1 px deep seam below
  eva-creator-32.png (small drawing) · VBox: "Eva Creator" 16 SemiBold · "Launcher 1.2.0" Mono 11 muted
  ································ Castbolt mark 18 + CASTBOLT Archivo 12 · 1 px subtle divider 24 h · Refresh (Toolbar 32)
Body, surface, pad 20/24, VBox separation 16
  InfoCard: base, border 1 subtle, rows 40 h, pad 0/16, key column 112 (12 muted)
    Installed  v0.3.1 (Mono 14) + "quick update (PCK)" 12 muted
    Latest     v0.4.0 (Mono 14) + "stable" 12 muted ······ StatusTag
    Channel    Checkbox "Include dev builds"
  StatusTag: Mono 11 caps, border 1, pad 0/8, h 20, icon 12:
    update available → accent text + border, `download` icon · up to date → ok text + border, `check` icon
  LauncherNotice (only when a newer launcher exists): base, 3 px info stripe on the left, `info` 16 (info colour),
    text 14 ("Launcher 1.3.0 is available" + muted "(you have 1.2.0)") ······ Ghost "Release page ↗"
    The file-path hint moves to the notice tooltip.
  NotesHeader: "WHAT'S NEW" caps muted + " v0.4.0" Mono 11 primary (once)
  NotesView: base, border subtle, pad 12/16, RichTextLabel fit_content = true,
    custom_maximum height 240 (then it scrolls). It does not expand to fill.
  StatusRow: visible only for progress, errors and success messages. Hidden when idle.
Footer 64, raised, pad 0/24, 1 px deep seam above
  Buttons: exactly one Primary.
    update available: [Update to v0.4.0] Primary (`download`) · [Launch v0.3.1] Secondary (`play`)
    up to date:       [Launch v0.4.0] Primary (`play`) · [Roll back to v0.3.1] Ghost (`history`)
  ································ Checkboxes: Close after launch · App menu shortcut
```

- **Duplicate What's New.** The release body begins with its own `# What's new in v0.4.0` H1, so the title appeared twice. `LauncherLogic.markdown_to_bbcode()` (line ~188) gets a pre-step `strip_leading_heading(md: String) -> String` that removes the first line when it is an H1/H2 starting with "What's new" (case-insensitive). Unit test in `test_launcher_logic.gd`.
- **Empty block.** The notes card was `SIZE_EXPAND_FILL`, which left an empty dark area. Now the card is content-sized and the free space stays as body surface. The window is not resized.
- **Action priority.**
  - New `LauncherLogic.launch_button_text(state) -> String` returns `"Launch %s" % state.current.display_name()`, or "Launch" when nothing is installed.
  - `_update_buttons()` sets `install_button.theme_type_variation` to `PrimaryButton` and `launch_button` to `""` (Secondary) when the action is UPDATE or INSTALL. Otherwise it sets the reverse. The Primary also gets `grab_focus()`, so Enter triggers it.
- **Idle status.** `status_label.text` is still set as today, because the tests read it. Only `StatusRow.visible` changes: it is false for the idle informational messages "Version vX is available." and "You have the latest version.", and true for progress, errors and success. The new status tag already carries that information.
- `launcher_theme.gd` is a synced copy of the editor tokens. Apply the §4 component changes to both, so the launcher must not drift.
- Tests: `test_launcher_scene_smoke.gd:87` expects `launch_button.text == "Launch"`. Change it to `begins_with("Launch")`.

---

## 13. Needs operator approval

### 13.1 Pass 2 items A1–A9: operator decisions of 2026-12-10

| # | Decision |
|---|---|
| A1, A2, A5, A6, A7, A9 | **Approved.** A7: accent only where it has a function (§0.1 C7). A9: the brand book is updated only after implementation screenshots. |
| A3 | **Approved:** 8×8 ports. The invalid state stays in the spec even if its implementation moves (§0.4). |
| A4 | **Preliminary:** 28 px holds until it is checked at zoom levels. Pass 3 shows Godot scales the hotzone with zoom; variant B is proposed (§0.4, §13.2 item 4). |
| A8 | **Refined:** Update as the Primary is not universal; the scenario decides (§0.8, §13.2 item 6). |

Pass 2 table (history):

| # | Proposal | Recommendation | Why | Cost if wrong |
|---|---|---|---|---|
| A1 | 4 px spacing step, scale 4/8/12/16/24/32 | **Approve** | Most current values already fit; it makes reviews mechanical | Low, constants only |
| A2 | Type scale 20/16/14/12/12 mono/11 mono caps, badge 10 → 11 | **Approve** | Mono 10 Cyrillic is unreadable at 1.0 DPI. Labels at 12 muted separate labels from values. | Low |
| A3 | Port 8×8 square, outline free / fill connected, ivory 14 px ring on hover, error × when incompatible | **Approve**; × can wait (P2) | It matches the owner's last request (squares, not circles). The fill/outline difference survives CVD (ΔE 45). | Medium. The incompatible state needs drag tracking. |
| A4 | Port hit area 28 px wide (12 in / 16 out) × row height (≥24) instead of 48 px | **Approve** | About 28×24 meets the desktop minimum. 48 px steals clicks from Choice labels. | Low, two theme constants |
| A5 | Grid C: dots every 20, major every 100 in `border_subtle` | **Approve C**; B as fallback | Quietest option, built in, no new colour | Low, one property |
| A6 | Canvas from base #161614 to deep #11110F; status bar from deep to raised | **Approve** | Gives the five surfaces distinct roles. Nodes read as objects. | Low |
| A7 | Secondary button neutral (raised + strong border) instead of the accent outline in example 02 | **Approve neutral** | Accent stays for focus and selection. With accent borders, two buttons side by side read as two primaries. | Low |
| A8 | Launcher: Update is the Primary when an update exists; Launch becomes Secondary | **Approve** | One clear action. Launch is still one click. | Low |
| A9 | Global brand book (`brand-ui-system.md`): carry the Component Sheet, the surface roles, the "no bordered controls on raised" rule and the port anatomy after the owner reviews the screenshots | **Approve after implementation screenshots** | REPORT §4.6: rules go in only after review | — |


### 13.2 Pass 3: needs approval

| # | Proposal | Recommendation | Addressee | Cost if wrong |
|---|---|---|---|---|
| 1 | Primary hover: fill + 1 px accent_h inset (no new colour) **or** the new hover fill #456D64 (5.05, CVD 4.83; still needs the inset, ΔE vs fill only 3.5) | **Inset, no new colour** | [оператор-разработчик] | Low |
| 2 | Border on raised: contextual `BORDER_ON_RAISED = faint` (rule, no new colour) **or** a global `BORDER_STRONG` #77766D (3.28 on raised, 3.66 on surface) | **Contextual rule** now. #77766D is worth considering only if the brand book wants a single border colour. | [оператор-разработчик] | Low |
| 3 | Error text colour #EA8179, only if coloured error text is ever required | **Not needed:** ivory text + icon + border (§0.1 C2) | [оператор-разработчик] | Low |
| 4 | Port hit area variant B (`EvaGraphEdit` overrides `_is_in_*_hotzone`, 21.6–56 px on screen) vs A (theme 12/16, 11–56 px) | **B**; the final values come after zoom screenshots | [оператор-разработчик] | Medium: below 80 % A misses clicks |
| 5 | Grid dots 2×2 logical via a custom `_draw` (Godot DOTS are fixed 3×3) | **2×2**; this is a hypothesis until 1×/2× screenshots | [оператор-разработчик] | Low |
| 6 | Launcher scenario matrix (§0.8). The critical row needs a `critical` flag in release metadata (**data change**). | **Approve the matrix without the critical row**; the flag is a separate decision | [оператор-разработчик] | Medium: the wrong Primary on update |
| 7 | Node border priority LIVE > MCP > selected, plus the always-on selection bar and header | **Approve** | [оператор-разработчик] | Low |
| 8 | Inspector variant B (Identity / Dialogue / Metadata groups) | **B** | [оператор-сценарист] (daily writing tool) + [оператор-разработчик] | Low |
| 9 | New Lucide icons (ISC): `lock`, `wifi-off`, `loader-circle`; `mic-off` / `mic` for Voice Asset Maker. The launcher bundle also needs copies of `info`, `external-link`, `x`, `triangle-alert`. | **Approve** | [оператор-разработчик] | Low |
| 10 | Aliases `SCROLL_GRABBER`, `BORDER_ON_RAISED`, `PRIMARY_HOVER_BORDER`, `BG_FOOTER`; rules: text2_sel on selected, launcher footer on base, accent only with function | **Approve** | [оператор-разработчик] | Low |
| 11 | Optional later (functionality changes, not in 0.4.x): <ul><li>shortcuts for the left panel tabs;</li><li>header-only level of detail below 50 % zoom;</li><li>"Drag to connect" port tooltip.</li></ul> | **Defer to 0.5** | [оператор-разработчик] | — |

The global brand book (`brand-ui-system.md`) is not changed in this pass (A9).

---

## 14. Implementation plan (godot-developer)

*Pass 3 additions are marked **P3**. Review clarifications applied after operator design review are marked **P3-rev** and override earlier draft wording where they differ.*

**Scope boundaries for 0.4.x (deferred / gated):**
- **Deferred to 0.5:** Launcher `critical` update tier (requires release metadata change), header-only node LOD below 50 % zoom, left-panel tab shortcuts, and optional port hover tooltip.
- **Pending scenario-writer confirmation:** Inspector variant B (`07_inspector_ab_1280.png`) is held until explicitly approved; keep the current Inspector layout and field structure without regrouping.

Every step is one commit with green tests (`godot --headless --path . --script res://tests/<suite>.gd` for all suites, `launcher/tests/*`, formatter, zero warnings). Do not change functionality or data. If a step would need that, stop and report.

### P0: about 1 day
1. **Icons (D02).**
   - Copy the approved SVGs into the product:
     - `eva-creator-master.svg` → `assets/icon/eva-creator.svg` (replace);
     - `eva-creator-small.svg` → `assets/icon/eva-creator-small.svg` (replace);
     - new `assets/icon/eva-creator-16.svg`.

     The same copies are in `docs/design/2026-12-10-ui-pass2/src/assets/`.
   - **P3-rev** `tools/render_icons.sh`: generate `16 24 32 48 64 128 256 512` PNGs (`16` ← `-16.svg`; `24` and `32` ← `-small.svg`; `48–512` ← master). Update the header comment and `.desktop`/hicolor icon installation if applicable.
   - Run the script, then commit the PNGs, `.import` files and `assets/LICENSES.md` (Bolt Notch is original work under the project licence).
   - *Accept:* the PNGs `launcher/assets/icons/eva-creator-{16,24,32,48,64,128,256,512}.png` and `assets/icon/eva-creator-128.png` match the new drawing. Check the SHA changed and view a 4-up at 16/24/32/48 against mockup 14. The `.pck` check `verify_release_assets.sh` passes. The About and launcher screenshots show the new icon.
2. **Ports and wires (D01, without the incompatible state).** §6.1–6.4, steps 1–5, plus Hotzone B (§0.4).
   - *Accept (headless):*
     - the theme `GraphNode.port` icon is 8×8;
     - `port_hotzone_inner_extent == 12`, `outer == 16`;
     - `connection_lines_thickness == 2.0`;
     - after connecting `start→s1`, `EvaGraphNode.is_port_connected(false, 0)` is true for start's output and false for an unconnected output;
     - **P3-rev** multiple-input port check: connecting two outputs to the same input and removing one link keeps the input port connected until the last link is removed;
     - a viewport screenshot pixel at the port centre equals the port colour (connected) or `BG_DEEP` (free), on all 7 node types;
     - at zoom 0.5 / 1.0 / 2.0 the wire end is within 1 px of the port centre (`get_output_port_position` vs the curve end).
     - **P3-rev** Hotzone B formula and synthetic `InputEventMouseButton` tests at zoom `0.4 / 0.5 / 0.8 / 1.0 / 1.5 / 2.0`:
       - verify the exact formula (`outer = min(16 / min(z, 1), 24)`, `inner = min(12 / min(z, 1), 40)` graph units; e.g. 54 graph px = 21.6 screen px at 40 %, 28 screen px at 80 % and 100 %);
       - a press 1 px inside the on-screen zone edge starts a connection drag;
       - a press 2 px outside it selects the node or pans;
       - zone widths match the §0.4 table ±1 px (and note 56 px at 200 % is verified visually rather than assumed optimal);
       - neighbouring row boundary uses **nearest port centre wins**; the "never overlap" test verifies effective resolved hit zones (each point maps to at most one port), not raw unclipped bounding boxes.
     - **P3** screenshots at the zoom levels (`40 / 50 / 80 / 100 / 150 / 200 %`): wire width and port outline visible.
     - **P3** every filled port in the fixture screenshot has a wire (`is_port_connected` ⇔ a connection in `get_connection_list()`); after disconnect the output pixel at the centre is `BG_DEEP`.

### P1: about 2–3 days
3. **Theme tokens and surfaces (D03).**
   - Tasks: §2 alias changes (`PRIMARY_HOVER_BORDER`, `SCROLL_GRABBER`, `SCROLL_GRABBER_HOVER`, `BORDER_ON_RAISED`, `BG_FOOTER`), §3 seams, `Background` → deep, split bar, status bar 28 raised, canvas toolbar raised.
   - *Accept:* `GraphEdit.panel.bg_color == BG_DEEP`; `StatusBarPanel` height 28 and colour raised; canvas toolbar raised; **P3-rev** tree-walk test checks the **actual immediately adjacent painted surface** behind each `BORDER_STRONG`-bordered control (not merely any `raised` ancestor anywhere up the tree): a control with `BORDER_STRONG` directly on a `SURFACE_RAISED` background fails, while controls sitting inside an intermediate `SURFACE` / `BG_BASE` / `BG_DEEP` panel or using the contextual `BORDER_ON_RAISED` (`#828078`) pass.
4. **Components (D05).**
   - Tasks: §4 table, new variations `GhostButton`, `DestructiveButton` and `ToolbarSelect`, a single `focus_ring()` on all listed types, generated toggle and checkbox icons, keyboard rules. Mirror the changes in `launcher_theme.gd`.
   - *Accept:*
     - every listed type has a `StyleBoxFlat` focus with border width 2 and colour `ACCENT`;
     - Button min height 32;
     - the CheckButton `unchecked` icon is 36×20 × scale, with its corner pixel border strong and its centre-left pixel `ICON_NORMAL`;
     - `checked` has knob pixels on the right;
     - Tab-key traversal in Settings visits every control in visual order.
     - **P3-rev** Primary hover stylebox: bg `ACCENT_FILL`, 1 px inset border `ACCENT_HOVER` (no `ACCENT_FILL_HOVER`). Verify real rendered pixels against default and focus at 1× and fractional UI scales; do not introduce candidate `#456D64` unless real-pixel verification fails.
     - **P3** read-only LineEdit: bg `BG_BASE`, border `BORDER_SUBTLE`, font colour `TEXT_PRIMARY`, `lock` icon present.
     - **P3-rev** no `BORDER_STRONG` border directly on a `SURFACE_RAISED` adjacent surface (tree walk checking nearest painted surface, allowing `BORDER_ON_RAISED`), and no `TEXT_MUTED` label on a selected row (theme check).
     - **P3** focus ring not clipped: a screenshot of the first and last control in each `ScrollContainer` shows all 4 sides of the ring.
5. **Typography (D04).**
   - Tasks: §2.3 constants, `caps_font()`, inspector and left-panel labels to 12 muted, badge 11, font import flags.
   - *Accept:* no Label uses size 10; inspector caption labels have size 12 and colour `TEXT_MUTED`; the glyph-coverage test passes for EN and RU.
6. **Node anatomy (D06).**
   - Tasks: §5.
   - *Accept:*
     - titlebar height 32;
     - `NodeIdLabel` exists with `text == nd.id` and ellipsis;
     - `title` == the type label;
     - `get_summary_text()` is unchanged for all fixture nodes;
     - the selected border is 2 accent;
     - sim/MCP show the tags;
     - screenshots of the 7 types × default/selected/sim/MCP.
     - **P3** combinations as in mockup 05: the border follows LIVE > MCP > selected; the selection bar and header exist whenever selected; both tags are visible with a long ID (the ID truncates first).
7. **Settings (D08).**
   - Tasks: §10.
   - *Accept:* the window is 640 wide; every row is at least 56 high; the control column is 240; no OptionButton text is clipped in RU (`get_minimum_size().x <= 240` with ellipsis enabled); On/Off labels track the toggles; the footer is base. **P3:** the MCP hint and status bar follow Off → Starting → Running and → Error (busy port in the test); on error the toggle stays On and the Port field gets the error border and focus (without stealing focus if Settings is not active). At UI scale 1.5 on 1280×800 in RU the body scrolls, the footer stays visible and the grabber is visible.
8. **About (D09).**
   - Tasks: §11.
   - *Accept:* the app icon texture shows the master drawing at 64 px; 7 rows; `VersionValue.text == APP_VERSION`; Copy version info output unchanged; footer contains `BrandAnchor`; every button is `FOCUS_ALL`; Close has focus on open.
9. **Launcher (D10).**
   - Tasks: §12 and §0.8 (excluding the deferred `critical` tier).
   - *Accept:*
     - `strip_leading_heading` unit tests (H1, H2, none, different heading);
     - exactly one `PrimaryButton` visible in the update and up-to-date states;
     - the Primary has focus;
     - **P3** a unit test of `LauncherLogic` scenario → button hierarchy for every applicable row of §0.8 (`critical` deferred to 0.5);
     - **P3-rev** Downloading: Launch is disabled and Cancel has focus; Network error (`14e`): error card with icon and text, and when `Latest` is `—`, the `WHAT'S NEW` heading must not show an unconfirmed version (hide the version or label it explicitly as `cached`); Offline: `wifi-off` notice without claiming cache freshness;
     - **P3-rev** Rollback confirm modal (`14h`): safe initial focus on **Cancel** (not Roll back) so pressing Enter on open does not trigger a version change; Esc cancels; copy uses neutral wording about projects and settings (e.g. rolling back replaces the app build only and does not guarantee backwards compatibility with projects saved by a newer version);
     - **P3** footer bg is `BG_BASE`;
     - NotesView is not `SIZE_EXPAND_FILL`;
     - StatusRow hidden in idle states and visible on progress, error or offline;
     - existing `status_label.text` assertions pass.

### P2: about 1 day
10. **Grid C and scrollbars (D07).** §8, §9; **P3** §0.9 and §0.1 C3.
    - *Accept:*
      - with the 2×2 decision: `show_grid == false` and a custom `_draw`; otherwise `grid_pattern == GRID_PATTERN_DOTS`;
      - major dots `BORDER_SUBTLE` every 5 steps; `snapping_distance` unchanged (20);
      - **P3** screenshots at zoom 40/80/100/150/200 % on 1× and 2× (dot size in device px as specified, no shimmer while panning);
      - scrollbar grabber painted width 4 ± 0 px in a screenshot (or 6 with the documented fallback) and colour `SCROLL_GRABBER`.
11. **Incompatible port and toggle hover.** §6.2 step 6, §4.1 hover. *Accept:* dragging from a Choice output over another output marks it invalid (error pixels), and drop does nothing. If this needs a new validity rule, skip it and note it for 0.5.

### Final QA (REPORT §4)
- Comparison screenshots of the same scenes, next to the 0.4.0 originals:
  - 1440×960 EN/RU;
  - 1280×800 EN;
  - Settings, About;
  - launcher 960×640 in both states;
  - all 7 node types × selected/sim_active/MCP;
  - ports on every type, inputs and outputs, at zoom 50/100/200, during drag, on hover, and (P2) when incompatible.
- `python3 docs/design/2026-12-10-ui-pass2/src/contrast_check.py` → 0 unexpected failures. If a colour use changed, add the new pair.
- RU/EN long labels; UI scale 1.0 / 1.25 / 1.5 / 2.0 (toggle textures stay sharp); keyboard focus visible on every dialog control; disabled states readable; error states have icon + text.
- Icons at 16/24/32/48 on light and dark backgrounds (mockup 14 is the reference). **P3** Real dock / taskbar / title bar at 1× and 2× (`mockups-pass3/19` is the reference).
- **P3** Dense graph fixture (30–50 nodes) at 80 % and 40 %, with selected + LIVE + MCP, compared to mockups 16–18.
- **P3** Run the §18 checklist: every "needs implementation" row gets a screenshot.
- Results go to the owner before any rule enters the global brand book.

---

## 15. Contrast and CVD (Pass 3)
The full table is in [`mockups-pass3/contrast-report.txt`](mockups-pass3/contrast-report.txt). The Pass 2 report in `mockups/` is history.

**Method:**
- WCAG 2.1 relative luminance;
- CVD: Machado 2009 at severity 1.0 in linear RGB;
- distinguishability: CIEDE2000 between simulated colours, plus grayscale ΔL*.

**Two columns:**
- **WCAG (normal vision)** is the compliance column.
- **CVD** is an internal Castbolt criterion at the same thresholds. It never reads "PASS": it reads OK, or BELOW + the non-colour channel.

The script exits with 0 unexpected WCAG failures.

| ID | Pair | WCAG normal | CVD (deut / prot / trit) | Status |
|---|---|---|---|---|
| T06 | Primary label on fill (default and Pass 3 hover) | 5.81 PASS | 6.02 / 5.55 / 5.81 OK | in use |
| T07 | Primary label on fill_h #497269 | 4.70 | 4.87 / 4.48 / 4.71 BELOW prot | Pass 2; replaced by T06 + border |
| T13 | text2 on selected | 4.27 FORBIDDEN | 4.27 / 4.22 / 4.29 | rule: use text2_sel |
| T14 | text2_sel on selected | 5.25 PASS | 5.25 / 5.19 / 5.28 OK | in use |
| T17 | Error message: ivory text on surface | 14.56 PASS | OK | in use (+ icon + border) |
| T18 | Error text #D6635B on surface | 4.61 | 5.20 / 3.72 / 4.56 BELOW prot | Pass 2; replaced by T17 |
| T21 | Warn counter on surface | 7.10 PASS | 7.62 / 6.29 / 7.00 OK | in use |
| T22 | #161614 on accent body (REC active) | 5.86 PASS | 5.69 / 6.12 / 5.82 OK | in use |
| U04 | border_strong on raised | 2.76 FORBIDDEN | 2.76 / 2.72 / 2.77 | rule: no bordered controls on raised |
| U05 | BORDER_ON_RAISED (faint) on raised | 3.79 PASS | 3.78 / 3.74 / 3.81 OK | in use |
| U11 | Primary hover border accent_h vs surface | 6.81 PASS | 6.60 / 7.08 / 6.74 OK | in use |
| U12 | accent_h vs fill (inner edge) | 2.72 n/a deco | — | the outer edge U11 carries it |
| U19 | Error border / icon on surface | 4.61 PASS (3:1) | 5.20 / 3.72 / 4.56 OK | in use |
| U23–U26 | Grabber idle (faint) on surface / deep / raised / base | 4.22 / 4.78 / 3.79 / 4.58 PASS | OK | in use |
| U27, U28 | Grabber hover text2 / drag accent | 5.71 / 5.40 PASS | OK | in use |
| U29 | Grabber idle selected on surface | 1.34 FAIL | 1.34 BELOW | Pass 2; replaced by U23 |
| U43 | END marker glyph | 5.04 PASS (3:1 graphic) | 5.45 / 4.41 / 5.02 OK | in use |
| U47 | Selection bar accent vs selected header | 4.04 PASS | 3.91 / 4.21 / 4.04 OK | in use |
| U51 | REC stop square on module | 4.52 PASS | 5.24 / 3.39 / 4.48 OK | in use |
| U53 | REC module vs surface | 4.00 PASS | 4.62 / **2.99** / 3.95 BELOW prot | channels: body boundary U52 5.40 + stop glyph + label |
| U58 | Primary fill vs surface (boundary) | 2.50 n/a deco | — | the label identifies the control |

**Explicit exceptions:**
- disabled text and icons are exempt (T24 3.79, T25 4.22, U57 2.00);
- decorative pairs: grid dots D01 1.11 / D02 1.49, seams D03 1.26, separators D04 / D05 1.32, U12, U58.

**Candidates (not approved, §13.2):**

| Candidate | Use | Values |
|---|---|---|
| #456D64 | hover fill | text 5.05, CVD min 4.83, ΔE vs fill 3.5 |
| #EA8179 | error text | surface 6.30 / base 6.83 / raised 5.65 / deep 7.12; CVD min 4.80 on raised |
| #77766D | strong border | raised 3.28 / surface 3.66 / base 3.97 / deep 4.14 |

**Distinguishability, weakest pairs** (each relies on its non-colour channel):

| Pair | Value | Channel |
|---|---|---|
| Secondary default → hover | ΔE 4.1 | pointer only |
| Port connected vs invalid | gray ΔL* 3.7 | × glyph |
| LIVE vs MCP | gray ΔL* 2.3 | tags |
| Status ok vs error | deut ΔE 5.6 | icon shape |
| BRANCH vs SPEECH | deut ΔE 1.5 | glyph + type label |
| SPEECH vs SET_VAR | gray ΔL* 0.8 | glyph + type label |

**Static pairs only.** Real pixels at UI scale 1.25 / 1.5 / 2.0 are an implementation check (§18).

---

## 16. Icons and licences

| Asset | Source | Licence | Where |
|---|---|---|---|
| Bolt Notch app icon (`eva-creator.svg`, `-small.svg`, `-16.svg`) | original Castbolt artwork, approved drawings | project licence (MIT) | `assets/icon/`, launcher PNGs |
| Castbolt mark | original | project licence (MIT) | `assets/icon/castbolt-mark.svg` (unchanged) |
| UI icons: `check`, `chevron-down`, `circle-x`, `copy`, `download`, `external-link`, `history`, `info`, `languages`, `play`, `plug`, `trash-2`, `refresh-cw`, `square-terminal`, `variable`, `network`, `circle-help`, `menu`, `square` | Lucide | ISC | already bundled in `assets/icons/` and `launcher/assets/icons/` with `NOTICE.md`. The launcher bundle lacks `info` and `external-link` (used by the notice); copy them from `assets/icons/` and keep `NOTICE.md` in sync |
| **Pass 3** UI icons: `lock` (read-only), `wifi-off` (launcher offline), `loader-circle` (MCP starting) **[approval]**; for Voice Asset Maker only: `mic`, `mic-off` | Lucide | ISC | copy the SVGs from lucide.dev into `assets/icons/` and update `NOTICE.md`. The paths used in the mockups are in `src/pass3.py` `EXTRA_ICONS` |
| **Pass 3** launcher bundle additions: `info`, `external-link`, `x`, `triangle-alert`, `wifi-off` | Lucide | ISC | already in `assets/icons/` (except `wifi-off`); copy them to `launcher/assets/icons/` and keep `NOTICE.md` in sync |
| Fonts: IBM Plex Sans (Regular, SemiBold), IBM Plex Mono Medium, Archivo Black | IBM, Omnibus-Type | SIL OFL 1.1 | `assets/fonts/` (unchanged) |

No generated art is used.

---

## 17. Strings (EN source → RU, `locale/ru.po`)
New or changed `msgid`s. Strings that already exist (`Close`, `Copy version info`, `Open folder`, `Saved automatically to user://settings.cfg`, `Off`) are reused.

| msgid (EN) | msgstr (RU) | Where |
|---|---|---|
| `On` | `Вкл` | Settings toggle state |
| `Off` | `Выкл` | Settings toggle state (check the existing context; use `msgctxt "toggle"` if the existing `Off` means something else) |
| `Version` | `Версия` | About table |
| `Engine` | `Движок` | About table |
| `Platform` | `Платформа` | About table |
| `License` | `Лицензия` | About table |
| `Fonts` | `Шрифты` | About table |
| `Icons` | `Иконки` | About table |
| `Source` | `Исходный код` | About table |
| `LIVE` | `LIVE` (not translated, tag) | Node sim tag (`AUTO_TRANSLATE_MODE_DISABLED`) |
| `MCP` | `MCP` (not translated) | Node MCP tag |

Launcher (English only, no `.po`): `Launch %s`, `Update to %s` (exists), `Roll back to %s` (exists), `Release page`, `WHAT'S NEW`, `Update available`, `Up to date`, `Installed`, `Latest`, `Channel`, `Include dev builds` (exists).

**Pass 3 strings, editor (`.po`):**

| msgid (EN) | msgstr (RU) | Where |
|---|---|---|
| `Identity` | `Идентификация` | Inspector group (variant B) |
| `Dialogue` | `Диалог` | Inspector group |
| `Metadata` | `Метаданные` | Inspector group |
| `Starting…` | `Запуск…` | Settings MCP hint, status bar |
| `Running on 127.0.0.1:%d` | exists in `ru.po` | Settings MCP hint (reused) |
| `Error: port %d is busy` | `Ошибка: порт %d занят` | Settings MCP hint |
| `MCP error` | `Ошибка MCP` | Status bar |
| `Read-only` | `Только чтение` | Read-only field tooltip |
| `Copied` | `Скопировано` | About, tooltip after Copy version info |
| `Drag to connect` | `Перетащите, чтобы соединить` | Optional port tooltip (§13.2 item 11) |

**Pass 3 strings, launcher (EN only):**
- `Download %s`, `Launch %s anyway` (critical concept only), `Cancel download`, `Retry`;
- `Downloading %s (quick update)`, `%s / %s MB · %d %% · %s left`;
- `Could not reach the release server`, `Timed out after %d s. Your installed version still works.`;
- `Offline. Showing the last known release.`, `Release notes are unavailable offline.`;
- `Roll back to %s?`, `%s will be replaced by %s.`, `Projects and settings are not changed. You can update again at any time.`, `Roll back`, `Cancel`.

**Voice Asset Maker (future product, EN):** `Record take`, `Stop recording`, `Recording`, `Microphone disconnected`, `The take was saved up to %s.`, `Retry`, `Choose input…`.

---

## 18. ACCEPTANCE checklist mapping (operator review, Pass 2 → Pass 3)

The four stages are system → mockups → implementation → acceptance. "Closed by mockup" means the system and the mockups answer the item. Every item still needs implementation screenshots before final acceptance (A9).

| # | Checklist item | Pass 3 status | Evidence | Still needed after implementation |
|---|---|---|---|---|
| 1 | WCAG and CVD separated; exceptions justified; hover / error / END re-checked | **Closed by mockup** | `contrast-report.txt`, §15, mockup 01 | Re-run the script if any colour use changes |
| 2 | Scrollbar and control borders checked on real surfaces | **Partial** | U23–U28, U04 / U05; mockups 01, 07, 12, 14i | Pixels on real surfaces at UI scale 1.0 / 1.25 / 1.5 / 2.0 |
| 3 | Buttons: default / hover / pressed / focus / disabled / read-only distinct; EN/RU without clipping | **Closed by mockup** | mockup 02, §0.2 | Focus-ring clipping in real `ScrollContainer`s |
| 4 | Ports: free / connected / hover / drag / invalid, link deletion, hit area; 7 types | **Closed by mockup** (visual); hit-area values **preliminary** | mockups 03, 04, 05, 16–18; §0.4 | Real drag at five zoom levels; final A4 values; the headless hit test (§14 step 2) |
| 5 | Selected + LIVE + MCP: no state lost | **Closed by mockup** | mockup 05, 17 (gray); §0.3 | Screenshots of the 7 types × combinations |
| 6 | Inspector A/B without losing fields or space; 1280×800 | **Closed by mockup** | mockups 07, 10; §0.6 | Real text wrapping with Godot fonts |
| 7 | Grid 1/2/3 px, same step, zoom and HiDPI | **Partial** | mockup 15; §0.9 | HiDPI shimmer and pan redraw on 1× / 2× |
| 8 | Dense graph 30–50 nodes, CVD and grayscale | **Closed by mockup** | mockups 16–18 | Implementation screenshot of the same fixture |
| 9 | Settings / Launcher: keyboard, long labels, errors, progress, rollback | **Partial** (visual closed) | mockups 11–14i; §0.7, §0.8 | Real Tab order, Esc / Enter, real scroll at UI scale 1.5 |
| 10 | Bolt Notch at 16/24/32/48, light / dark dock | **Partial** | mockup 19 (simulated), Pass 2 mockup 14 | Real dock, taskbar and title bar at 1× and 2× |
| 11 | Voice Asset Maker: idle / REC / error together, CVD, stop, timer | **Closed by mockup** | mockup 06; §0.5 | Applies when that product is built |
| 12 | No regressions of the approved palette, geometry, typography or functionality | **Holds at mockup level** (no hex, snap or Bolt Notch change; functionality proposals separated in §13.2 item 11) | §0 "no hex value changes" | Full test suite + comparison screenshots (§14 Final QA) |

---

## 19. Change history

| Pass | Date | What changed |
|---|---|---|
| Pass 2 | 2026-12-10 | Composition and components. D01–D10, the Component Sheet, surface roles, ports, grid C, Settings, About, launcher. Mockups in `mockups/`. |
| Pass 3 | 2026-12-10 | Local polish after the operator review. Contrast P0 fixes: <ul><li>Primary hover inset;</li><li>error text ivory;</li><li>grabber faint;</li><li>border on raised;</li><li>text2_sel on selected;</li><li>launcher footer base.</li></ul> Also: controlled port graph and hit area at zoom, node state combinations, REC contract, inspector A/B, left panel, MCP states, About link, launcher scenario matrix, grid dot size, dense graph, Bolt Notch dock. Mockups in `mockups-pass3/`. Pass 2 sections keep their text with *superseded* markers; §0 is authoritative. |
