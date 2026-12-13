# Eva Creator 0.4.x: UI pass 3 (local polish on top of pass 2)

**Release 0.4.0:** §15 *Addendum 0.4.0* is authoritative over §0 and Pass 2. It closes the 2026-12-11 design-review audit; mockups are in [`mockups-040/`](mockups-040/).

**Status:** Pass 3 design ready. This is local polish, not a redesign. Items marked **[approval]** wait for the operator (§13.2). · **Date:** 2026-12-10 · **Target:** editor 0.4.x, launcher 1.2.x

**Input:**
- Pass 2 of this spec (§1–§14 and §16–§18 below; the history is in §20);
- the operator review of Pass 2, with its checklist and the decisions on A1–A9.

**Pass 3 is authoritative.** Where a Pass 2 paragraph is marked *Superseded by §0.x*, §0 wins.

**Process.** The work moves through four stages: system → mockups → implementation → acceptance. Pass 3 closes the first two. §19 lists what still needs implementation screenshots.

**Mockups:**
- Addendum 0.4.0: [`mockups-040/`](mockups-040/), PNG at 1:1 logical pixels (`build.py --set 040`);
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

Real dock and taskbar screenshots are an implementation acceptance item (§19).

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
| **ToolbarSelect** (`ToolbarSelect`, new) | transparent, icon + caps label + chevron 12 | fill selected | fill pressed | icon disabled | Top-bar interface language (`languages` icon + "EN"). *Superseded by §15.3: scenario language, `scroll-text` icon.* |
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
| Left panel | min 260 at 1440, min 232 at 1280 | surface; tabs strip raised 40 | icon tabs (episodes, characters, variables, commands, issues) · `EPISODES` caps header 32 h with ghost `+` (28) · list rows 32 h, counter Mono 12 muted at the right · edit form on **base**, 12 pad, labels 12 muted, Apply (Primary) + Destructive icon button *Superseded by §15.9: rows 28, header 36.* |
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

- **Duplicate What's New & Markdown headings (R-P1-05).** The release body begins with its own `# What's new in v0.4.0` H1, so the title appeared twice. `LauncherLogic.markdown_to_bbcode()` gets a pre-step `strip_leading_heading(md: String) -> String` that removes the first line when it is an H1/H2 starting with "What's new" (case-insensitive). Remaining `##` (H2) headings render as 14 px IBM Plex Sans SemiBold (`TEXT_PRIMARY`, 8 px top / 4 px bottom), `###` (H3) as 13 px IBM Plex Sans SemiBold (`TEXT_MUTED`, 6 px top / 2 px bottom). Unit test in `test_launcher_logic.gd`.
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
- **P3** Run the §19 checklist: every "needs implementation" row gets a screenshot.
- Results go to the owner before any rule enters the global brand book.

---

## 15. Addendum 0.4.0 (authoritative for release 0.4.0)

**Input:** the design-review audit `docs/design-review/2026-12-11-v040-audit/REPORT.md` (verdict REJECT: 3 × P0, 14 × P1, 16 × P2, UX-1…4, B-04, design-system gaps 1–8) and the operator notes from 2026-12-11.

**Mockups:** [`mockups-040/`](mockups-040/) at 1:1 logical pixels. Source: `src/pass040.py`; build with `python3 docs/design/2026-12-10-ui-pass2/src/build.py --set 040`.

| File | Shows | Sections |
|---|---|---|
| `01-dialog-anatomy.png` | About EN / RU at 480, × hover + tooltip, × focus, launcher rollback with Cancel focused, Settings capped with the scrollbar inset | §15.1, §15.4 hint, §15.12 setting |
| `02-minimap-1440.png` | Demo at 1440 × 960: compact minimap 192 × 120, Issues dot, scenario-language select | §15.2, §15.3, §15.10, §15.11 |
| `03-minimap-sizes-disabled.png` | Minimap at canvas 502 / 726 / 818 / 1298; disabled button + tooltip on a 470 px canvas | §15.2 |
| `04-empty-new-project-1440.png` | New project: canvas and Inspector empty states | §15.5 |
| `05-simulator.png` | Simulator idle empty state; running cards, Line row, Actions, Variables | §15.5, §15.6 |
| `06-file-dialog-1440.png` | Open dialog, EN, over the editor | §15.7 |
| `07-file-dialog-ru.png` | Save dialog, RU strings, folder creation with tooltip | §15.7 |
| `08-shortcuts-1440.png` | Shortcuts at 640: groups, key chips, footer Close, capped body | §15.8 |
| `09-left-panel-tabs-language.png` | Left panel: no selection / edit / create; Issues dot at 4×; Issues rows; scenario language in an RU UI | §15.9, §15.10, §15.3 |
| `10-first-view-show-on-canvas-1440.png` | First view of the demo at 0.83 with the safe rect; Inspector `Show on canvas` + tooltip | §15.11, §15.12 |
| `11-l10n-language-menu.png` … `15-l10n-editor-missing-de-1440.png` | Project localisation: language menu, Project languages dialog and its states, inspector tag and missing state, editor with DE active (source: `mockups-040/src-l10n/l10n.py`) | §15.18 |

**Precedence.** §15 wins over §0 and Pass 2 wherever they differ, which happens in four places:
- list row height is 28, not 32 (§7);
- the ToolbarSelect is the **scenario** language selector, not the interface language (§4);
- the minimap threshold of 900 px is removed (§7);
- the Shortcuts dialog is 640 px wide.

**No new colours.** Every value in this section is an existing `EvaEditorTheme` token or a sum of existing spacing tokens. Four layout constants are new, and each is composed from existing values:

| Constant (new, `EvaEditorTheme`) | Value | Composition |
|---|---|---|
| `DIALOG_TITLE_H` | 40 | `TABSTRIP_H`: 39 fill + 1 seam |
| `DIALOG_FOOTER_H` | 56 | `SP_12 + CONTROL_H + SP_12` |
| `LIST_ROW_H` | 28 | `CONTROL_H_SMALL` |
| `MIN_LOGICAL_SIZE` | 1056 × 640 | §15.4 |

**How to read the rules.** Every rule is measurable on a screenshot taken at UI scale 1.0, in logical pixels. "Tested by" names the headless check that godot-developer adds to `tests/test_v040_ui_suite.gd`; a check that needs real pixels uses the audit capture script (`docs/design-review/2026-12-11-v040-audit/scripts/audit_capture.gd`).

### 15.1 Dialog anatomy (P0-01, P1-02, P1-14, P2-14, P2-16; gaps 1 and 7)

**Applies to:**
- Settings, About and Shortcuts;
- the six FileDialogs: OpenDialog, SaveDialog, ImportCsvDialog, ExportDirDialog, ExportVoiceJobDialog, ImportVoicePackDialog;
- the generic Accept and Confirmation dialogs of the editor;
- the launcher rollback dialog (14h), which uses a copy of the helper in `launcher/`.

**Why custom chrome.** The Godot 4.7 embedded window title cannot meet the rule:
- `Window` has no title-bar stylebox;
- the close button has only `close` / `close_pressed` icons, with no hover or focus state;
- the title fill always equals the `embedded_border` fill.

So every dialog above sets `borderless = true` and gets its chrome from one shared helper, `EvaDialogChrome` (`scripts/ui/dialog_chrome.gd`; the launcher copy is `launcher/scripts/launcher_dialog_chrome.gd`). The helper builds this tree:

```
<Dialog> (Window / AcceptDialog / ConfirmationDialog / FileDialog, borderless = true)
└─ DialogFrame          PanelContainer   flat: bg SURFACE, border 1 BORDER_STRONG, radius 0, padding 0
   └─ DialogColumn      VBoxContainer    separation 0
      ├─ DialogTitleBar PanelContainer   min h DIALOG_TITLE_H (40)
      │  ├─ DialogTitle        Label      centred
      │  └─ DialogCloseButton  Button     variation InlineToolButton
      ├─ DialogBody     MarginContainer  margins 24 / 24 / 24 / 24 (FileDialog: 16, see §15.7)
      │  └─ (dialog content; ScrollContainer when the height is capped)
      └─ DialogFooter   PanelContainer   min h DIALOG_FOOTER_H (56)
         └─ FooterRow   HBoxContainer    separation 8
            ├─ FooterMeta    (optional; left: path, brand, version)
            ├─ spacer        SIZE_EXPAND_FILL
            ├─ Ghost / Cancel button(s)
            └─ Primary button (rightmost)
```

The built-in `AcceptDialog` buttons are hidden: `get_ok_button().visible = false`, and for confirmations also `get_cancel_button().visible = false`. Our footer buttons emit the same `confirmed` / `canceled` signals. As a result, Cancel and OK no longer swap per OS. For FileDialog the built-in OK/Cancel are re-parented into `FooterRow` instead, because their enable/disable logic is internal (§15.7).

**Title bar**

| Part | Rule |
|---|---|
| Fill | `SURFACE_RAISED`, full width inside the 1 px frame |
| Seam | 1 px `BG_DEEP` at the bottom of the 40 px; `make_flat_box(SURFACE_RAISED, BG_DEEP, 0)` plus `border_width_bottom = 1` |
| Title | `bold_font()` (IBM Plex Sans SemiBold) 14, `TEXT_PRIMARY`, horizontally centred in the full title-bar width, vertically centred in the 39 px fill; `text_overrun_behavior = OVERRUN_TRIM_ELLIPSIS`; max width = bar width − 2 × 48 |
| Close button | `DialogCloseButton`, InlineToolButton 28 × 28, icon `x` 16 (`icon_sized("x", ICON_SIZE_SMALL)`); top offset 6 (centred in 40), right offset 12 from the inner frame edge, so the glyph's right edge is 18 px from the dialog's right edge |
| Close states | normal: no fill, icon `ICON_NORMAL`; hover: fill `SURFACE_SELECTED`, icon `ICON_HOVER`; pressed: fill `BG_PRESSED`; focus: `focus_ring()` (2 px `ACCENT`, offset 2) |
| Close tooltip | `Close (Esc)` |
| Close focus | `FOCUS_ALL`, last in the Tab cycle |
| Drag | left-drag on `DialogTitleBar` (not on the close button) moves the dialog; the position is clamped so the title bar stays fully inside the host window |

No colour in the close-button box may be `#FFFFFF`.

**Body.** Fill `SURFACE`, padding 24 on every side (FileDialog 16). A capped body scrolls inside `DialogBody`, and the vertical scrollbar sits 4 px inside the frame: the ScrollContainer's right margin is 4, not 0 (P2-14).

**Footer**

| Part | Rule |
|---|---|
| Fill | `BG_BASE` (`BG_FOOTER`) with a 1 px `BG_DEEP` seam on top |
| Height | min 56 |
| Padding | 0 top/bottom, 24 left/right; buttons vertically centred |
| Buttons | right-aligned, gap 8; Primary is rightmost with its right edge 24 px from the inner frame; Ghost/Cancel sits to its left; the order is the same on every OS |
| Button size | min 88 × 32 (`CONTROL_H`) |
| Meta zone | left; Mono 12 `TEXT_MUTED` for paths (Settings: config path, P2-4), brand line for About; ellipsis on overflow |

**Keys.**
- Esc means Close / Cancel.
- Enter means Primary, except in the launcher rollback dialog, where initial focus is on Cancel and Enter activates the focused button.
- Initial focus goes to the first focusable control in the body; if the body has none, to Primary.

**Size rule (gap 7).**
- `W = clamp(content_min_w, W_min, W_max)`, then capped to `host_w − 2 × 16`.
- `H = 40 + body_h + 56`, where `body_h` is the body's combined minimum size measured **after** one layout pass at the final width W. Wait for `await get_tree().process_frame`, then read `DialogBody.get_combined_minimum_size()`. Never measure before the width is applied: that is the cause of P1-02.
- If `H > host_h − 2 × 16`, then `H = host_h − 32` and the body scrolls.
- No empty band: `H − 40 − 56 − body_h` must be 0 whenever not capped.

| Dialog | W | H |
|---|---|---|
| About | 480 fixed (EN and RU; RU text wraps) | content |
| Settings | 640 fixed | content, capped |
| Shortcuts | 640 fixed (P1-11) | content, capped |
| Launcher rollback | 480 fixed | content |
| FileDialog (all six) | 800, capped to host − 32 | 560, capped to host − 32 |
| Generic Accept / Confirmation | 400–560 | content |

**Tested by**
- For each of the 11 dialogs: `DialogTitleBar` height is 40, `DialogFooter` height is ≥ 56, and `DialogCloseButton.size == Vector2(28, 28)`.
- `DialogCloseButton` right margin is 12 and its `focus_mode` is `FOCUS_ALL`.
- Pixel probe (audit capture): title fill = `#272723`, seam row = `#11110F`, no `#FFFFFF` pixel inside the close-button rect.
- About width is 480 in EN and in RU.
- At the same locale, Settings height is identical at 1920×1080 and 1440×960 (when neither is capped), and `H − 96 == body_h`.
- Footer Primary: right edge = dialog width − 1 − 24.

