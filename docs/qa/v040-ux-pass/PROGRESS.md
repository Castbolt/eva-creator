# 0.4.0 UX pass — progress

Source of truth: `docs/design/2026-12-10-ui-pass2/spec.md` §15 (Addendum 0.4.0) and `mockups-040/`.
Defects: `docs/design-review/2026-12-11-v040-audit/REPORT.md`. Base: `main` @ `10de5b9`.

How to continue: take the first row whose status is not `done` / `deviation`, implement it, commit,
fill in the commit hash and status here. Tests: see "Test runs" below.

| Item | Rule | Commit | Status |
|---|---|---|---|
| Lucide 0.4.0 icons → `assets/icons/` (NOTICE kept) | §15, §17 | 8a31223 | done |
| P0-01, P2-14, P2-16: shared `EvaDialogChrome` (Settings, About, Shortcuts, 6 FileDialogs + their sub-dialogs, launcher rollback) | §15.1 | 858459f | done |
| P1-02 Settings height = laid-out content (FIT_CONTENT 640, no pre-layout sizing) | §15.1 size rule | 858459f | done |
| P2-4 Settings footer path Mono 12 muted, `~`, middle ellipsis | §15.14 #4 | 858459f | done |
| P0-02 auto layout keeps node scale = zoom (no `scale = ONE` in `cancel_position_animations`) | §15.11 note | 40104e8 | done |
| P0-03, P1-12, P2-5: minimap 160–240 px by canvas width, disabled below 480 × 320 with the reason, flat `GraphEditMinimap` theme, opacity 1.0, M shortcut, Settings row removed | §15.2 | 7a327c7 | done |
| P1-13 scenario language select: `scroll-text`, code in Mono caps 11, autonym items, new tooltip | §15.3 | eb60ce2 | done (simulator chip: see Simulator row) |
| B-04 / gap 8: `MIN_LOGICAL_SIZE` 1056 × 640 window minimum, UI-scale cap in 5 % steps (resize debounced 1 frame), Settings hint in `TEXT_WARN` 12 | §15.4 | e602a00 | done |
| P1-08, P2-7: `EvaEmptyState` for canvas (Add Start node at the centre / Open demo / Shift+A hint), Inspector and idle Simulator; canvas scrollbars hidden on an empty or fitting graph; New project = one empty episode | §15.5 | 981d25b | done |
| P1-09: neutral simulator cards (BG_BASE, 1 px subtle border, 8/12, gap 8), one 2 px current bar, caps Mono system tags, SET cards, Line row 24 + toolbar 40, no `[EN]` chip, 2-column Mono variables with muted `(empty)`, section headers with a rule, auto-scroll last card + 8 | §15.6 | a5d8f68 | done |
| P1-07: FileDialog features (no favorites / recent / layout / sort / delete, list mode, hidden toggle, folder creation only for Save / exports), Lucide 16 icons in `ICON_NORMAL`, nav buttons 28, path Mono 12, field labels 12 muted, list `BG_DEEP` + `BORDER_STRONG`, rows 28, selected bar, filter in the footer (200), 39 RU msgids, translated filter names | §15.7 | d5d40d9 | done |
| P1-11: Shortcuts 640 wide, six groups (caps Mono headers), rows 28 with 1 px rules, key chips (BG_BASE, subtle border, Mono 12) with muted joiners, new rows Shift+2 / Double-click / M, one row per panel; tab tooltips `Episodes (Ctrl+1)` … and `Issues (Ctrl+5) · %d errors, %d warnings` | §15.8, §15.10 tooltip | 14bf490 | done |
| P1-04, P1-05, P2-8, P2-9, gap 5: left lists (pitch 28, inset 4, content 8, selected fill + 2 px accent bar, no guides, episode index `01` Mono 12 + title), header 36 (caps title, Mono count, `+` → `New …`), form band only on selection / create (BG_BASE + 1 px BG_DEEP seam, labels above fields, Apply 88 / Create + Cancel, 32 × 32 icon DestructiveButton, Esc cancels), Issues rows wrap to 2 lines (28 / 48) with Mono ids and full tooltip, `tr_n` header count, `= value` only when set | §15.9, §15.14 #8–9, §15.15 | 3bc8503 | done |
| P1-01, P1-06: both tab strips 40 (39 fill + 1 px BG_DEEP seam at y 83 on both sides at 1440 × 960, probed on Xvfb), icon tabs 11 / 11, text tab margins from the font height; numeric Issues badge replaced by a 6 × 6 dot (TEXT_ERROR / TEXT_WARN, 8 × 8 SURFACE_RAISED outline, tab x 30 / y 8, hidden at 0) | §15.10 | dec6420 | done |
| P1-10: first view on project / episode open — `EvaFirstView`: target = START … first convergence after the first CHOICE / BRANCH (amendment 2026-12-12); fits at ≥ 0.75 → centred in S (zoom ≤ 1.0); else START at S.left + 32 and the largest zoom ≥ 0.75 that shows whole cards only, vertically centred (top-aligned if taller); S excludes the toolbar band. Demo: 1440 × 960 → 0.83 (START, s1_open_01, s1_reply), 1920 × 1080 → 0.78 (+ 3 reply rows), 1280 × 800 → 1.0 (2 cards). Shots `shots/first_*.png` | §15.11 | (next) | deviation |

