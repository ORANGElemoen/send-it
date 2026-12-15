@tool
class_name MapStages
extends Node3D
## Holds every map stage (children of this node). Shows a "now entering"
## banner as you walk into a stage, and has test teleports:
## 1-5 jump to each stage, 6 to the extraction summit, 0 back to the start.

@export var player_path: NodePath
## Optional: turns the camera to face the stage after a teleport.
@export var camera_rig_path: NodePath

var _player: Player
var _start := Vector3.ZERO
var _current: MapStage
var _check_t := 0.0
var _banner: Label
var _sub: Label
var _banner_t := 0.0
## Floating name and distance of each stage, so you can find your way on foot.
var _pointers: Dictionary[MapStage, Label3D] = {}


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_player = get_node_or_null(player_path) as Player
	if _player != null:
		_start = _player.global_position
	_build_banner()
	_build_pointers()


func stages() -> Array[MapStage]:
	var list: Array[MapStage] = []
	for child in get_children():
		if child is MapStage:
			list.append(child)
	return list


## The stage around a point, or null in the open canyon.
func stage_at(pos: Vector3) -> MapStage:
	for s in stages():
		var d := Vector2(pos.x - s.global_position.x, pos.z - s.global_position.z).length()
		if d < s.radius:
			return s
	return null


## Teleport the player for testing. index 0-4 = stages, -1 = back to the start.
func teleport(index: int) -> void:
	if _player == null or _player.climbing:
		return
	var list := stages()
	var target := _start
	var facing := 0.0
	if index >= 0 and index < list.size():
		target = list[index].spawn_point()
		facing = list[index].global_rotation.y
	_player.global_position = target
	_player.velocity = Vector3.ZERO
	var rig := get_node_or_null(camera_rig_path)
	if rig != null and "yaw" in rig:
		rig.set("yaw", facing)


## Drop the player on top of the extraction tower to look around.
func teleport_summit() -> void:
	if _player == null or _player.climbing:
		return
	for s in stages():
		if s.has_method("summit_point"):
			_player.global_position = s.call("summit_point")
			_player.velocity = Vector3.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key := (event as InputEventKey).keycode
	if key >= KEY_1 and key <= KEY_5:
		teleport(key - KEY_1)
	elif key == KEY_6:
		teleport_summit()
	elif key == KEY_0:
		teleport(-1)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _player == null:
		return
	_check_t -= delta
	if _check_t <= 0.0:
		_check_t = 0.3
		_update_pointers()
		var s := stage_at(_player.global_position)
		if s != _current:
			_current = s
			if s != null:
				_banner.text = s.stage_name.to_upper()
				_sub.text = s.blurb
				_banner_t = 3.5
	if _banner_t > 0.0:
		_banner_t -= delta
	var a := clampf(_banner_t, 0.0, 1.0)
	_banner.modulate.a = a
	_sub.modulate.a = a


func _build_pointers() -> void:
	for s in stages():
		var l := Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.fixed_size = true
		l.no_depth_test = true
		l.pixel_size = 0.0007
		l.font_size = 40
		l.outline_size = 12
		l.modulate = Color("fff3e0")
		l.outline_modulate = Color("5a2e1a")
		add_child(l)
		l.global_position = s.global_position + Vector3.UP * 9.0
		_pointers[s] = l


func _update_pointers() -> void:
	for s in _pointers:
		var d := Vector2(_player.global_position.x - s.global_position.x, _player.global_position.z - s.global_position.z).length()
		_pointers[s].visible = d > s.radius + 4.0 and not _player.climbing
		_pointers[s].text = "%s\n%d m" % [s.stage_name, roundi(d)]


func _build_banner() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	box.offset_top = 70.0
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(box)
	_banner = _label(40, Color("fff3e0"))
	_sub = _label(20, Color("f2c14e"))
	box.add_child(_banner)
	box.add_child(_sub)


func _label(size: int, col: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color("5a2e1a"))
	l.add_theme_constant_override("outline_size", 8)
	l.modulate.a = 0.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
