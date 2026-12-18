class_name Tuning
extends Resource
## Every number that shapes how moving and climbing feel lives here.
## Edit tuning.tres in the Inspector, or press F1 in game to tweak live and save.
## Distances are in metres.

@export_group("Climbing")
## How fast you climb.
@export_range(0.3, 5, 0.05) var climb_speed: float = 1.5
## How fast you speed up and slow down on the wall, m/s^2.
@export_range(1, 60, 0.5) var climb_accel: float = 9.0
## How close a wall must be for you to grab it.
@export_range(0.4, 1.5, 0.05) var climb_reach: float = 0.75
## On foot, how long you push into a wall before you start climbing it (seconds).
@export_range(0, 1, 0.01) var climb_push_time: float = 0.2
## Upward hop when you start climbing from the ground, m/s.
@export_range(0, 6, 0.1) var climb_hop: float = 2.5
## After letting go, how long before you can grab again (seconds).
@export_range(0, 2, 0.05) var regrab_delay: float = 0.4
## How long pulling up onto a ledge takes (seconds).
@export_range(0.1, 2, 0.05) var mantle_time: float = 0.55

@export_group("Loading screen")
## The loading screen stays up at least this long so the tip can be read (seconds).
@export_range(0, 6, 0.1) var loading_min_seconds: float = 1.6
## How long each tip shows before the next one (seconds).
@export_range(2, 15, 0.5) var loading_tip_seconds: float = 5.0

@export_group("Leap")
## Longest leap along the wall.
@export_range(0.5, 5, 0.1) var leap_distance: float = 2.0
@export_range(0.1, 1, 0.01) var leap_time: float = 0.34
@export_range(0, 60, 1) var leap_cost: float = 12.0
## Speed away from the wall, and upwards, when you jump off backwards.
@export_range(0, 10, 0.1) var jump_off_speed: float = 4.0

@export_group("Hands and feet")
## Longest an arm can reach from the shoulder.
@export_range(0.3, 1.5, 0.01) var arm_length: float = 0.66
## Longest a leg can reach from the hip.
@export_range(0.3, 1.6, 0.01) var leg_length: float = 0.88
## How far a hand or foot falls behind before it takes its next step.
@export_range(0.1, 0.6, 0.01) var limb_stride: float = 0.26
## How long one hand or foot step takes (seconds).
@export_range(0.04, 0.5, 0.01) var limb_step_time: float = 0.14
## Hands reach for a hold this close to where they want to go.
@export_range(0.05, 0.8, 0.01) var hold_magnet: float = 0.5

@export_group("Grip")
@export_range(10, 300, 1) var max_grip: float = 100.0
## Grip lost per second while climbing on EDGE holds.
@export_range(0, 80, 0.5) var climb_drain_per_sec: float = 9.0
## Share of that drain while hanging still.
@export_range(0, 1, 0.01) var hang_drain_share: float = 0.4
## Grip regained per second while hanging still with both hands on big holds.
@export_range(0, 50, 0.5) var jug_rest_per_sec: float = 3.0
## Grip regained per second while standing.
@export_range(0, 150, 1) var ledge_recover_per_sec: float = 25.0
## Extra load per kg carried: 0.04 means 10 kg is 40% more drain.
## Grip drain on the wall with the ice axe in hand (below 1 = easier than empty hands).
@export_range(0.5, 1.5, 0.05) var axe_hand_drain_mult: float = 0.85
## Grip drain on the wall with a gun in hand (climb with empty hands or the axe!).
@export_range(1, 3, 0.05) var gun_hand_drain_mult: float = 1.6
@export_range(0, 0.15, 0.005) var weight_drain_per_kg: float = 0.04
## Below this share of grip the hands shake and the meter turns red.
@export_range(0, 0.6, 0.01) var pump_warning: float = 0.3
## Grip needed to grab a wall again after slipping off.
@export_range(0, 60, 1) var regrab_grip: float = 10.0

@export_group("Holds")
## How tiring each kind of hold is, compared to an EDGE.
@export_range(0, 4, 0.05) var jug_drain: float = 0.45
@export_range(0, 4, 0.05) var edge_drain: float = 1.0
@export_range(0, 4, 0.05) var crimp_drain: float = 1.8
@export_range(0, 4, 0.05) var sloper_drain: float = 1.4
## Bare rock, with no hold under the hand.
@export_range(0, 6, 0.05) var rock_drain: float = 2.6

