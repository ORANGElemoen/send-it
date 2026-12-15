class_name AxeWielder
extends Node
## Shows the ice axe on a character: in the right hand when equipped, strapped
## across the back when not, and plays the swing on the upper body.
## Works on any character model that uses the Universal Animation Library rig.

## The swing comes from the rig's "Sword_Attack" clip: wind-up, chop, recover.
## Times in the clip (seconds): where we start, where the blade connects, where we stop.
const CLIP := &"Sword_Attack"
const CLIP_FROM := 0.1
const CLIP_IMPACT := 0.42
const CLIP_TO := 0.85

const HAND_BONE := "DEF-hand.R"
const BACK_BONE := "DEF-spine.003"
## The axe in the hand: shaft through the fist, pick forward over the knuckles.
## Rotation (radians, XYZ euler) and offset in the hand bone's space.
const IN_HAND_ROT := Vector3(PI * 0.5, 0.0, 0.0)
const IN_HAND_POS := Vector3(-0.02, 0.08, 0.0)
## Strapped diagonally across the back, head over the right shoulder.
const ON_BACK_ROT := Vector3(0.0, 0.0, 0.35)
const ON_BACK_POS := Vector3(-0.22, -0.15, -0.18)
## A touch bigger than life so it reads at third-person camera distance.
const AXE_SCALE := 1.25

var axe: IceAxeModel
var equipped := false

var _model: Node3D
var _skel: Skeleton3D
var _hand: BoneAttachment3D
var _back: BoneAttachment3D
var _layer: ActionLayer


## Finds the character model (the node holding the AnimationPlayer) under a body.
static func model_of(body: Node) -> Node3D:
	for child in body.get_children():
		if child is Node3D and child.find_child("AnimationPlayer", true, false) != null:
			return child
	return null


func setup(model: Node3D) -> void:
	_model = model
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return
	_skel = found[0]
	_hand = _attachment(HAND_BONE)
	_back = _attachment(BACK_BONE)
	axe = IceAxeModel.new()
	axe.name = "IceAxe"
	_back.add_child(axe)
	axe.transform = _pose(false)
	_layer = ActionLayer.for_model(model)


func _attachment(bone: String) -> BoneAttachment3D:
	var a := BoneAttachment3D.new()
	a.name = "Axe_" + bone
	a.bone_name = bone
	_skel.add_child(a)
	return a


static func _pose(in_hand: bool) -> Transform3D:
	var size := Basis.from_scale(Vector3.ONE * AXE_SCALE)
	if in_hand:
		return Transform3D(Basis.from_euler(IN_HAND_ROT) * size, IN_HAND_POS)
	return Transform3D(Basis.from_euler(ON_BACK_ROT) * size, ON_BACK_POS)


func model() -> Node3D:
	return _model


## Moves the axe to the hand or onto the back.
func set_equipped(on: bool) -> void:
	if axe == null or on == equipped:
		return
	equipped = on
	axe.reparent(_hand if on else _back, false)
	axe.transform = _pose(on)


func is_swinging() -> bool:
	return _layer != null and _layer.is_playing()


## Starts a swing. Returns the seconds until the blade connects.
func swing(speed: float) -> float:
	set_equipped(true)
	if _layer != null:
		_layer.play(CLIP, ActionLayer.SWING_BONES, speed, CLIP_FROM, CLIP_TO, 0.08)
	return (CLIP_IMPACT - CLIP_FROM) / speed


## Where the pick is right now, in world space.
func pick_position() -> Vector3:
	if axe == null:
		return Vector3.ZERO
	return axe.global_transform * IceAxeModel.pick_tip()


## Turns the model to face a world direction (flat), e.g. to swing at someone.
func face(dir: Vector3) -> void:
	var flat := Vector3(dir.x, 0, dir.z)
	if _model == null or flat.length() < 0.01:
		return
	_model.global_rotation.y = atan2(flat.x, flat.z)
