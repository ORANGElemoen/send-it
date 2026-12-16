# VERTEX: development status

Last verified: 16 Dec 2026, commit `310f364` on `claude/project-thread-h03dyl`. Details and evidence in `VERTEX_DEVELOPMENT_AUDIT.md`; bugs in `KNOWN_ISSUES.md`.
Tests: 10 of 11 pass headless (tutorial_test fails). Nothing here was human-played by this audit.

| Area | Status | Notes |
|---|---|---|
| Engine and project config | COMPLETE | Godot 4.8, GDScript, GL Compatibility |
| Boot, menu, scene flow | COMPLETE | |
| Canyon world (terrain, mountain, forest, caves, boulders) | COMPLETE | framerate on laptop unmeasured |
| Player movement and camera | COMPLETE / camera PARTIAL | camera untested |
| Climbing (any steep surface, routes, leaps) | COMPLETE | |
| Jump, fall, landing | PARTIAL | no real-fall test |
| Stamina, health, grip | COMPLETE | injured cap untested |
| Ice axe, rocks, flare pistol, guns | COMPLETE | |
| AI rivals | PARTIAL | climb and throw rocks only |
| Base Camp, NPCs, shops | COMPLETE | |
| Quests | PARTIAL | logic works, no saving |
| Tutorial | BROKEN (test) | 7 steps fail on new controls |
| Tent, stash, learning bench | COMPLETE | |
| Inventory | COMPLETE | drag only; right-click and menu requested |
| Hold-to-use consumables | NOT IMPLEMENTED | requested by Orange |
| Loot | COMPLETE | |
| Extraction and rewards kept | COMPLETE | |
| Death: pack loss | COMPLETE | |
| Death: lootable bag | NOT IMPLEMENTED | |
| Respawn / R | PARTIAL | unclear behaviour; being fixed |
| Debug panel F1 | BROKEN (for Orange) | only exists in main.tscn; being fixed |
| Save and load | PARTIAL | works, not corruption-safe |
| Pause, settings, key rebinding | COMPLETE | |
| World map | COMPLETE | |
| Audio | PARTIAL | 3 sounds fail import; 5 unwired; licence of library unrecorded |
| Menu and loading artwork | PARTIAL | one loading image, used for the menu |
| Windows export | NOT IMPLEMENTED | |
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
- [ ] Critical errors and blockers resolved
- [ ] Standalone Windows build
- [ ] Another person can complete a session
