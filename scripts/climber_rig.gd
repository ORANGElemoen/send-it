class_name ClimberRig
extends Node3D
## The climber's body on the wall. Uses the Universal Animation Library
## mannequin (same character as on the ground) with Godot's TwoBoneIK3D pulling
## each hand and foot to the climber's limb positions. Falls back to a simple
## body made of capsules if the model can't load.

const JACKET := Color("e4572e")
const PANTS := Color("2e3a59")
const SKIN := Color("f1c9a5")
const HELMET := Color("f2c14e")
const ACTIVE := Color("ffffff")

var _torso: MeshInstance3D
var _head: MeshInstance3D
var _helmet: MeshInstance3D
var _pack: MeshInstance3D
var _upper: Array[MeshInstance3D] = []
var _lower: Array[MeshInstance3D] = []
var _tips: Array[MeshInstance3D] = []
var _tip_mats: Array[StandardMaterial3D] = []
var _aim_marker: MeshInstance3D
var _aim_mat: StandardMaterial3D
var _reach_ring: MeshInstance3D

const MODEL_PATH := "res://assets/characters/universal_animation_library/AnimationLibrary_Godot_Standard.glb"
## Bones driven by IK, per limb: [root, middle, end].
const IK_BONES := [
	["DEF-upper_arm.L", "DEF-forearm.L", "DEF-hand.L"],
	["DEF-upper_arm.R", "DEF-forearm.R", "DEF-hand.R"],
	["DEF-thigh.L", "DEF-shin.L", "DEF-foot.L"],
	["DEF-thigh.R", "DEF-shin.R", "DEF-foot.R"],
]
## Hand and foot bones sit a little off the point that touches the hold.
const END_OFFSETS: Array[Vector2] = [Vector2(0, -0.07), Vector2(0, -0.07), Vector2(0, 0.1), Vector2(0, 0.1)]

var _model: Node3D
var _anim: AnimationPlayer
var _targets: Array[Node3D] = []
var _poles: Array[Node3D] = []
var _model_anim := ""


func _ready() -> void:
	_torso = _part(_capsule(0.16, 0.62), JACKET)
	_head = _part(_sphere(0.11), SKIN)
	_helmet = _part(_sphere(0.125), HELMET)
	_helmet.scale = Vector3(1, 0.6, 1)
	_pack = _part(_box(Vector3(0.3, 0.36, 0.18)), Color("8a4f2a"))
	for i in 4:
		var col := JACKET.darkened(0.15) if i < 2 else PANTS
		var r := 0.045 if i < 2 else 0.06
		_upper.append(_part(_cylinder(r), col))
		_lower.append(_part(_cylinder(r * 0.9), col))
		var tip_mat := _mat(SKIN if i < 2 else Color("3b2f2f"))
		var tip := MeshInstance3D.new()
		tip.mesh = _sphere(0.055) if i < 2 else _box(Vector3(0.1, 0.07, 0.2))
		tip.material_override = tip_mat
		add_child(tip)
		_tips.append(tip)
		_tip_mats.append(tip_mat)
	_aim_mat = _mat(Color(1, 1, 1, 0.8))
	_aim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_aim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_aim_marker = MeshInstance3D.new()
	_aim_marker.mesh = _sphere(0.035)
	_aim_marker.material_override = _aim_mat
	add_child(_aim_marker)
	var ring_mat := _mat(Color(1, 1, 1, 0.12))
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_reach_ring = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.002
	_reach_ring.mesh = disc
	_reach_ring.material_override = ring_mat
	add_child(_reach_ring)
	_setup_mannequin()


func uses_mannequin() -> bool:
	return _model != null


func _setup_mannequin() -> void:
	var packed := load(MODEL_PATH) as PackedScene
	if packed == null:
		return
	_model = packed.instantiate() as Node3D
	add_child(_model)
	ClimberDresser.dress(_model)
	_model.top_level = true
	var skeleton := _model.find_child("Skeleton3D", true, false) as Skeleton3D
	_anim = _model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if skeleton == null:
		_model.queue_free()
		_model = null
		return
	var ik := TwoBoneIK3D.new()
	skeleton.add_child(ik)
	ik.set_setting_count(4)
	for i in 4:
		var target := Node3D.new()
		target.top_level = true
		add_child(target)
		_targets.append(target)
		var pole := Node3D.new()
		pole.top_level = true
		add_child(pole)
		_poles.append(pole)
		ik.set_root_bone_name(i, IK_BONES[i][0])
		ik.set_middle_bone_name(i, IK_BONES[i][1])
		ik.set_end_bone_name(i, IK_BONES[i][2])
		ik.set_target_node(i, ik.get_path_to(target))
		ik.set_pole_node(i, ik.get_path_to(pole))
	for part in [_torso, _head, _helmet] + _upper + _lower + _tips:
		(part as Node3D).visible = false
	_play_model("Idle")