### 15.2 Minimap (P0-03, P1-12, P2-5; gaps 3 and 6)

**Decision:** a compact minimap that works on the reference resolutions. The 900 px threshold (`MINIMAP_MIN_CANVAS_WIDTH`) is removed.

**Size.** Recomputed on every canvas resize, with `cw` = canvas width:

```
w = clamp(16 × floor(cw / 64), 160, 240)
h = 4 × floor(w × 5 / 32 + 0.5)        # ≈ w × 0.625, multiple of 4
minimap_size = Vector2(w, h)
```

| Canvas width | Minimap |
|---|---|
| 502 (min logical window, §15.4) | 160 × 100 |
| 726 (1280×800, compact panels) | 176 × 112 |
| 818 (1440×960, default panels) | 192 × 120 |
| ≥ 960 (1920×1080) | 240 × 152 |

**Placement.** The engine places the minimap 12 px (`SP_12`) from the canvas's right and bottom edges (`MINIMAP_OFFSET`, hard-coded). Accept it.

**Disabled state.** When the canvas is smaller than 480 × 320:
- `MinimapButton.disabled = true`; the button keeps its toggle state for later but shows the disabled style;
- the minimap is hidden;
- the tooltip reads `Minimap needs a canvas at least 480 × 320 px. Widen the window or narrow the side panels.`

Otherwise the tooltip is `Minimap (M)` when off and `Hide minimap (M)` when on. M is a new canvas shortcut, active only when the canvas has focus.

**Style.** These are theme items of `GraphEditMinimap` in `editor_theme.gd`:

| Item | Value |
|---|---|
| `panel` | `make_flat_box(SURFACE_RAISED, BORDER_SUBTLE, 1, 0)`, radius 0 |
| `node` | `make_flat_box(SURFACE, BORDER_ON_RAISED, 1, 0)`. The engine replaces the node fill with the GraphNode panel colour (`SURFACE`); the 1 px `BORDER_ON_RAISED` border (`TEXT_FAINT`, 3.79:1 on raised) is what makes nodes visible |
| `camera` | `draw_center = false`, border 1 px `ACCENT`, radius 0 |
| `resizer` | 1 × 1 transparent `ImageTexture` (the resizer is not offered) |
| `resizer_color` | `Color(0, 0, 0, 0)` |
| `GraphEdit.minimap_opacity` | 1.0 (the default 0.65 caused the grey, washed-out look) |

Node category colours inside the minimap are not possible with the built-in minimap. They are deferred to 0.5, where they would need a custom minimap.

**One source of truth (P2-5).** Remove the Settings row `Show minimap on wide canvases`, its hint and `MinimapCheck`. The canvas-toolbar toggle is the only control, and it still persists to `canvas/minimap` in `ConfigFile`. The `minimap_changed` signal stays for internal use.

**Tested by**
- At 1440×960 scale 1.0 with the minimap toggled on: `minimap_enabled == true` and `minimap_size == Vector2(192, 120)`. At 1280×800: 176 × 112.
- With the canvas forced to 470 px wide: `MinimapButton.disabled == true` and the tooltip equals the string above.
- Theme: `get_theme_stylebox("panel", "GraphEditMinimap").corner_radius_top_left == 0`, and `minimap_opacity == 1.0`.
- The Settings dialog has no node named `MinimapCheck`.

### 15.3 Scenario language select (P1-13; gap 4)

`ScenarioLanguageOption` in the top bar selects the **scenario** language (project field `editor_scenario_language`). It drives canvas previews, the simulator and Voice Job export. The **interface** language is set only in Settings → Interface language; there is no duplicate.

| Part | Rule |
|---|---|
| Variation | `ToolbarSelect`, height 32, padding 0 / 8, gap 8 |
| Icon | Lucide `scroll-text` 16 (`ICON_NORMAL`); replaces `languages`, which suggests the interface language |
| Label | the language code only (`EN`, `RU`): `caps_font()` (IBM Plex Mono Medium 11, letter-spacing +1), `TEXT_PRIMARY`, `auto_translate_mode = DISABLED`; never translated |
| Chevron | `chevron-down` 12, `ICON_NORMAL` |
| Popup items | `EN — English`, `RU — Русский` (each language name in its own language) |
| Tooltip | `Scenario language: %s\nCanvas previews, simulator and Voice Job export. The interface language is in Settings.` (`%s` is the full name) |

The simulator's language chip (`[EN]`) is removed from the Line row (§15.6). Where the simulator still shows the language, it uses a neutral tag: 1 px `BORDER_SUBTLE` border, Mono caps 11 `TEXT_MUTED`, no accent.

The 0.5 per-project language list (code, description, order) will reuse this control, so the control is final for 0.4.0.

**Update (2026-12-11):** the per-project language list ships in 0.4.0 in this same control. The popup items, the `Manage languages…` item and the new tooltip are defined in §15.18.4; the paragraph above is superseded by it.

**Tested by:** `ScenarioLanguageOption` has the icon resource `scroll-text.svg`, the label text is `EN` in an RU UI with an EN scenario, and the font size is 11.

### 15.4 Minimum logical window and UI-scale cap (B-04; gap 8; variant 1)

**Rule.** The logical (post-scale) window is never smaller than `MIN_LOGICAL_SIZE` = 1056 × 640. The effective UI scale is capped so this holds:

```
static func compute_effective_ui_scale(chosen: float, window_px: Vector2i) -> float:
    var cap: float = minf(window_px.x / 1056.0, window_px.y / 640.0)
    return maxf(1.0, floorf(minf(chosen, cap) * 20.0) / 20.0)   # 5 % steps, never below 100 %
```

`chosen` is the Settings value; Auto resolves through `_auto_ui_scale()` first. `window_px` is `get_window().size`, the physical client size.

The function is re-evaluated:
- on `get_window().size_changed`, debounced to 1 frame;
- on a Settings change;
- at startup.

The result goes to `content_scale_factor`. Headless mode keeps `HEADLESS_LOGICAL_SIZE` and is not capped.

**Window minimum.** `get_window().min_size = Vector2i(1056, 640)` at scale 1.0, which also caps physical shrinking.

**Why 1056 × 640.** At 1056 the compact panels give 1056 − 232 − 320 − 2 = **502** px of canvas. The canvas toolbar measures about 436 px in EN and 472 px in RU; with 8 px margins on both sides, 472 + 16 = 488 ≤ 502. Height: 640 − 44 (top bar) − 28 (status bar) = 568 ≥ 320, so the minimap stays enabled (§15.2).

| Window (physical) | Chosen | Effective | Logical size |
|---|---|---|---|
| 1280 × 800 | 150 % | **1.20** | 1067 × 667 |
| 1440 × 960 | 150 % | **1.35** | 1067 × 711 |
| 1920 × 1080 | 150 % | 1.50 | 1280 × 720 |
| 1920 × 1080 | 200 % | 1.65 | 1164 × 655 |
| 2560 × 1600 | 200 % | 2.00 | 1280 × 800 |
| 1280 × 800 | 100 % | 1.00 | 1280 × 800 |

**Feedback.** When `effective < chosen`, the Settings hint under UI scale reads `Using %d%%: the window is too small for %d%%.`, in `TEXT_WARN` 12 (example: `Using 120%: the window is too small for 150%.`). Otherwise the existing hint stays.

**Tested by**
- Unit test of `compute_effective_ui_scale` for the six table rows: exact values, tolerance 0.001.
- Layout test at the logical size 1056 × 640 in EN and RU: the canvas toolbar's right edge ≤ canvas width − 8; `SnapButton` and `MinimapButton` are visible; no control overlaps the inspector.

### 15.5 Empty states (P1-08, P2-7)

**Shared component.** `EvaEmptyState` (`scripts/ui/empty_state.gd`) is a `CenterContainer` filling the host rect, holding a `VBoxContainer` with max width 360 and every child centred:

| # | Child | Rule | Gap after |
|---|---|---|---|
| 1 | Icon (optional) | 32 × 32, `ICON_NORMAL` | 16 |
| 2 | Title | `FONT_TITLE` 20, line height 28, SemiBold, `TEXT_PRIMARY` | 8 |
| 3 | Body | 14 / 20, `TEXT_MUTED`, centred, autowrap | 24 |
| 4 | Actions (optional) | HBox, gap 8; Primary first, then Ghost; height 32 | 16 |
| 5 | Hint (optional) | 12, `TEXT_MUTED` | — |

`TEXT_FAINT` is not used for the hint: on `SURFACE` it fails AA for 12 px text.

**Canvas** (episode with 0 nodes; drawn over the grid, which stays visible):
- icon `network`;
- title `This episode is empty`;
- body `Add a Start node to begin the story, or open the demo project to look around.`;
- Primary `Add Start node`, which adds START at the canvas centre and selects it;
- Ghost `Open demo project`, the existing Help → demo action;
- hint `Shift+A adds a node at the pointer`.

**Inspector** (nothing selected):
- icon `mouse-pointer-click` (new, Lucide);
- title `Nothing selected`;
- body `Select a node on the canvas to edit it. Double-click a node to zoom to it.`

**Simulator** (idle):
- icon `play`;
- title `Not running`;
- body `Run the scenario to read it line by line and watch variables change.`;
- Primary `Run from start` (tooltip `Run from start (F5)`).

While idle, the Actions and Variables section headers are hidden.

**Scrollbars (P2-7).** The canvas scrollbars are hidden (`modulate.a = 0` and `mouse_filter = IGNORE`) when the graph has no nodes, or when the content rect plus a `FIT_MARGIN_PX` margin fits inside the canvas at the current zoom.

**Tested by**
- New project: nodes named `CanvasEmptyState`, `InspectorEmptyState` and `SimulatorEmptyState` are visible, and each title's font size is 20.
- Pressing `Add Start node` makes the node count 1 and hides `CanvasEmptyState`.
- The canvas `HScrollBar` / `VScrollBar` are not visible on an empty graph.

### 15.6 Simulator panel (P1-09)

**Cards** (`_append_card`):

| Part | Rule |
|---|---|
| Card | bg `BG_BASE`, border 1 `BORDER_SUBTLE`, radius 0, padding 8 / 12 (v / h); gap between cards 8 |
| Header | 12 SemiBold, `TEXT_MUTED`: the speaker name for speech, `CHOICE` / `SET` / `COMMAND` / `END` as a caps Mono 11 tag for system cards |
| Header to body | 4 |
| Body | 14 / 20, `TEXT_PRIMARY`, autowrap |
| Current card | a 2 px left bar in `BORDER_SIM_ACTIVE` (drawn inside the 1 px border, full card height); this is the only coloured element |

Coloured card borders are removed; the `accent` argument becomes a boolean `is_current`.

**Variables.**
- Header row: caps Mono 11 `TEXT_MUTED` (`NAME`, `VALUE`).
- Name and value: Mono 12 `TEXT_PRIMARY`.
- An empty value shows `(empty)` in `TEXT_MUTED`, never `TEXT_OK`.

**Section headers** (`Actions`, `Variables`) use the `SectionHeader` variation: 16 above, 8 below, and a 1 px `BORDER_SUBTLE` rule under the text.

**Toolbar and Line row.**
- The simulator toolbar row is 40 high.
- 4 px below it comes the Line row, 24 high: `Line` (12 `TEXT_MUTED`), gap 8, then the node id (Mono 12 `TEXT_PRIMARY`). No `[EN]` chip (§15.3).

**Auto-scroll.** After a card is appended, wait one frame and scroll so the last card's bottom edge plus 8 px is visible.

**Tested by**
- After 4 steps of the demo, every card's `StyleBoxFlat.border_color == BORDER_SUBTLE`.
- Exactly one card has a `CurrentBar` child.
- The scroll's `get_v_scroll() + page ≥ last_card.bottom + 8`.
- No label uses `TEXT_OK`.

### 15.7 FileDialog (P1-07)

**Chrome.** §15.1, at 800 × 560. The body padding is 16.

**Features.** These are set in `_make_file_dialog`:

| Property | Value |
|---|---|
| `favorites_enabled`, `recent_list_enabled` | false (the empty left column disappears) |
| `layout_toggle_enabled` | false; `display_mode = DISPLAY_LIST` |
| `file_filter_toggle_enabled`, `file_sort_options_enabled`, `deleting_enabled` | false |
| `hidden_files_toggle_enabled` | true |
| `folder_creation_enabled` | true for SaveDialog, ExportDirDialog and ExportVoiceJobDialog; false for the three open/import dialogs |
| `overwrite_warning_enabled` | true |
| `use_native_dialog` | false (see the open question below) |

**Theme** (type `FileDialog`):
- icons: `folder` → Lucide `folder`; `file` → `file`; `parent_folder` → `arrow-up`; `back_folder` → `chevron-left`; `forward_folder` → `chevron-right`; `reload` → `refresh-cw`; `toggle_hidden` → `eye`; `create_folder` → `folder-plus`. All are 16 px.
- colours: `folder_icon_color` and `file_icon_color` = `ICON_NORMAL`; `file_disabled_color` = `TEXT_FAINT`.

