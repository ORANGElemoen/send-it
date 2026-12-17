# VERTEX: notes for Claude

Stylized 3D rock-climbing extraction game (working title VERTEX, repo name send-it), built in
**Godot 4.8** with **GDScript**. Orange's concept brief is the foundation (summarised in
`docs/gdd.md`). Prototype is solo vs AI rivals first, free assets only, hobby build
(started 15 Dec 2026). Don't copy any existing game's art, characters or UI; references are
for mood only.
Design lives in `docs/pitch.md` and `docs/gdd.md`; read the GDD before adding systems.

## Roles
- Orange (owner) is creative director: decides what is fun, plays every build, cuts scope.
- Claude writes most code, docs and tests, and proposes ideas, but never decides "fun" alone.
  Every change should end with something Orange can play and judge.

## Project layout
- `scenes/main.tscn`: the 3D test wall. Holds, ledges and loot are hand-placed instances
  on the wall plane (z = 0), so routes are edited in the Godot editor, not in code.
- `scripts/player.gd`: the player character (CharacterBody3D) with the Universal Animation
  Library mannequin (`assets/characters/universal_animation_library/`, CC0). Ground movement,
  and deciding when running or jumping at something becomes climbing. The importer strips
  "_Loop" from clip names (use "Idle", "Walk", "Jog_Fwd", "Sprint", "Jump", ...).
- `scripts/climber.gd`: climbing on any steep solid surface on physics layer 1: following the
  wall, automatic hands and feet, leaps, pulling up onto ledges, grip. Put bodies in the group
  `no_climb` to make them unclimbable. `climber_rig.gd` pulls the same model's limbs into place
  with `TwoBoneIK3D` (`Climber.ROOTS` match its shoulders and hips); `camera_rig.gd` is the
  third-person camera; `canyon.gd` builds the placeholder world, sky and light.
- `characters/climber_look/`: the climber's outfit. `ClimberDresser.dress(model)` paints clothes
  on the mannequin by bone and adds gear; colours live in `looks/*.tres` (F3 cycles them in game).
  See `docs/character.md`.
- `scenes/boot.tscn` is the main scene: it sends new players to `scenes/getting_started.tscn`
  (tutorial, `scripts/tutorial/`, design `docs/tutorial.md`) and returning ones to Base Camp.
- `scenes/base_camp.tscn` + `scripts/base_camp/`: the Base Camp hub.
  `camp_builder.gd` builds the village, NPCs are `CampNpc` nodes in the scene, their lines
  live in `camp_dialogue.gd`, quests in the `Quests` autoload (`quest_log.gd`). Money and
  items only go through `EconomyLink`, which forwards to the economy's `Inventory` autoload.
  Design: `docs/base_camp.md`.
- `scripts/tent/` + `scenes/tent_interior.tscn`: your tent (bought from Juniper), its stash chest,
  cot and learning bench; autoload `Learning` owns tent ownership, learned blueprints/skills and
  `is_unlocked(item_id)` for shops. Tree in `learn_tree.gd`. Design: `docs/tent.md`.
- `assets/<category>/<pack>/`: third-party assets, one flat folder per pack. Add each to `CREDITS.md`
  with its licence (only CC0 or MIT-style) and to the catalogue in `docs/assets.md`.
- `scenes/map/` + `scripts/map/`: the 1 km world. `world_terrain.gd` (Terrain node in `main.tscn`)
  builds the valley, the 4-level mountain, the ridge, caves (`cave.gd`) and the forest (`forest.gd`);
  ask it `height_at(x, z)` instead of assuming a flat floor. Stages and cliff routes (`route_wall.gd`)
  build themselves from `MapKit` helpers; move or add them in `scenes/map/map_stages.tscn` and the
  terrain flattens under them.
- `scenes/*.tscn`: small reusable scenes (hold, ledge, loot cache, climber).
- `tuning/tuning.gd` + `tuning.tres`: every feel number. New gameplay numbers go here as
  `@export_range` vars in a group, never as magic numbers in scripts. The F1 panel picks them
  up automatically.
- `scripts/combat/`: combat in the main world (design in `docs/combat.md`). The ice axe model,
  how it's held and swung (`axe_wielder.gd`, `action_layer.gd`), and hit effects and synthesized
  sounds (`combat_feel.gd`, `combat_sfx.gd`) live here too; `PlayerCombat.equip()` is the hotbar hook. `CombatWorld` in
  `main.tscn` adds your weapons and the AI rivals (`Player` with `is_bot`) at runtime. Characters
  are on physics layer 3, the world on layer 1. Test: `tests/combat_test.gd` (must print COMBAT
  TEST PASSED); it also climbs every stage wall with real grip.
- `tests/smoke_test.gd`: headless test. Run it after every gameplay change.
- `scripts/systems/`: money, inventory, health and stamina (autoloads `Wallet`, `Inventory`,
  `Vitals`; items in `item_db.gd`). Scenes hook in with `Expedition.attach(scene, player, climber)`.
  Design and API: `docs/systems.md`. Tests use their own profile file, never `user://profile.cfg`.
  Every save path goes through `scripts/save_paths.gd` (`SavePaths.resolve`): headless runs (tests) get `user://test_*` copies of profile, settings, audio, map, records, learning and progress, so a test can never touch a real save. Any new save file must use it.
