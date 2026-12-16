class_name Headlamp
extends Node
## The headlamp: L turns it on if you carry one (the "headlamp" item). It shines
## where the camera looks, from your head, and runs on batteries: each "battery"
## item gives tuning.battery_seconds of light and the next one goes in by itself
## when the last runs flat. Underground (see Underground) it's the only light. Its status lives on the
## climbing watch (ClimbWatch).
## Added by Expedition.attach.

signal toggled(on: bool)

## Charge left in the battery that's in the lamp, in seconds. Static so it
## survives a scene change (going back to camp and out again).
static var charge := 0.0

var player: Player
var tuning: Tuning = preload("res://tuning/tuning.tres")
var on := false

var _light: SpotLight3D
var _bulb: OmniLight3D
var _toast_t := 0.0
var _toast := ""


func _ready() -> void:
	add_to_group(&"headlamp")
	_light = SpotLight3D.new()
	_light.name = "HeadlampBeam"
	_light.top_level = true
	_light.light_color = Color("fff1d6")
	_light.shadow_enabled = true
	_light.visible = false
	add_child(_light)
	# A little spill around you so your hands and the wall nearby show.
	_bulb = OmniLight3D.new()
	_bulb.top_level = true
	_bulb.light_color = Color("fff1d6")
	_bulb.omni_range = 4.0
	_bulb.light_energy = 0.35
	_bulb.visible = false
	add_child(_bulb)


## The Inventory autoload (reached by path so this script compiles in tests).
func _inv() -> Node:
	return get_node(^"/root/Inventory")


func has_lamp() -> bool:
	return _inv().carried_count(&"headlamp") > 0


func batteries() -> int:
	return _inv().carried_count(&"battery")


## Turns the lamp on or off. Returns whether it's on afterwards.
func toggle() -> bool:
	if on:
		_set_on(false)
	elif not has_lamp():
		_show_toast("No headlamp. Buy one at Base Camp or find one")
	elif charge <= 0.0 and not _swap_battery():
		_show_toast("Headlamp needs batteries")
	else:
		_set_on(true)
	return on


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"headlamp") and not event.is_echo():
		toggle()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if on:
		if not has_lamp():
			_set_on(false)
		else:
			charge -= delta
			if charge <= 0.0 and not _swap_battery():
				charge = 0.0
				_set_on(false)
				_show_toast("Headlamp battery flat")
	if on:
		_aim()
	_toast_t -= delta


func _swap_battery() -> bool:
	if not _inv().consume_carried(&"battery"):
		return false
	charge += tuning.battery_seconds
	return true


func _set_on(value: bool) -> void:
	on = value
	_light.visible = on
	_bulb.visible = on
	if on:
		_light.spot_range = tuning.headlamp_range
		_light.spot_angle = tuning.headlamp_angle
		_light.light_energy = tuning.headlamp_energy
		_aim()
	toggled.emit(on)


## From the head, along the camera's view.
func _aim() -> void:
	if player == null:
		return
	var head := player.global_position + Vector3.UP * 1.65
	var cam := get_viewport().get_camera_3d()
	var dir := -player.global_basis.z
	if cam != null:
		dir = -cam.global_basis.z
	# A flicker as the battery runs out.
	var weak := charge < 15.0 and batteries() == 0
	_light.light_energy = tuning.headlamp_energy * (randf_range(0.5, 1.0) if weak else 1.0)
	_light.global_position = head + dir * 0.3
	if absf(dir.normalized().y) < 0.99:
		_light.look_at(head + dir * 10.0, Vector3.UP)
	_bulb.global_position = head + dir * 0.6


func _show_toast(text: String) -> void:
	_toast = text
	_toast_t = 2.5


## The short message to show on the climbing watch ("Headlamp battery flat"), or "".
func toast_text() -> String:
	return _toast if _toast_t > 0.0 else ""
