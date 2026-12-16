# VERTEX: development audit

**Date:** 16 December 2026. **Audited:** `claude/project-thread-h03dyl` at commit `310f364` ("Add main menu on the Vertex loading screen art"). `main` is the old 2D prototype and was not audited.
**Method:** four read-only code reviews (config and build, movement/climbing/combat, camp/loot/save/audio, technical health and multiplayer), plus Godot 4.8 headless import and all 11 test scripts run on Linux. Nothing was played by a human, so feel, visuals, framerate on real hardware and the exported-build questions are untested. Where a claim comes from reading code only, it says so.
**Status labels:** COMPLETE (verified by a meaningful test), PARTIAL, BROKEN, PLACEHOLDER, NOT IMPLEMENTED.

## 1. Summary
VERTEX is much further along than a prototype stub: a 3D world of 1 km x 1 km, a hub, a tutorial, climbing on any steep surface, combat, loot, an economy and saves all exist, and the full loop from menu to extraction to keeping rewards works in tests. The weak points are not missing features but **stabilisation and shipping**: there is no export preset, three UI sounds fail to import, the tutorial test fails, the death consequence is only half built (no lootable bag), quests do not save, the audio library has no recorded licence, and documentation had drifted. The code is typed, tidy and well tested for a hobby build; the largest risks are growth in a few oversized scripts and wide autoload coupling.

## 2. Test results (run 16 Dec 2026 on Linux, headless)
| Test | Result | Time |
|---|---|---|
| smoke_test | PASSED | 92 s |
| base_camp_test | PASSED | 16 s |
| systems_test | PASSED | 12 s |
| ui_test | PASSED | 10 s |
| tent_test | PASSED | 5 s |
| inventory_test | PASSED | 19 s |
| world_map_test | PASSED | 9 s |
| audio_test | PASSED | 8 s |
| mountain_climb_test | PASSED | 169 s |
| combat_test | PASSED | 741 s (12 min, includes climbing every stage wall) |
| tutorial_test | **FAILED** | 36 s |

tutorial_test: seven steps never advance (picking a belt slot, axe hit, rock throw, rock and flare hits on the dummy, opening the pack, van). The steps still assume the old controls. Every test logs the WAV import errors below, and exits with leaked-resource warnings (harmless at exit).

