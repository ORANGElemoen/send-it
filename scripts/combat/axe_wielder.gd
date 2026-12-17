class_name AxeWielder
extends Node
## Shows what's in a character's right hand (the ice axe or the flare pistol),
## plays the axe swing on the upper body and holds the aiming pose. Anything
## not in hand is hidden: it's on your belt.
## Works on any character model that uses the Universal Animation Library rig.

## The swing comes from the rig's "Sword_Attack" clip: wind-up, chop, recover.
## Times in the clip (seconds): where we start, where the blade connects, where we stop.
const CLIP := &"Sword_Attack"
const CLIP_FROM := 0.1
const CLIP_IMPACT := 0.42
const CLIP_TO := 0.85
## Aiming pose: a frame of the rig's pistol aim.
const AIM_CLIP := &"Pistol_Aim_Neutral"

const HAND_BONE := "DEF-hand.R"
## In the hand: grip through the fist, the business end over the knuckles.
## Rotation (radians, XYZ euler) and offset in the hand bone's space.
const IN_HAND_ROT := Vector3(PI * 0.5, 0.0, 0.0)
const IN_HAND_POS := Vector3(-0.02, 0.08, 0.0)
## A touch bigger than life so they read at third-person camera distance.
const AXE_SCALE := 1.25

const NOTHING := &""
const AXE := &"climbing_axe"
const PISTOL := &"flare_pistol"

var axe: IceAxeModel
## Gun models by item id (flare pistol, pistol, rifle), hidden unless held.
var guns: Dictionary[StringName, Node3D] = {}
## True while the axe is in hand.
var equipped := false
## The item id in hand: NOTHING, AXE or a gun.
var holding: StringName = NOTHING

var _model: Node3D
var _skel: Skeleton3D
var _hand: BoneAttachment3D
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
	_hand = BoneAttachment3D.new()
	_hand.name = "RightHand"
	_hand.bone_name = HAND_BONE
	_skel.add_child(_hand)
	axe = IceAxeModel.new()
	axe.name = "IceAxe"
	_hand.add_child(axe)
	axe.visible = false
	axe.transform = _grip(AXE_SCALE)
	for id in GunDB.ALL:
		var gun := GunDB.make_model(id)
		gun.name = String(id).to_pascal_case()
		_hand.add_child(gun)
		gun.visible = false
		gun.transform = _grip(1.0)
		guns[id] = gun
	_layer = ActionLayer.for_model(model)
	hold_item(holding)


static func _grip(size: float) -> Transform3D:
	return Transform3D(Basis.from_euler(IN_HAND_ROT) * Basis.from_scale(Vector3.ONE * size), IN_HAND_POS)


func model() -> Node3D:
	return _model


## Puts the axe in hand (or away).
func set_equipped(on: bool) -> void:
	hold_item(AXE if on else (NOTHING if holding == AXE else holding))


## Shows this item (by item id) in the right hand: NOTHING, AXE or a gun.
func hold_item(what: StringName) -> void:
	holding = what
	equipped = what == AXE
	if axe != null:
		axe.visible = what == AXE
		for id: StringName in guns:
			guns[id].visible = id == what
	if not GunDB.is_gun(what):
		set_aiming(false)


func is_swinging() -> bool:
	return _layer != null and _layer.is_playing()


## Starts a swing. Returns the seconds until the blade connects.
func swing(speed: float) -> float:
	hold_item(AXE)
	if _layer != null:
		_layer.play(CLIP, ActionLayer.SWING_BONES, speed, CLIP_FROM, CLIP_TO, 0.08)
	return (CLIP_IMPACT - CLIP_FROM) / speed


## The gun kicks: the rig's own shoot clip on the aiming bones.
func recoil() -> void:
	if _layer != null:
		_layer.play(&"Pistol_Shoot", ActionLayer.AIM_BONES, 3.0, 0.0, -1.0, 0.02)


## The reload animation (the rig's own clip), stretched to take `seconds`.
func reload(seconds: float) -> void:
	if _layer != null:
		var len := _layer.clip_length(&"Pistol_Reload")
		_layer.play(&"Pistol_Reload", ActionLayer.UPPER_BODY, len / maxf(seconds, 0.1) if len > 0.0 else 1.0, 0.0, -1.0, 0.1)


func stop_reload() -> void:
	if _layer != null and _layer.is_playing():
		_layer.stop()


## Raises or lowers the pistol into the aiming pose.
func set_aiming(on: bool) -> void:
	if _layer == null:
		return
	if on:
		_layer.hold(AIM_CLIP, ActionLayer.AIM_BONES, 0.2)
	else:
		_layer.release_hold()


## Where the pick is right now, in world space.
func pick_position() -> Vector3:
	if axe == null:
		return Vector3.ZERO
	return axe.global_transform * IceAxeModel.pick_tip()


## Where the muzzle of the gun in your hand is right now, in world space.
func muzzle_position() -> Vector3:
	if not guns.has(holding):
		return Vector3.ZERO
	var gun := guns[holding]
	return gun.global_transform * (gun.get_meta(&"muzzle") as Vector3)


## Turns the model to face a world direction (flat), e.g. to swing at someone.
func face(dir: Vector3) -> void:
	var flat := Vector3(dir.x, 0, dir.z)
	if _model == null or flat.length() < 0.01:
		return
	_model.global_rotation.y = atan2(flat.x, flat.z)