## Deviations

| Item | Spec | Implemented | Why |
|---|---|---|---|
| §15.1 footer buttons | Hide the built-in OK / Cancel and add our own footer buttons that emit `confirmed` / `canceled` (re-parent only for FileDialog) | The built-in OK / Cancel / custom buttons are re-parented into `FooterRow` for every dialog | One code path; signals, `get_ok_button()` callers, FileDialog enable logic and the existing tests keep working. The result is the same tree, styles and order. |
| §15.1 Settings footer | Mockup 01-D shows only the path and Close | `Open folder` link kept next to the path | The string and the action exist (spec §15.18 table lists `Open folder` as reused); removing a working action is out of scope |
| About RU footer | Mockup 01-B: brand line `by Castbolt` | `BrandAnchor` (mark + wordmark + tagline) kept in `FooterMeta`; RU `Copy version info` shortened to `Копировать версию` (as in mockup 01-B) so the wordmark is never clipped | Brand identity tests and spec §12 keep the anchor; the mockup text is used for the RU label |
| Launcher rollback body | Content height | Body is a `ScrollContainer` (padding 24 inside) | At the launcher minimum window (520 × 240) the 40 + 56 chrome leaves too little room; a capped body scrolls (§15.1) |
| Headless FileDialog size | 800 × 560 | Headless DisplayServer reports a tiny usable screen, so `Window.popup()` shrinks the FileDialog to content in tests | On X11 (Xvfb capture) it opens at 800 × 560; tests check the rule on the laid-out frame |
| `minimap_changed` signal | "stays for internal use" | Removed with the Settings row | Nothing emitted it any more; an unused signal is dead code (project standard). Persistence still goes through `EvaGraphEdit.minimap_toggled` → `canvas/minimap` |
| Minimap resizer | Not offered | Transparent 1 × 1 icon, colour `#0000`; the engine still accepts a corner drag | `GraphEditMinimap` has no API to turn the resizer off; the next canvas resize restores the computed size |
| §15.5 empty-state buttons | Not stated | `FOCUS_NONE` like every editor panel button | Editor rule M-07 (keyboard stays on the canvas); dialogs keep full focus |
| §15.5 idle Simulator | Only the section headers are hidden | Toolbar, Line row, transcript and Variables are hidden too, as in mockup 05 | The mockup shows only the empty state; `Run from start` replaces Restart while idle |
| New project content | Mockup 04: Episode 1 with 0 nodes | `StoryProject.create_blank`: starter actors + one empty episode named in the UI language; `create_starter` (3 nodes) is kept for tests and fixtures | Needed for the §15.5 test "New project shows CanvasEmptyState" |
| §15.6 section headers | `SectionHeader` variation | SemiBold 16 `TEXT_PRIMARY` + 1 px rule, 16 above / 8 below | The `SectionHeader` variation is caps Mono 11 (left panel); mockup 05 shows `Actions` / `Variables` as SemiBold 16 |
| §15.6 status line | Not specified | The old status label is replaced by the Line row; start errors and empty choices become `WARNING` cards | No second status line in mockup 05 |
| §15.6 toolbar | Mockup 05: play / back / forward / restart | Restart / back / next / auto-voice kept | No new run actions in §15.6; the auto-voice toggle is an existing feature |
| §15.7 file sizes | Mockup 06 shows a size column (`24 KB`) | No size column | Godot 4.7 `FileDialog` list mode has no size column or API for one |
| §15.7 filter label | `Story Project JSON` | `Проект сценария (JSON) (*.story.json)`, ellipsised at 200 px with the full text in the tooltip | Godot appends the pattern to the filter name; there is no option to hide it |
| §15.7 path history menu | Not in mockup 06 | The engine path drop-down next to the path field is hidden | Mockup shows only the path field |
| §15.7 pixel probe | Folder icon pixel `#C7C4B9` ±2 | Headless test checks the theme colour and 16 px icon size; the pixel is checked on the Xvfb frames (`shots/`) | Headless rendering has no pixels |
| §15.8 rows | `GridContainer` with 2 columns | One `HBoxContainer` per row (keys 232, gap 24) with a 1 px rule node under it | A grid cannot draw a rule under one row; the measures are the same |
| §15.8 zoom row | `Ctrl+= / Ctrl+- / Ctrl+0` in one row | Three rows (Zoom in / Zoom out / Reset zoom) | The chip row is wider than the 232 keys column and pushed the action column |
| §15.9 Episodes selection | "No selection" state hides the form | The active episode is always the selected row after load / refresh, so the Episodes form is visible on open; clicking empty list space deselects and hides it | The list doubles as the active-episode switcher; an unhighlighted active episode would hide which graph is on the canvas |
| §15.9 Issues rows | Wrap to 2 lines | Text past 2 lines is clipped (no ellipsis); the full message is the tooltip | `RichTextLabel` (needed for inline Mono ids) has no max-lines ellipsis; ids are the `'…'`-quoted parts of the message, shown without the quotes |
| §15.9 Issues summary | Count in the header only | The muted `Run Validate (F7)…` / green `No issues found.` line stays under the header when there are no rows | Without it the not-yet-validated and the clean states look the same |
| §15.9 Actors / Variables rows | Not specified | `id (display name)` and `id : type [= value]`, no index | The index rule names only episodes |
| §15.10 older tests | — | `test_ui_pass3_suite` step5 (badge label ≥ 11 px) and v040 AC 25 (badge text) now check the dot | The numeric badge no longer exists; the count is in the header, tooltip and status bar |
| §15.11 amendment (convergence in the first frame) | 1440 × 960 and 1920 × 1080 show the 3-row branch and its convergence `s1_open_03`, zoom ≥ 0.75 | Zoom floor 0.75 and whole cards win; the convergence is framed only when it fits | The demo spans 1928 graph px from START to `s1_open_03` (columns 340 apart, cards 228). Fitting it needs zoom 0.37 at 1440 (canvas 818) and 0.62 at 1920 (canvas 1298). At 0.75, 1920 shows START … the three reply rows; 1440 shows START … CHOICE (the 4th column would be cut). Showing the 3 rows at 1440 at 0.75 needs a column pitch ≤ 259 px in the demo / auto layout (content decision for Core) |
| §15.11 long-chain z1 rule | `zoom = z1 if z1 >= 0.8 else 1.0` | One rule for every graph: the largest zoom ≥ 0.75 that ends on a whole card | Superseded by the 0.75 floor in the amendment; for the old demo it gives the same 0.83 at 1440 |
