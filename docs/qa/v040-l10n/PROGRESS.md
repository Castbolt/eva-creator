# eva-creator v0.4.0 — Project Localisation (§15.18) Progress

Branch: `wip/l10n-block1` (based on `main` @ `c628aa5`)
Spec: `docs/design/2026-12-10-ui-pass2/spec.md` §15.18
Status: **Block 1 COMPLETE (all suites green, 1,897 checks OK, 0 failures)**

## Block 1 — Data Model, Migration, Import/Export/Voice Job/MCP, Validator Logic

| # | Scope | Status | Commit(s) | Notes / Handoff to Block 2 |
|---|---|---|---|---|
| 1 | §15.18.1 Model (`EvaLanguage`, `StoryProject`, `NodeDef`, `ActorDef`, `EpisodeDef`, schema v2, legacy mirrors, read precedence, unknown keys, removal of `SCENARIO_LANGUAGES`/`SCENARIO_LANGUAGE_ITEMS`/`VOICE_LOCALES`) | Done | `ea006d4`, `940bd12`, `da0b69c` | Full model API & helpers (`normalize_code`, `is_valid_code`, `autonym`, `voice_locale`, `AUTONYMS`, `resolve`, `count_missing_translations`, `count_texts_in_language`, `count_empty_line_texts`, `apply_languages`). |
| 2 | §15.18.2 Migration 0.3.x + `<file>.v1.bak` backup + status messages | Done | `ea006d4`, `940bd12` | Triggered on empty/missing `languages` (independent of `schema_version`), does not mark `_dirty`, first save writes byte-identical `.v1.bak`, second save keeps it, clears `migrated_from_v1` on save. |
| 3 | §15.18.3 CSV Import (`csv_episode_importer.gd`) | Done | `940bd12` | N language columns in file order, optional `description`/`payload` columns, Indonesian bare `id` collision error (`Use id-ID for Indonesian...`), bit-exact `samples/demo_story.csv` round trip. |
| 4 | §15.18.3 Scenario Export & Generated Runtime (`scenario_exporter.gd`) | Done | `c31bcd3` | `strings.csv` column ordering (`ru,en,...` when both present, else source first), `actor.<id>` and `episode.<id>` rows, `ScenarioContract.LANGUAGES`/`SOURCE_LANGUAGE`, `text_source` on SPEECH/CHOICE, runtime `load_strings_csv` by header name, `manifest.json` (`languages`, `source_language`, `titles`). |
| 5 | §15.18.3 Voice Job Export (`voice_job_exporter.gd`) | Done (backend + helper) | `e162605` | `language` option + `EvaLanguage.voice_locale(active)`, fallback to source for text & description, unchanged JSON contract, `count_fallback_lines(project, options) -> Vector2i` helper ready for Block 2 UI confirmation modal (§15.18.3 lines 1669–1674) and status line fallback count repeat. |
| 6 | §15.18.3 MCP Router (`mcp_router.gd`) | Done | `e162605` | `texts` + legacy `text_ru`/`text_en` aliases with exact error `Language '%s' is not in the project.`, `display_names`/`titles` in `upsert_actor`/`create_episode`, `get_graph` with `texts` + deprecated mirror note, `get_project_summary` with `languages`/`source_language`, `export_voice_job` accepts `language`. |
| 7 | §15.18.8 Validator Logic (`graph_validator.gd`) | Done | `d1e307b` | `EMPTY_SPEECH_TEXT`/`EMPTY_CHOICE_TEXT` on `source_language`, `SPEECH_TOO_LONG`/`CHOICE_TOO_LONG` for every language, `MISSING_TRANSLATION` per node (SPEECH + CHOICE) + per actor + per episode when active != source, `TRANSLATION_INCOMPLETE` summary per inactive non-source language, `count_missing_by_language()` & `is_translation_issue()` helpers + RU msgids in `locale/ru.po`. |
| 8 | Minimal UI / Simulator / Canvas compatibility | Done | `940bd12`, `e162605` | `EvaLiveNode`/`EvaLiveRunner` resolve multi-language `texts` via `StoryProject.resolve`, `EvaGraphNode` resolves text/choices/speaker against `source_language`, `editor_main.gd` populates `ScenarioLanguageOption` from `_project.languages` without legacy constants. |
| 9 | §15.18.14 Tests 1–11 + Validator tests + existing suite alignment | Done | `c31bcd3`, `d1e307b`, `da0b69c` | Added items 1–8, 10 + validator checks in `tests/test_unit_suite.gd`; item 9 in `tests/test_generated_scenario_runtime.gd`; item 11 in `tests/test_v030_suite.gd`; updated superseded 0.3 assertions in `tests/test_v040_ui_suite.gd` and `tests/test_ui_pass3_suite.gd`. |