@export_group("Loose holds")
## Yellow holds crumble this long after a hand takes them (seconds).
@export_range(0.3, 4, 0.05) var loose_crumble_sec: float = 1.1
## Grip you lose when the hold you're on gives way.
@export_range(0, 60, 1) var loose_grip_hit: float = 10.0
## A crumbled hold grows back after this long (seconds).
@export_range(5, 300, 5) var loose_respawn_sec: float = 30.0

@export_group("Pitons")
## Grip it costs to hammer a piton in (X while climbing).
@export_range(0, 60, 1) var piton_grip_cost: float = 12.0
## A slip catches you at your highest piton below you, if it is no further than this
## below you (metres); further and the piton rips out. Grip you have after the catch.
@export_range(2, 40, 0.5) var piton_max_fall: float = 14.0
@export_range(0, 100, 1) var piton_catch_grip: float = 35.0
## Hanging still within piton_reach of one of your pitons gives back this much grip a
## second, so you can rest on it and climb on instead of being caught again and again.
@export_range(0, 30, 0.5) var piton_rest_per_sec: float = 4.0
## X next to one of your pitons (this close, metres) pulls it back out.
@export_range(0.3, 3, 0.1) var piton_reach: float = 1.3
## Pitons only catch you within this sideways distance (metres).
@export_range(1, 20, 0.5) var piton_max_side: float = 6.0

@export_group("Slopes")
## Steepest ground you can walk on (degrees). Anything steeper is climbed, so
## there's no slope that's neither: climbing onto gentler ground stands you up.
@export_range(30, 60, 1) var walk_max_slope_deg: float = 45.0
## Grip drain on a slab just too steep to walk, compared to a vertical wall.
## Your feet carry you on slabs, so they're easy; it rises to full drain at 90.
@export_range(0, 1, 0.01) var slab_drain_share: float = 0.25
## Sliding down a slope too steep to walk, you grab on instead of sliding off,
## if it's gentler than this (degrees).
@export_range(45, 90, 1) var slab_catch_max_deg: float = 75.0

@export_group("Air")
@export_range(1, 40, 0.5) var gravity: float = 18.0
@export_range(1, 60, 0.5) var max_fall_speed: float = 30.0
## Grip spent catching a wall after falling at 8 m/s.
@export_range(0, 80, 1) var catch_cost: float = 25.0
## Falls longer than this (metres) stun you on landing.
@export_range(0.5, 20, 0.1) var hard_landing_m: float = 4.0
@export_range(0, 3, 0.05) var stun_time: float = 0.6

@export_group("Ground")
@export_range(0.5, 6, 0.1) var ground_walk_speed: float = 1.7
@export_range(1, 10, 0.1) var ground_jog_speed: float = 3.8
@export_range(2, 14, 0.1) var ground_sprint_speed: float = 6.5
@export_range(0.3, 4, 0.1) var ground_crouch_speed: float = 1.4
## How fast you speed up and slow down on the ground, m/s^2.
@export_range(2, 60, 1) var ground_accel: float = 20.0
@export_range(1, 12, 0.1) var jump_velocity: float = 5.5
## How fast the character turns to face where it's going.
@export_range(1, 30, 0.5) var turn_speed: float = 12.0

