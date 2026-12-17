class_name CampNpc
extends Node3D
## Someone in Base Camp you can talk to: walk up and press E.
## Uses the same mannequin as the player, dressed by ClimberDresser in their
## own ClimberLook, with a camp hat instead of a helmet and a prop in hand.
## What they say lives in CampDialogue under their npc_id.

const MODEL_SCENE := preload("res://assets/characters/universal_animation_library/AnimationLibrary_Godot_Standard.glb")
const GROUP := &"camp_npcs"

@export var npc_id: StringName = &"mags"
@export var display_name := "Old Mags"
@export var role := "Route board"
## Fallback colour if no look is set.
@export var body_color := Color("4fb2a8")
## Outfit colours (see characters/npc_looks/).
@export var look: ClimberLook
@export_enum("helmet", "brim", "beanie", "cap", "bandana") var hat := "brim"
@export var hat_color := Color("c58b5a")
## Hide the climbing pack and harness (shopkeepers don't wear them).
@export var wear_pack := false
## Model held in the right hand, e.g. a Fantasy Props MegaKit .gltf. Empty for none.
@export_file("*.gltf") var hand_prop := ""
@export var hand_prop_scale := 1.0
@export var idle_animation := "Idle"
## How close you need to be to talk, in metres.
@export var talk_radius := 2.8
## Hide the name tag beyond this distance, in metres (0 = always show).
@export var tag_range := 0.0
## The role line ("Route board") fades in when you are inside this distance, in metres.
@export var role_range := 6.0

var _model: Node3D
var _tag: Label3D
var _role_tag: Label3D
var _face_target := Vector3.INF


func _ready() -> void:
	add_to_group(GROUP)
	_model = MODEL_SCENE.instantiate()
	add_child(_model)
	if look != null and ClimberDresser.dress(_model, look) != null:
		_restyle()
	else:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = body_color
		mat.roughness = 0.9
		for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = mat
	var anim := _model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim != null and anim.has_animation(idle_animation):
		anim.get_animation(idle_animation).loop_mode = Animation.LOOP_LINEAR
		anim.play(idle_animation)
		anim.seek(randf() * 2.0)

	# Name always (out to tag_range); the role only shows once you are close.
	_tag = _make_tag(display_name, 2.27, 46, Color("fff3e0"))
	_role_tag = _make_tag(role, 2.06, 30, Color("ffb35c"))
	_role_tag.modulate.a = 0.0
	_role_tag.visible = false

	# Solid, but not something to climb.
	var body := StaticBody3D.new()
	body.add_to_group(Climber.NO_CLIMB)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	shape.position = Vector3(0, 0.9, 0)
	body.add_child(shape)
	add_child(body)
	# Start out looking at the campfire in the middle of camp.
	face(Vector3.ZERO)


func can_talk_from(pos: Vector3) -> bool:
	var d := global_position - pos
	d.y = 0.0
	return d.length() <= talk_radius


## Fades the role line in as the camera gets within role_range.
func _update_role_tag() -> void:
	if _role_tag == null or not _tag.visible:
		return
	var rig := get_tree().get_first_node_in_group(CameraRig.GROUP) as CameraRig
	var cam := get_viewport().get_camera_3d()
	var want := 0.0
	if rig != null or cam != null:
		var at := rig.target_position() if rig != null else cam.global_position
		var d := at.distance_to(global_position)
		want = clampf((role_range - d) / 1.5, 0.0, 1.0)
	if want != _role_tag.modulate.a:
		_role_tag.modulate.a = want
		_role_tag.outline_modulate.a = 0.9 * want
		_role_tag.visible = want > 0.01


## Role line alpha (0 far away, 1 close), for tests.
func role_alpha() -> float:
	return _role_tag.modulate.a if _role_tag != null else 0.0


## No floating text (used by the dialogue portrait).
func hide_tags() -> void:
	_tag.visible = false
	_role_tag.visible = false


