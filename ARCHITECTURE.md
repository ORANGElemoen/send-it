# VERTEX: architecture (as audited 16 Dec 2026, commit 310f364)

## Scene flow
`boot.tscn` -> `main_menu.tscn` -> first time `getting_started.tscn` (tutorial), else `base_camp.tscn`
-> Dusty's van -> `main.tscn` (the 1 km canyon world) -> top the Extraction Tower -> `B` back to camp.
`tent_interior.tscn` is entered from Base Camp. `combat_test.tscn` is a dev scene. Scene changes use `change_scene_to_file`.

## Autoloads (order matters, `Game` first)
| Autoload | Script | Owns |
|---|---|---|
| Game | scripts/game.gd | InputMap actions registered in code |
| Quests | base_camp/quest_log.gd | quest state (in memory only) |
| Wallet | systems/wallet.gd | Bolts |
| Vitals | systems/vitals.gd | health, stamina, downed state; bound to one player |
| Inventory | systems/inventory.gd | pack, belt, pouch, stash, profile save (`user://profile.cfg`) |
| Learning | tent/learning.gd | tent ownership, blueprints, skills (`user://learning.cfg`) |
| Settings | ui/settings.gd | options and key rebinding (`user://settings.cfg`) |
| PauseMenu | ui/pause_menu.gd | Esc pause menu |
| MapData | map/map_memory.gd | visited places and pins (`user://map.cfg`) |
| Audio | audio/audio_manager.gd | buses, music, SFX (`user://audio.cfg`) |

## Player and climbing
- `player.gd` (CharacterBody3D): ground movement, animation, decides when contact with a wall becomes climbing.
- `climber.gd`: climbing on any steep surface (physics layer 1), automatic limbs, leaps, grip. `climber_rig.gd` drives limbs with `TwoBoneIK3D`. `camera_rig.gd`: third-person camera.
- `tuning/tuning.gd` + `tuning.tres`: feel numbers (about 164 exports), shown in the F1 panel.
- Physics layers: world = 1, characters = 3 (constants are defined per file; no central table).

## World
`scripts/map/world_terrain.gd` builds terrain, mountain, ridge and caves from one height function in 100 m chunks; `forest.gd` places trees and boulders; `MapKit` builds stages and loot spots (`LootCache` per `loot_spots` marker); `ClimbFace` fills routes with holds by grade; `lost_gear.gd` scatters lost-gear loot.

## Systems
`scripts/systems/`: inventory, item DB, shop, HUD, headlamp, `Expedition.attach(scene, player, climber)` wires the HUD, vitals and inventory into a scene. `scripts/combat/`: `PlayerCombat` (axe, rocks, flare pistol, guns), `RivalBot` (AI climbers, a `Player` with `is_bot`), `CombatWorld`.

## Where responsibilities are mixed (see audit)
`inventory.gd` (item model + save + economy hooks), `audio_manager.gd` (music + footsteps + ambience + input polling), `camp_builder.gd` (796 lines of scene dressing), `climber.gd` and `player_combat.gd` (over 600 lines).

## Persistence
Seven ConfigFile files in `user://`: profile, learning, settings, audio, map, progress, records. No versioning, saves are not atomic, a corrupt file is treated as missing. Quest state is not saved.
