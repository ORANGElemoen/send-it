@tool
class_name MapStages
extends Node3D
## Holds every map stage (children of this node). Floats a marker with the
## distance over each stage (same icons as the compass), and has test teleports:
## Ctrl + 1-5 jump to each stage, Ctrl + 6 to the extraction summit, Ctrl + 0 back to the start.
## (Plain 1-5 pick hotbar slots.)

@export var player_path: NodePath
## Optional: turns the camera to face the stage after a teleport.
@export var camera_rig_path: NodePath

var _player: Player
var _start := Vector3.ZERO
## Floating icon and distance of each stage, so you can find your way on foot.
var _pointers: Dictionary[MapStage, Control] = {}
## True after the summit teleport, until you're back near the ground, so a
## test teleport never counts as extracting.
var _summit_preview := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_player = get_node_or_null(player_path) as Player
	if _player != null:
		_start = _player.global_position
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
	_player.teleport(target)
	var rig := get_node_or_null(camera_rig_path)
	if rig != null and "yaw" in rig:
		rig.set("yaw", facing)


## Drop the player on top of the extraction tower to look around. This does
## not extract: you have to climb there for that.
func teleport_summit() -> void:
	if _player == null or _player.climbing:
		return
	for s in stages():
		if s.has_method("summit_point"):
			_summit_preview = true
			_player.teleport(s.call("summit_point"))


## True when pos is standing on top of an extraction route (and didn't get
## there by the summit teleport).
func is_extraction_top(pos: Vector3) -> bool:
	if _summit_preview:
		return false
	for node in get_tree().get_nodes_in_group("climb_faces"):
		var face := node as ClimbFace
		if face == null or not face.is_extraction:
			continue
		var top := face.top_point()
		if pos.y > top.y - 0.5 and Vector2(pos.x - top.x, pos.z - top.z).length() < 7.0:
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not (event is InputEventKey) or not event.pressed or event.echo \
			or not (event as InputEventKey).ctrl_pressed:
		return
	var key := (event as InputEventKey).keycode
	if key >= KEY_1 and key <= KEY_5:
		teleport(key - KEY_1)
	elif key == KEY_6:
		teleport_summit()
	elif key == KEY_0:
		teleport(-1)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or _player == null:
		return
	_update_pointers()
	if _summit_preview and _player.global_position.y < 1.0:
		_summit_preview = false


func _build_pointers() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	for s in stages():
		var extraction := s.has_method("summit_point")
		var mark := Control.new()
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(mark)
		var icon := TextureRect.new()
		icon.texture = UiStyle.icon("ui_best" if extraction else "ui_height")
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.size = Vector2(36, 36)
		icon.position = Vector2(-18, -36)
		mark.add_child(icon)
		var l := Label.new()
		l.name = "Distance"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 16)
		l.add_theme_color_override("font_color", Color("fff3e0"))
		l.add_theme_color_override("font_outline_color", Color(0.25, 0.12, 0.07, 0.9))
		l.add_theme_constant_override("outline_size", 8)
		l.size = Vector2(100, 24)
		l.position = Vector2(-50, 0)
		mark.add_child(l)
		_pointers[s] = mark


## Markers float over the stages; ones out of view are not shown.
func _update_pointers() -> void:
	var cam := get_viewport().get_camera_3d()
	for s in _pointers:
		var mark := _pointers[s]
		var d := Vector2(_player.global_position.x - s.global_position.x, _player.global_position.z - s.global_position.z).length()
		var pos := s.global_position + Vector3.UP * 9.0
		mark.visible = cam != null and d > s.radius + 4.0 and not _player.climbing and not cam.is_position_behind(pos)
		if mark.visible:
			(mark.get_node(^"Distance") as Label).text = "%d m" % roundi(d)
			var at := cam.unproject_position(pos)
			mark.position = Vector2(at.x, maxf(at.y, 150.0))