**Internal controls.**
- The navigation icon buttons take the `InlineToolButton` variation (28 × 28): walk the dialog's internal `Button` children once after `_ready` and set `theme_type_variation`.
- The path `LineEdit` uses Mono 12.
- Field labels are 12 `TEXT_MUTED`.

**File list** (internal `Tree` / `ItemList`):
- bg `BG_DEEP`, border 1 `BORDER_STRONG`, radius 0;
- row height 28 (`LIST_ROW_H`);
- selected row: fill `SURFACE_SELECTED` plus a 2 px `ACCENT` left bar (§15.9);
- hover: fill `SURFACE_SELECTED`.

**Footer.**
- Cancel: Ghost. The action button (Open / Save / Select This Folder): Primary, rightmost.
- The current filter (`OptionButton`) moves to the footer's meta zone on the left, auto-sized to its longest label with `min 200, max 340` width (R-P2-06).

**Localisation.** Godot translates the dialog's internal strings through the project translation, so add these msgids to `locale/ru.po`:

| EN msgid | RU |
|---|---|
| `Path:` | `Путь:` |
| `Directories & Files:` | `Папки и файлы:` |
| `File:` | `Файл:` |
| `Open` | `Открыть` |
| `Save` | `Сохранить` |
| `Cancel` | `Отмена` |
| `OK` | `ОК` |
| `Select Current Folder` | `Выбрать текущую папку` |
| `Select This Folder` | `Выбрать эту папку` |
| `Open a File` | `Открыть файл` |
| `Open File(s)` | `Открыть файлы` |
| `Open a Directory` | `Открыть папку` |
| `Open a File or Directory` | `Открыть файл или папку` |
| `Save a File` | `Сохранить файл` |
| `Create Folder` | `Создать папку` |
| `Create a new folder.` | `Создать новую папку.` |
| `Name:` | `Имя:` |
| `Could not create folder.` | `Не удалось создать папку.` |
| `Refresh files.` | `Обновить список файлов.` |
| `Toggle the visibility of hidden files.` | `Показать или скрыть скрытые файлы.` |
| `Go to previous folder.` | `Перейти в предыдущую папку.` |
| `Go to next folder.` | `Перейти в следующую папку.` |
| `Go to parent folder.` | `Перейти в родительскую папку.` |
| `All Files` | `Все файлы` |
| `All Recognized` | `Все поддерживаемые` |
| `Invalid extension, or empty filename.` | `Неверное расширение или пустое имя файла.` |
| `File "%s" already exists.\nDo you want to overwrite it?` | `Файл «%s» уже существует.\nЗаменить его?` |
| `You don't have permission to access contents of this folder.` | `Нет прав на доступ к содержимому этой папки.` |
| `Filter:` | `Фильтр:` |
| `Alert!` | `Внимание!` |
| `Please Confirm...` | `Подтвердите действие` |
| `Copy Path` | `Копировать путь` |
| `Refresh` | `Обновить` |
| `New Folder...` | `Новая папка…` |
| `Delete` | `Удалить` |

Wrap the four filter descriptions in `tr()`:

| EN | RU |
|---|---|
| Story Project JSON | Проект сценария (JSON) |
| CSV Scenario | Сценарий CSV |
| Voice Job JSON | Задание озвучки (JSON) |
| Voice Pack ZIP | Пакет озвучки (ZIP) |

Also translate the six dialog titles. They already go through `tr()`; check `ru.po` for each one.

**Tested by**
- For each of the six dialogs: `favorites_enabled == false`, `size == Vector2i(800, 560)` at 1440×960, and `DialogTitleBar` is present.
- In an RU UI, the dialog contains a visible `Label` with text `Путь:` and no visible control whose text is `Path:`.
- Pixel probe: the folder icon colour equals `#C7C4B9` (±2).

**Open question.** Using the native XDG portal dialog instead is an operator decision, listed in §15.16. The recommendation for 0.4.0 is the embedded dialog styled as above: it behaves the same on every OS and passes our tests.

### 15.8 Shortcuts dialog and tab shortcuts (P1-11)

**Size.** Width 640 (§15.1); the height follows the content and is capped.

**Body.** Six groups, in this order: `File`, `Edit`, `Canvas`, `Panels`, `Simulator`, `Touchpad`.
- Group header: caps Mono 11 `TEXT_MUTED`, 16 above (0 for the first group) and 8 below.
- Row: `GridContainer` with 2 columns; keys column fixed at 232 (the longest row, `Ctrl+Shift+Z / Ctrl+Y`, measures about 216), column gap 24, row min height 28. The action column gets the rest: 640 − 2 − 48 − 232 − 24 = 334.
- Rows are separated by a 1 px `BORDER_SUBTLE` line drawn under each row; there is no line under a group's last row.

**Key chips.** Each key is a chip:
- `PanelContainer`, bg `BG_BASE`, border 1 `BORDER_SUBTLE`, radius 0, height 20, padding 0 / 4;
- text Mono 12 `TEXT_PRIMARY`.

The joiners `+`, `/` and `…` sit between chips as Mono 12 `TEXT_MUTED` with gap 4. `ACCENT` is no longer used for keys.

**Footer.** One Primary button, `Close`, right-aligned per §15.1. Esc and Enter both close.

**Content changes.**
- `Ctrl+E`: `scenario/ folder…` becomes `Export scenario folder…`.
- New rows: `Shift+2` = `Zoom to selection` (§15.12); `M` = `Toggle minimap` (§15.2); `Double-click node` = `Zoom to node`.
- Panels group: `Ctrl+1` `Episodes`, `Ctrl+2` `Actors`, `Ctrl+3` `Variables`, `Ctrl+4` `Commands`, `Ctrl+5` `Issues`. That is one row per tab, replacing the combined row.

**Tab tooltips.** The left icon tabs show `Episodes (Ctrl+1)` … `Issues (Ctrl+5)`, with RU `Эпизоды (Ctrl+1)`, `Актёры (Ctrl+2)`, `Переменные (Ctrl+3)`, `Команды (Ctrl+4)`, `Проблемы (Ctrl+5)`. The Ctrl+1…5 handling already exists in `editor_main.gd`; only the tooltips are new.

**Tested by**
- `ShortcutsDialog.size.x == 640`.
- No key `Label` has the `font_color` override `ACCENT`.
- The `Close` button's parent is `FooterRow`.
- The rows contain `Shift+2`.
- `get_tab_tooltip(0) == "Episodes (Ctrl+1)"`.

### 15.9 Left panel lists and forms (P1-04, P1-05, P2-8; gap 5)

**Lists** (`_BrowserItemList`):

| Part | Rule |
|---|---|
| Row pitch | 28 (`LIST_ROW_H`), measured as `get_item_rect(i+1).position.y − get_item_rect(i).position.y` |
| Row inset | 4 left and right inside the panel |
| Text | 14 `TEXT_PRIMARY`, padding 8 from the row edge (2 px bar + 6), right padding 8 |
| Hover | fill `SURFACE_SELECTED` |
| Selected | fill `SURFACE_SELECTED` + 2 px `ACCENT` left bar; text `TEXT_PRIMARY` |
| Separators | none: `guide_color = Color(0, 0, 0, 0)`; the non-token `#434341` must not appear |
| Episode index | Mono 12, two digits (`01`), gap 8 before the name; `TEXT_MUTED`, or `TEXT_MUTED_SELECTED` on the selected row |
| Counters drawn on the right | Mono 12 `TEXT_MUTED` (unchanged) |

**Header** (per tab), 36 high:
- title: caps Mono 11 `TEXT_PRIMARY`, e.g. `EPISODES`;
- count: Mono 11 `TEXT_MUTED`, gap 8 after the title;
- add button `+`: InlineToolButton 28 × 28 at the right, right margin 4, tooltip `New episode` / `New actor` / `New variable` / `New command`.

**Form** (edit the selected item):
- Shown only when an item is explicitly selected for editing, or in create mode. On programmatic project load (`load_project` / `open_demo` / `new_project`), the active episode stays highlighted in `Episodes` while `EpisodeForm` stays hidden until the user clicks a row or `+` (R-P2-04). When nothing is selected the form is hidden; the list fills the space.
- Band: full panel width, bg `BG_BASE`, 1 px `BG_DEEP` seam on top, padding 12.
- Every field has a visible label above it: 12 `TEXT_MUTED`, 4 to the field, 12 between groups. A placeholder is never the only label.
- Buttons row (gap 8): Primary `Apply` (min 88) on the left, then the spacer, then `Delete`. Delete is a DestructiveButton, icon-only, 32 × 32, icon `trash-2` 16 in `TEXT_ERROR`, tooltip `Delete episode` (etc.).
- Create mode, opened by `+`:
  - band title `New episode` (12 SemiBold `TEXT_PRIMARY`, 8 below);
  - Primary `Create`, Ghost `Cancel`;
  - focus goes to the first field;
  - Esc cancels.

**Issues tab (P2-8).**
- Rows wrap to at most 2 lines (row height 28 for one line, 48 for two) and use Mono 12 for node ids.
- The full text is the tooltip.
- The header count uses `tr_n("%d issue", "%d issues", n)`.

**Tested by**
- The Episodes list in the demo has row pitch 28.
- `guide_color.a == 0`.
- With no selection, `EpisodeForm.visible == false`.
- With an item selected, each `LineEdit` in the form has a preceding sibling `Label`.
- `DeleteButton.theme_type_variation == "DestructiveButton"`.

### 15.10 Tab strips and the Issues badge (P1-01, P1-06)

**Strips.** Both the left `IconTabs` strip and the right panel's tab strip are `TABSTRIP_H` = 40 high: a 39 px `SURFACE_RAISED` fill plus a 1 px `BG_DEEP` seam. At 1440×960 scale 1.0 the fills span y 44–82 and the seam sits at y 83 on **both** sides. Set `custom_minimum_size.y = 40` on both TabBars, and make the tab stylebox content margins equal: top 11, bottom 11 for an 18 px icon.

**Issues indicator.** The numeric badge overlay is replaced by a status dot:
- a 6 × 6 square, radius 0;
- `TEXT_ERROR` when there is at least one error, otherwise `TEXT_WARN`; hidden when there are no issues;
- position: 1 px to the right of the 18 px icon box and 2 px above its top. In a 40-wide tab that is x 30–36, y 8–14 within the tab rect, so it never covers the glyph or touches the seam;
- 1 px `SURFACE_RAISED` outline (a 8 × 8 box behind it), so the dot stays separate from the glyph.

The count appears in the Issues header (§15.9), in the tab tooltip (`Issues (Ctrl+5) · 3 errors, 2 warnings`) and in the status bar.

Colour is not the only channel: the dot is a second signal next to the count in the text.

**Tested by**
- Both TabBars report `size.y == 40`.
- `IssuesDot.size == Vector2(6, 6)`.
- The dot rect does not intersect the icon rect.
- With 0 issues, the dot is hidden.

### 15.11 First view of a project (P1-10)

This applies when a project or episode is opened, including the demo. A safe rect `S` is the canvas rect minus the floating-toolbar band: `S.top = toolbar.bottom + 8`, with the other edges at the canvas edges.

```
fit = zoom that frames all nodes in S with FIT_MARGIN_PX (48)
if fit >= 0.75:
    zoom = min(fit, FIT_MAX_ZOOM)               # 1.0
    centre the content rect in S
else:                                           # long chains: read from the start
    z1 = (S.width - 64) / right edge (graph units, relative to START.left) of the last card
         whose left edge is visible at zoom 1.0 with START at S.left + 32
    zoom = z1 if z1 >= 0.8 else 1.0
    START.left at S.left + 32
    vertical: centre the bounding box of the visible cards in S;
              if it is taller than S, top-align it at S.top + 32
```

**Demo results.** The demo is a 53-node chain; columns are 340 apart and cards 228 wide.

| Window | Canvas | Zoom | Visible |
|---|---|---|---|
| 1440 × 960 | 818 | ≈ 0.83 | 3 full columns |
| 1920 × 1080 | 1298 | ≈ 0.99 | 4 full columns |
| 1280 × 800 | 726 | 1.0 | 2 columns + part of the 3rd (from START) |

No card may be cut by the toolbar band, and the graph is never pinned to the top edge with empty space below.

**Limit of the rule.** The demo's `episode_01` is one long linear chain, so even when framed correctly a single row of cards leaves most of the canvas height empty (mockup 10). That is a property of the demo data, not of the camera. The data fix for 0.4.0: re-author the demo so its first screen has at least one CHOICE or BRANCH within the first 4 columns, so the first view shows two rows. This is content work; the camera rule above does not change.

**P0-02** is a behavioural bug, not a design rule. During and after `animate_auto_layout()`, every `EvaGraphNode.scale` must equal `Vector2(zoom, zoom)` in Godot's GraphElement model (`cancel_position_animations()` must not set `Vector2.ONE`).