@export_group("Combat")
## Grip a thrown rock takes from a climber (climbers lose grip, not health).
@export_range(0, 100, 1) var rock_grip_damage: float = 30.0
## Grip an ice axe strike takes.
@export_range(0, 100, 1) var axe_grip_damage: float = 45.0
## How hard an axe strike shoves a climber along the wall (m/s).
@export_range(0, 6, 0.1) var axe_shove: float = 2.5
## After a hit you can't be hit again for this long.
@export_range(0, 5, 0.1) var hit_cooldown_sec: float = 1.0
## Grip it costs you to throw or swing while hanging on a wall.
@export_range(0, 50, 1) var wall_attack_cost: float = 6.0
## How hard a hit on the ground pushes, and how long the stumble lasts.
@export_range(0, 12, 0.1) var stagger_push: float = 4.0
@export_range(0, 3, 0.05) var stagger_time: float = 0.6
## After landing from a fall you can't be hit for this long.
@export_range(0, 6, 0.1) var fall_grace_sec: float = 2.0
## Thrown rock launch speed (m/s) and gravity.
@export_range(2, 40, 0.5) var rock_speed: float = 14.0
@export_range(1, 30, 0.1) var rock_gravity: float = 9.8
## How close a rock must pass to a climber's body to hit.
@export_range(0.1, 1.5, 0.01) var rock_hit_radius: float = 0.45
## Rocks lock on to a rival within this range, and this many degrees of where you look.
@export_range(2, 40, 0.5) var rock_range: float = 16.0
@export_range(0, 60, 1) var aim_assist_deg: float = 25.0
## Rocks you carry, and the time to pick up one more on the ground.
@export_range(0, 20, 1) var rocks_max: float = 5.0
@export_range(0, 10, 0.1) var refill_sec: float = 1.0
@export_range(0, 3, 0.05) var throw_cooldown_sec: float = 0.5
## Ice axe reach from your body (metres) and time between swings.
@export_range(0.3, 3, 0.05) var axe_reach: float = 1.8
@export_range(0, 3, 0.05) var axe_cooldown_sec: float = 0.8
## How fast the swing animation plays (higher = snappier; the blade lands ~0.23 s in at 1.4).
@export_range(0.5, 3, 0.05) var axe_swing_speed: float = 1.4
## Step forward when you swing on foot (m/s).
@export_range(0, 6, 0.1) var axe_lunge: float = 2.0
## On foot the axe hits rivals within this angle of where you look.
@export_range(10, 180, 5) var axe_arc_deg: float = 75.0
## Camera shake on a heavy hit, and the freeze frame that sells it (0 = off).
@export_range(0, 0.5, 0.01) var hit_shake: float = 0.12
@export_range(0, 0.2, 0.01) var hit_stop_sec: float = 0.06
## Flare pistol: only fires standing up. Hits like a rock, from much further away.
@export_range(0, 100, 1) var gun_grip_damage: float = 40.0
@export_range(2, 80, 1) var gun_range: float = 30.0
@export_range(0.1, 5, 0.05) var gun_cooldown_sec: float = 1.2
@export_range(0, 30, 1) var gun_ammo: float = 12.0
## Flares that come with each flare pistol you pick up.
@export_range(1, 12, 1) var flares_per_pistol: float = 3.0
## How close to the crosshair line a rival's body (a capsule, head to knees) must be for a shot to hit (m).
@export_range(0.1, 1.5, 0.05) var gun_hit_radius: float = 0.4
## Magazines: rounds a full mag holds, and how long a reload takes. The rest of
## your ammo (the number on the right of the hotbar) is the reserve.
@export_range(1, 30, 1) var pistol_mag_size: float = 12.0
@export_range(1, 60, 1) var rifle_mag_size: float = 30.0
@export_range(1, 6, 1) var flare_mag_size: float = 2.0
@export_range(0.3, 5, 0.1) var pistol_reload_sec: float = 1.3
@export_range(0.3, 5, 0.1) var rifle_reload_sec: float = 2.1
@export_range(0.3, 5, 0.1) var flare_reload_sec: float = 1.6
## An empty mag starts reloading by itself after this long (if you have rounds left).
@export_range(0, 2, 0.05) var auto_reload_delay: float = 0.3
## A shot that lands on the head does this many times the damage.
@export_range(1, 3, 0.05) var headshot_mult: float = 1.5
## Camera jump per shot settles back at this speed (per second).
@export_range(2, 30, 0.5) var gun_recoil_recovery: float = 10.0
## Ground guns (pistol, rifle): hitscan along the crosshair, planted stance only.
@export_range(0, 100, 1) var pistol_grip_damage: float = 30.0
@export_range(0, 100, 1) var rifle_grip_damage: float = 22.0
@export_range(0.05, 2, 0.05) var pistol_cooldown_sec: float = 0.35
@export_range(0.04, 1, 0.01) var rifle_cooldown_sec: float = 0.13
@export_range(5, 150, 1) var pistol_range: float = 45.0
@export_range(5, 200, 1) var rifle_range: float = 80.0
## Rifle bullets wander this far off the crosshair line (degrees).
@export_range(0, 6, 0.1) var rifle_spread_deg: float = 1.0
## Bullets per pickup (a gun pickup brings this many too) and how many you can carry.
@export_range(1, 60, 1) var pistol_ammo_per_pickup: float = 12.0
@export_range(1, 90, 1) var rifle_ammo_per_pickup: float = 30.0
@export_range(6, 120, 1) var pistol_ammo_max: float = 48.0
@export_range(10, 240, 1) var rifle_ammo_max: float = 120.0
## Camera kick per shot.
@export_range(0, 0.3, 0.01) var gun_kick: float = 0.04
## Gun and ammo pickups come back this long after you take them (0 = never).
@export_range(0, 600, 5) var gun_respawn_sec: float = 180.0
## Aiming zooms the camera in (field of view x this) and moves it over your shoulder (m).
@export_range(0.3, 1, 0.05) var aim_zoom: float = 0.7
@export_range(0, 1.5, 0.05) var aim_shoulder: float = 0.55
## While aiming you can look this far up (radians), to shoot climbers above you.
@export_range(0.2, 1.4, 0.05) var aim_max_pitch: float = 1.0
## Rock and flare pistol pickups come back this long after you take them (0 = never).
@export_range(0, 300, 5) var rock_respawn_sec: float = 45.0
@export_range(0, 600, 5) var flare_respawn_sec: float = 120.0

