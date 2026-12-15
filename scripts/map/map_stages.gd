@tool
class_name MapStages
extends Node3D
## Holds every map stage (children of this node; the caves are built by the
## terrain and join in). Shows a "now entering" banner as you walk into a
## stage, small distance markers over far-off places, and has test teleports:
## Ctrl + 1-5 the stages in TELEPORTS, Ctrl + 6 the extraction summit,
## Ctrl + 7-9 the caves, Ctrl + 0 back to the start.

## Stages for keys 1-5, by name.
const TELEPORTS: Array[String] = ["Practice Slab", "Abandoned Camp", "Boulder Field", "Red Spire", "Lookout Hut"]
## Markers show for places closer than this.
const POINTER_RANGE := 450.0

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
	_build_banner()
	_build_pointers()


## Every stage: this node's children, then any other (the caves).
func stages() -> Array[MapStage]:
	var list: Array[MapStage] = []
	for child in get_children():
		if child is MapStage:
			list.append(child)
	if is_inside_tree():
		for node in get_tree().get_nodes_in_group("map_stages"):
			if node is MapStage and not list.has(node):
				list.append(node)
	return list


func stage_named(stage_name: String) -> MapStage:
	for s in stages():
		if s.stage_name == stage_name:
			return s
	return null


## What keys 1-5 and 7-9 go to, in order: the TELEPORTS stages, then the caves.
func teleport_list() -> Array[MapStage]:
	var list: Array[MapStage] = []
	for n in TELEPORTS:
		var s := stage_named(n)
		if s != null:
			list.append(s)
	for s in stages():
		if s is Cave:
			list.append(s)
	return list


## The stage around a point, or null in the open canyon.
func stage_at(pos: Vector3) -> MapStage:
	for s in stages():
		var d := Vector2(pos.x - s.global_position.x, pos.z - s.global_position.z).length()
		if d < s.radius:
			return s
	return null


## Teleport the player for testing: an index into teleport_list(), or -1 for
## back to the start.
func teleport(index: int) -> void:
	if _player == null or _player.climbing:
		return
	var list := teleport_list()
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


func _extraction_height() -> float:
	for node in get_tree().get_nodes_in_group("climb_faces"):
		var face := node as ClimbFace
		if face != null and face.is_extraction:
			return face.top_point().y
	return 0.0


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not (event is InputEventKey) or not event.pressed or event.echo \
			or not (event as InputEventKey).ctrl_pressed:
		return
	var key_event := event as InputEventKey
	if not key_event.ctrl_pressed:
		return  # plain number keys are the hotbar
	var key := key_event.keycode
	if key >= KEY_1 and key <= KEY_5:
		teleport(key - KEY_1)
	elif key >= KEY_7 and key <= KEY_9:
		teleport(TELEPORTS.size() + key - KEY_7)
	elif key == KEY_6:
		teleport_summit()
	elif key == KEY_0:
		teleport(-1)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _player == null:
		return
	_update_pointers()
	_check_t -= delta
	if _check_t <= 0.0:
		_check_t = 0.3
		if _summit_preview and (_player.climbing or _player.global_position.y < _extraction_height() - 20.0):
			_summit_preview = false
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
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	for s in stages():
		if not s.show_pointer:
			continue
		# A small coloured marker with the distance under it, no name.
		var box := Control.new()
		box.size = Vector2(80, 40)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var gem := ColorRect.new()
		gem.color = _marker_color(s)
		gem.size = Vector2(11, 11)
		gem.pivot_offset = gem.size * 0.5
		gem.rotation = PI * 0.25
		gem.position = Vector2(40 - 5.5, 2)
		box.add_child(gem)
		var l := Label.new()
		l.name = "Distance"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 14)
		l.add_theme_color_override("font_color", Color("fff3e0"))
		l.add_theme_color_override("font_outline_color", Color(0.25, 0.12, 0.07, 0.9))
		l.add_theme_constant_override("outline_size", 6)
		l.position = Vector2(0, 16)
		l.size = Vector2(80, 22)
		box.add_child(l)
		layer.add_child(box)
		_pointers[s] = box


## Caves blue, the extraction green, everything else warm orange.
func _marker_color(s: MapStage) -> Color:
	if s is Cave:
		return Color("7fd8ff")
	if s == stage_named("Extraction Tower"):
		return Color("6fdc8c")
	return Color("ffb347")


## Markers float over the stages; ones out of view are not shown.
func _update_pointers() -> void:
	var cam := get_viewport().get_camera_3d()
	for s in _pointers:
		var box := _pointers[s]
		var d := Vector2(_player.global_position.x - s.global_position.x, _player.global_position.z - s.global_position.z).length()
		var pos := s.global_position + Vector3.UP * 9.0
		box.visible = cam != null and d > s.radius + 4.0 and d < POINTER_RANGE and not _player.climbing and not cam.is_position_behind(pos)
		if box.visible:
			(box.get_node("Distance") as Label).text = "%d m" % roundi(d)
			var at := cam.unproject_position(pos) - Vector2(40, 10)
			box.position = Vector2(at.x, maxf(at.y, 70.0))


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
