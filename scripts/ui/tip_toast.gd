class_name TipToast
extends PanelContainer
## Short context tips, bottom-left: they fade in, stay a few seconds and fade
## out. One shows when you walk up to someone you can talk to, or to a wall you
## can climb. Each is shown once per session (a wall again after a long while).
## Settings > "Game tips" off silences them. The full controls list is only in
## the tutorial and the Settings screen.

const SHOW_SEC := 4.5
const FADE_IN := 0.35
const FADE_OUT := 0.7
const NPC_RANGE := 4.5
const WALL_RANGE := 2.4
const WALL_COOLDOWN := 120.0
const CHECK_EVERY := 0.25

var _title: Label
var _body: Label
var _tween: Tween
var _scan := 0.0
var _player: Node3D
var _seen: Dictionary = {}
var _wall_at := -1000.0
var _clock := 0.0
## The tip on screen now, for tests ("" when none).
var current := ""


func _ready() -> void:
	anchor_left = 0.0
	anchor_right = 0.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = 22
	offset_right = 22
	offset_top = -22
	offset_bottom = -22
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.085, 0.15, 0.82)
	style.border_color = Color("f08a3c")
	style.border_width_left = 3
	style.set_corner_radius_all(10)
	style.content_margin_left = 14
	style.content_margin_right = 16
	style.content_margin_top = 8
	style.content_margin_bottom = 9
	add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_title = _label(15, Color("ffb35c"))
	_title.custom_minimum_size.x = 250
	box.add_child(_title)
	_body = _label(13, Color("f3e9dc"))
	_body.custom_minimum_size.x = 250
	box.add_child(_body)
	modulate.a = 0.0
	visible = false
	var settings := get_node_or_null(^"/root/Settings")
	if settings != null:
		settings.call(&"register_tip", self)


## Shows a tip now (ignored while another is up, or with tips turned off).
func show_tip(key: String, title: String, body: String) -> void:
	if not _tips_on() or current != "":
		return
	current = key
	_title.text = title
	_body.text = body
	_body.visible = body != ""
	reset_size.call_deferred()
	visible = true
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, FADE_IN)
	_tween.tween_interval(SHOW_SEC)
	_tween.tween_property(self, "modulate:a", 0.0, FADE_OUT)
	_tween.tween_callback(_done)


func _done() -> void:
	current = ""
	visible = false


func _tips_on() -> bool:
	var settings := get_node_or_null(^"/root/Settings")
	return settings == null or bool(settings.get(&"show_tips"))


func _process(delta: float) -> void:
	_clock += delta
	if not _tips_on():
		if current != "":
			if _tween != null:
				_tween.kill()
			modulate.a = 0.0
			_done()
		return
	_scan -= delta
	if _scan > 0.0:
		return
	_scan = CHECK_EVERY
	if not is_instance_valid(_player):
		_player = _find_player()
		return
	if current != "" or not _player.get("input_enabled") or bool(_player.get("climbing")):
		return
	_check_npc()
	if current == "":
		_check_wall()


func _find_player() -> Node3D:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	for n in scene.find_children("*", "Player", true, false):
		return n as Node3D
	return null


func _check_npc() -> void:
	var here := _player.global_position
	for n: Node in get_tree().get_nodes_in_group(CampNpc.GROUP):
		var npc := n as CampNpc
		if npc == null or _seen.has(npc.npc_id):
			continue
		var d := npc.global_position - here
		d.y = 0.0
		if d.length() <= NPC_RANGE:
			_seen[npc.npc_id] = true
			show_tip("npc_%s" % npc.npc_id, npc.display_name,
					"%s. Press %s to talk" % [npc.role, _key(&"interact")])
			return


func _check_wall() -> void:
	if _clock - _wall_at < WALL_COOLDOWN:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var fwd := -cam.global_basis.z
	fwd.y = 0.0
	if fwd.length() < 0.1:
		return
	var from := _player.global_position + Vector3.UP * 1.1
	var q := PhysicsRayQueryParameters3D.create(from, from + fwd.normalized() * WALL_RANGE, 1)
	if _player is CollisionObject3D:
		q.exclude = [(_player as CollisionObject3D).get_rid()]
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var col := hit["collider"] as Node
	if col == null or col.is_in_group(Climber.NO_CLIMB) or absf((hit["normal"] as Vector3).y) > 0.5:
		return
	_wall_at = _clock
	show_tip("wall", "A climbable wall", "Run or jump at it to grab on. Coloured holds save grip")


func _key(action: StringName) -> String:
	var settings := get_node_or_null(^"/root/Settings")
	if settings != null:
		var t := str(settings.call(&"binding_text", action))
		if t != "":
			return t
	return "E"


func _label(size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
