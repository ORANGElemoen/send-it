class_name Underground
extends Node
## Turns the daylight off when you go underground (into a cave's dark pitch),
## so only your headlamp and the odd glowing crystal light the way. Fades the
## sun, the sky's ambient light and the fog over about a second. Made by MapStages.

var player: Node3D
var stages: MapStages
var tuning: Tuning = preload("res://tuning/tuning.tres")
## 0 in daylight, 1 fully underground.
var dark := 0.0

var _env: Environment
var _sun: DirectionalLight3D
var _base := {}


func _ready() -> void:
	add_to_group(&"underground_fx")


func is_underground(pos: Vector3) -> bool:
	if stages == null:
		return false
	for s in stages.stages():
		if s is Cave and (s as Cave).is_underground(pos):
			return true
	return false


func _process(delta: float) -> void:
	if player == null:
		return
	var target := 1.0 if is_underground(player.global_position) else 0.0
	dark = move_toward(dark, target, delta * 1.2)
	# With a day-night cycle running, it dims the light itself (it asks us for `dark`).
	if get_tree().get_first_node_in_group(&"day_night") != null:
		return
	if _env == null and not _find_lights():
		return
	var k := lerpf(1.0, tuning.underground_light, dark)
	_env.ambient_light_energy = _base.ambient * k
	_env.background_energy_multiplier = _base.background * k
	_env.fog_light_energy = _base.fog * k
	if _sun != null:
		_sun.light_energy = _base.sun * k


func _find_lights() -> bool:
	var root := get_tree().root
	var we := root.find_children("*", "WorldEnvironment", true, false)
	if we.is_empty():
		return false
	_env = (we[0] as WorldEnvironment).environment
	var suns := root.find_children("*", "DirectionalLight3D", true, false)
	if not suns.is_empty():
		_sun = suns[0] as DirectionalLight3D
	_base = {
		"ambient": _env.ambient_light_energy,
		"background": _env.background_energy_multiplier,
		"fog": _env.fog_light_energy,
		"sun": _sun.light_energy if _sun != null else 0.0,
	}
	return true