@export_group("Rival")
## Rivals copy these two when the game starts, so press / after changing them.
@export_range(0.2, 4, 0.05) var rival_climb_speed: float = 0.9
## A rival's health. Bullets always cost health; blows on the ground too; a long fall too.
@export_range(10, 500, 5) var rival_health: float = 100.0
## Seconds after a rival dies before a new one stands at the foot of its route.
## Health a bullet takes from a rival per point of grip it would drain.
@export_range(0.1, 3, 0.05) var rival_health_per_grip: float = 0.6
@export_range(5, 600, 5) var rival_respawn_sec: float = 90.0
@export_range(0, 20, 0.5) var rival_drain_per_sec: float = 3.0
## A rival notices you this close to its wall, and leaves when you're twice as far.
@export_range(5, 60, 1) var rival_wake_range: float = 20.0
## It starts climbing this long after that, or as soon as you start.
@export_range(0, 30, 0.5) var rival_start_delay: float = 6.0
## Time between the rival's rock throws, and how long it warns you first.
@export_range(0.5, 20, 0.5) var rival_throw_cooldown: float = 5.0
@export_range(0, 3, 0.05) var rival_warn_sec: float = 0.8
## The rival throws at you when you're below it within this many metres.
@export_range(1, 20, 0.5) var rival_throw_range: float = 7.0

@export_group("Storm")
## A storm closes in on the canyon (a soft Fortnite-style zone around the open exit).
## False turns it off.
@export var storm_enabled: bool = true
## Seconds after you deploy before the storm warning, and how long the wall takes to close.
@export_range(30, 1800, 10) var storm_start_sec: float = 480.0
@export_range(30, 1200, 10) var storm_close_sec: float = 360.0
## Radius (m) of the safe zone around the exit when the storm starts, and when it has closed.
@export_range(100, 1000, 10) var storm_start_radius: float = 600.0
@export_range(20, 300, 5) var storm_end_radius: float = 60.0
## In the storm: extra grip drain (0.5 = 50% more), and how much faster rivals throw.
@export_range(0, 3, 0.05) var storm_drain_extra: float = 0.5
@export_range(1, 4, 0.1) var storm_throw_boost: float = 2.0
## In the storm you also tire and, slowly, get hurt. Per second at full depth; both grow
## towards `storm_late_factor` times as the zone closes. Health never drops below the floor.
@export_range(0, 20, 0.1) var storm_stamina_drain: float = 4.5
@export_range(0, 5, 0.05) var storm_health_drain: float = 0.6
@export_range(1, 5, 0.1) var storm_late_factor: float = 2.5
@export_range(0, 100, 1) var storm_health_floor: float = 15.0

@export_group("Race")
## A rival also climbs the Extraction Tower. Top out before it does and you earn this
## many Bolts (paid on extraction). 0 turns the prize off; the rival still races you.
@export_range(0, 1000, 10) var race_bonus_bolts: int = 100
## How fast the tower rival climbs (m/s); you climb at climb_speed. Slower than the
## other rivals, so a good run beats it. Press / after changing it.
@export_range(0.2, 4, 0.05) var race_rival_speed: float = 0.7

