# QA Pass #4: progress checkpoint (paused at operator request)

- **Build under test:** `main` @ `4ac227d` (UI Pass 3, steps 0–11), Eva Creator 0.4.0, Launcher 1.2.0, Godot 4.7.2.stable
- **Date:** 2026-12-10
- **Status:** PAUSED. This is not a final verdict. **Expected verdict so far: FAIL** because of P1 bug B-01 (the About dialog footer is off-screen).
- Paths below are relative to `docs/qa/qa-pass4-2026-12-10/`:
  - `shots/`: QA screenshots;
  - `dev-capture/`: re-runs of the developer's capture scripts;
  - `cmp/`: side-by-side images and zoomed crops;
  - `scripts/`: QA capture scripts. `.gdignore` keeps the folder out of the Godot import.

All screenshots listed here were opened and checked by eye. No empty frames were found in this pass. Some frames are wrong on purpose because they show bugs (B-01).

---

## 1. Gates (done)

| Gate | Result |
|---|---|
| `tests/test_unit_suite.gd` | PASS 92 |
| `tests/test_generated_scenario_runtime.gd` | PASS 201 |
| `tests/test_editor_scene_smoke.gd` | PASS 68 |
| `tests/test_v030_suite.gd` | PASS 124 |
| `tests/test_v040_ui_suite.gd` | PASS 164 |
| `tests/test_ui_pass3_suite.gd` | PASS 303 |
| **Editor total** | **952 = baseline** |
| `launcher/tests/test_launcher_logic.gd` | PASS 431 (= baseline) |
| `launcher/tests/test_launcher_scene_smoke.gd` | PASS 172 (= baseline) |
| Warnings / errors in test logs | Only expected negative-path ones: corrupted `state.json`, delete refusal, broken `settings.cfg`. |
| `gdscript-formatter --check` | 67/67 OK. QA scripts are formatted too. |
| `godot --headless --path . --quit` and `--path launcher --quit` | Clean |
| `contrast_check.py` | Unexpected WCAG failures: 0 |
| `tests/verify_exported_pck.sh` | 5/5 CSV PASS |
| `tools/make_release.sh 0.4.0` + `tests/verify_release_assets.sh 0.4.0` | All PASS: SHA256SUMS, archive, launcher suites from `.pck`, install + boot (pck / full) |
| Editor UI suites against `build/release/v0.4.0/eva-creator-v0.4.0.pck` | smoke 68, v040 164, pass3 303: PASS |
| B-01 inside the exported `.pck` | **Reproduces:** About 480×1390 |

Build artefacts in `build/` were removed after the checks (ignored by git).

## 2. Bugs found

### B-01 [P1] The About dialog stretches to 1390 px (EN) / 1588 px (RU). Close, Copy version info and the BrandAnchor footer are off-screen.
- **Repro:**
  1. Start the editor under X11 (any window size, for example 1600×900 by default or 1440×960).
  2. Open Help → About.
- **Expected:** a dialog of about 480×414 (`get_contents_minimum_size()` = 480×414) with the footer visible (mockup 13).
- **Actual:**
  - EN: `size=(480, 1390)`;
  - RU: `size=(582, 1588)`, which is also wider than `CONTENT_WIDTH` 480;
  - the second open keeps the same size;
  - only × / Esc close it;
  - Close has focus but cannot be seen.

  It also reproduces in the exported `.pck`.
- **Likely cause:** the same class as D-01 from 2026-12-09 and the launcher rollback dialog. An autowrap `desc` label (`about_dialog.gd:185`) is measured before layout, the Window grows to that minimum height and never shrinks. `popup_centered()` without a size keeps that height.
- **Why the tests miss it:** they run headless, where the measurement is different.
- **Evidence:**
  - `shots/about_1440x960_en.png`, `shots/about_1440x960_ru.png`;
  - `shots/about_min_probe_1600x900_en.png`;
  - `shots/about_probe_*_frame7.png`;
  - `cmp/about_en_vs_mock13.png`;
  - script: `scripts/qa_about_min.gd`, group `aboutprobe` in `qa_editor_capture.gd`.
- **Knock-on effect:** Tab traversal in About does not find a focus ring on Close and Copy, because they are off-screen.