## 3. A. Project overview
- **Engine and language:** Godot 4.8, GDScript only (no C#), GL Compatibility renderer, 120 Hz physics, 1280x720. COMPLETE.
- **Entry flow:** `boot.tscn` -> main menu -> tutorial (first time) or Base Camp -> van -> `main.tscn` canyon. COMPLETE (menu, tutorial and camp routing tested).
- **Autoloads (10):** Game, Quests, Wallet, Vitals, Inventory, Learning, Settings, PauseMenu, MapData, Audio. Order is correct. They reference each other freely (Vitals -> Inventory -> Wallet, Learning).
- **Input:** actions are registered in code (`game.gd`) and are rebindable in Settings. Real bindings: LMB use item in hand, RMB aim flare pistol, F or G throw rock, V swing axe, I inventory, M map, L headlamp, Q chalk, H heal, 1-5 belt, F1 and Tab debug panel, R restart, B return to camp. README's weapon table is wrong.
- **Plugins:** none. **Assets:** about 145 MB under `assets/` (all CC0 or MIT packs, mostly credited), `Vertex_audio_library/` 68 MB, `Vertex loading screens/` 2 MB. All 171 `res://` references resolve with no case mismatches.
- **Repo:** 2,328 tracked files, `.git` 135 MB, no file over 100 MB, LFS not needed yet.

## 4. B. Implemented functionality
| Feature | Status | Evidence |
|---|---|---|
| Stylised canyon world (terrain, mountain, ridge, forest, 3 caves, boulders) | COMPLETE for the scope; look not human-verified | world_map_test, smoke_test walks the whole map; mountain_climb_test |
| Player movement and third-person camera | COMPLETE (movement), PARTIAL (camera: no test, fov and distances not in Tuning) | smoke_test; camera_rig.gd |
| Climbing (any steep surface, hands/feet IK, leap, let go, mantle) | COMPLETE | smoke_test full route with real grip; mountain_climb_test every cliff band; combat_test every stage wall |
| Ice axe | COMPLETE | combat_test (axe in belt slot 1, swing, hit) |
| Jumping, falling, landing | PARTIAL | landing damage only tested by emitting `landed` by hand; no real fall test |
| Stamina and health, grip | COMPLETE for drain, regen, sprint lock; PARTIAL for injured grip cap (untested) | systems_test |
| Respawn after death | PARTIAL | R reloads the scene with an empty pack and only the axe; untested |
| Base Camp, NPCs, shops, quests | COMPLETE (logic); quest saving NOT IMPLEMENTED | base_camp_test (30 checks); quest_log.gd:7 |
| Tutorial (Getting Started) | BROKEN (test) | tutorial_test fails, 7 steps |
| Tent, stash chest, learning bench | COMPLETE | tent_test incl. reload |
| Inventory (pack 12, belt 5, pouch 2, stash 60) | COMPLETE | inventory_test (65 checks). Interaction is drag only. |
| Loot (tiered caches, 62 lost-gear spots, caves) | COMPLETE | spawn verified in code; pickup covered indirectly |
| Item models and icons | PARTIAL | some items use shared SVG icons |
| Guns (pistol, rifle), flare pistol, rocks | COMPLETE | combat_test |
| AI rivals | PARTIAL | wake, climb, throw telegraphed rocks, sleep. They do not use axe or guns, loot, or race you to extraction |
| Combat hit feedback, damage | COMPLETE | combat_test. `Vitals.on_hit` mishandles gun hits (latent) |
| Death: pack lost, pouch and stash kept | COMPLETE | systems_test:69-88 |
| Death: lootable bag | NOT IMPLEMENTED | `pack_dropped` has no listener |
| Extraction (top the tower) | COMPLETE | smoke_test, combat_test, base_camp_test (bolts paid) |
| Persistence (profile, tent, learning, settings, map) | COMPLETE for items, Bolts, tent, learning; PARTIAL for robustness | corrupt profile is silently replaced |
| Records | PARTIAL | best time only |
| World map (M) | COMPLETE | world_map_test |
| Pause menu, settings | COMPLETE | ui_test |
| Audio | PARTIAL | 22 of 27 catalogued library sounds are wired; 3 UI sounds fail to import; audio_test never checks that a sound plays |
| Music | COMPLETE (6 tracks mapped), not human-verified | audio_catalog.gd |
| Main menu and loading art | PARTIAL | menu uses the loading art; separate loading screens do not exist, only one image |
| Windows export | NOT IMPLEMENTED | no export_presets.cfg |

## 5. C. Bugs and technical health
See `KNOWN_ISSUES.md` for the numbered list. Highlights:
- **Runtime errors:** three WAV files fail to import (extensible WAV format), producing a block of errors on every launch, and `ui_ting_coins` (the shop coin sound) is silent. Orange's laptop also reported a compile error `audio_manager.gd:314 Identifier not found: Vitals`; this did **not** reproduce on a clean import here, so it needs a repeat on the laptop after a full reimport.
- **Code quality:** typed GDScript throughout, no deprecated APIs found, no TODO/FIXME markers. Seven scripts exceed 500 lines (camp_builder 796, inventory 691, climber 627, player_combat 609, world_map_screen 558, world_terrain 541, audio_manager 505). About 185 float literals sit outside Tuning. Seven separate ConfigFile save routines repeat the same pattern.
- **Performance:** forest and terrain build synchronously (about 4 s). Trees have no LOD. Several per-frame group scans. Past passes already cut shadows and far detail. Frame rate on Orange's RTX 4050 is not measured by this audit.
- **Lifecycle:** 97 `connect()` calls and 2 `disconnect()` calls. Hit-stop changes the global `Engine.time_scale`.
- **Save reliability:** missing files handled, corrupt files not, saves not atomic or versioned.
- **Input:** Esc is handled in about 7 places; double handling needs a playtest.

## 6. D. Gameplay-loop readiness
| Step | Status | Notes |
|---|---|---|
| 1 Launch | COMPLETE | menu works; editor run only, no export |
| 2 Spawn in base camp | COMPLETE | tutorial first, then camp |
| 3 Explore the canyon | COMPLETE | whole map walkable and tested; framerate unmeasured |
| 4 Climb meaningful routes | COMPLETE | 4 cliff routes, stage walls, any steep rock |
| 5 Stamina and health | COMPLETE | |
| 6 Find and collect loot | COMPLETE | |
| 7 Equip or use gear | PARTIAL | works; consumables use instantly, no hold-to-use; inventory needs better moves |
| 8 Threat or combat | PARTIAL | rivals only throw rocks from walls; guns exist for the player |
| 9 Reach extraction | COMPLETE | |
| 10 Complete extraction | COMPLETE | |
| 11 Retain rewards | COMPLETE | stash and Bolts saved |
| 12 Consequences of death | PARTIAL | pack lost; no lootable bag; empty-handed retry |

## 7. E. Build readiness
- Runs from the editor: yes (tested headless). Standalone Windows export: **not configured**, never tried.
- Needs: Windows export preset, export templates for 4.8, icon, exclude filters for `tests/`, `tools/`, `docs/`, unused packs (about 51 MB), and a fix for `debug_panel.gd:140` which writes to `res://` and is bound to F1 and Tab in release builds.
- Resource loading is export-safe (no `DirAccess` on `res://`, saves in `user://`), but many models are loaded by runtime-built paths, so the preset must export all resources.
- Unverified: launch on a clean machine, framerate of the exported build, Sonniss licence terms for a public repo.

## 8. F. Multiplayer readiness (assessment only)
There is no networking. World generation is mostly deterministic (seeded noise), but loot and spread use unseeded randomness. Player state is held in per-process singletons (Inventory, Vitals, Wallet, Learning, Quests), Vitals binds exactly one player, input is read inside `Player` (bots already use a `debug_move` override), loot and damage are resolved locally with no ids or authority, saves are plaintext, and there is no session or lobby. A ghost or leaderboard mode is about 1-2 weeks; authoritative co-op or PvP is roughly 6-10 weeks. Cheap preparation worth doing when touching those files: player-owned components instead of singletons, an input-source abstraction, a session seed for gameplay randomness, stable ids for loot and holds. None of this should happen before the single-player slice is finished.

## 9. Documentation findings
- `CLAUDE.md` is current for the 3D game, but refers to a missing `docs/workflow.md` and lists only 8 of the 11 tests. (Two sub-audits wrongly called it a 2D document; they read the old copy on `main`.)
- README controls and test list are out of date. `docs/assets.md` is stale. `docs/systems.md` implies the death bag works. No `PROJECT_CONTEXT`, status, roadmap, architecture, issues or changelog files existed; they are created in this change.

## 10. Recommended next task
See `ROADMAP.md`. **Single most important next task: Phase 1 stabilisation pass, "make a clean launch".** One small PR that (1) re-encodes the three bad WAVs, (2) makes tutorial_test pass for the new controls (coordinate with the tutorial thread), (3) fixes the R and F1 behaviour Orange reported (coordinate with the combat thread), and (4) confirms a clean import and a clean editor launch on Orange's laptop with zero errors in the output.
**Why first:** the master plan's Phase 1 exit criterion is a reliable launch with no critical errors; right now every launch prints errors and one test is red, which hides new problems. **How tested:** fresh clone, `--import`, then all 11 tests pass with no import errors; Orange launches from the editor and sees an empty error log, presses F1 and R and confirms they behave as agreed.