@export_group("Roaming rivals")
## Rivals that wander the whole map, loot chests and fight, on top of the ones waiting at the walls.
@export_range(0, 20, 1) var rival_roamers: int = 6
## A roamer sees you this close (on flat ground) and starts shooting or throwing.
@export_range(5, 80, 1) var rival_aggro_range: float = 28.0
## Roamers further than this from you stop moving (they cost physics time); they wake when you come back.
@export_range(40, 400, 5) var rival_roam_active_range: float = 150.0
## Chance a rival at a wall starts with a pistol, and a roamer with a gun.
@export_range(0, 1, 0.05) var rival_armed_chance: float = 0.5
## Seconds a rival takes to aim before its first shot at you, and its gun's slowdown vs yours.
@export_range(0.1, 3, 0.05) var rival_aim_sec: float = 1.1
@export_range(1, 6, 0.1) var rival_fire_slowdown: float = 2.5
## How often a rival's shot lands up close; it drops with distance.
@export_range(0.05, 1, 0.05) var rival_accuracy: float = 0.3
## Accuracy lost per metre of distance (0.015: at 20 m a shot lands about 30% less often).
@export_range(0, 0.05, 0.001) var rival_accuracy_falloff: float = 0.015
## Seconds a rival spends rummaging a chest or backpack.
@export_range(0.5, 10, 0.5) var rival_loot_sec: float = 2.5
## Roamers walk at this share of your jog speed.
@export_range(0.3, 1.2, 0.05) var rival_walk_scale: float = 0.85

## Armed roamers that gather around the open exit once the storm warning shows, so the
## way out is contested. They only attack when they see you. 0 turns it off.
@export_range(0, 6, 1) var rival_exit_guards: int = 2
## How far from the foot of the exit tower the guards wander (m).
@export_range(8, 80, 1) var rival_exit_guard_radius: float = 26.0

@export_group("Loot containers")
## Chests, supply crates and abandoned backpacks scattered over the map.
@export_range(0, 120, 1) var loot_containers: int = 44
## A looted container is refilled this long afterwards (0 = never).
@export_range(0, 1800, 10) var loot_respawn_sec: float = 420.0
## Multiplies the loose Bolts found in chests and backpacks (economy pass, 17 Dec).
@export_range(0.1, 2, 0.05) var loot_bolts_scale: float = 0.4
## What Juniper and your stash pay when you sell, as a share of an item's value.
@export_range(0.1, 1, 0.05) var sell_ratio: float = 0.4

@export_group("Rival duel")
## Challenge a rival at the foot of its route (E): after the countdown you race to the top.
@export_range(1, 10, 1) var duel_countdown_sec: float = 3.0
## Bolts for topping out first, paid straight away.
@export_range(0, 1000, 10) var duel_bonus_bolts: int = 80
## The duel is called off after this long, or if you walk away from the route.
@export_range(30, 600, 10) var duel_timeout_sec: float = 240.0

@export_group("Health")
@export_range(10, 500, 5) var max_health: float = 100.0
## Falls longer than this (metres) hurt.
@export_range(0.5, 30, 0.5) var fall_damage_from_m: float = 4.0
## Health lost per metre fallen beyond that.
@export_range(0, 50, 0.5) var fall_damage_per_m: float = 8.0
## Below this share of health you are injured.
@export_range(0, 1, 0.01) var injured_below: float = 0.3
## While injured, stamina comes back at this share of normal speed.
@export_range(0, 1, 0.05) var injured_regen_share: float = 0.5
## While injured, the grip cap is multiplied by this.
@export_range(0.2, 1, 0.05) var injured_grip_cap: float = 0.8
## Health a hit takes when you're on the ground (on a wall hits only drain grip).
@export_range(0, 100, 1) var rock_health_damage: float = 10.0
@export_range(0, 100, 1) var axe_health_damage: float = 20.0
@export_range(0, 100, 1) var gun_health_damage: float = 25.0
@export_range(0, 100, 1) var pistol_health_damage: float = 18.0
@export_range(0, 100, 1) var rifle_health_damage: float = 12.0