- `scripts/systems/save_slots.gd` (autoload `Saves`): named run slots over the live save files (copy in/out, `save_run`, `load_run`, `new_run`, `autosave`). A new per-run save file must be added to `RUN_FILES`/`_live_path` there. Test: `tests/save_slots_test.gd`.
- `scripts/ui/loading_screen.gd` (autoload `Loading`): scene changes go through `LoadingScreen.go_to(get_tree(), path)`, never `change_scene_to_file`. Art lives in `Vertex loading screens/`. Tests set `Loading.min_seconds = 0` and wait for `Loading.active` to go false.
- `scripts/ui/`: pause menu and settings (autoloads `Settings`, `PauseMenu`; shared look in
  `MenuStyle`). Hint labels call `Settings.register_tip(label)` so the tips toggle hides them;
  class_name scripts reach autoloads via `get_node(^"/root/Settings")` so tests compile.
- World map (M): `scripts/map/world_map_screen.gd` (added by `Expedition.attach` when the scene has a
  `WorldTerrain`) and autoload `MapData` (`map_memory.gd`: visited places and your pins, `user://map.cfg`).
  New stages count as visited by name (`stage_name`); the compass and floating markers consult `MapData`.
- Ground dressing (`MapKit.scatter`, lost gear) follows the terrain: `MapStage.settle()` drops tagged props onto `WorldTerrain.height_at` and removes them on steep ground. Audit: `docs/world_audit.md`.
- `scripts/branding/vertex_logo.gd` (`VertexLogo.stick(parent, pos, normal, size)`): the logo as a flat decal. Only put it on a real surface (door, canvas, board, plate), never floating.
- Autoloads in class_name scripts: never name `Inventory`, `Vitals`, `Wallet`, etc. directly (it breaks headless tests depending on compile order). Use `Autoloads.inventory()/vitals()/wallet()` (`scripts/autoloads.gd`), `InvIds.PACK` etc. for Inventory's constants, or `get_node(^"/root/Name")`. `tests/script_compile_test.gd` lints and compiles every script (about 2 min) and must print SCRIPT COMPILE TEST PASSED.
- `scripts/game.gd` (autoload `Game`): input actions are registered in code, not project settings.

## Conventions
- Godot 4 GDScript, static typing everywhere (`var x: int`, `:=`, typed returns), tabs.
- Placeholder art is primitive meshes built in code (boxes, capsules, spheres), warm
  sandstone palette from the brief. Swap for free
  assets (Kenney, OpenGameArt, freesound) later; keep every asset's licence in `CREDITS.md`.
- Units are metres, y up. Walls can face any way; holds go on the rock surface.
- Keep scenes text-friendly: build small helper nodes in code rather than giant .tscn files.
- Prefer signals from the climber to the main scene over the climber knowing about UI.

## Commands
```
godot --headless --import --path .                          # first run / after adding files
godot --headless --path . --script res://tests/smoke_test.gd  # must print SMOKE TEST PASSED
godot --headless --path . --script res://tests/base_camp_test.gd  # BASE CAMP TEST PASSED
godot --headless --path . --script res://tests/systems_test.gd  # must print SYSTEMS TEST PASSED
godot --headless --path . --script res://tests/ui_test.gd  # must print UI TEST PASSED
godot --headless --path . --script res://tests/tent_test.gd  # must print TENT TEST PASSED
godot --headless --path . --script res://tests/tutorial_test.gd  # TUTORIAL TEST PASSED
godot --headless --path . --script res://tests/inventory_test.gd  # INVENTORY TEST PASSED
godot --headless --path . --script res://tests/world_map_test.gd  # WORLD MAP TEST PASSED
godot --headless --path . --script res://tests/branding_test.gd  # BRANDING TEST PASSED
godot --headless --path . --script res://tests/loading_test.gd  # LOADING TEST PASSED
godot --headless --path . --script res://tests/save_slots_test.gd  # SAVE SLOTS TEST PASSED
godot --headless --path . --script res://tests/prop_ground_test.gd  # PROP GROUND TEST PASSED (nothing floats or is buried)
godot --headless --path . --script res://tests/loot_shuffle_test.gd  # LOOT SHUFFLE TEST PASSED
godot --headless --path . --script res://tests/storm_test.gd  # STORM TEST PASSED
godot --headless --path . --script res://tests/run_log_test.gd  # RUN LOG TEST PASSED
godot --headless --path . --script res://tests/exits_test.gd  # EXITS TEST PASSED (three exits are identical)
godot --headless --path . --script res://tests/camp_daynight_test.gd  # CAMP DAYNIGHT TEST PASSED
godot --path .                                              # play
```

## Workflow
- Branch per feature, small PRs, Orange reviews and merges. Never push to `main` directly.
- When a mechanic changes, update `docs/gdd.md` in the same PR.
- After a change Orange will play, say exactly what to try and what to look for.
