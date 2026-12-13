# eva-creator v0.4.0 — Project Localisation (§15.18) Progress

Branch: `wip/l10n-block1` (based on `main` @ `c628aa5`)
Spec: `docs/design/2026-12-10-ui-pass2/spec.md` §15.18
Status: **Block 1 & Block 2 COMPLETE (all 8 suites green, 1,922 checks OK, 0 failures)**

## Block 1 — Data Model, Migration, Import/Export/Voice Job/MCP, Validator Logic

| # | Scope | Status | Commit(s) | Notes |
|---|---|---|---|---|
| 1 | §15.18.1 Model (`EvaLanguage`, `StoryProject`, `NodeDef`, `ActorDef`, `EpisodeDef`, schema v2, legacy mirrors, read precedence, unknown keys, removal of `SCENARIO_LANGUAGES`/`SCENARIO_LANGUAGE_ITEMS`/`VOICE_LOCALES`) | Done | `ea006d4`, `940bd12`, `da0b69c` | Full model API & helpers (`normalize_code`, `is_valid_code`, `autonym`, `voice_locale`, `AUTONYMS`, `resolve`, `count_missing_translations`, `count_texts_in_language`, `count_empty_line_texts`, `apply_languages`). |
| 2 | §15.18.2 Migration 0.3.x + `<file>.v1.bak` backup + status messages | Done | `ea006d4`, `940bd12` | Triggered on empty/missing `languages` (independent of `schema_version`), does not mark `_dirty`, first save writes byte-identical `.v1.bak`, second save keeps it, clears `migrated_from_v1` on save. |
| 3 | §15.18.3 CSV Import (`csv_episode_importer.gd`) | Done | `940bd12` | N language columns in file order, optional `description`/`payload` columns, Indonesian bare `id` collision error, bit-exact `samples/demo_story.csv` round trip. |
| 4 | §15.18.3 Scenario Export & Generated Runtime (`scenario_exporter.gd`) | Done | `c31bcd3` | `strings.csv` column ordering (`ru,en,...` when both present, else source first), `actor.<id>` and `episode.<id>` rows, `ScenarioContract.LANGUAGES`/`SOURCE_LANGUAGE`, `text_source` on SPEECH/CHOICE, runtime `load_strings_csv` by header name, `manifest.json` (`languages`, `source_language`, `titles`). |
| 5 | §15.18.3 Voice Job Export (`voice_job_exporter.gd`) | Done | `e162605` | `language` option + `EvaLanguage.voice_locale(active)`, fallback to source for text & description, unchanged JSON contract, `count_fallback_lines(project, options) -> Vector2i` helper. |
| 6 | §15.18.3 MCP Router (`mcp_router.gd`) | Done | `e162605` | `texts` + legacy `text_ru`/`text_en` aliases with exact error `Language '%s' is not in the project.`, `display_names`/`titles` in `upsert_actor`/`create_episode`, `get_graph` with `texts` + deprecated mirror note, `get_project_summary` with `languages`/`source_language`, `export_voice_job` accepts `language`. |
| 7 | §15.18.8 Validator Logic (`graph_validator.gd`) | Done | `d1e307b` | `EMPTY_SPEECH_TEXT`/`EMPTY_CHOICE_TEXT` on `source_language`, `SPEECH_TOO_LONG`/`CHOICE_TOO_LONG` for every language, `MISSING_TRANSLATION` per node/actor/episode when active != source, `TRANSLATION_INCOMPLETE` summary per inactive non-source language, `count_missing_by_language()` & `is_translation_issue()`. |
| 8 | §15.18.14 Model/Migration/Compat Tests 1–11 | Done | `c31bcd3`, `d1e307b`, `da0b69c` | Added items 1–8, 10 + validator checks in `tests/test_unit_suite.gd`; item 9 in `tests/test_generated_scenario_runtime.gd`; item 11 in `tests/test_v030_suite.gd`. |

## Block 2 — UI, Menus, Dialog, Tags, Markers, Issues UX, Voice Job Modal, Shortcuts, Tests 12–21