@export_group("Stamina")
@export_range(10, 500, 5) var max_stamina: float = 100.0
@export_range(0, 60, 0.5) var sprint_stamina_per_sec: float = 12.0
## Stamina drain while climbing and moving (hanging still uses hang_drain_share of it).
@export_range(0, 30, 0.1) var climb_stamina_per_sec: float = 1.5
@export_range(0, 50, 1) var jump_stamina: float = 8.0
@export_range(0, 100, 1) var stamina_regen_per_sec: float = 18.0
## Seconds of no effort before stamina starts coming back.
@export_range(0, 5, 0.1) var stamina_regen_delay: float = 0.8
## Extra stamina drain per kg on your body: 0.03 means 10 kg is 30% more.
@export_range(0, 0.15, 0.005) var stamina_per_kg: float = 0.03
## Low stamina lowers the most grip you can get back. Off since Orange asked to keep
## grip (climbing) and stamina (body) separate, 15 Dec 2026.
@export var stamina_caps_grip: bool = false
## Max grip, as a share, when stamina is empty (only with stamina_caps_grip).
@export_range(0.1, 1, 0.05) var grip_cap_at_zero_stamina: float = 0.5
## After hitting zero, no sprinting or jumping until stamina is back to this share.
@export_range(0, 1, 0.05) var exhausted_until: float = 0.2
## At or over this pack weight (kg) you can't sprint.
@export_range(1, 60, 0.5) var heavy_pack_kg: float = 18.0

@export_group("Items")
@export_range(0, 100, 1) var chalk_grip: float = 35.0
@export_range(0, 100, 1) var energy_bar_stamina: float = 50.0
@export_range(0, 100, 1) var water_stamina: float = 25.0
@export_range(0, 100, 1) var bandage_heal: float = 25.0
@export_range(0, 200, 1) var first_aid_heal: float = 60.0

@export_group("Headlamp")
## Seconds of light from one battery.
@export_range(10, 900, 5) var battery_seconds: float = 180.0
@export_range(5, 60, 1) var headlamp_range: float = 24.0
@export_range(10, 80, 1) var headlamp_angle: float = 34.0
@export_range(0.5, 16, 0.1) var headlamp_energy: float = 4.0
## How dark it gets underground: 0 pitch black, 1 as bright as outside.
@export_range(0, 1, 0.01) var underground_light: float = 0.02

@export_group("Day and night")
## Turns the day-night cycle on. Off keeps the clock where it is.
@export var day_cycle_enabled: bool = true
## Real minutes for one whole day (a raid is about 15-20).
@export_range(2, 60, 0.5) var day_length_minutes: float = 20.0
## The hour a new game starts at: 6 sunrise, 12 noon, 18 sunset, 0 midnight.
@export_range(0, 24, 0.5) var start_hour: float = 9.0
## How bright the moon's light is.
@export_range(0, 1, 0.01) var moonlight: float = 0.22
## Ambient light at night (the daylight value is the canyon's own).
@export_range(0, 1, 0.01) var night_ambient: float = 0.3
## How much thicker the fog is at night.
@export_range(1, 4, 0.1) var night_fog_boost: float = 1.5
@export_range(0, 2, 0.05) var star_brightness: float = 1.0
## Shows a plain time label under the stats panel. Off: the climbing watch shows the time
## (DayNight.clock_text(), DayNight.period_name(), DayNight.night_amount(DayNight.hour)).
@export var show_clock: bool = false
## Fireflies: how many drift around you at night (0 turns them off).
@export_range(0, 200, 1) var firefly_count: int = 90
## How many of them really light up the ground around them.
@export_range(0, 12, 1) var firefly_lights: int = 4

@export_group("Inventory")
@export_range(1, 40, 1) var pack_slots: int = 12
## Secure pouch: one small item per slot, never lost.
@export_range(0, 6, 1) var pouch_slots: int = 2
## Heaviest single item that fits in the pouch (kg).
@export_range(0, 10, 0.1) var pouch_max_kg: float = 2.0
@export_range(10, 200, 1) var stash_slots: int = 60
## Money a brand-new profile starts with.
@export_range(0, 5000, 10) var starting_bolts: int = 250
## Seconds a right-click move takes (the little load bar on the slot).
@export_range(0, 1, 0.05) var quick_move_seconds: float = 0.25
## Hold-to-use: seconds to hold the key before the item is used.
@export_range(0.1, 3, 0.1) var use_time_chalk: float = 0.5
@export_range(0.1, 5, 0.1) var use_time_food: float = 1.2
@export_range(0.1, 8, 0.1) var use_time_bandage: float = 2.0
@export_range(0.1, 12, 0.1) var use_time_first_aid: float = 4.0

