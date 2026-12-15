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
@export_range(0, 80, 0.5) var climb_drain_per_sec: float = 8.0
## Share of that drain while hanging still.
@export_range(0, 1, 0.01) var hang_drain_share: float = 0.4
## Grip regained per second while hanging still with both hands on big holds.
@export_range(0, 50, 0.5) var jug_rest_per_sec: float = 8.0
## Grip regained per second while standing.
@export_range(0, 150, 1) var ledge_recover_per_sec: float = 35.0
## Extra load per kg carried: 0.04 means 10 kg is 40% more drain.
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

@export_group("Debug")
## Grip never drains. Handy for testing a route layout.
@export var infinite_grip: bool = false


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