| # | Scope | Status | Commit(s) | Notes |
|---|---|---|---|---|
| 1 | §15.18.12 Icons & §15.18.11 `locale/ru.po` | Done | `8c0c32a` | Added `assets/icons/grip-vertical.svg` & `arrow-down.svg` (ISC, white strokes), updated `assets/icons/NOTICE.md`, added all §15.18.11 EN→RU strings, removed legacy `Text · RU` / `Text · EN` / `PREVIEW` msgids. |
| 2 | §15.18.6 `EvaTranslatableTag`, single-field Inspector & Left-panel forms, active-language lists/selects/simulator | Done | `8c0c32a` | Created `scripts/ui/translatable_tag.gd`; replaced RU/EN pairs & `PREVIEW` pill with `SpeechTextEdit`/`SpeechTextTag`/`SpeechTextCounter`, `Option%dTextEdit`/`Option%dTextTag`/`Option%dTextCounter`, `ActorNameEdit`/`ActorNameTag`, `EpisodeTitleEdit`/`EpisodeTitleTag`; missing state source placeholder + live tag toggle; active-language Actors/Episodes lists (fallback in `TEXT_MUTED`), SPEECH Actor select, END episode select, simulator speaker header; CHOICE option defaults only for present `ru`/`en`; new episode title only in source. |
| 3 | §15.18.7 Canvas `MissingTranslationMarker` | Done | `816d654` | 16×16 right-aligned box with `languages` 12 px `TEXT_WARN` in `EvaGraphNode` title bar left of LIVE/MCP chips; visible when active != source with ≥1 missing SPEECH/CHOICE text; `tr_n` tooltip. |
| 4 | §15.18.4 Language menu & §15.18.5 `ProjectLanguagesDialog` + File menu `Project languages…` | Done | `816d654` | `ScenarioLanguageOption` popup with `· source` / `· %d missing`, check icon slot, 32-char elision, max 12-item height, separator, `Manage languages…` (`LANG_MENU_MANAGE = 1000`); `scripts/ui/project_languages_dialog.gd` on §15.1 chrome (W 640 fixed, working copy, source select + warning hint, row reorder ↑/↓ & `Alt+Up`/`Alt+Down`, 5 add-code validations, delete confirmation W 480 with Cancel focused & `DestructiveButton`, single Undo step `Change project languages`); File menu `Project languages…` after `Save as…`. (Grip drag reorder deferred per §15.18.13 optional 0.4.1 scope.) |
| 5 | §15.18.8 Issues UX, §15.18.3 Voice Job confirmation modal, §15.18.10 Shortcuts | Done | `a67959e` | `languages` 16 px `TEXT_WARN` icon on translation issues, click actor/episode rows to open tab & select item, click `TRANSLATION_INCOMPLETE` to switch active language (with tooltip), refresh Issues on language change; Voice Job export checks `count_fallback_lines()` and opens Confirmation W 480 (`Export Voice Job`, Cancel focused, `Export anyway`) + repeats fallback count in status bar; `Ctrl+L` / `Alt+L` work with text fields focused, preserve translatable field focus + caret at end, never mark `_dirty`; `Languages` group in Shortcuts dialog. |
| 6 | §15.18.14 UI Tests 12–21 | Done | `8c0c32a`, `816d654`, `a67959e` | Added tests 12–20 + Voice Job modal UI test in `tests/test_v040_ui_suite.gd`; updated all legacy test references (`TextRUEdit`, `TextENEdit`, `Text · RU`, `PREVIEW`, `Option1TextRU`) across `tests/test_ui_pass3_suite.gd` and `tests/test_v040_ui_suite.gd` (item 21). `samples/demo_story.story.json` intentionally left untouched (0.3 format tested by item 1). |

## Verification Results (Headless Godot 4.7.2)

- `godot --headless --path . --quit` — **OK** (0 parse errors, 0 warnings, 0 ObjectDB leaks)
- `gdscript-formatter --check` on all 10 Block 2 `.gd` files — **OK** (10/10 formatted)
- `tests/test_unit_suite.gd` — **125 checks OK, 0 failures**
- `tests/test_generated_scenario_runtime.gd` — **327 checks OK, 0 failures**
- `tests/test_editor_scene_smoke.gd` — **68 checks OK, 0 failures**
- `tests/test_v030_suite.gd` — **132 checks OK, 0 failures**
- `tests/test_v040_ui_suite.gd` — **296 checks OK, 0 failures**
- `tests/test_ui_pass3_suite.gd` — **358 checks OK, 0 failures**
- `launcher/tests/test_launcher_logic.gd` — **432 checks OK, 0 failures**
- `launcher/tests/test_launcher_scene_smoke.gd` — **184 checks OK, 0 failures**