@export_group("Roaming traders")
## What a trader out on the map pays for your things, as a share of what Base
## Camp pays (1.0 = the same). Above 1: the reward for selling in the wild, where
## the cash is in your pack and can be lost. Each trader adds a bit to this.
@export_range(0.5, 2.0, 0.05) var trader_pay_rate: float = 1.15
## Extra share a trader pays for the kind of thing they collect.
@export_range(0.0, 0.5, 0.05) var trader_specialty_bonus: float = 0.2
## How close you stand to talk to a trader, in metres.
@export_range(1.0, 8.0, 0.1) var trader_talk_radius: float = 3.2
## Traders never stand closer than this to each other (metres).
@export_range(40, 400, 10) var trader_spacing: float = 110.0

@export_group("Extraction finale")
## Seconds you must hold the tower's top pad after topping out before the run ends. The
## beacon is lit, so every rival and the storm can find you. 0 extracts at once.
@export_range(0, 30, 0.5) var extract_hold_sec: float = 6.0
## On the Last Pitch (the open tower) above this height, a gust of wind hits every so often.
@export_range(0, 30, 1) var finale_gust_from_m: float = 10.0
@export_range(2, 30, 0.5) var finale_gust_interval: float = 6.0
## Grip a gust takes. It never takes you below `finale_gust_floor`, so a gust alone can't throw you off.
@export_range(0, 40, 1) var finale_gust_grip: float = 10.0
@export_range(0, 60, 1) var finale_gust_floor: float = 15.0

@export_group("Canyon Shuttle")
## Bolts the shuttle driver at a road tunnel charges to drive you back to Base Camp
## early. Your pack stays yours, but it is not an extraction: no quest or record credit.
@export_range(0, 1000, 10) var shuttle_fare: int = 120
## The fare is the larger of shuttle_fare and this share of what you carry (pack, belt and pouch), so a rich haul pays more for the free ride.
@export_range(0, 0.6, 0.01) var shuttle_fare_share: float = 0.2

@export_group("Tent and learning")
## Price of your own tent at Juniper's (its chest is your stash).
@export_range(0, 5000, 10) var tent_price: int = 500
## Bolts to learn one tier 2 / tier 3 entry at the learning bench.
@export_range(0, 5000, 10) var learn_cost_tier_2: int = 150
@export_range(0, 5000, 10) var learn_cost_tier_3: int = 400
## Strong Grip: grip drain cut per level (0.1 = 10% slower).
@export_range(0, 0.4, 0.01) var strong_grip_per_level: float = 0.1
## Deep Lungs: extra max stamina per level (0.15 = +15%).
@export_range(0, 0.5, 0.01) var deep_lungs_per_level: float = 0.15
## Pack Mule: how much more you carry before a pack counts as heavy.
@export_range(0, 1, 0.05) var pack_mule_bonus: float = 0.25
## Backpack tiers. Tier 1 is the pack you start with (pack_slots, heavy_pack_kg). Tier 2 (Alpine
## pack) and tier 3 (Expedition pack, the old "big pack") are bought once at Juniper's and replace it.
## Extra slots on top of pack_slots:
@export_range(0, 12, 1) var alpine_pack_slots: int = 3
@export_range(0, 12, 1) var big_pack_slots: int = 6
## How much more you carry before the pack counts as heavy (1.35 = 35% more kg).
@export_range(1, 3, 0.05) var alpine_pack_heavy_scale: float = 1.35
@export_range(1, 3, 0.05) var big_pack_heavy_scale: float = 1.8
## How heavy your load feels for grip and stamina drain (0.85 = 15% lighter). A better pack
## carries the same kilos easier.
@export_range(0.3, 1, 0.05) var alpine_pack_load: float = 0.85
@export_range(0.3, 1, 0.05) var big_pack_load: float = 0.7
## Shoes: what each pair gives is listed per shoe in ItemDB ("shoe" entry). This scales every
## speed bonus at once (1 = as listed, 0 = shoes never make you faster).
@export_range(0.5, 2, 0.05) var shoe_speed_strength: float = 1.0
## Liquid chalk and the chalk bucket refill your grip, then lay spare grip on top as
## extra bars (the grip ring shows them as outer rings). Spare grip is spent first.
@export_range(0, 100, 1) var liquid_chalk_grip: float = 60.0
## Extra full grip bars from liquid chalk (2 bars in total with the one you refill).
@export_range(0, 6, 1) var liquid_chalk_extra_bars: int = 1
## Extra full grip bars from the chalk bucket (4 bars in total).
@export_range(0, 6, 1) var chalk_bucket_extra_bars: int = 3
@export_range(0, 100, 1) var trail_mix_stamina: float = 80.0
## Trail mix also adds bonus stamina on top of your max (spent first, doesn't regrow).
@export_range(0, 100, 1) var trail_mix_bonus_stamina: float = 30.0
## The summit ration: refills stamina, adds bonus stamina and a "second wind":
## passive stamina regen (anywhere, even on the wall) for a while.
@export_range(0, 100, 1) var summit_ration_bonus_stamina: float = 40.0
@export_range(0, 30, 0.5) var second_wind_regen_per_sec: float = 4.0
@export_range(0, 120, 1) var second_wind_seconds: float = 30.0
## The most bonus stamina you can hold.
@export_range(0, 200, 1) var bonus_stamina_max: float = 60.0
## Steel and titanium axes: grip damage multiplier and extra reach (m).
@export_range(1, 3, 0.05) var steel_axe_damage: float = 1.3
@export_range(1, 3, 0.05) var titanium_axe_damage: float = 1.6
@export_range(0, 1, 0.05) var titanium_axe_reach: float = 0.3