**Tested by**
- Opening the demo at 1440 × 960: `zoom` is in [0.8, 0.86]; the START node's on-screen left is S.left + 32 (±2); every node whose rect intersects the canvas is fully below `S.top`.
- Auto layout at zoom 0.6: after the tween, the node scale equals the zoom (±0.001).

### 15.12 Navigation (UX-1…UX-4)

**Shared camera move.** `focus_on_node(id, zoom_mode)` re-uses `smooth_focus_node()`:
- the scroll offset is tweened over 320 ms, `TRANS_QUAD`, `EASE_OUT`;
- the zoom tweens in parallel when it changes;
- the target centre is the centre of `S` (§15.11), not of the raw canvas;
- the move can be cancelled: any user pan or zoom input kills the tween.

**UX-1. Double-click a node.** Double-clicking the header or body (not a port, not a text field) selects the node and calls `focus_on_node(id, zoom = max(current, 1.0))`.

**UX-2. Show on canvas.** In the Inspector's node header row (type tag + ID), add `ShowOnCanvasButton` at the right end:
- InlineToolButton 28 × 28 with icon `crosshair` 16 (new, Lucide);
- tooltip `Show on canvas (Shift+2)`.

Pressing it runs the same action as the double-click. `Shift+2` with the canvas or inspector focused does the same for the selection.

**UX-3. Simulator step.** After each step (next / back / run start), if the LIVE node's rect is not fully inside `S` inset by 32 px, or it intersects the minimap rect + 8, call `focus_on_node(live_id, zoom = current)`. That is a pan only. The side panels are splits, not overlays, so the canvas rect already excludes them.

**UX-4. Touchpad speed on Wayland.**
- **Root cause** (Godot 4.7 source): Wayland sends continuous two-finger scroll as `InputEventPanGesture` with a delta in surface pixels. GraphEdit's `ViewPanner` multiplies a pan gesture's delta by `scroll_speed` = 32, so one finger-pixel moves the canvas 32 px. Mouse wheels are unaffected.
- **Fix:** in `EvaGraphEdit._gui_input`, before the panner sees the event:
  ```
  if event is InputEventPanGesture and not event.is_command_or_control_pressed():
      scroll_offset += event.delta * touchpad_k
      accept_event()
  ```
  Ctrl + pan and pinch keep their zoom behaviour.
- **Setting:** Settings → Canvas → `Touchpad speed`, an OptionButton with `Auto`, `50 %`, `75 %`, `100 %`, `150 %`. Stored in `ConfigFile` `canvas/touchpad_speed` as 0 (Auto), 0.5, 0.75, 1.0 or 1.5. Auto = 1.0 px per gesture pixel, adjusted only if the operator's hardware check says otherwise.
- **Hint:** `Two-finger scrolling on a touchpad. Mouse wheels are not affected.`
- **Acceptance:** the operator checks on NixOS Wayland on the laptop. Xvfb cannot reproduce it.

**Tested by**
- A synthetic double-click on a node at zoom 0.6 gives zoom ≥ 1.0 after 400 ms, with the node centre within 2 px of the centre of S.
- `ShowOnCanvasButton` exists with the tooltip above.
- A simulator step to an off-screen node leaves the node inside S.
- A synthetic `InputEventPanGesture(delta = (0, 10))` with k = 1.0 changes `scroll_offset.y` by 10 (±0.5).

### 15.13 Port tooltip

`EvaGraphEdit._get_tooltip(at)` returns text for the port under the pointer, using the existing `_update_port_hover` state:

| Port | Tooltip |
|---|---|
| Output, free | `Drag to connect` |
| Output, connected | `Connected to %s · drag to reconnect` (`%s` = target id) |
| Input, no links | `Drop a wire here` |
| Input, with links | `%d incoming link(s)` via `tr_n("%d incoming link", "%d incoming links", n)` |

**Timing and style.**
- The tooltip uses the project tooltip delay (0.5 s) and the standard tooltip style.
- It is suppressed (`""`) while a connection is being dragged, while panning, and when the node is locked or read-only.

**RU:** `Перетащите, чтобы соединить`, `Связан с %s · перетащите, чтобы переподключить`, `Перетащите связь сюда`, `%d входящая связь` / `%d входящие связи` / `%d входящих связей`.

**Tested by:** `_get_tooltip()` at the centre of a free output port returns `Drag to connect`; during a drag it returns `""`.

### 15.14 P2 decisions (all in 0.4.0)

| # | Defect | Rule |
|---|---|---|
| 1 | Canvas toolbar 10 px from the corner | The floating toolbar sits at (8, 8) from the canvas top-left. The engine places the GraphEdit menu panel at (10, 10), so set `get_menu_hbox().get_parent().position = Vector2(8, 8)` after `_ready` and on resize |
| 2 | Zoom label in Sans | `ZoomLabel`: Mono 12 `TEXT_PRIMARY`, min width 48, centred, `%d %%` |
| 3 | Absolute path in the status bar | Show the file name only (`story.evaproj.json`); the full path with `~` replacing `$HOME` goes in the tooltip |
| 4 | Settings footer path not Mono | Mono 12 `TEXT_MUTED` in `FooterMeta`, `~` for `$HOME`, ellipsis in the middle |
| 5 | Ambiguous RU minimap hint | The row is removed (§15.2) |
| 6 | Launcher 14a/14i bullets, link colour | Bullets get a hanging indent: the bullet sits in a 12 px column and wrapped lines align to the text, not the bullet. `Release page` is a LinkTextButton in `ACCENT_HOVER`, underline on hover |
| 7 | Scrollbars on an empty canvas | §15.5 |
| 8 | Issue text cut off | §15.9 (2 lines + tooltip) |
| 9 | Hanging `=` with an empty default | Variables list: show `= value` only when the default is not empty |
| 10 | The demo mixes languages | Data fix in `demo/`: every EN field in English, every RU field in Russian; no UI rule |
| 11 | Choice option ID field without a label | Label `Option ID` (RU `ID варианта`), 12 `TEXT_MUTED`, 4 above the field |
| 12 | `ID` label too close under the tag row | 12 between the tag row and the `ID` label |
| 13 | `■` grey when saved | The unsaved marker is visible only when the project has unsaved changes, in `TEXT_WARN`; when saved it is hidden, not grey |
| 14 | Settings scrollbar touches the frame | §15.1 (4 px inset) |
| 15 | Broken icon rhythm in menus | Every PopupMenu item has an icon slot of 16: `Save as…` gets `save` (the same icon as Save), and `Quit` gets `x`. A menu either has icons on all items or on none |
| 16 | Launcher 14h chrome, centred buttons | §15.1 (launcher copy of `EvaDialogChrome`; buttons right-aligned; Cancel focused) |

**P1-03 (SpinBox arrows outside the field).** Not in the brief, but it is a visible defect. The `SpinBox` up/down icons are drawn inside the `LineEdit` box, 16 wide at the right with a 4 px inset; the field border wraps both. Theme: `SpinBox` `updown` icon 16 × 28 (the up and down chevrons stacked), `field_and_buttons_separator` = 0.

### 15.15 Design-system gaps 5 and 6

- **Gap 5, list row height:** 28 (`LIST_ROW_H`), per §15.9. The 32 in §7 is superseded.
- **Gap 6, floating-panel border:** `BORDER_SUBTLE`, 1 px, for the canvas toolbar, the minimap and node cards. This matches the code, §7 and the node cards. The `BORDER_STRONG` drawn in mockup 08 is a mockup error. On `SURFACE_RAISED` over the canvas grid, a 1 px subtle border plus the fill difference (`#272723` against grid `#161614`) separates the panel.

### 15.16 Open questions (operator)

| # | To | Question | Recommendation |
|---|---|---|---|
| Q1 | [operator-developer] | FileDialog: embedded and styled (§15.7) or the native XDG portal (`use_native_dialog = true`) | **Embedded for 0.4.0.** It looks the same on every OS, it is translated and it is testable headless. The portal would show GTK or KDE chrome that ignores the brand |
| Q2 | [operator-developer] | Touchpad Auto speed (k = 1.0) | Check it on the laptop after the build; adjust the Auto value if needed |
| Q3 | [operator-scenarist] | Re-author the demo `episode_01` so a CHOICE or BRANCH appears within the first 4 columns (§15.11) | Yes, in 0.4.0: the demo is the first screen shown in the social-media presentation. Without the change, the first view is correct but mostly empty |

### 15.17 Defect → rule

| Defect | Rule |
|---|---|
| P0-01 dialog chrome | §15.1 |
| P0-02 auto layout scale | §15.11 (behaviour note) |
| P0-03 dead minimap button | §15.2 |
| P1-01 tab strips 38 / 33 px | §15.10 |
| P1-02 Settings height | §15.1 size rule |
| P1-03 SpinBox arrows | §15.14 note |
| P1-04 left panel forms | §15.9 |
| P1-05 left panel lists | §15.9 |
| P1-06 Issues badge | §15.10 |
| P1-07 FileDialog | §15.7 (+ §15.1) |
| P1-08 empty states | §15.5 |
| P1-09 Simulator | §15.6 |
| P1-10 first view | §15.11 |
| P1-11 Shortcuts | §15.8 (+ §15.1) |
| P1-12 minimap style | §15.2 |
| P1-13 language select | §15.3 |
| P1-14 About width | §15.1 size table |
| P2-1 … P2-16 | §15.14 rows 1–16 |
| UX-1 double-click | §15.12 |
| UX-2 show on canvas | §15.12 |
| UX-3 simulator follow | §15.12 |
| UX-4 touchpad speed | §15.12 |
| B-04 / gap 8 UI scale at 150 % | §15.4 |
| Gap 1 dialog anatomy | §15.1 |
| Gap 2 screens without rules | §15.5, §15.6, §15.7, §15.8, §15.2, §15.10 |
| Gap 3 minimap on a narrow canvas | §15.2 |
| Gap 4 ToolbarSelect meaning | §15.3 |
| Gap 5 row height | §15.15 |
| Gap 6 floating border | §15.15 |
| Gap 7 dialog size rule | §15.1 |
| Tab shortcuts (deferred in the audit, now in 0.4.0) | §15.8 |
| Port tooltip (deferred in the audit, now in 0.4.0) | §15.13 |

Not in 0.4.0: the per-project language model (0.5; §15.3 keeps the control compatible), minimap node colours (0.5), the critical tier and LOD.

### 15.18 Project localisation (operator notes 2026-12-11, in 0.4.0)

**Input.** The operator's visual test of 0.4.0. Five notes, ordered into 0.4.0: a per-project language list in the top-bar select; one inspector field per translatable text; translatable actor and episode names; a visual tag on translatable fields; a review of every field (§15.18.9).

**Precedence.** §15.18 supersedes three earlier statements:
- the file header's "out of scope: data structures and `*.story.json` formats": the format changes, see §15.18.1;
- the last paragraph of §15.3 ("0.5 per-project language list"): the list ships in 0.4.0 in the same control;
- the line "Not in 0.4.0: the per-project language model" at the end of §15.17.

Everything else in §15.1–§15.17 stands. The Project languages dialog and the delete confirmation use the §15.1 chrome. The language select is the §15.3 control; its icon, label, font and tests stay.

**Mockups** (in `mockups-040/`; source `mockups-040/src-l10n/l10n.py`, which reuses `src/pass040.py`):

| File | Shows |
|---|---|
| `11-l10n-language-menu.png` | Select popup: open, hover, Manage languages…, tooltip, RU interface |
| `12-l10n-manage-languages-1440.png` | Project languages dialog over the editor; disabled delete on the source row with its tooltip |
| `13-l10n-manage-languages-states.png` | Invalid code; source changed with a warning; new row; Apply enabled; delete confirmation; drag reorder |
| `14-l10n-inspector-tag-missing.png` | SPEECH translated / missing, CHOICE with one missing option, Actor and Episode forms, tag anatomy at 3× |
| `15-l10n-editor-missing-de-1440.png` | Editor with DE active: fallback previews, node markers, Issues tab with translation warnings, inspector in the missing state |

#### 15.18.1 Data model (`*.story.json`, `schema_version` 2)

```json
{
  "schema_version": 2,
  "project_name": "Cape Lighthouse",
  "languages": [
    { "code": "ru", "label": "Русский" },
    { "code": "en", "label": "English" },
    { "code": "de", "label": "Deutsch" }
  ],
  "source_language": "ru",
  "actors": [
    { "id": "guest", "display_names": { "ru": "Гость", "en": "Guest" },
      "display_name": "Гость", "emotions": ["warm"], "color": "#c99a6b" }
  ],
  "episodes": [
    { "id": "episode_04", "titles": { "ru": "Шторм над мысом Варден", "en": "Storm Over Cape Varden" },
      "title": "Шторм над мысом Варден", "nodes": [
        { "id": "s1_open_01", "node_type": "SPEECH",
          "texts": { "ru": "Вечерний туман…", "en": "Evening mist…" },
          "text_ru": "Вечерний туман…", "text_en": "Evening mist…", "notes": "…" },
        { "id": "s2_door", "node_type": "CHOICE", "choices": [
          { "id": "opt_open", "texts": { "ru": "Открыть дверь.", "en": "Open the door.", "de": "Öffne die Tür." },
            "text_ru": "Открыть дверь.", "text_en": "Open the door.", "condition": "" } ] }
      ] }
  ],
  "editor": { "scenario_language": "de" }
}
```