func _play_model(anim_name: String) -> void:
	if _anim == null or _model_anim == anim_name or not _anim.has_animation(anim_name):
		return
	_model_anim = anim_name
	_anim.play(anim_name, 0.2)


func _pose_mannequin(c: Climber) -> void:
	var t := c.torso
	# The model faces +Z; turn it to face the wall.
	_model.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(t.x, t.y - Climber.MODEL_TORSO_HEIGHT, Climber.BODY_Z - 0.05))
	_play_model("Jump" if c.state == Climber.State.FALLING else "Idle")
	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		var hand := i < 2
		var end2 := c.end_of(i) + END_OFFSETS[i]
		if hand:
			end2 += c.pump_shake(i)
		var z := Climber.LIMB_Z + 0.05 if c.is_attached(i) or i == c.active_limb else Climber.BODY_Z
		_targets[i].global_position = Vector3(end2.x, end2.y, z)
		var root2 := c.root_of(i)
		# Elbows point out, down and away from the wall; knees out and away.
		var pole_off := Vector3(side * 0.5, -0.6, 0.6) if hand else Vector3(side * 0.35, 0.1, 0.8)
		_poles[i].global_position = Vector3(root2.x, root2.y, Climber.BODY_Z) + pole_off


func update_pose(c: Climber) -> void:
	var t := c.torso
	var bz := Climber.BODY_Z
	var lean := 0.0
	if c.state == Climber.State.FALLING:
		lean = 0.3
	_torso.global_transform = Transform3D(Basis(Vector3.FORWARD, lean * 0.2), Vector3(t.x, t.y + 0.08, bz))
	_head.global_position = Vector3(t.x, t.y + 0.55, bz + 0.03)
	_helmet.global_position = Vector3(t.x, t.y + 0.6, bz + 0.03)
	_pack.visible = c.carried_weight > 0.0
	var s := 0.7 + minf(c.carried_weight, 20.0) * 0.04
	_pack.global_transform = Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(t.x, t.y + 0.12, bz + 0.2 * s + 0.1))
	if _model != null:
		_pose_mannequin(c)
	for i in 4:
		if _model != null:
			break
		var side := -1.0 if i % 2 == 0 else 1.0
		var hand := i < 2
		var root2 := c.root_of(i)
		var end2 := c.end_of(i)
		if hand:
			end2 += c.pump_shake(i)
		var root := Vector3(root2.x, root2.y, bz)
		var end := Vector3(end2.x, end2.y, Climber.LIMB_Z if c.is_attached(i) or i == c.active_limb else bz)
		var length := c.reach_of(i)
		var bend := Vector3(side * 0.5, -0.4, 1.0) if hand else Vector3(side * 0.6, 0.2, 1.0)
		var joint := _ik_joint(root, end, length * 0.5, bend)
		_segment(_upper[i], root, joint)
		_segment(_lower[i], joint, end)
		_tips[i].global_position = end
		_tip_mats[i].albedo_color = ACTIVE if i == c.active_limb else (Color("f1c9a5") if hand else Color("3b2f2f"))
	_aim_marker.visible = c.active_limb >= 0
	_reach_ring.visible = c.active_limb >= 0
	if c.active_limb >= 0:
		_aim_mat.albedo_color = Color(0.4, 1, 0.5, 0.9) if c.aim_hold != null else Color(1, 0.4, 0.3, 0.9)
		_aim_marker.global_position = Vector3(c.aim.x, c.aim.y, Climber.LIMB_Z + 0.05)
		var r := c.reach_of(c.active_limb)
		var root2 := c.root_of(c.active_limb)
		_reach_ring.global_transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3(r, r, r)), Vector3(root2.x, root2.y, 0.02))


static func _ik_joint(root: Vector3, end: Vector3, seg: float, bend: Vector3) -> Vector3:
	var v := end - root
	var d := v.length()
	if d < 0.001:
		return root + bend.normalized() * seg
	var dir := v / d
	var half := minf(d * 0.5, seg)
	var h := sqrt(maxf(seg * seg - half * half, 0.0))
	var b := (bend - dir * bend.dot(dir)).normalized()
	return root + dir * half + b * h


static func _segment(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var v := b - a
	var l := v.length()
	if l < 0.001:
		return
	var y := v / l
	var x := y.cross(Vector3.BACK)
	if x.length() < 0.01:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	var z := x.cross(y)
	mi.global_transform = Transform3D(Basis(x, y * l, z), (a + b) * 0.5)


func _part(mesh: Mesh, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(col)
	add_child(mi)
	return mi


static func _mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.85
	return m


static func _capsule(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	return m


static func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return m


static func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func _cylinder(r: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = 1.0
	m.radial_segments = 8
	return m
