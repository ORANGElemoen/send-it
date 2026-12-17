# VERTEX: known issues

**Fixed since the audit (verified 16 Dec on `e4045ca`):** #1 (WAVs re-encoded to PCM, PR 26 commit 343999d; import and test logs now clean), #4 (tutorial_test passes, PR 25), #19 (restart moved from R to `/`, tuning panel also opens with the backtick key, PR 26). Rows are kept below for history and marked FIXED.

Found during the 16 Dec 2026 audit (commit 310f364). Severity: HIGH blocks a build or loses player data, MEDIUM visible bug or risk, LOW polish. "Verified" means reproduced or confirmed in a test run; otherwise it comes from code reading.

| # | Severity | Issue | Evidence | Workaround |
|---|---|---|---|---|
| 1 | FIXED | `ui_accept.wav`, `ui_deny.wav`, `ui_ting_coins.wav` are WAVE_FORMAT_EXTENSIBLE and fail to import ("not PCM"). The coin sound and two UI sounds are silently missing, and every run logs errors. Verified (import log, test logs). | assets/third_party/sonniss_gdc2026/, audio_catalog.gd:115-117 | Re-encode as 16-bit PCM wav. (Audio thread is fixing this.) |
| 2 | PARTLY FIXED 17 Dec (sources now in CREDITS.md: ElevenLabs sounds, Suno music; plan and date for commercial rights still to confirm before Steam) | `Vertex_audio_library/` (51 wav, 6 mp3) and the loading screen have no source or licence in CREDITS.md. | CREDITS.md, docs/assets.md | Orange to state source (ElevenLabs generated, Sonniss, etc.) and licence. |
| 3 | FIXED | Windows export preset added (`export_presets.cfg`). Built in the cloud and launched and played on Orange's Windows laptop (16 Dec). Exe icon and version 0.1.0 added later the same day. | export_presets.cfg | Export from the editor: Project > Export > Windows Desktop. |
| 4 | FIXED | `tests/tutorial_test.gd` failed: 7 steps (belt slot, axe hit, rock throw, rock and flare hits, pack, van) do not advance with the new controls. Verified. Known from earlier threads. | tests/tutorial_test.gd | The tutorial thread is updating it. |
| 5 | FIXED 16 Dec (death bag) | `pack_dropped` is emitted on death but nothing spawns the lootable bag. | inventory.gd:527 | Design says it should exist. |
| 6 | FIXED 16 Dec (retry kit; R became `/`) | After dying, R reloads with an empty pack and only the axe. R while alive and not extracted destroys the pack with no confirmation (B asks). | main.gd:60 | Use B or the pause menu instead. |
| 7 | FIXED 16 Dec (saved to user://quests.cfg) | Quest state is not saved, so completed quests re-offer and rewards can be farmed each session. | quest_log.gd:7 | None. |
| 8 | PARTLY FIXED | The F1 panel Save button now refuses to write outside the editor (it said nothing useful before). The panel still opens in release builds. `debug_panel.gd` saves to `res://tuning/tuning.tres` (read-only in an export) and is bound to F1 and Tab in release builds. | debug_panel.gd:140 | Gate behind `OS.has_feature("editor")`. |
| 9 | FIXED 16 Dec (atomic write, .bak restore, count guard) | Corrupt `profile.cfg` becomes a fresh profile and overwrites the stash on next save. A slot entry without `count` errors at inventory.gd:553. | inventory.gd:544-553 | Keep a manual backup of `user://profile.cfg`. |
| 10 | MEDIUM | `Vitals.on_hit` only knows `axe` and `gun`; pistol and rifle hits would apply rock damage. Latent (rivals do not shoot). | vitals.gd | None needed yet. |
| 11 | FIXED | README weapon controls are wrong (it says LMB rock, RMB axe, F flare). Real: LMB use item, RMB aim flare pistol, F or G throw rock, V axe. | game.gd:26-35 | Trust the Settings > Controls screen. |
| 12 | MEDIUM | Orange's laptop log showed `audio_manager.gd:314 Identifier not found: Vitals` (compile error). Not reproduced here on 310f364 with a clean import; may be a stale checkout or script cache. Needs a repeat on the laptop after pulling and reimporting. | Orange's log, 16 Dec | Close the editor, delete `.godot/`, reimport. |
| 13 | FIXED | `CLAUDE.md` points to `docs/workflow.md`, which does not exist, and lists only 8 of 11 tests. | CLAUDE.md | |
| 14 | FIXED | Win panel says "ride the van back" but B returns to camp; the canyon has no van. | hud.gd:142 | |
| 15 | LOW | (Orphan `_tower.gd.uid` is gone; loading screens are now used.) About 51 MB of KayKit and outfit packs are shipped but unplaced. | repo root, CREDITS.md | |
| 16 | LOW | `Climber._standable` allocates a CapsuleShape3D per call; `take_loot` scans the loot group every frame. | climber.gd | |
| 17 | LOW | Five catalogued sounds are never played: extraction_countdown, climbing_iceaxe_impact_rock, inventory_item_inspect, ui_accept, ui_deny. | audio_manager.gd | |
| 18 | LOW | Esc is handled in about 7 places; double handling (close panel and open pause) is possible. Needs a playtest. | scripts/ui, systems, base_camp | |
| 19 | FIXED | Orange (16 Dec): R restarts the whole run and it is unclear what it should do ("reload" does not mean reload a weapon); the F1 debug/tuning panel no longer works for him. Code: `restart` is R (game.gd:16) and reloads the scene (main.gd:66); the F1 panel only exists in `main.tscn`, not in Base Camp or the tutorial. Being fixed in the combat thread. | main.gd:66, debug_panel.gd:67 | |
| 20 | LOW | Inventory moves are drag-and-drop only. Orange wants right-click quick move and a left-click menu (see ROADMAP, Phase 4). Consumables use instantly with no hold-to-use bar. | inventory_screen.gd | |
| 21 | LOW | 51 files in `Vertex_audio_library/` are named `*.wav.wav` (export artefact). They work; rename together with `audio_catalog.gd` and run `audio_test`. | audio_catalog.gd | None needed. |
| 22 | MEDIUM | Repo hygiene (17 Dec audit): `main` still holds only the 2D prototype; the game lives on `claude/project-thread-h03dyl` (open PR 3). No LICENSE file, no repo description or topics, 86 branches (76 merged). Orange to decide, see `/mnt/project-files/audit/repo-audit-2026-12-17.md`. | GitHub | None. |
