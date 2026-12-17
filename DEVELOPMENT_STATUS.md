# VERTEX: development status

Docs refreshed 17 Dec 2026 (see CHANGELOG for features added since; the table below was last verified 16 Dec 2026, commit `310f364`, updated for merged PRs 25 and 26 (head `e4045ca`) on `claude/project-thread-h03dyl`). Details and evidence in `VERTEX_DEVELOPMENT_AUDIT.md`; bugs in `KNOWN_ISSUES.md`.
Tests: all 11 passed headless at the audit head except tutorial_test; after PRs 25 and 26, tutorial, audio and ui tests were re-run and pass (the rest were not re-run). Nothing here was human-played by this audit.

| Area | Status | Notes |
|---|---|---|
| Engine and project config | COMPLETE | Godot 4.8, GDScript, GL Compatibility |
| Boot, menu, scene flow | COMPLETE | |
| Canyon world (terrain, mountain, forest, caves, boulders) | COMPLETE | framerate on laptop unmeasured |
| Player movement and camera | COMPLETE / camera PARTIAL | camera untested |
| Climbing (any steep surface, routes, leaps) | COMPLETE; difficulty pass 16 Dec (sparser holds, loose holds, stricter grip), awaiting Orange's playtest | |
| Jump, fall, landing | PARTIAL | no real-fall test |
| Stamina, health, grip | COMPLETE | injured cap untested |
| Ice axe, rocks, flare pistol, guns | COMPLETE | |
| AI rivals | PARTIAL | climb and throw rocks only |
| Base Camp, NPCs, shops | COMPLETE | |
| Quests | COMPLETE | saved to user://quests.cfg (16 Dec); finished quests stay finished |
| Tutorial | COMPLETE | updated for the new controls (PR 25), test passes |
| Tent, stash, learning bench | COMPLETE | |
| Inventory | COMPLETE | drag only; right-click and menu requested |
| Hold-to-use consumables | NOT IMPLEMENTED | requested by Orange |
| Loot | COMPLETE | |
| Extraction and rewards kept | COMPLETE | |
| Death: pack loss | COMPLETE | |
| Death: lootable bag | COMPLETE (16 Dec, `loop_test`); in memory only, lost if you quit | |
| Respawn / restart | PARTIAL | restart moved to `/` (PR 26); R now reload; death retry gets a starter kit (16 Dec) |
| Debug panel | PARTIAL | F1, backtick or Tab (PR 26); only exists in the canyon scene; saving to res:// is blocked outside the editor; panel itself still opens in builds |
| Save and load | PARTIAL | works, not corruption-safe |
| Pause, settings, key rebinding | COMPLETE | |
| Logo branding (menu, truck, tents, board, route plates, tutorial) | COMPLETE | `tests/branding_test.gd`; placements judged by eye in screenshots only |
| World map | COMPLETE | |
| Audio | PARTIAL | WAV import fixed; 5 sounds unwired; licence of library unrecorded |
| Menu and loading artwork | PARTIAL | one loading image, used for the menu |
| Windows export | COMPLETE | `export_presets.cfg` (single embedded-pack x86_64 exe, 222 MB). Launched and playtested on Orange's Windows laptop 16 Dec ("went well"). Icon and version 0.1.0 added 16 Dec (see CHANGELOG) |
| Multiplayer | NOT IMPLEMENTED (deferred by plan) | |

## Prototype acceptance checklist (master plan section 13)
- [x] Project opens and runs in Godot 4.8 (tests; editor errors from WAVs remain)
- [x] Launch and spawn correctly
- [~] Movement and camera reliable (movement tested, camera not)
- [x] Climb intended surfaces
- [x] Stamina use and recovery
- [~] Jump, slip, fall, land consistent
- [x] Explore a compact canyon area
- [x] Loot discovered and collected
- [~] Equipment managed and used (consumables, inventory UX)
- [x] Inventory reliable
- [x] Extraction initiated and completed
- [x] Extracted rewards retained
- [~] Death has clear consequences (no bag)
- [~] Progression and save data (quests unsaved)
- [~] Critical errors and blockers resolved (WAV and tutorial fixed; export and licences open)
- [ ] Standalone Windows build
- [ ] Another person can complete a session
