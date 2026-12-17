class_name PortraitView
extends SubViewportContainer
## A little head-and-shoulders picture of whoever you are talking to: a second
## copy of the NPC in its own tiny 3D world, idling, lit warmly. Only renders
## while a talk is open.

const SIZE_PX := 112

var _viewport: SubViewport
var _clone: CampNpc


func _ready() -> void:
	custom_minimum_size = Vector2(SIZE_PX, SIZE_PX)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.size = Vector2i(SIZE_PX, SIZE_PX)
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("2a2a45")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffe9d0")
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	_viewport.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-25, 25, 0)
	sun.light_color = Color("fff0dc")
	sun.light_energy = 1.1
	_viewport.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 38.0
	cam.position = Vector3(0, 1.64, 1.25)
	cam.rotation_degrees = Vector3(-1.5, 0, 0)
	_viewport.add_child(cam)


## Shows `who`. Builds a fresh stand-in with the same outfit (the real NPC keeps
## standing in the world).
func show_npc(who: CampNpc) -> void:
	clear()
	if who == null:
		return
	_clone = CampNpc.new()
	_clone.npc_id = who.npc_id
	_clone.display_name = who.display_name
	_clone.role = who.role
	_clone.body_color = who.body_color
	_clone.look = who.look
	_clone.hat = who.hat
	_clone.hat_color = who.hat_color
	_clone.wear_pack = who.wear_pack
	_clone.hand_prop = who.hand_prop
	_clone.hand_prop_scale = who.hand_prop_scale
	_clone.idle_animation = who.idle_animation
	_viewport.add_child(_clone)
	# It is a picture, not a person you can walk up to.
	_clone.remove_from_group(CampNpc.GROUP)
	_clone.hide_tags()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func clear() -> void:
	if _clone != null:
		_clone.queue_free()
		_clone = null
	if _viewport != null:
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


func has_picture() -> bool:
	return _clone != null