### B-02 [P2] Toggle and checkbox textures are not rebuilt for the UI scale. They are blurry at 1.25 / 1.5 / 2.0.
- **Expected:** spec §14 step 4 says the CheckButton icon is 36×20 × scale, and Final QA says "toggle textures stay sharp".
- **Actual:**
  - `editor_main.gd:114` calls `EvaEditorTheme.build_theme()` only with 1.0;
  - `_apply_ui_scale()` changes only `content_scale_factor`;
  - the icon stays 36×20 and is stretched with filtering at any scale;
  - the launcher has the same problem (`launcher_main.gd:110`; the developer already noted it).
- **Repro:** Settings → Interface scale 150% → look at any toggle.
- **Evidence:**
  - `cmp/toggle_sharpness_s100_125_150_200_x4.png`;
  - `shots/scale*_toggle_zoom4x.png`;
  - log: `qa4: scale 1.50 toggle icon texture=(36.0, 20.0)`.

### B-03 [P2] Grid at UI scale 1.25: dot size and aspect change while panning, so the grid shimmers.
- **Expected:** 3×3 device px on every frame.
- **Actual:**
  - pan0: 2×2;
  - pan1 and pan2: 3×2;
  - pan4: 2×2 again.

  At 1.5 the dots are a stable 3×3. At 1× and 2× they are 2×2 and 4×4, which is correct.
- **Repro:** `qa_editor_capture.gd --only=grid`, which pans by fractional offsets of 7.3 / 3.7.
- **Evidence:**
  - `cmp/grid_s125_pan0_1_2_x6.png`;
  - `cmp/grid_s150_pan0_1_x6.png`;
  - `shots/grid_s125_*`, `shots/grid_s150_*`.

### B-04 [P2] The editor overflows the window at 1280×800 physical with UI scale 1.5 (logical 853×533).
- **Actual:**
  - the right panel, the top bar ("Справк…") and the status bar are cut off;
  - at 1.25 (1024×640) the canvas toolbar goes under the Inspector.
- **Notes:** this was probably already the case before Pass 3, so it is an edge case. The Settings dialog in the same mode is correct: it scrolls, the footer stays pinned and the grabber is visible.
- **Evidence:** `shots/device1280x800_s150_ru_editor.png`, `shots/device1280x800_s125_ru_editor.png`.

### B-05 [P2] A long node ID next to the LIVE+MCP tags is cut without an ellipsis on 5 of 7 types.
- **Where:** SPEECH, CHOICE, BRANCH, SET_VAR and COMMAND show "sel_li" with no "…". START and END show "sel_li…".
- **Notes:** the tags are never cut, which is correct.
- **Evidence:** `cmp/nodes_selected_and_all_states_x2.png`, `shots/nodes_7types_x_states_canvas.png`.

### B-06 [P2 perf, needs confirmation on a GPU] Grid redraw cost on a large canvas.
- **Setup:** a 1938×1528 canvas with a 50-node graph, under llvmpipe.
- **Results:**

  | Zoom | Avg frame while panning | Dots |
  |---|---|---|
  | 60 % | 48 ms | 20 298 minor dots |
  | 55 % (minor dots hidden) | 25 ms | — |
  | 100 % | 30 ms | — |

- **CPU cost:** `grid_dot_points()` takes 4.3 ms per redraw at 60 %. It runs on every `scroll_offset_changed`.
- **Proposed fix:** cache the dot array, or draw the dots with a tiled texture or shader.
- **Source:** the `perf` group log.

### Process / hygiene (P3)
- `tests/qa/capture_port_states.gd.uid` was not committed. Godot creates it on the first run; I deleted my generated copy.
- Running `contrast_check.py` leaves `docs/design/.../src/__pycache__/` behind, and it is not in `.gitignore`. I deleted it.

### Not defects (by agreement / deferred to 0.5)
- Inspector (variant B is waiting for the scenario writer).
- `critical` launcher tier, LOD below 50 %, tab shortcuts and the port tooltip.
- "App menu shortcut" is hidden by `shortcuts_supported()` in the capture.
- The rollback dialog buttons are centred in the OS order. Mockup 14h shows them on the right, but the spec decision overrides it.

## 3. ACCEPTANCE (12 items): current status