func _make_tag(text: String, height: float, size: int, col: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = Vector3(0, height, 0)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = size
	l.pixel_size = 0.005
	l.outline_size = 10
	l.modulate = col
	l.outline_modulate = Color(0.1, 0.08, 0.15, 0.9)
	l.no_depth_test = false
	if tag_range > 0.0:
		l.visibility_range_end = tag_range
	add_child(l)
	return l


## Turn to look at whoever is talking.
func face(pos: Vector3) -> void:
	_face_target = pos


func _process(delta: float) -> void:
	_update_role_tag()
	if _face_target == Vector3.INF:
		return
	var d := _face_target - global_position
	if Vector2(d.x, d.z).length() < 0.1:
		return
	var want := atan2(d.x, d.z)
	_model.rotation.y = lerp_angle(_model.rotation.y, want - rotation.y, 1.0 - exp(-6.0 * delta))


## Swaps the climbing helmet for a camp hat, hides the pack if asked, and
## puts the hand prop in the right hand.
func _restyle() -> void:
	var skel := _model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		return
	# Hide the dresser's helmet and/or climbing pack and harness, by bone.
	var hide: Array[String] = []
	if hat != "helmet":
		hide.append("DEF-head")
	if not wear_pack:
		hide.append_array(["DEF-spine.003", "DEF-hips", "DEF-thigh.L", "DEF-thigh.R"])
	for child in skel.get_children():
		var ba := child as BoneAttachment3D
		if ba != null and ba.bone_name in hide and not String(ba.name).begins_with("Npc_"):
			ba.visible = false
	if hat != "helmet":
		_add_hat(skel)
	if hand_prop != "":
		var packed := load(hand_prop) as PackedScene
		if packed != null:
			var prop := packed.instantiate() as Node3D
			var attach := BoneAttachment3D.new()
			attach.name = "Npc_hand_prop"
			attach.bone_name = "DEF-hand.R"
			skel.add_child(attach)
			# In the hand bone's own space: a little way down the palm.
			prop.transform = Transform3D(Basis.from_euler(Vector3(0, 0, PI * 0.5)).scaled(Vector3.ONE * hand_prop_scale), Vector3(0, 0.09, 0.03))
			attach.add_child(prop)


func _add_hat(skel: Skeleton3D) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = hat_color
	mat.roughness = 0.85
	var band := StandardMaterial3D.new()
	band.albedo_color = hat_color.darkened(0.45)
	var head := Vector3(0, 1.70, 0.0)
	match hat:
		"brim":
			_hat_part(skel, _cyl(0.24, 0.24, 0.015), mat, head + Vector3(0, 0.02, 0))
			_hat_part(skel, _cyl(0.1, 0.125, 0.12), mat, head + Vector3(0, 0.085, 0))
			_hat_part(skel, _cyl(0.127, 0.127, 0.03), band, head + Vector3(0, 0.04, 0))
		"beanie":
			var dome := SphereMesh.new()
			dome.radius = 0.135
			dome.height = 0.2
			dome.is_hemisphere = true
			_hat_part(skel, dome, mat, head + Vector3(0, -0.005, -0.005), Vector3(1.0, 1.25, 1.1))
			_hat_part(skel, _cyl(0.137, 0.137, 0.05), band, head + Vector3(0, 0.0, -0.005), Vector3(1.0, 1.0, 1.1))
			var bobble := SphereMesh.new()
			bobble.radius = 0.04
			bobble.height = 0.08
			_hat_part(skel, bobble, band, head + Vector3(0, 0.13, -0.01))
		"cap":
			var crown := SphereMesh.new()
			crown.radius = 0.13
			crown.height = 0.17
			crown.is_hemisphere = true
			_hat_part(skel, crown, mat, head + Vector3(0, 0.0, -0.005), Vector3(1.0, 1.0, 1.12))
			_hat_part(skel, _cyl(0.1, 0.1, 0.012), band, head + Vector3(0, 0.0, 0.14), Vector3(1.0, 1.0, 0.8))
		"bandana":
			var wrap := SphereMesh.new()
			wrap.radius = 0.132
			wrap.height = 0.16
			wrap.is_hemisphere = true
			_hat_part(skel, wrap, mat, head + Vector3(0, 0.0, -0.005), Vector3(1.0, 0.9, 1.12))
			_hat_part(skel, _cyl(0.03, 0.01, 0.1), mat, head + Vector3(0, -0.02, -0.16), Vector3.ONE, Vector3(-60, 0, 0))


func _hat_part(skel: Skeleton3D, mesh: Mesh, mat: Material, pos: Vector3, scl := Vector3.ONE, rot_deg := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	_attach(skel, "DEF-head", mi, Transform3D(Basis.from_euler(rot_deg * (PI / 180.0)).scaled(scl), pos))


## Adds `node` on `bone`, placed by `want` in rest skeleton space.
func _attach(skel: Skeleton3D, bone: String, node: Node3D, want: Transform3D) -> void:
	var idx := skel.find_bone(bone)
	if idx < 0:
		return
	var attach := skel.get_node_or_null(NodePath("Npc_" + bone)) as BoneAttachment3D
	if attach == null:
		attach = BoneAttachment3D.new()
		attach.name = "Npc_" + bone
		attach.bone_name = bone
		skel.add_child(attach)
	node.transform = skel.get_bone_global_rest(idx).affine_inverse() * want
	attach.add_child(node)


static func _cyl(top: float, bottom: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = 20
	return m