## Verification Results (Headless Godot 4.7.2)

- `godot --headless --path . --quit` — **OK** (0 parse errors, 0 warnings, 0 ObjectDB leaks)
- `gdscript-formatter --check` on all 20 modified `.gd` files — **OK** (20/20 formatted)
- `tests/test_unit_suite.gd` — **125 checks OK, 0 failures**
- `tests/test_generated_scenario_runtime.gd` — **327 checks OK, 0 failures**
- `tests/test_editor_scene_smoke.gd` — **68 checks OK, 0 failures**
- `tests/test_v030_suite.gd` — **132 checks OK, 0 failures**
- `tests/test_v040_ui_suite.gd` — **271 checks OK, 0 failures**
- `tests/test_ui_pass3_suite.gd` — **358 checks OK, 0 failures**
- `launcher/tests/test_launcher_logic.gd` — **432 checks OK, 0 failures**
- `launcher/tests/test_launcher_scene_smoke.gd` — **184 checks OK, 0 failures**

## Handoff to Block 2 (UI §15.18.4–§15.18.7, §15.18.10–§15.18.12, Tests 12–18)

Ready to build cleanly on top of `wip/l10n-block1` HEAD:
1. **§15.18.4 Language menu:** add `· source` / `· %d missing` suffixes (from `EvaGraphValidator.count_missing_by_language`), check icon slot, separator, `Manage languages…` (`LANG_MENU_MANAGE = 1000`), 32-char label elision, max 12-item popup height.
2. **§15.18.5 `ProjectLanguagesDialog` (`scripts/ui/project_languages_dialog.gd`):** working copy, `SourceLanguageOption` + warning hint (`StoryProject.count_empty_line_texts`), row reorder (↑/↓, Alt+Up/Down, optional grip drag), add/validate code, delete confirmation (`StoryProject.count_texts_in_language`), File menu `Project languages…`, one Undo step on Apply (`StoryProject.apply_languages`).
3. **§15.18.6 Inspector & left-panel forms:** single editor per translatable field (`SpeechTextEdit`, `Option%dTextEdit`, `ActorNameEdit`, `EpisodeTitleEdit`), `EvaTranslatableTag` (`scripts/ui/translatable_tag.gd`), missing state placeholder + live tag toggle, active-language lists/selects/simulator speaker headers.
4. **§15.18.7 Canvas:** `MissingTranslationMarker` in node title bar.
5. **§15.18.8 Issues tab UI:** `languages` icon on `EvaGraphValidator.is_translation_issue`, click actor/episode/incomplete rows to jump or switch active language; refresh Issues in `_apply_scenario_language`.
6. **§15.18.3 Voice Job confirmation modal:** wire `EvaVoiceJobExporter.count_fallback_lines()` in `editor_main.gd` before writing `voice_job.json`, plus repeat fallback count in status bar.
7. **§15.18.10–§15.18.12:** `Ctrl+L` / `Alt+L` + focus preservation, Shortcuts dialog `Languages` group, remaining `locale/ru.po` strings, copy `grip-vertical.svg` & `arrow-down.svg` from `mockups-040/src-l10n/lucide/` to `assets/icons/`.
8. **§15.18.14 UI tests 12–18** in `tests/test_v040_ui_suite.gd`.