| # | Item | Status | Evidence |
|---|---|---|---|
| 1 | §13.2 in the plan; critical/LOD deferred | PASS (docs) | spec §14 "Scope boundaries" |
| 2 | Real borders, hover/focus, contextual border, contrast; reproducible | PARTIAL | `contrast_check` 0 failures; focus ring TRBL on all 10 Settings controls (EN 1×, RU 1.5): `shots/focus_*`, `cmp/focus_ring_samples.png`. About fails because of B-01. |
| 3 | Rollback: safe focus, message, network error without an unconfirmed version | PASS | See the rollback detail below the table. |
| 4 | 7 types × selected/LIVE/MCP, long IDs, ports, multiple input, drag cancel | PASS with B-05 | See the node and port detail below the table. |
| 5 | Hotzone 40–200 %, synthetic events | PASS via tests (`test_ui_pass3_suite`); visually only through hover/drag at 100 % | Real mouse in a dock **not checked** |
| 6 | EN/RU 1440×960 and 1280×800; UI scale 1–2; Settings scroll/focus | PARTIAL: B-02, B-04 | `shots/editor_*`, `shots/scale*`, `shots/device1280x800_*`, `shots/settings_*`; compared with mockups 08–12 (`cmp/editor_*_vs_mock*.png`) |
| 7 | Launcher: all scenarios, cancel/error/offline/rollback, installation kept | PASS | `dev-capture/launcher_*.png`, `cmp/launcher_*.png` (side by side with 14a–14i); `verify_release_assets` install+boot PASS |
| 8 | Grid 1×/2×, fractional scale, pan; dense graph 80/40; CVD/gray | PARTIAL: B-03; **CVD/gray not checked** | `dev-capture` 1×/2× run (2×2 / 4×4 OK, grabber 4/8 px); `shots/grid_s125/150_*`; `shots/dense_graph_40nodes_zoom080/040_1440x900.png` |
| 9 | Real dock/titlebar 16/24/32/48, light/dark; licences | **NOT CHECKED** | — |
| 10 | Tests green; screenshots attached | PASS (gates §1) | §1 |
| 11 | REC contract for Voice Asset Maker | N/A to code (mockup 06, product not built) | — |
| 12 | Brand book only with the agreement of both operators | N/A for QA (process) | — |

**Item 3 detail (rollback):**
- Focus is on Cancel at open.
- Enter at open does not roll back (v0.4.0 → v0.4.0).
- Esc through the root closes the dialog.
- The dialog is 480×179 from frame 0 onwards. **No 400 px frame was caught** in 6 frames.
- The wording is neutral.
- 14e does not show a version under WHAT'S NEW.
- Evidence: `shots/launcher_rollback_frame0..5.png`, `dev-capture/launcher_14h_rollback_confirm.png`, `cmp/launcher_14e_network_error.png`.

**Item 4 detail (nodes and ports):**
- Border priority is LIVE > MCP > selected.
- The selection bar is `#709B91` under a `#34342F` header.
- Ports:
  - free = outline;
  - connected = solid;
  - hover = ivory ring;
  - invalid = ×;
  - a drop on an invalid port does nothing.
- Drag cancel works and connections stay at 7.
- END with 2 inputs stays connected.
- Evidence:
  - `shots/nodes_7types_x_states_canvas.png`;
  - `shots/ports_all_types_zoom050/100/200.png`;
  - `shots/ports_hover_*`, `shots/ports_drag_*`;
  - `cmp/ports_invalid_valid_afterdrop_zoom200.png`.

## 4. §14 Final QA: status

| Item | Status |
|---|---|
| 1440×960 EN/RU, 1280×800 EN (also RU) | Done: `shots/editor_*`, `cmp/editor_*_vs_mock0{8,9,10}.png` |
| Settings | Done. The MCP Off/Starting/Running/Error states and a real busy port are in `cmp/settings_mcp_states_en.png`; on error, focus moves to the Port field. |
| About | FAIL (B-01) |
| Launcher 960×640 | Done |
| 7 types × states | Done |
| Ports 50/100/200, drag, hover, incompatible | Done |
| `contrast_check` | Done, 0 failures |
| UI scale 1.0/1.25/1.5/2.0 | Done; textures are blurry (B-02) |
| Keyboard focus | Settings: done. About: blocked by B-01. |
| Hover icon when the UI scale changes under the cursor | Done, the hover state holds: `cmp/togglescale_hover_s100_150_200_100_x2.png` |
| Dense graph 80/40 | Done. **My fixture is not identical to mockup 16** (chain layout, not 42 nodes / 7 columns). |
| Icons 16/24/32/48 light/dark + real dock 1×/2× | **Not done** |
| CVD / grayscale for the dense graph | **Not done** |
| Comparison with the 0.4.0 originals | **Not done.** I did not find where the 0.4.0 originals are kept; the candidate is the screenshots from QA Pass #3 of 2026-12-09. |