**Language list**

| Field | Rule |
|---|---|
| `languages[]` | Array of `{code, label}`. **The array position is the order**: there is no separate `order` number, so order has one source of truth. 1–16 entries |
| `code` | BCP 47, the subset `language[-Script][-REGION]`: `^[a-z]{2,3}(-[A-Z][a-z]{3})?(-([A-Z]{2}|[0-9]{3}))?$` after normalisation. Normalise on input: language lower case, script title case, region upper case, `_` becomes `-` (`pt_br` → `pt-BR`, `zh-hans` → `zh-Hans`). Unique case-insensitively. Read-only after the language is added (renaming a code is 0.5) |
| `label` | Free text, 1–40 characters, project data, never translated by the UI. When empty, the built-in autonym for the code is used (table below), otherwise the upper-case code |
| `source_language` | A top-level key, not a per-entry flag, so the file cannot have two sources. It must be a code from `languages`; otherwise the first entry becomes the source on load |
| `editor.scenario_language` | The **active** language (existing key, kept for compatibility). Not in the list → source. View state: changing it **does not** mark the project unsaved (a change from 0.3.x); it is written on the next save. **Built-in demo (G-02):** `samples/demo_story.story.json` stores `"editor": { "scenario_language": "en" }`; loading the built-in demo (`load_sample_project`) selects the active UI language (`en`/`ru`) when present in `project.languages`, while ordinary user files opened via `open_project_file` keep their stored `editor.scenario_language` (or fall back to `source_language`). |

**Autonyms** for an empty label (`EvaLanguages.AUTONYMS`, data, not translated): `en` English · `ru` Русский · `de` Deutsch · `fr` Français · `es` Español · `es-419` Español (Latinoamérica) · `it` Italiano · `pt` Português · `pt-BR` Português (Brasil) · `pl` Polski · `uk` Українська · `tr` Türkçe · `ja` 日本語 · `ko` 한국어 · `zh-Hans` 简体中文 · `zh-Hant` 繁體中文.

**Translatable values** are maps `code → string`. They use new plural keys, so 0.3.x loaders, which read only the scalar keys, never meet a dictionary where they expect a string:

| Owner | New key (authoritative) | Legacy mirror (written in 0.4.x, read only if the new key is absent) |
|---|---|---|
| SPEECH node | `texts` | `text_ru`, `text_en` |
| CHOICE option | `choices[i].texts` | `choices[i].text_ru`, `choices[i].text_en` |
| Actor | `display_names` | `display_name` |
| Episode | `titles` | `title` |

**Map rules**
- A key that is absent and a key holding `""` both mean **missing**. The writer omits empty values and writes keys in project language order, which keeps diffs stable.
- Keys whose code is not in `languages` (from hand edits) are kept on load and written back unchanged. They are never shown and never validated.
- **Legacy mirror.** `text_ru` / `text_en` are written only when the exact codes `ru` / `en` are in the list (always both keys for SPEECH, as in 0.3.x). `display_name` and `title` carry the **source** value, or the first non-empty value if the source is empty. The mirror is derived on save; it is never edited separately.
- **Read precedence.** If the plural key exists (even as `{}`), it wins. Otherwise the legacy keys are converted (§15.18.2).

**Model API** (names are binding, because the tests use them):
- `class_name EvaLanguage` (`scripts/model/language_def.gd`): `code`, `label`; `static func normalize_code(raw) -> String`; `static func is_valid_code(code) -> bool`; `static func autonym(code) -> String`; `static func voice_locale(code) -> String` (below).
- `StoryProject`: `languages: Array[EvaLanguage]`, `source_language: String`, `editor_scenario_language` (kept). Helpers: `get_language_codes() -> PackedStringArray`, `has_language(code)`, `resolve(map: Dictionary, code: String) -> Dictionary` returning `{ "text": String, "fallback": bool }`, where the fallback is the source text, `fallback == true` only when the text for `code` is missing and the source text is not, and `text == ""` when both are empty.
- `NodeDef.texts: Dictionary[String, String]`; `choices[i]["texts"]`; `ActorDef.display_names`; `EpisodeDef.titles`. `NodeDef.get_text(lang)` / `get_choice_text(idx, lang)` / `is_*_fallback` keep their names but fall back to the **source**, not to "the other language". They get the source code as a parameter: `get_text(lang, source)`.
- `StoryProject.SCENARIO_LANGUAGES` and `editor_main.SCENARIO_LANGUAGE_ITEMS` / `VOICE_LOCALES` are removed.

**Voice locale.** `EvaLanguage.voice_locale(code)` returns:
- `code` unchanged if it has a region (`pt-BR`);
- otherwise the table value: `ru`→`ru-RU`, `en`→`en-US`, `de`→`de-DE`, `fr`→`fr-FR`, `es`→`es-ES`, `it`→`it-IT`, `pt`→`pt-PT`, `pl`→`pl-PL`, `uk`→`uk-UA`, `tr`→`tr-TR`, `ja`→`ja-JP`, `ko`→`ko-KR`;
- otherwise `code`.

For `ru` and `en` this gives the same values as 0.3.x.

#### 15.18.2 Migration of 0.3.x projects (no data loss)

**Trigger.** Migration runs when `languages` is absent or yields no valid entry. It does **not** depend on `schema_version`, because a 0.3.x editor that re-saves a 0.4 file keeps `schema_version: 2` but drops `languages`.

**Steps** (in memory, in `StoryProject.from_dict`):
1. `languages = [ru "Русский", en "English"]`.
2. Pick the source:
   - `ru`, unless the project has 0 non-empty RU texts (SPEECH + CHOICE) and at least 1 non-empty EN text; then `en`;
   - this follows the 0.3.x data: the validator required `text_ru`, and the runtime fell back to RU.
3. Put the source first in the list.
4. Convert the texts: each SPEECH gets `texts = {ru: text_ru, en: text_en}`, empty values dropped; each CHOICE option is converted the same way.
5. Convert the names: actors get `display_names = {source: display_name}` and episodes `titles = {source: title}`. A 0.3.x name has no language, so it goes to the source; there is no script detection. Nothing is lost: the value stays visible in the source and as the fallback everywhere.
6. `editor.scenario_language`: keep it if it is `ru` or `en`, otherwise use the source.

**What the user sees**
- Migration alone does **not** mark the project unsaved; the file on disk stays in the 0.3 format until the first save.
- Status bar on load: `Languages: RU (source), EN. The file is saved in the new format on the next save.`
- **Backup.** On the first save of a migrated project, the original bytes are first copied to `<file>.v1.bak`, next to the file. If that file already exists it is kept. Status: `Project upgraded to the multi-language format. The original file is kept as %s.` (`%s` = the backup file name).

**Round trip.** Load 0.3 → save 0.4 → load: every 0.3.x value is present, at the same codes.

**0.3.x editors** can open a 0.4 file and see RU/EN texts and source-language names through the mirror. If they save it, they drop every other language and the non-source names. 0.4.0 restores what it can on the next load: it re-migrates from the mirror. That loss is documented in the release notes ("Do not edit 0.4 projects with 0.3.x; a backup is kept").

**Undo/Redo.** Snapshots go through `to_dict` / `from_dict`, so the language list is part of content and is undone with it. The active language is view state and is kept across a restore, as now (`_restore_snapshot`).

**New projects** (`create_starter`):
- the source is the interface language at creation time, `en` or `ru`;
- the list is `[source, the other of en/ru]`;
- the starter texts and actor names are filled in both languages (`Narrator` / `Рассказчик`, `Hero` / `Герой`, `Episode 1` / `Эпизод 1`).

#### 15.18.3 Compatibility of imports, exports and MCP

**CSV import** (`csv_episode_importer.gd`)

| Rule | Detail |
|---|---|
| Reserved columns | `id`, `scene`, `speaker`, `emotion`, `condition`, `notes`, and the new optional `description` and `payload` (case-insensitive) |
| Language columns | Every other header that passes `EvaLanguage.is_valid_code` after normalisation. The legacy `ru,en` files work unchanged. Other headers are ignored, as now |
| Project languages | The language columns in file order; labels come from the autonyms |
| Source | The first language column with at least 1 non-empty cell in a SPEECH or CHOICE row. For legacy `ru,en` files that is `ru`, as in 0.3.x |
| Texts | Each language column fills `texts[code]` |
| Command rows (`speaker == command`) | The description comes from the `description` column, otherwise from `ru`, otherwise from the first language column. The payload comes from `payload`, otherwise from `en`, otherwise from the second language column, otherwise `{}`. The legacy rule stays bit-exact for `ru,en` files |
| Actor names | The built-in defaults (`Рассказчик`, …) go to `display_names.ru` if `ru` is a language, otherwise to the source |
| Indonesian | The bare code `id` collides with the reserved `id` column. Use `id-ID`; the import error text says so |

**Scenario export** (`scenario_exporter.gd`, the runtime contract for games)

| File | Rule |
|---|---|
| `l10n/strings.csv` | Header `key,<codes…>,notes`. **Column order:** if both `ru` and `en` exist, they come first in that order (the 0.3 runtime reads column 1 as RU and column 2 as EN by position), then the other codes in project order. Otherwise the codes go in project order with the source first |
| New rows | `actor.<actor_id>` holds the display names and `episode.<episode_id>` the titles, with an empty `notes`. A 0.3 runtime loads them as unused keys; nothing breaks |
| Generated runtime | `load_strings_csv` maps columns by **header name**, not by position. `_resolve_text`: active code → source code → the inline source text. `set_language(code)` accepts any code in the contract's `LANGUAGES`, otherwise the source. The contract gets `const LANGUAGES: PackedStringArray` and `const SOURCE_LANGUAGE: String` |
| Episode `.gd` | Node properties `text_ru` / `text_en` stay (filled when the language exists, otherwise `""`). New `text_source` holds the inline fallback. Option dictionaries get the same keys |
| `manifest.json` | Adds `"languages": [codes]` and `"source_language"`. Episode entries keep `title` (source) and add `titles` |

**Voice Job export** (`voice_job_exporter.gd`)
- The JSON contract is **unchanged** (no new keys), so Voice Asset Maker needs no change.
- `options.locale` = `EvaLanguage.voice_locale(active)`. The exporter receives the project language code as the new option `language` instead of guessing from `locale.begins_with("en")`.
- `text` = the active language, falling back to the source. `description` uses the episode title and actor name in the active language, falling back to the source.
- **Before export**, if any line uses the fallback, a generic Confirmation (§15.1, W 480) appears:
  - title `Export Voice Job`;
  - body `%d of %d lines have no %s text. They will be exported with the %s source text.`;
  - Ghost `Cancel` (initial focus), Primary `Export anyway`.
  - Recording a line in the wrong language costs real money, so the user must see this before the export.
- The status after export repeats the count.

**Voice Pack import.** Unchanged: clips are keyed by the manifest locale (`voice_clips["de-DE"]`), and lookup by the active code already matches the language prefix (`get_voice_clip_for_language`).

**MCP** (`mcp_router.gd`)
- `add_node` / `update_node` accept `texts: {code: string}` for SPEECH and `choices[i].texts`.
- The legacy `text_ru` / `text_en` are still accepted as aliases of `texts.ru` / `texts.en`. If the code is not in the project, the call fails with `Language '%s' is not in the project.`
- `upsert_actor` accepts `display_names`; `display_name` sets the source. `create_episode` accepts `titles`; `title` sets the source.
- `get_graph` returns `texts` plus the legacy keys for `ru` / `en`, marked deprecated in the schema description; removal is planned for 0.5. `get_project_summary` adds `languages` and `source_language`.
- Adding or removing languages over MCP is not in 0.4.0.

#### 15.18.4 Language menu (top bar, §15.3 control)

**Control.** It stays `ScenarioLanguageOption` (an `OptionButton`, variation `ToolbarSelect`, icon `scroll-text`, code label Mono caps 11, chevron). §15.3 applies unchanged. Only the popup items change; they are rebuilt on project load and on every Apply of the dialog.

