class_name Tuning
extends Resource
## Every number that shapes how climbing feels lives here.
## Edit tuning.tres in the Inspector, or press F1 in game to tweak live and save.

@export_group("Grip")
## Full grip stamina.
@export_range(10, 300, 1) var max_grip: float = 100.0
## Grip lost per second while hanging on an EDGE (other holds scale this).
@export_range(0, 50, 0.5) var hang_drain_per_sec: float = 8.0
## Grip spent per move (scaled by how far you reach).
@export_range(0, 40, 0.5) var reach_cost: float = 3.5
## Grip spent to dyno (jump from a hold).
@export_range(0, 80, 1) var dyno_cost: float = 20.0
## Grip spent to catch a hold while airborne (scaled by speed).
@export_range(0, 60, 1) var catch_cost: float = 14.0
## Grip regained per second while standing on a ledge or the ground.
@export_range(0, 150, 1) var ledge_recover_per_sec: float = 40.0
## Grip regained per second while resting (not moving) on a JUG.
@export_range(0, 40, 0.5) var jug_recover_per_sec: float = 7.0
## Seconds you must stay still on a jug before you start to recover.
@export_range(0, 3, 0.05) var shake_out_delay: float = 0.7
## Extra drain per kg carried: 0.04 means 10 kg drains 40% faster.
@export_range(0, 0.15, 0.005) var weight_drain_per_kg: float = 0.04
## Below this share of grip the climber shakes and the bar turns red.
@export_range(0, 0.6, 0.01) var pump_warning: float = 0.3

@export_group("Hold drain multipliers")
@export_range(0, 3, 0.05) var jug_drain: float = 0.35
@export_range(0, 3, 0.05) var edge_drain: float = 1.0
@export_range(0, 3, 0.05) var crimp_drain: float = 1.9
@export_range(0, 3, 0.05) var sloper_drain: float = 1.4

@export_group("Reach")
## Furthest hold you can reach in pixels (40 px = 1 m).
@export_range(40, 300, 1) var max_reach: float = 150.0
## Seconds a full-length reach takes. Short reaches are quicker.
@export_range(0.03, 0.8, 0.01) var reach_time: float = 0.2
## How wide the aim cone is: 1 = dead straight only, 0 = 90 degrees either side.
@export_range(-0.5, 0.95, 0.05) var aim_cone_dot: float = 0.3
## How much the aim prefers holds straight ahead over closer holds off to the side.
@export_range(0, 6, 0.1) var aim_angle_weight: float = 2.0
## Pause after a move before holding a direction repeats it.
@export_range(0, 0.5, 0.01) var move_repeat_delay: float = 0.05

@export_group("Air")
@export_range(200, 5000, 10) var gravity: float = 1800.0
## Launch speed of a dyno. Apex height is speed^2 / (2 * gravity).
@export_range(100, 2000, 10) var dyno_speed: float = 860.0
## Jump speed off a ledge or the ground.
@export_range(100, 1500, 10) var jump_speed: float = 560.0
@export_range(20, 600, 5) var walk_speed: float = 200.0
## Sideways steering while airborne, in px/s^2.
@export_range(0, 4000, 10) var air_control: float = 900.0
## How close the hand must pass to a hold to catch it.
@export_range(5, 100, 1) var catch_radius: float = 34.0
## You can only catch while rising slower than this (the dyno "deadpoint").
@export_range(0, 1500, 10) var catch_max_rise_speed: float = 320.0
@export_range(200, 4000, 10) var max_fall_speed: float = 1500.0
## Falls longer than this (px) stun you on landing.
@export_range(40, 2000, 10) var hard_landing_px: float = 280.0
@export_range(0, 3, 0.05) var stun_time: float = 0.6

@export_group("Feel")
## Spring that swings the body back under the hand.
@export_range(10, 600, 5) var body_spring: float = 140.0
@export_range(0, 40, 0.5) var body_damping: float = 8.0
## How hard a move kicks the body into a swing.
@export_range(0, 600, 5) var swing_kick: float = 160.0
@export_range(0, 1, 0.05) var landing_shake: float = 0.45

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
