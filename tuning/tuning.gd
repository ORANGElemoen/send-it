class_name Tuning
extends Resource
## Every number that shapes how climbing feels lives here.
## Edit tuning.tres in the Inspector, or press F1 in game to tweak live and save.
## Distances are in metres.

@export_group("Body")
## Longest an arm can reach from the shoulder.
@export_range(0.3, 1.5, 0.01) var arm_length: float = 0.66
## Longest a leg can reach from the hip.
@export_range(0.3, 1.6, 0.01) var leg_length: float = 0.88
## How fast the body moves to where your holds put it (higher = snappier).
@export_range(0.5, 30, 0.1) var body_follow: float = 5.0
## How fast a lifted hand or foot travels, metres per second.
@export_range(0.5, 20, 0.1) var limb_speed: float = 5.0
## How far a moving hand or foot moves per pixel of mouse motion.
@export_range(0.0005, 0.02, 0.0005) var mouse_sensitivity: float = 0.004
## How much the feet pull the body up compared to the hands.
@export_range(0.1, 4, 0.05) var foot_weight: float = 1.0
## With feet on, how much the hands still pull the body towards them.
@export_range(0, 1, 0.01) var hand_pull_with_feet: float = 0.15

@export_group("Grip")
## Each hand's grip stamina.
@export_range(10, 300, 1) var max_grip: float = 100.0
## Grip lost per second by a hand holding the whole body on an EDGE.
@export_range(0, 80, 0.5) var hang_drain_per_sec: float = 16.0
## Grip spent each time a hand grabs a hold.
@export_range(0, 40, 0.5) var grab_cost: float = 4.0
## Grip a free hand regains per second (shaking out, chalking up).
@export_range(0, 80, 0.5) var free_hand_recover_per_sec: float = 9.0
## Grip regained per second by both hands while standing on a ledge.
@export_range(0, 150, 1) var ledge_recover_per_sec: float = 35.0
## Share of body weight each foot on a hold takes off the hands.
@export_range(0, 0.5, 0.01) var foot_support: float = 0.3
## Extra load per kg carried: 0.04 means 10 kg is 40% more drain.
@export_range(0, 0.15, 0.005) var weight_drain_per_kg: float = 0.04
## Below this share of grip a hand shakes and its bar turns red.
@export_range(0, 0.6, 0.01) var pump_warning: float = 0.3

@export_group("Holds")
@export_range(0, 3, 0.05) var jug_drain: float = 0.45
@export_range(0, 3, 0.05) var edge_drain: float = 1.0
@export_range(0, 3, 0.05) var crimp_drain: float = 1.8
@export_range(0, 3, 0.05) var sloper_drain: float = 1.4
## How close to a hold you must release to grab it (scaled per hold type).
@export_range(0.02, 0.5, 0.01) var snap_radius: float = 0.14

@export_group("Air")
@export_range(1, 40, 0.5) var gravity: float = 18.0
@export_range(1, 60, 0.5) var max_fall_speed: float = 30.0
## How close a hand must be to a hold to catch it while falling.
@export_range(0.05, 1, 0.01) var catch_radius: float = 0.3
## Grip spent catching a hold mid-fall.
@export_range(0, 80, 1) var catch_cost: float = 25.0
## Falls longer than this (metres) stun you on landing.
@export_range(0.5, 20, 0.1) var hard_landing_m: float = 2.5
@export_range(0, 3, 0.05) var stun_time: float = 0.8
## Walking speed on ledges and the ground.
@export_range(0.2, 6, 0.1) var walk_speed: float = 1.6

@export_group("Ground")
@export_range(0.5, 6, 0.1) var ground_walk_speed: float = 1.7
@export_range(1, 10, 0.1) var ground_jog_speed: float = 3.8
@export_range(2, 14, 0.1) var ground_sprint_speed: float = 6.5
@export_range(0.3, 4, 0.1) var ground_crouch_speed: float = 1.4
## How fast you speed up and slow down on the ground, m/s^2.
@export_range(2, 60, 1) var ground_accel: float = 20.0
@export_range(1, 12, 0.1) var jump_velocity: float = 5.0
## How fast the character turns to face where it's going.
@export_range(1, 30, 0.5) var turn_speed: float = 12.0
## How close to the wall you must be to start climbing (metres).
@export_range(0.3, 3, 0.05) var climb_start_distance: float = 1.2

@export_group("Debug")
## Grip never drains. Handy for testing a route layout.
@export var infinite_grip: bool = false


func drain_for(hold_type: int) -> float:
	match hold_type:
		Hold.Type.JUG:
			return jug_drain
		Hold.Type.CRIMP:
			return crimp_drain
		Hold.Type.SLOPER:
			return sloper_drain
		_:
			return edge_drain
