@tool
class_name MapStages
extends Node3D
## Holds every map stage (children of this node; the caves are built by the
## terrain and join in). Floats a marker with the distance over each stage
## (same icons as the compass), and has test teleports:
## Ctrl + 1-5 the stages in TELEPORTS, Ctrl + 6 the extraction summit,
## Ctrl + 7-9 the caves, Ctrl + 0 back to the start. (Plain 1-5 pick hotbar slots.)

## Stages for keys 1-5, by name.
const TELEPORTS: Array[String] = ["Practice Slab", "Abandoned Camp", "Boulder Field", "Red Spire", "Lookout Hut"]
## Markers show for places closer than this.
const POINTER_RANGE := 450.0
## A stage marker only floats when the place is this close (pixels, sideways)
## to the middle of the screen.
const FOCUS_PX := 160.0

## Which of the three summit towers is the way out this run (0, 1 or 2 = exit_id of
## ExtractionTower stages). Picked when the map is made, so every deploy differs.
var open_exit := 1
## Tests: 1, 2 or 3 forces exit 0, 1 or 2 (0 = random).
static var force_open := 0

@export var player_path: NodePath
## Optional: turns the camera to face the stage after a teleport.
@export var camera_rig_path: NodePath

var _player: Player
var _start := Vector3.ZERO
var _check_t := 0.0
## Floating icon and distance of each stage, so you can find your way on foot.
var _pointers: Dictionary[MapStage, Control] = {}
## True after the summit teleport, until you're back near the ground, so a
## test teleport never counts as extracting.
var _summit_preview := false
## Fades the daylight out in the caves' dark pitches.
var underground: Underground


func _init() -> void:
	open_exit = force_open - 1 if force_open > 0 else randi() % 3


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_player = get_node_or_null(player_path) as Player
	if _player != null:
		_start = _player.global_position
	_build_pointers()
	underground = Underground.new()
	underground.name = "Underground"
	underground.player = _player
	underground.stages = self
	add_child(underground)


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
		if s.is_open_exit():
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


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or _player == null:
		return
	_update_pointers()
	_check_t -= _delta
	if _check_t <= 0.0:
		_check_t = 0.3
		if _summit_preview and (_player.climbing or _player.global_position.y < _extraction_height() - 20.0):
			_summit_preview = false


func _build_pointers() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	for s in stages():
		if not s.show_pointer:
			continue
		var extraction := s.is_open_exit()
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


## Only one stage marker floats at a time: the place you are looking most
## straight at (near the middle of the screen), and only if you've been there
## before (the extraction always counts). Pins from the map (M) float on their own.
func _update_pointers() -> void:
	var cam := get_viewport().get_camera_3d()
	var md := get_node_or_null(^"/root/MapData") as MapMemory
	var mid := get_viewport().get_visible_rect().size * 0.5
	var best: MapStage = null
	var best_off := FOCUS_PX
	var dark := underground != null and underground.dark > 0.3  # no floating markers in the caves
	for s in _pointers:
		var mark := _pointers[s]
		mark.visible = false
		if cam == null or _player.climbing or dark:
			continue
		if md != null and not md.is_visited(s.stage_name) and not s.is_open_exit():
			continue
		var d := Vector2(_player.global_position.x - s.global_position.x, _player.global_position.z - s.global_position.z).length()
		var pos := s.global_position + Vector3.UP * 9.0
		if d <= s.radius + 4.0 or d >= POINTER_RANGE or cam.is_position_behind(pos):
			continue
		var off := absf(cam.unproject_position(pos).x - mid.x)
		if off < best_off:
			best_off = off
			best = s
	if best != null:
		var mark := _pointers[best]
		mark.visible = true
		var d := Vector2(_player.global_position.x - best.global_position.x, _player.global_position.z - best.global_position.z).length()
		(mark.get_node(^"Distance") as Label).text = "%d m" % roundi(d)
		var at := cam.unproject_position(best.global_position + Vector3.UP * 9.0)
		mark.position = Vector2(at.x, maxf(at.y, 150.0))