@export_group("Debug")
## Grip never drains. Handy for testing a route layout.
@export var infinite_grip: bool = false
## Health never drops.
@export var god_mode: bool = false
## Double-tap Space to fly like creative mode in Minecraft: hold Space to rise,
## Ctrl to sink, Shift to go faster. Double-tap Space again to land.
@export var fly_enabled: bool = false
## While flying, pass through rock, trees and walls. Off: you bump into things.
@export var noclip: bool = false
## Flying speed in m/s (before Shift).
@export_range(2, 60, 0.5) var fly_speed: float = 12.0
## How much faster Shift makes you fly.
@export_range(1, 10, 0.1) var fly_fast_multiplier: float = 3.5
## Seconds between two Space taps that count as a double-tap.
@export_range(0.15, 0.6, 0.01) var fly_double_tap_sec: float = 0.3


@export_group("Route pitches")
## How far a roof pitch leans out over you, in degrees past vertical (climbing works up to ~30).
@export_range(8, 30, 1) var roof_angle_deg: float = 25.0
## How far a slab pitch leans back, in degrees (walking starts at 45 degrees of slope, so keep this under 40).
@export_range(8, 40, 1) var slab_angle_deg: float = 24.0
## Natural rock walls: how wide the top of the rock is compared with its foot (1 = straight sides).
@export_range(0.5, 1.0, 0.02) var rock_taper: float = 0.72

## Dyno pitches: how far the catch hold is from your shoulder when you stand at the foot of the
## smooth band (metres), by grade. A leap works from 0.9 to 2.0, so the harder grades are
## close to the limit.
@export_range(0.95, 1.95, 0.05) var dyno_reach_grade_1: float = 1.2
@export_range(0.95, 1.95, 0.05) var dyno_reach_grade_2: float = 1.45
@export_range(0.95, 1.95, 0.05) var dyno_reach_grade_3: float = 1.7

## Grip drain on a surface with this outward normal, compared to a vertical
## wall: slabs are cheap, walls and overhangs cost the full amount.
func slope_drain(normal: Vector3) -> float:
	var deg := rad_to_deg(acos(clampf(normal.y, -1.0, 1.0)))
	var t := clampf(inverse_lerp(walk_max_slope_deg, 90.0, deg), 0.0, 1.0)
	return lerpf(slab_drain_share, 1.0, t * t)


## Lowest normal.y you can still stand on.
func walk_min_normal_y() -> float:
	return cos(deg_to_rad(walk_max_slope_deg))


## hold_type is a Hold.Type, or -1 for bare rock.
func drain_for(hold_type: int) -> float:
	match hold_type:
		-1:
			return rock_drain
		Hold.Type.JUG:
			return jug_drain
		Hold.Type.CRIMP:
			return crimp_drain
		Hold.Type.SLOPER:
			return sloper_drain
		_:
			return edge_drain