## 5. What is left (in order)

1. **(continue here)** Icons:
   - make a 4-up at 16/24/32/48 from `launcher/assets/icons/eva-creator-{16,24,32,48}.png` on light (#F3EFE6) and dark (#11110F) backgrounds with `magick`, and compare with `mockups-pass3/19_icon_dock_1x_2x.png`;
   - check the SHA and `assets/LICENSES.md`;
   - a real dock or title bar cannot be checked under Xvfb without a window manager, so mark it "not automatically verifiable" or ask for a manual check on the operator's desktop.
2. CVD/grayscale for the dense graph: `magick dense_graph_*.png -colorspace Gray` (and CVD simulation matrices through `-color-matrix`). Compare with mockups 17–18.
3. Find the 0.4.0 originals for the "before/after" comparison, or record that they are missing.
4. Optional: rebuild the dense fixture as close as possible to mockup 16 (42 nodes, 7 columns, selected BRANCH, LIVE SPEECH, MCP SPEECH).
5. Write `REPORT.md`: verdict, the 12-item table, bugs B-01…B-06, and 5–10 screenshots for the operator. Recommended screenshots:
   - `shots/about_1440x960_en.png`;
   - `cmp/toggle_sharpness_s100_125_150_200_x4.png`;
   - `cmp/grid_s125_pan0_1_2_x6.png`;
   - `shots/device1280x800_s150_ru_settings_bottom.png`;
   - `shots/nodes_7types_x_states_canvas.png`;
   - `cmp/ports_invalid_valid_afterdrop_zoom200.png`;
   - `cmp/launcher_14e_network_error.png`;
   - `dev-capture/launcher_14h_rollback_confirm.png`;
   - `shots/dense_graph_40nodes_zoom080_1440x900.png`.
6. Record the recurring bug class in the QA knowledge base: "a Window/Dialog with autowrap content grows to the pre-layout height and never shrinks; headless tests do not catch it". This is the third case after D-01 and rollback.

## 6. Commands and setup

```bash
# Xvfb (no xvfb-run on this machine)
Xvfb :97 -screen 0 3200x2200x24 -nolisten tcp &
export DISPLAY=:97
cd eva-creator
Q=$PWD/docs/qa/qa-pass4-2026-12-10

# Developer capture scripts
godot --display-driver x11 --rendering-driver opengl3 --path . --script res://tests/qa/capture_grid_screens.gd -- --out=$Q/dev-capture
godot --display-driver x11 --rendering-driver opengl3 --path . --script res://tests/qa/capture_port_states.gd -- --out=$Q/dev-capture
godot --display-driver x11 --rendering-driver opengl3 --path launcher --script res://tests/qa/capture_launcher_screens.gd -- --out=$Q/dev-capture

# QA scripts (groups: editor, scales, settings, about, focus, nodes, ports, dense, grid, perf, togglescale, device, aboutprobe)
godot --display-driver x11 --rendering-driver opengl3 --path . --script $Q/scripts/qa_editor_capture.gd -- --out=$Q/shots --only=about,aboutprobe
godot --display-driver x11 --rendering-driver opengl3 --path launcher --script $Q/scripts/qa_launcher_extra.gd -- --out=$Q/shots
godot --display-driver x11 --rendering-driver opengl3 --path . --script $Q/scripts/qa_about_min.gd   # writes into the scratchpad path inside the script; change it if needed

# Gates
for t in test_unit_suite test_generated_scenario_runtime test_editor_scene_smoke test_v030_suite test_v040_ui_suite test_ui_pass3_suite; do godot --headless --path . --script res://tests/$t.gd 2>&1 | tail -1; done
for t in test_launcher_logic test_launcher_scene_smoke; do godot --headless --path launcher --script res://tests/$t.gd 2>&1 | tail -1; done
gdscript-formatter --check $(find . -name "*.gd" -not -path "*/.godot/*")
python3 docs/design/2026-12-10-ui-pass2/src/contrast_check.py | tail -1   # then: rm -rf docs/design/2026-12-10-ui-pass2/src/__pycache__
bash tests/verify_exported_pck.sh && bash tools/make_release.sh 0.4.0 && bash tests/verify_release_assets.sh 0.4.0   # then: rm -rf build/release build/linux
```

**Project limitation:** in a QA script, `Array` elements cannot be passed straight into typed arguments, because `unsafe_call_argument=2`. Assign them to typed locals first.
