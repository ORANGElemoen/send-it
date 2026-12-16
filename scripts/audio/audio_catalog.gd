class_name AudioCatalog
extends RefCounted
## Sound id -> file variations in Vertex_audio_library (the manager picks one at random).
## Add new files here when you add them to the library.

const SFX := {
	&"footsteps_sand": [
		"res://Vertex_audio_library/01_Player_Movement/SFX_Footsteps_Sand_01.wav",
		"res://Vertex_audio_library/01_Player_Movement/SFX_Movement_Footsteps_Sand_02.wav.wav",
	],
	&"footsteps_rock": [
		"res://Vertex_audio_library/01_Player_Movement/SFX_Movement_Footsteps_Rock_01.wav.wav",
		"res://Vertex_audio_library/01_Player_Movement/SFX_Movement_Footsteps_Rock_02.wav.wav",
	],
	&"jump_land_sand": [
		"res://Vertex_audio_library/01_Player_Movement/SFX_Movement_Jump_Land_Sand_01.wav.wav",
		"res://Vertex_audio_library/01_Player_Movement/SFX_Movement_Jump_Land_Sand_02.wav.wav",
	],
	&"sprint_sand": [
		"res://Vertex_audio_library/01_Player_Movement/SFX_Movement_Sprint_Sand_01.wav.wav",
		"res://Vertex_audio_library/01_Player_Movement/SFX_Movement_Sprint_Sand_02.wav.wav",
	],
	&"climbing_chalk_apply": [
		"res://Vertex_audio_library/02_Climbing/SFX_Climbing_Chalk_Apply_01.wav.wav",
		"res://Vertex_audio_library/02_Climbing/SFX_Climbing_Chalk_Apply_02.wav.wav",
	],
	&"climbing_hand_grip_rock": [
		"res://Vertex_audio_library/02_Climbing/SFX_Climbing_Hand_Grip_Rock_01.wav.wav",
		"res://Vertex_audio_library/02_Climbing/SFX_Climbing_Hand_Grip_Rock_02.wav.wav",
	],
	&"climbing_iceaxe_impact_rock": [
		"res://Vertex_audio_library/02_Climbing/SFX_Climbing_IceAxe_Impact_Rock_01.wav.wav",
		"res://Vertex_audio_library/02_Climbing/SFX_Climbing_IceAxe_Impact_Rock_02.wav.wav",
	],
	&"climbing_pull_up": [
		"res://Vertex_audio_library/02_Climbing/SFX_Climbing_Pull_Up_01.wav.wav",
		"res://Vertex_audio_library/02_Climbing/SFX_Climbing_Pull_Up_02.wav.wav",
	],
	&"climbing_rope_tension": [
		"res://assets/third_party/sonniss_gdc2026/carabiner_rope_flick.wav",
		"res://Vertex_audio_library/02_Climbing/SFX_Climbing_Rope_Tension_01.wav.wav",
		"res://Vertex_audio_library/02_Climbing/SFX_Climbing_Rope_Tension_02.wav.wav",
	],
	&"climbing_slip_rock": [
		"res://Vertex_audio_library/02_Climbing/SFX_Climbing_Slip_Rock_01.wav.wav",
		"res://Vertex_audio_library/02_Climbing/SFX_Climbing_Slip_Rock_2.wav.wav",
	],
	&"inventory_backpack_open": [
		"res://Vertex_audio_library/03_Loot_Inventory/SFX_Inventory_Backpack_Open_01.wav.wav",
		"res://Vertex_audio_library/03_Loot_Inventory/SFX_Inventory_Backpack_Open_02.wav.wav",
	],
	&"inventory_equip_gear": [
		"res://assets/third_party/sonniss_gdc2026/carabiner_lock.wav",
		"res://Vertex_audio_library/03_Loot_Inventory/SFX_Inventory_Equip_Gear_01.wav.wav",
		"res://Vertex_audio_library/03_Loot_Inventory/SFX_Inventory_Equip_Gear_02.wav.wav",
	],
	&"inventory_item_inspect": [
		"res://Vertex_audio_library/03_Loot_Inventory/SFX_Inventory_Item_Inspect_01.wav.wav",
	],
	&"loot_pickup_common": [
		"res://Vertex_audio_library/03_Loot_Inventory/SFX_Loot_Pickup_Common_01.wav.wav",
		"res://Vertex_audio_library/03_Loot_Inventory/SFX_Loot_Pickup_Common_02.wav.wav",
	],
	&"loot_pickup_rare": [
		"res://Vertex_audio_library/03_Loot_Inventory/SFX_Loot_Pickup_Rare_01.wav.wav",
		"res://Vertex_audio_library/03_Loot_Inventory/SFX_Loot_Pickup_Rare_02.wav.wav",
	],
	&"environment_abandoned_camp": [
		"res://Vertex_audio_library/04_Environment/AMB_Environment_Abandoned_Camp_01.wav.wav",
		"res://Vertex_audio_library/04_Environment/AMB_Environment_Abandoned_Camp_02.wav.wav",
	],
	&"environment_canyon_wind": [
		"res://Vertex_audio_library/04_Environment/AMB_Environment_Canyon_Wind_01.wav.wav",
		"res://Vertex_audio_library/04_Environment/AMB_Environment_Canyon_Wind_02.wav.wav",
	],
	&"environment_desert_birds": [
		"res://Vertex_audio_library/04_Environment/AMB_Environment_Desert_Birds_01.wav.wav",
		"res://Vertex_audio_library/04_Environment/AMB_Environment_Desert_Birds_02.wav.wav",
	],
	&"combat_elimination": [
		"res://Vertex_audio_library/05_Combat/SFX_Combat_Elimination_01.wav.wav",
	],
	&"combat_enemy_proximity": [
		"res://Vertex_audio_library/05_Combat/SFX_Combat_Enemy_Proximity_01.wav.wav",
		"res://Vertex_audio_library/05_Combat/SFX_Combat_Enemy_Proximity_02.wav.wav",
	],
	&"combat_player_fall": [
		"res://Vertex_audio_library/05_Combat/SFX_Combat_Player_Fall_01.wav.wav",
		"res://Vertex_audio_library/05_Combat/SFX_Combat_Player_Fall_02.wav.wav",
	],
	&"combat_player_hit": [
		"res://Vertex_audio_library/05_Combat/SFX_Combat_Player_Hit_01.wav.wav",
		"res://Vertex_audio_library/05_Combat/SFX_Combat_Player_Hit_02.wav.wav",
	],
	&"combat_projectile_incoming": [
		"res://Vertex_audio_library/05_Combat/SFX_Combat_Projectile_Incoming_01.wav.wav",
		"res://Vertex_audio_library/05_Combat/SFX_Combat_Projectile_Incoming_02.wav.wav",
	],
	&"extraction_beacon_activate": [
		"res://Vertex_audio_library/06_Extraction/SFX_Extraction_Beacon_Activate_01.wav.wav",
	],
	&"extraction_countdown": [
		"res://Vertex_audio_library/06_Extraction/SFX_Extraction_Countdown_01.wav.wav",
		"res://Vertex_audio_library/06_Extraction/SFX_Extraction_Countdown_02.wav.wav",
	],
	&"extraction_route_complete": [
		"res://Vertex_audio_library/06_Extraction/SFX_Extraction_Route_Complete_01.wav.wav",
		"res://Vertex_audio_library/06_Extraction/SFX_Extraction_Route_Complete_02.wav.wav",
		"res://Vertex_audio_library/06_Extraction/SFX_Extraction_Route_Complete_03.wav.wav",
	],
	&"extraction_success": [
		"res://Vertex_audio_library/06_Extraction/SFX_Extraction_Success_01.wav.wav",
	],
	&"ui_click": ["res://assets/third_party/sonniss_gdc2026/ui_click.wav"],
	&"ui_accept": ["res://assets/third_party/sonniss_gdc2026/ui_accept.wav"],
	&"ui_deny": ["res://assets/third_party/sonniss_gdc2026/ui_deny.wav"],
	&"ui_ting_coins": ["res://assets/third_party/sonniss_gdc2026/ui_ting_coins.wav"],
	&"axe_swing_metal_hit": ["res://assets/third_party/sonniss_gdc2026/axe_swing_metal_hit.wav"],
	&"player_cloth": ["res://assets/third_party/sonniss_gdc2026/cloth_1.wav", "res://assets/third_party/sonniss_gdc2026/cloth_2.wav"],
	&"player_pad_land": ["res://assets/third_party/sonniss_gdc2026/cloth_pat.wav"],
	&"item_velcro": ["res://assets/third_party/sonniss_gdc2026/velcro_rip.wav"],
	&"headlamp_switch": ["res://assets/third_party/sonniss_gdc2026/switch_click.wav"],
	&"page_turn": ["res://assets/third_party/sonniss_gdc2026/page_turn_1.wav", "res://assets/third_party/sonniss_gdc2026/page_turn_2.wav"],
	&"inventory_close": ["res://assets/third_party/sonniss_gdc2026/bag_close.wav"],
	&"camp_fire": ["res://assets/third_party/sonniss_gdc2026/campfire_loop.wav"],
	&"tent_cot_rest": ["res://assets/third_party/sonniss_gdc2026/cot_creak.wav"],
	&"pistol_shot": ["res://assets/third_party/free_firearm_library/pistol_shot_1.wav", "res://assets/third_party/free_firearm_library/pistol_shot_2.wav", "res://assets/third_party/free_firearm_library/pistol_shot_3.wav", "res://assets/third_party/free_firearm_library/pistol_shot_4.wav"],
	&"pistol_shot_far": ["res://assets/third_party/free_firearm_library/pistol_shot_far.wav"],
	&"rifle_shot": ["res://assets/third_party/free_firearm_library/rifle_shot_1.wav", "res://assets/third_party/free_firearm_library/rifle_shot_2.wav", "res://assets/third_party/free_firearm_library/rifle_shot_3.wav", "res://assets/third_party/free_firearm_library/rifle_shot_4.wav"],
	&"rifle_shot_far": ["res://assets/third_party/free_firearm_library/rifle_shot_far.wav"],
	&"bullet_hit_body": ["res://assets/third_party/sonniss_gdc2026/bullet_hit_body.wav"],
	&"rock_fall": ["res://assets/third_party/oga_rock_sounds/bfh1_rock_falling_01.ogg", "res://assets/third_party/oga_rock_sounds/bfh1_rock_falling_02.ogg", "res://assets/third_party/oga_rock_sounds/bfh1_rock_falling_03.ogg", "res://assets/third_party/oga_rock_sounds/bfh1_rock_falling_04.ogg", "res://assets/third_party/oga_rock_sounds/bfh1_rock_falling_05.ogg", "res://assets/third_party/oga_rock_sounds/bfh1_rock_falling_06.ogg", "res://assets/third_party/oga_rock_sounds/bfh1_rock_falling_07.ogg", "res://assets/third_party/oga_rock_sounds/bfh1_rock_falling_08.ogg", "res://assets/third_party/oga_rock_sounds/bfh1_rock_falling_09.ogg"],
	&"rock_break": ["res://assets/third_party/oga_rock_sounds/bfh1_rock_breaking_01.ogg", "res://assets/third_party/oga_rock_sounds/bfh1_rock_breaking_02.ogg", "res://assets/third_party/oga_rock_sounds/bfh1_rock_breaking_03.ogg"],
	&"rock_hit": ["res://assets/third_party/oga_rock_sounds/bfh1_rock_hit_01.ogg"],
	&"boulder_drop": ["res://assets/third_party/oga_rock_sounds/boulder_drop.ogg"],
	&"boulder_move": ["res://assets/third_party/oga_rock_sounds/boulder_move.ogg"],
	&"bullet_hit_rock": ["res://assets/third_party/sonniss_gdc2026/bullet_hit_rock.wav"],
	&"gun_dry_click": ["res://assets/third_party/sonniss_gdc2026/gun_dry_click.wav"],
}

## Soundtrack, named for where each plays.
const MUSIC := {
	&"menu": "res://Vertex_audio_library/07_Soundtrack/01_Canyon Dreams_mainmenu_lobby.mp3",
	&"explore": "res://Vertex_audio_library/07_Soundtrack/02_Into the Wild_Exploration.mp3",
	&"climb": "res://Vertex_audio_library/07_Soundtrack/03_Hold On_Climbing.mp3",
	&"rival": "res://Vertex_audio_library/07_Soundtrack/04_Rival on the Ridge_PVP.mp3",
	&"extraction": "res://Vertex_audio_library/07_Soundtrack/05_Send the Route_Extraction.mp3",
	&"elimination": "res://Vertex_audio_library/07_Soundtrack/06_Lost Expedition_Death_Elimination.mp3",
}
