class_name ClimberRig
extends Node
## Pulls the Player model's hands and feet to the Climber's limb positions with
## Godot's TwoBoneIK3D. Fades in and out, so running, jumping and climbing blend
## into each other on one and the same model.

## Bones driven by IK, per limb: [root, middle, end].
const IK_BONES := [
	["DEF-upper_arm.L", "DEF-forearm.L", "DEF-hand.L"],
	["DEF-upper_arm.R", "DEF-forearm.R", "DEF-hand.R"],
	["DEF-thigh.L", "DEF-shin.L", "DEF-foot.L"],
	["DEF-thigh.R", "DEF-shin.R", "DEF-foot.R"],
]
## The hand and foot bones sit a little off the point that touches the hold:
## (up the wall, out from the wall).
const END_OFFSETS: Array[Vector2] = [Vector2(-0.07, 0.1), Vector2(-0.07, 0.1), Vector2(0.1, 0.14), Vector2(0.1, 0.14)]

var _ik: TwoBoneIK3D
var _targets: Array[Node3D] = []
var _poles: Array[Node3D] = []
var _pack: MeshInstance3D


func setup(model: Node3D) -> void:
	_pack = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.3, 0.36, 0.18)
	_pack.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("8a4f2a")
	mat.roughness = 0.85
	_pack.material_override = mat
	_pack.visible = false
	model.add_child(_pack)
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		return
	_ik = TwoBoneIK3D.new()
	skeleton.add_child(_ik)
	_ik.set_setting_count(4)
	for i in 4:
		_targets.append(_marker())
		_poles.append(_marker())
		_ik.set_root_bone_name(i, IK_BONES[i][0])
		_ik.set_middle_bone_name(i, IK_BONES[i][1])
		_ik.set_end_bone_name(i, IK_BONES[i][2])
		_ik.set_target_node(i, _ik.get_path_to(_targets[i]))
		_ik.set_pole_node(i, _ik.get_path_to(_poles[i]))
	_ik.influence = 0.0
	_ik.active = false


func update(c: Climber, delta: float) -> void:
	var s := 0.7 + minf(c.carried_weight, 20.0) * 0.04
	_pack.visible = c.carried_weight > 0.0
	_pack.scale = Vector3.ONE * s
	_pack.position = Vector3(0, Climber.TORSO_HEIGHT + 0.12, -0.1 - 0.2 * s)
	if _ik == null:
		return
	_ik.influence = move_toward(_ik.influence, 1.0 if c.active else 0.0, delta / 0.15)
	_ik.active = _ik.influence > 0.0
	if not c.active:
		return
	for i in 4:
		var hand := i < 2
		var side := -1.0 if i % 2 == 0 else 1.0
		var end := c.end_of(i) + c.up * END_OFFSETS[i].x + c.normal * END_OFFSETS[i].y
		if hand:
			end += c.pump_shake(i)
		_targets[i].global_position = end
		# Elbows point out, down and away from the wall; knees up and out to the side.
		var bend := Vector3(0.5, -0.6, 0.6) if hand else Vector3(0.8, 0.5, 0.0)
		_poles[i].global_position = c.root_of(i) + c.right * side * bend.x + c.up * bend.y + c.normal * bend.z


func _marker() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	return n
