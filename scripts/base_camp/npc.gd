class_name CampNpc
extends Node3D
## Someone in Base Camp you can talk to: walk up and press E.
## Uses the same mannequin as the player, in their own colour, with a name tag.
## What they say lives in CampDialogue under their npc_id.

const MODEL_SCENE := preload("res://assets/characters/universal_animation_library/AnimationLibrary_Godot_Standard.glb")
const GROUP := &"camp_npcs"

@export var npc_id: StringName = &"mags"
@export var display_name := "Old Mags"
@export var role := "Route board"
@export var body_color := Color("4fb2a8")
@export var idle_animation := "Idle"
## How close you need to be to talk, in metres.
@export var talk_radius := 2.8

var _model: Node3D
var _tag: Label3D
var _face_target := Vector3.INF


func _ready() -> void:
	add_to_group(GROUP)
	_model = MODEL_SCENE.instantiate()
	add_child(_model)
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

	_tag = Label3D.new()
	_tag.text = "%s\n%s" % [display_name, role]
	_tag.position = Vector3(0, 2.15, 0)
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.font_size = 40
	_tag.pixel_size = 0.005
	_tag.outline_size = 10
	_tag.modulate = Color("fff3e0")
	_tag.outline_modulate = Color(0.1, 0.08, 0.15, 0.9)
	_tag.no_depth_test = false
	add_child(_tag)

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


## Turn to look at whoever is talking.
func face(pos: Vector3) -> void:
	_face_target = pos


func _process(delta: float) -> void:
	if _face_target == Vector3.INF:
		return
	var d := _face_target - global_position
	if Vector2(d.x, d.z).length() < 0.1:
		return
	var want := atan2(d.x, d.z)
	_model.rotation.y = lerp_angle(_model.rotation.y, want - rotation.y, 1.0 - exp(-6.0 * delta))