| # | Item | Rule |
|---|---|---|
| 1…n | One per project language, in project order | Text `"%s — %s" % [CODE, label]`. A suffix follows: ` · source` (translated: `исходный`) for the source, and ` · %d missing` (`tr_n`; RU `без перевода: %d`) when that language has untranslated texts. No suffix at 0. `set_item_auto_translate_mode(DISABLED)` (the suffix is translated in code with `tr`). Metadata = code. The check icon (16) marks the active item; every item has the icon slot (§15.14 #15) |
| — | Separator | `add_separator()`: 1 px `BORDER_SUBTLE`, 4 above and 4 below |
| n+1 | `Manage languages…` | id `LANG_MENU_MANAGE = 1000`, metadata `""`. Choosing it calls `_sync_language_picker()` (re-selects the active item, label unchanged) and opens the dialog (§15.18.5) |

**Popup details**
- Items are 28 high.
- The popup is engine-sized to its longest item. A label longer than 32 characters is cut with `…` in the menu only.
- Max height 12 items (`max_size.y = 12 × 28 + 8`); the popup scrolls beyond that.
- One-language project: the menu has that item (` · source`), the separator and Manage languages….

**Missing counts** come from the validator cache (§15.18.8) and refresh when validation reruns (debounced, as now).

**Tooltip** (replaces the §15.3 tooltip text, same style):
```
Scenario language: %s (%s)
Canvas previews, simulator and Voice Job export.
Ctrl+L opens this menu · Alt+L switches to the source and back.
```
The first `%s` is the label and the second the code.

**Effect of a change.** As now (`_apply_scenario_language`): canvas previews, Inspector, simulator, Voice Job locale, the Episodes and Actors lists, and Issues (§15.18.8). The focused inspector field keeps focus (§15.18.10).

#### 15.18.5 Project languages dialog

**Name and chrome.** `ProjectLanguagesDialog` (`scripts/ui/project_languages_dialog.gd`), §15.1 chrome, W **640** fixed, height from content and capped. Title `Project languages`.

**Model.** The dialog edits a **working copy** of the list, the labels and the source. Nothing touches the project until **Apply**. Apply is one Undo step, `Change project languages`, and marks the project unsaved. Cancel, Esc and × discard the copy without asking.

```
DialogBody (pad 24)
├─ SourceLabel           Label "Source language"            12 TEXT_MUTED
├─ SourceLanguageOption  OptionButton (Select), W 240, h 32  items "CODE — label", 4 below the label
├─ SourceHint            Label 12, autowrap, 4 below          TEXT_MUTED (normal) / TEXT_WARN (warning, below)
├─ ListHeader            Label caps Mono 11 "LANGUAGES" + count, 24 above, 8 below
├─ LanguagesList         VBox inside PanelContainer: bg BG_BASE, border 1 BORDER_SUBTLE, radius 0
│  └─ LanguageRow_<code> HBox, h 40, sep 8, 1 px BORDER_SUBTLE between rows (not above the first)
│     ├─ DragHandle      InlineToolButton 28, icon grip-vertical 16 TEXT_MUTED, tooltip "Drag to reorder"
│     ├─ CodeChip        PanelContainer 72 × 24, bg BG_BASE, border 1 BORDER_SUBTLE; Label Mono 12 TEXT_PRIMARY, upper-case code
│     │                  tooltip "Language code (BCP 47). It cannot be changed after adding."
│     ├─ LabelEdit       LineEdit, expand, h 32, max_length 40, placeholder = autonym
│     ├─ SourceTagSlot   80 wide; the source row shows the tag "SOURCE" (§15.18.6 tag style, no icon)
│     ├─ MoveUpButton    InlineToolButton 28, arrow-up 16, tooltip "Move up (Alt+Up)", disabled on the first row
│     ├─ MoveDownButton  InlineToolButton 28, arrow-down 16, tooltip "Move down (Alt+Down)", disabled on the last row
│     └─ DeleteButton    InlineToolButton 28, trash-2 16 TEXT_ERROR, tooltip "Delete language"
│                        source row: disabled, icon ICON_DISABLED, tooltip
│                        "The source language cannot be deleted.\nChoose another source language first."
├─ AddLabel              Label "Add language" 12 TEXT_MUTED, 16 above
├─ AddRow                HBox sep 8, 4 below the label
│  ├─ AddLanguageCodeEdit   LineEdit W 120, Mono 12, placeholder "de, pt-BR"
│  ├─ AddLanguageLabelEdit  LineEdit expand, placeholder "Label"; once the code is valid, the placeholder shows its autonym
│  └─ AddLanguageButton     Secondary, icon plus 16, "Add"; disabled while the code field is empty
└─ AddLanguageError      HBox sep 4, 4 above (hidden when empty): circle-x 12 TEXT_ERROR + Label 12 TEXT_PRIMARY (§0.1 C2, G-01); the code field gets the error border
DialogFooter: FooterMeta Mono 12 TEXT_MUTED "%d of 16 languages" · Ghost "Cancel" · Primary "Apply" (disabled until the copy differs)
```

**Adding a language**
- Enter in either Add field, or the Add button, validates the code:
  1. Empty → nothing.
  2. Invalid → `Use a language code such as de, pt-BR or zh-Hans.`
  3. Duplicate → `%s is already in the project.` (`%s` = CODE).
  4. Already 16 → `A project can have up to 16 languages.`
  5. Bare `id` → `Use id-ID for Indonesian: "id" is reserved in CSV files.`
- On success:
  - the row is appended at the end;
  - both fields clear;
  - focus returns to the code field;
  - the new language starts with every text missing.

**Delete**
- `DeleteButton` opens a generic Confirmation (§15.1, W 480; mockup 13 C):
  - title `Delete language`;
  - heading (16 SemiBold) `Delete %s — %s?`;
  - body `tr_n("%d text in %s will be removed from the project when you apply the changes.", "%d texts …", n)`, where n counts the non-empty values of that code over all four owners;
  - hint 12 TEXT_MUTED `You can undo this with Ctrl+Z after applying.`;
  - footer: Ghost `Cancel` (**initial focus**; Enter activates the focused button, as in the launcher rollback), then the `DestructiveButton` `Delete language` with the trash-2 icon in the Primary slot.
- Confirming removes the row from the working copy. The data is removed on Apply: every map loses that key.
- If the active language was deleted, the active language becomes the source.

**Reorder**
- The ↑ and ↓ buttons. Alt+Up / Alt+Down when any control in a row has focus (focus follows the row).
- Drag by `DragHandle` (Control drag-and-drop): the dragged row gets a `SURFACE_SELECTED` preview with a 1 px `BORDER_STRONG` border, the original row drops to 35 % opacity, and a 2 px `ACCENT` insertion line shows the drop point (mockup 13 D).

**Source**
- `SourceLanguageOption` changes the source in the working copy, and the `SOURCE` tag moves to that row.
- If the chosen source has empty texts that are non-empty in the current source, `SourceHint` turns `TEXT_WARN`: `%s has %d empty texts. They become validation errors while %s is the source.` Otherwise it shows the normal hint: `Other languages fall back to the source text. An empty source text is an error; a missing translation is a warning.`
- Changing the source never moves or copies texts.

**Labels.** Edited in place. An empty label becomes the autonym on Apply.

**Keys and focus**
- Initial focus: `SourceLanguageOption`.
- Tab order: source → for each row (label, ↑, ↓, delete) → code → label → Add → Cancel → Apply → ×.
- Esc = Cancel; Enter in the Add fields = Add; Enter elsewhere = Apply when it is enabled.

**Opened from**
- the language menu (`Manage languages…`);
- the File menu item `Project languages…` (new, icon `languages`, after `Save as…` and before the Import submenu);
- the Issues summary row (§15.18.8) does **not** open it; that row switches language.

#### 15.18.6 Inspector and left-panel forms: one field and the translatable tag

**One field.** Every translatable value has exactly one editor, bound to the **active** language. Writing to it sets `map[active]`; clearing it erases that key. The RU/EN pairs, `TEXT_LANGUAGES` and the `PREVIEW` pill are removed.

| Where | Caption (12 TEXT_MUTED) | Editor | Node names |
|---|---|---|---|
| SPEECH | `Text` | TextEdit, min h 96 | `SpeechTextEdit`, `SpeechTextTag`, `SpeechTextCounter` |
| CHOICE option *i* | `Text` | TextEdit, min h 34 | `Option%dTextEdit`, `Option%dTextTag`, `Option%dTextCounter` |
| Actors form | `Display name` | LineEdit | `ActorNameEdit`, `ActorNameTag` |
| Episodes form | `Title` | LineEdit | `EpisodeTitleEdit`, `EpisodeTitleTag` |

**Caption row.** It is 16 high: caption, 8, tag, spacer, then the error icon + counter (counters unchanged, per language: 200 / 60). The editor follows 4 below. §15.9 ("every field has a visible label above it") still holds: the caption is the label and the tag sits next to it.

**Translatable tag** (`EvaTranslatableTag`, `scripts/ui/translatable_tag.gd`, a PanelContainer):

| Part | Normal | Missing |
|---|---|---|
| Box | h 16 (1 + 14 + 1), padding 0 / 4, radius 0, no fill (`draw_center = false`), border 1 `BORDER_SUBTLE` | border 1 `TEXT_WARN` |
| Icon | Lucide `languages` 12 (`ICON_SIZE_NODE_MARKER`), modulate `TEXT_MUTED` | `TEXT_WARN` |
| Gap | 4 | 4 |
| Text | `caps_font()` Mono 11, +1 spacing, `TEXT_MUTED`, the code: `EN` | `TEXT_WARN`, `DE · MISSING` (`"%s · %s" % [CODE, tr("MISSING")]`, RU `НЕТ ПЕРЕВОДА`) |
| `auto_translate_mode` | DISABLED (the code is data; `MISSING` goes through `tr` in code) | same |
| Tooltip | `Translatable · %s (%s)\nCtrl+L: change language` | `Missing %s (%s) translation.\nThe %s (%s) source text is shown as a placeholder and is used in previews, the simulator and exports.` |
| Contrast | `#99978E` on `SURFACE` 5.71:1, on `BG_BASE` 6.19:1 | `#E09B3E` on `SURFACE` 7.10:1, on `BG_BASE` 7.70:1 |

The tag appears on translatable fields **only**, and in every project, including one-language projects: it marks what will need translation. With the active language equal to the source, it shows the source code without a suffix.

**Missing state** (active ≠ source, `map[active]` empty, `map[source]` not empty):
- the editor is empty, and `placeholder_text` = the source text (placeholder colour `TEXT_FAINT`, 4.78:1 on `BG_DEEP`);
- the tag switches to Missing;
- the field border stays normal: a missing translation is not an input error;
- typing the first character switches the tag back to Normal in the same frame, and deleting every character brings Missing back.

If the source is empty too, there is no Missing state: the field is empty with its normal placeholder, and the source-language error (§15.18.8) covers it.

**Lists and selects.**
- The Episodes and Actors list rows, the Actor select in the SPEECH inspector, and the simulator speaker header show names in the active language.
- A missing name shows the source name. Lists use `set_item_custom_fg_color(TEXT_MUTED)`; selects and the simulator use the plain source value.
- Episode rows keep `%s — %s` (id — title) in tooltips.

**Technical fields** never get a tag (§15.18.9). The Option ID caption from §15.14 #11 stays.

#### 15.18.7 Canvas

**Previews** use the active language, falling back to the source with the existing fallback style (`_set_fallback_style`: italic, `TEXT_MUTED`). The fallback is now the source, not "the other language".

**Missing marker.**
- `MissingTranslationMarker` sits in the node title bar, right-aligned: a 16 × 16 box with the `languages` 12 icon in `TEXT_WARN`.
- If the LIVE or MCP chip is visible, the marker sits 4 to its left.
- It is visible when active ≠ source and the node has at least one missing translatable text: SPEECH text or any CHOICE option.
- Tooltip `tr_n("Missing %s (%s) translation: %d text", "… %d texts", n)`.
- It is a node-level summary, so per-port markers are not added.

**Minimap.** No marker (§15.2 built-in minimap).

#### 15.18.8 Validation and Issues

| Code | Severity | When | Message |
|---|---|---|---|
| `EMPTY_SPEECH_TEXT` (changed) | error | The **source** SPEECH text is empty (was: `text_ru`) | `SPEECH node '%s' has no %s text (source language).` |
| `EMPTY_CHOICE_TEXT` (changed) | error | A **source** option text is empty (was: `text_ru`) | `CHOICE node '%s', option #%d: no %s text (source language).` |
| `SPEECH_TOO_LONG` / `CHOICE_TOO_LONG` | warning | For **every** language, as now for RU and EN | `Line '%s' (%s) exceeds %d characters (%d).` |
| `MISSING_TRANSLATION` (new) | warning | Active ≠ source; per node, one issue counting its missing texts (SPEECH 0–1, CHOICE 0–n) | `Node '%s': %d text not translated to %s.` / `… %d of %d options not translated to %s.` (`tr_n`) |
| `MISSING_TRANSLATION` (new) | warning | Active ≠ source; per actor and per episode with a missing name | `Actor '%s' has no %s display name.` / `Episode '%s' has no %s title.` |
| `TRANSLATION_INCOMPLETE` (new) | warning | For each **non-active**, non-source language with at least 1 missing text; one summary issue | `%s: %d of %d texts not translated.` |

"Missing" means `map[code]` is empty and `map[source]` is not. That count, per language and over all four owners, also feeds the menu suffix (§15.18.4).

**Issues tab**
- Translation issues use the `languages` 16 icon in `TEXT_WARN` instead of `triangle-alert`, so the category reads at a glance. The other warnings keep `triangle-alert`.
- Clicking a node issue selects and frames the node (as now). Clicking an actor or episode issue opens its tab (Ctrl+2 / Ctrl+1) and selects the item. Clicking a `TRANSLATION_INCOMPLETE` row **switches the active language** to that code; its tooltip says `Switch to %s to see the missing texts`.
- The issue count, tab dot (§15.10) and status bar include these warnings.
- Export is never blocked by translation warnings.

**Why only the active language gets per-node issues.** A 480-line project with three target languages would otherwise list up to 1,440 rows. Per-node rows follow what the canvas shows; the other languages get one summary row each.

#### 15.18.9 Field registry: translatable or technical

**T** = translatable (a map per language, tag, one field per active language). **Tech** = technical (one value, no tag). **Note** = an authoring note (one value, no tag, not translated: the team's language, exported as context).

| Owner | Field (`*.story.json`) | Kind | Shown in | Why |
|---|---|---|---|---|
| Project | `project_name` | Tech | top bar, window title, Voice Job `project_id` | Editor metadata; never shown to players |
| Project | `languages[].code`, `source_language` | Tech | menu, dialog | Identifiers |
| Project | `languages[].label` | Tech (data) | menu, dialog | Already one name per language; not translated by the UI |
| Actor | `id` | Tech | lists, CSV `speaker` | Key |
| Actor | `display_names` (was `display_name`) | **T** | Actors form, SPEECH Actor select, canvas speaker, simulator, Voice Job description, `strings.csv` `actor.<id>` | Operator note 3; players see it in the dialogue box |
| Actor | `emotions[]` | Tech | Emotion select | Keys for portraits and voice direction |
| Actor | `color` | Tech | canvas | Visual |
| Variable | `id`, `var_type`, `default_value` | Tech | Variables form | Logic. String variables are not shown to players in 0.4.0 (no interpolation) |
| Command | `id`, `mock_outputs[].vars` | Tech | Commands form, simulator | Contract with game code |
| Command | `description` | Note | Commands form | For developers |
| Command | `mock_outputs[].label` | Note | simulator actions | Editor-only test data |
| Episode | `id` | Tech | lists, END `next_episode_id` | Key |
| Episode | `titles` (was `title`) | **T** | Episodes form and list, manifest, Voice Job description, `strings.csv` `episode.<id>` | Operator note 3; games show chapter titles |
| Node (all) | `id`, `node_type`, `pos_x`, `pos_y` | Tech | inspector, canvas | Keys and layout |
| START | (none) | — | — | — |
| SPEECH | `actor_id`, `emotion` | Tech | Actor and Emotion selects | References |
| SPEECH | `texts` (was `text_ru` / `text_en`) | **T** | inspector, canvas, simulator, exports | The line itself |
| SPEECH | `notes` | Note | inspector, Voice Job `direction`, `strings.csv` `notes` | Context for translators and voice actors; one shared note |
| SPEECH | `voice_clips{locale: path}` | Tech (localised asset) | inspector Voice rows | Already keyed by voice locale; no UI change |
| CHOICE option | `id` | Tech | `Option ID` | Key (`strings.csv` key suffix) |
| CHOICE option | `texts` (was `text_ru` / `text_en`) | **T** | inspector, canvas ports, simulator, exports | Players pick it |
| CHOICE option | `condition` | Tech | Placeholder `Show condition (optional)` in 0.4.0; external `Show condition` label (mockup 14C) deferred to 0.4.1 (G-03) | Expression |
| BRANCH | `branches[].condition` | Tech | inspector | Expression |
| BRANCH | `branches[].label` | Note | canvas port label, exported for debugging | Never shown to players by the runtime |
| SET_VAR | `var_id`, `op`, `value` | Tech | inspector | Logic |
| COMMAND | `command_id`, `payload_json`, `wait_for_result` | Tech | inspector | Contract with game code |
| END | `next_episode_id` | Tech | inspector | Reference |
| Editor | `editor.scenario_language` | Tech (view state) | language select | Active language |

**Defaults the editor generates.** A new CHOICE option is pre-filled `Вариант %d` / `Option %d` for `ru` / `en` when those codes exist; other languages start missing. A new episode's title goes to the source only.

#### 15.18.10 Shortcuts

| Keys | Action | Notes |
|---|---|---|
| `Ctrl+L` | Open the language menu | `_lang_opt.show_popup()`, focus on the active item. Handled next to Ctrl+1…5 in `editor_main.gd`, so it also works with a text field focused. Free: `Ctrl+Shift+L` is Auto layout; Godot's TextEdit and LineEdit have no default Ctrl+L |
| `Alt+L` | Switch between the source and the last non-source language used | In memory; defaults to the first non-source language in order. One-language project: status `The project has one language. Add languages in Project languages…` |
| `Alt+Up` / `Alt+Down` | Move the focused row | Project languages dialog only |

**After any language switch**
- The inspector is rebuilt.
- If a translatable field had focus, the field with the same node name gets focus again, with the caret at the end. A translator can type, press Alt+L to read the source, and press Alt+L again to go on.
- The switch never marks the project unsaved (§15.18.1).

**Shortcuts dialog (§15.8).** A new group `Languages` after `Panels` holds `Ctrl+L` `Scenario language menu` and `Alt+L` `Switch to the source language and back`. The Project languages dialog itself is not listed.

#### 15.18.11 Strings (EN → RU, `locale/ru.po`)

| msgid (EN) | RU |
|---|---|
| `Manage languages…` | `Управление языками…` |
| `Project languages…` (File menu) | `Языки проекта…` |
| `source` (menu suffix) | `исходный` |
| `%d missing` | `без перевода: %d` (one form; it is a count after a colon) |
| `Project languages` | `Языки проекта` |
| `Source language` | `Исходный язык` |
| `Other languages fall back to the source text. An empty source text is an error; a missing translation is a warning.` | `Если перевода нет, используется исходный текст. Пустой исходный текст — ошибка, отсутствующий перевод — предупреждение.` |
| `%s has %d empty texts. They become validation errors while %s is the source.` | `В %s пустых текстов: %d. Пока %s — исходный язык, это ошибки проверки.` |
| `LANGUAGES` (caps header) | `ЯЗЫКИ` |
| `SOURCE` (tag) | `ИСХОДНЫЙ` |
| `MISSING` (tag) | `НЕТ ПЕРЕВОДА` |
| `Add language` | `Добавить язык` |
| `Label` | `Название` |
| `Add` | `Добавить` |
| `Drag to reorder` | `Перетащите, чтобы изменить порядок` |
| `Move up (Alt+Up)` / `Move down (Alt+Down)` | `Выше (Alt+Up)` / `Ниже (Alt+Down)` |
| `Delete language` | `Удалить язык` |
| `The source language cannot be deleted.\nChoose another source language first.` | `Исходный язык нельзя удалить.\nСначала выберите другой исходный язык.` |
| `Language code (BCP 47). It cannot be changed after adding.` | `Код языка (BCP 47). После добавления его нельзя изменить.` |
| `Use a language code such as de, pt-BR or zh-Hans.` | `Введите код языка, например de, pt-BR или zh-Hans.` |
| `%s is already in the project.` | `%s уже есть в проекте.` |
| `A project can have up to %d languages.` | `В проекте может быть не больше %d языков.` |
| `Use id-ID for Indonesian: "id" is reserved in CSV files.` | `Для индонезийского используйте id-ID: «id» занят в CSV.` |
| `%d of %d languages` | `Языков: %d из %d` |
| `Delete %s — %s?` | `Удалить %s — %s?` |
| `%d text in %s will be removed from the project when you apply the changes.` (`tr_n`) | `%d текст на языке %s будет удалён из проекта, когда вы примените изменения.` / `%d текста …` / `%d текстов …` |
| `You can undo this with Ctrl+Z after applying.` | `После применения это можно отменить: Ctrl+Z.` |
| `Change project languages` (Undo label) | `Изменение языков проекта` |
| `Scenario language: %s (%s)\nCanvas previews, simulator and Voice Job export.\nCtrl+L opens this menu · Alt+L switches to the source and back.` | `Язык сценария: %s (%s)\nПревью на холсте, симулятор и экспорт Voice Job.\nCtrl+L — открыть меню · Alt+L — исходный язык и обратно.` |
| `Translatable · %s (%s)\nCtrl+L: change language` | `Переводимое поле · %s (%s)\nCtrl+L — сменить язык` |
| `Missing %s (%s) translation.\nThe %s (%s) source text is shown as a placeholder and is used in previews, the simulator and exports.` | `Нет перевода: %s (%s).\nИсходный текст (%s, %s) показан подсказкой и используется в превью, симуляторе и экспорте.` |
| `Missing %s (%s) translation: %d text` (`tr_n`) | `Нет перевода (%s, %s): %d текст` / `%d текста` / `%d текстов` |
| `Languages: %s. The file is saved in the new format on the next save.` | `Языки: %s. Файл будет сохранён в новом формате при следующем сохранении.` |
| `Project upgraded to the multi-language format. The original file is kept as %s.` | `Проект переведён в многоязычный формат. Исходный файл сохранён как %s.` |
| `The project has one language. Add languages in Project languages…` | `В проекте один язык. Добавьте языки в «Языки проекта…».` |
| `Export Voice Job` | `Экспорт Voice Job` |
| `%d of %d lines have no %s text. They will be exported with the %s source text.` | `В %d из %d реплик нет текста на %s. Они будут экспортированы с исходным текстом (%s).` |
| `Export anyway` | `Всё равно экспортировать` |
| `Switch to %s to see the missing texts` | `Переключитесь на %s, чтобы увидеть тексты без перевода` |
| `Scenario language menu` / `Switch to the source language and back` (Shortcuts) | `Меню языка сценария` / `Исходный язык и обратно` |
| Validation messages of §15.18.8 | Translate in the existing `graph_validator` msgid style; codes stay upper-case Latin |

**Removed msgids:** `Text · RU`, `Text · EN`, `PREVIEW`, `RU — Russian`, `EN — English`, and `Scenario language — canvas preview, simulator and Voice Job export`.

#### 15.18.12 Icons

- New Lucide icons (ISC, lucide-static 1.89.0): `grip-vertical`, `arrow-down`. Source SVGs are in `mockups-040/src-l10n/lucide/` with a `NOTICE.md`. Copy them to `assets/icons/` and add them to `assets/icons/NOTICE.md`.
- Reused: `languages` (now means "translatable"; §15.3 freed it from the select), `arrow-up`, `trash-2`, `plus`, `check`, `scroll-text`.

#### 15.18.13 Phasing

| Phase | Items |
|---|---|
| **0.4.0 (required)** | §15.18.1 model and API; §15.18.2 migration with backup; CSV import of N language columns; `strings.csv` / runtime / manifest compatibility; Voice Job language and confirmation; MCP `texts` with legacy aliases; §15.18.4 menu; §15.18.5 dialog with ↑/↓ reorder; §15.18.6 one field, tag and missing state; §15.18.7 marker; §15.18.8 validation; Ctrl+L, Alt+L |
| 0.4.0 if time, otherwise 0.4.1 | Drag reorder by the grip (↑/↓ and Alt+Up/Down already cover the function); external `Show condition` label above CHOICE option condition field (mockup 14C; 0.4.0 keeps placeholder `Show condition (optional)`, G-03) |
| 0.5 | Renaming a language code; language management over MCP; CSV **export** in the import format; per-language Voice Pack status in the inspector; removal of the legacy mirror keys and the MCP aliases |

**Estimate.** About 3–4 developer days on top of §15.1–§15.17. The model, migration and export work (§15.18.1–§15.18.3) is the critical path and should go first, with round-trip tests, before any UI.

**Decisions taken without escalation** (data-driven, reversible): order = array position; `source_language` as a top-level key; plural keys + legacy mirror; migration source chosen from the data; legacy names assigned to the source; notes and branch labels not translated; per-node issues for the active language only; Voice Job export confirmation; Ctrl+L / Alt+L.

#### 15.18.14 Tested by

Add to `tests/test_v040_ui_suite.gd` (UI) and `tests/test_unit_suite.gd` (model):

**Model, migration, compatibility**
1. `samples/demo_story.story.json` (0.3 format) loads with `languages` codes == `["ru", "en"]`, `source_language == "ru"`, and every SPEECH `texts.ru == text_ru` and `texts.en == text_en` of the raw JSON; actor `guest.display_names == {"ru": "Гость"}`.
2. A synthetic 0.3 project with all `text_ru` empty and some `text_en` → `source_language == "en"`, `languages[0].code == "en"`.
3. Round trip: load 0.3 → `to_dict` → `from_dict` → `to_dict` is identical; every 0.3 string is present at the same code.
4. Mirror: a project with `[ru, en, de]` writes `text_ru` / `text_en` for every SPEECH and `display_name` == the source value; a project with `[de, fr]` writes no `text_ru` / `text_en`.
5. A schema-2 file without `languages` (re-saved by 0.3.x) migrates again and keeps RU/EN.
6. The first save of a migrated file creates `<file>.v1.bak` byte-identical to the original; the second save does not overwrite it.
7. `EvaLanguage.normalize_code`: `pt_br` → `pt-BR`, `ZH-hans` → `zh-Hans`, `es-419` stays; `is_valid_code("german") == false`, `is_valid_code("id") == true` (reserved only for CSV).
8. CSV: the existing `samples/demo_story.csv` imports identically to 0.3.x (node count, texts, command description and payload); a CSV with `id,speaker,ru,en,de,notes` gives 3 languages, source `ru`.
9. `strings.csv` for `[de, ru, en]`: header `key,ru,en,de,notes`; the generated runtime loads it by header and `set_language("de")` resolves DE, falling back to RU.
10. Voice Job: active `de` with 2 of 10 lines missing → the confirmation appears; after confirming, `locale == "de-DE"`, the 2 missing lines carry the source text, and the JSON keys equal the 0.3 set.
11. MCP: `update_node` with `text_en` sets `texts.en`; with `texts: {de: "x"}` sets `texts.de`; with `text_ru` on a project without `ru` returns the error.

**UI**
12. `ScenarioLanguageOption` has project-count + 2 items (separator + Manage); item 0 text `RU — Русский · source` in an EN UI; choosing `Manage languages…` keeps `get_scenario_language()` unchanged and makes `ProjectLanguagesDialog.visible == true`.
13. A SPEECH node in the inspector has exactly one `TextEdit` named `SpeechTextEdit` and no nodes named `TextRUEdit`, `TextENEdit` or `PreviewPill`.
14. `SpeechTextTag` label text == `EN` with EN active; switching to a language with no text gives `DE · MISSING`, a `TEXT_WARN` border, and `SpeechTextEdit.placeholder_text` == the source text; typing one character gives `DE`.
15. `ActorNameTag` and `EpisodeTitleTag` exist; `ActorEmotionsEdit`, `EpisodeIdEdit`, `NotesEdit`, and every `Option ID` / condition field have no `EvaTranslatableTag` sibling.
16. Dialog: the source row's `DeleteButton.disabled == true`; adding `german` shows the error text and adds no row; adding `pt_br` adds row `LanguageRow_pt-BR`; deleting `en` and confirming, then Apply, removes `en` from every map, and one Ctrl+Z restores it.
17. `ProjectLanguagesDialog` passes the §15.1 checks (title bar 40, footer ≥ 56, close 28 × 28, W 640).
18. With DE active, a node with a missing DE text has a visible `MissingTranslationMarker`; with the source active it is hidden.
19. Issues with DE active contain `MISSING_TRANSLATION` rows for those nodes and one `TRANSLATION_INCOMPLETE` row for every other target language; clicking that row sets the active language.
20. Ctrl+L with `SpeechTextEdit` focused opens the popup; Alt+L switches source ↔ DE, `SpeechTextEdit` has focus again afterwards, and `_dirty` does not change.
21. Every existing test that references `TextRUEdit`, `TextENEdit`, `Text · RU` or `PREVIEW` is updated to the names above; none is deleted without a replacement.

#### 15.18.15 Operator note → rule

| Operator note (2026-12-11) | Rule |
|---|---|
| The project has a list of languages (code, description, order) | §15.18.1: `languages[]` with `code` (BCP 47) and `label`; order = array position; `source_language` |
| It opens from the menu of the "EN" select next to Settings | §15.18.4: the §15.3 select lists the project languages plus `Manage languages…` → §15.18.5 |
| One inspector field per translatable text, in the active language, instead of RU/EN pairs | §15.18.6 (one editor per value; pairs and `PREVIEW` removed); §15.18.10 (focus survives a switch) |
| Actor and episode display names are translatable | §15.18.1 `display_names` / `titles`; §15.18.6 forms with tags; §15.18.3 `strings.csv` rows |
| Translatable fields have a visual tag | §15.18.6 `EvaTranslatableTag` (normal and missing); §15.18.7 canvas marker |
| Review every translatable field except technical ones | §15.18.9 registry (T / Tech / Note for every field) |
| (implied) No data loss for existing projects | §15.18.2 migration, mirror, backup; §15.18.3 compatibility |

---

## 16. Contrast and CVD (Pass 3)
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

**Static pairs only.** Real pixels at UI scale 1.25 / 1.5 / 2.0 are an implementation check (§19).

---

## 17. Icons and licences

| Asset | Source | Licence | Where |
|---|---|---|---|
| Bolt Notch app icon (`eva-creator.svg`, `-small.svg`, `-16.svg`) | original Castbolt artwork, approved drawings | project licence (MIT) | `assets/icon/`, launcher PNGs |
| Castbolt mark | original | project licence (MIT) | `assets/icon/castbolt-mark.svg` (unchanged) |
| UI icons: `check`, `chevron-down`, `circle-x`, `copy`, `download`, `external-link`, `history`, `info`, `languages`, `play`, `plug`, `trash-2`, `refresh-cw`, `square-terminal`, `variable`, `network`, `circle-help`, `menu`, `square` | Lucide | ISC | already bundled in `assets/icons/` and `launcher/assets/icons/` with `NOTICE.md`. The launcher bundle lacks `info` and `external-link` (used by the notice); copy them from `assets/icons/` and keep `NOTICE.md` in sync |
| **Pass 3** UI icons: `lock` (read-only), `wifi-off` (launcher offline), `loader-circle` (MCP starting) **[approval]**; for Voice Asset Maker only: `mic`, `mic-off` | Lucide | ISC | copy the SVGs from lucide.dev into `assets/icons/` and update `NOTICE.md`. The paths used in the mockups are in `src/pass3.py` `EXTRA_ICONS` |
| **Pass 3** launcher bundle additions: `info`, `external-link`, `x`, `triangle-alert`, `wifi-off` | Lucide | ISC | already in `assets/icons/` (except `wifi-off`); copy them to `launcher/assets/icons/` and keep `NOTICE.md` in sync |
| Fonts: IBM Plex Sans (Regular, SemiBold), IBM Plex Mono Medium, Archivo Black | IBM, Omnibus-Type | SIL OFL 1.1 | `assets/fonts/` (unchanged) |

| **0.4.0** UI icons: `scroll-text` (scenario language), `mouse-pointer-click` (Inspector empty state), `crosshair` (Show on canvas), FileDialog `folder`, `file`, `arrow-up`, `chevron-left`, `eye`, `folder-plus` | Lucide 1.90.0 (lucide-static) | ISC | SVGs are in `src/assets/lucide-040/` with `NOTICE.md`; copy them to `assets/icons/` and add the names to `assets/icons/NOTICE.md` |

No generated art is used.

---

## 18. Strings (EN source → RU, `locale/ru.po`)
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

**0.4.0 strings (§15):** every new EN string in §15 is quoted with its RU translation next to it (§15.3, §15.4, §15.5, §15.7, §15.8, §15.12, §15.13, §15.14). Strings without an RU form in §15 are translated by godot-developer and checked by design-reviewer. The new ones without RU in the text:

| EN | RU |
|---|---|
| `Close (Esc)` | `Закрыть (Esc)` |
| `Minimap needs a canvas at least 480 × 320 px. Widen the window or narrow the side panels.` | `Для миникарты нужен холст не меньше 480 × 320 px. Расширьте окно или сузьте боковые панели.` |
| `Minimap (M)` / `Hide minimap (M)` | `Миникарта (M)` / `Скрыть миникарту (M)` |
| `Scenario language: %s\nCanvas previews, simulator and Voice Job export. The interface language is in Settings.` | `Язык сценария: %s\nПревью на холсте, симулятор и экспорт Voice Job. Язык интерфейса — в настройках.` |
| `Using %d%%: the window is too small for %d%%.` | `Сейчас %d%%: окно слишком маленькое для %d%%.` |
| `This episode is empty` | `Эпизод пуст` |
| `Add a Start node to begin the story, or open the demo project to look around.` | `Добавьте узел «Старт», чтобы начать историю, или откройте демо-проект.` |
| `Add Start node` / `Open demo project` | `Добавить «Старт»` / `Открыть демо-проект` |
| `Shift+A adds a node at the pointer` | `Shift+A добавляет узел под курсором` |
| `Nothing selected` | `Ничего не выбрано` |
| `Select a node on the canvas to edit it. Double-click a node to zoom to it.` | `Выберите узел на холсте, чтобы его изменить. Двойной клик приближает к узлу.` |
| `Not running` | `Не запущено` |
| `Run the scenario to read it line by line and watch variables change.` | `Запустите сценарий, чтобы пройти его по репликам и следить за переменными.` |
| `Run from start` | `Запустить с начала` |
| `Export scenario folder…` | `Экспорт папки scenario…` |
| `Zoom to selection` / `Toggle minimap` / `Zoom to node` | `Приблизить к выделенному` / `Миникарта вкл./выкл.` / `Приблизить к узлу` |
| `File`, `Edit`, `Canvas`, `Panels`, `Simulator`, `Touchpad` | `Файл`, `Правка`, `Холст`, `Панели`, `Симулятор`, `Тачпад` |
| `New episode` / `New actor` / `New variable` / `New command` | `Новый эпизод` / `Новый актёр` / `Новая переменная` / `Новая команда` |
| `Create` / `Apply` | `Создать` / `Применить` |
| `Delete episode` (etc.) | `Удалить эпизод` (и т. д.) |
| `%d issue` / `%d issues` | `%d проблема` / `%d проблемы` / `%d проблем` |
| `Issues (Ctrl+5) · %d errors, %d warnings` | `Проблемы (Ctrl+5) · ошибок: %d, предупреждений: %d` |
| `Show on canvas (Shift+2)` | `Показать на холсте (Shift+2)` |
| `Touchpad speed` / `Auto` | `Скорость тачпада` / `Авто` |
| `Two-finger scrolling on a touchpad. Mouse wheels are not affected.` | `Прокрутка двумя пальцами на тачпаде. На колесо мыши не влияет.` |
| `Option ID` | `ID варианта` |

**Voice Asset Maker (future product, EN):** `Record take`, `Stop recording`, `Recording`, `Microphone disconnected`, `The take was saved up to %s.`, `Retry`, `Choose input…`.

---

## 19. ACCEPTANCE checklist mapping (operator review, Pass 2 → Pass 3)

The four stages are system → mockups → implementation → acceptance. "Closed by mockup" means the system and the mockups answer the item. Every item still needs implementation screenshots before final acceptance (A9).

| # | Checklist item | Pass 3 status | Evidence | Still needed after implementation |
|---|---|---|---|---|
| 1 | WCAG and CVD separated; exceptions justified; hover / error / END re-checked | **Closed by mockup** | `contrast-report.txt`, §16, mockup 01 | Re-run the script if any colour use changes |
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

## 20. Change history

| Pass | Date | What changed |
|---|---|---|
| Pass 2 | 2026-12-10 | Composition and components. D01–D10, the Component Sheet, surface roles, ports, grid C, Settings, About, launcher. Mockups in `mockups/`. |
| Pass 3 | 2026-12-10 | Local polish after the operator review. Contrast P0 fixes: <ul><li>Primary hover inset;</li><li>error text ivory;</li><li>grabber faint;</li><li>border on raised;</li><li>text2_sel on selected;</li><li>launcher footer base.</li></ul> Also: controlled port graph and hit area at zoom, node state combinations, REC contract, inspector A/B, left panel, MCP states, About link, launcher scenario matrix, grid dot size, dense graph, Bolt Notch dock. Mockups in `mockups-pass3/`. Pass 2 sections keep their text with *superseded* markers; §0 is authoritative. |
| Addendum 0.4.0 | 2026-12-11 | §15 after the design-review audit (REJECT): dialog anatomy and size rule, compact minimap, scenario-language select, UI-scale cap with 1056 × 640 minimum logical window, empty states, Simulator, FileDialog, Shortcuts, left panel, tab strips and Issues dot, first view, navigation UX-1…4 (Wayland PanGesture ×32 root cause), port tooltip, 16 P2 rules, gaps 5–6. Old §15–§19 renumbered to §16–§20. Mockups in `mockups-040/`. |
| Addendum 0.4.0, §15.18 | 2026-12-11 | Project localisation after the operator's visual test: per-project language list (`languages`, `source_language`, `schema_version` 2) with migration, legacy mirror and backup; CSV, `strings.csv`, Voice Job and MCP compatibility; language menu and Project languages dialog; one inspector field per translatable text with the translatable tag and missing state; canvas marker; translation validation; field registry; Ctrl+L / Alt+L. Mockups 11–15 in `mockups-040/`. |
