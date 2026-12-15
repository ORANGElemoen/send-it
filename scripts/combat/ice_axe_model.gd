class_name IceAxeModel
extends Node3D
## A stylized ice axe built from simple meshes, so it needs no imported asset.
## The origin is where the hand grips it, just above the spike. The shaft runs
## up +Y to the head; the curved pick points along -Z and the flat adze along +Z.
## About 0.62 m long, like a real mountaineering axe.

const SHAFT := Color("e4572e")  # vivid orange accent from the brief
const GRIP := Color("2b2d42")
const STEEL := Color("aeb8c2")
const STEEL_DARK := Color("6c7a89")
const LEASH := Color("f2c14e")

const LENGTH := 0.62
## How far below the grip point the spike sits.
const BELOW_GRIP := 0.07

## Colours for the better axes from the learning bench, by item id. The base ice
## axe (no entry here) keeps the constants above.
const LOOKS: Dictionary[StringName, Dictionary] = {
	&"steel_axe": {"shaft": Color("2f4858"), "grip": Color("151821"), "steel": Color("d4dbe2"),
		"steel_dark": Color("8994a0"), "leash": Color("d8412f")},
	&"titanium_axe": {"shaft": Color("6c5ce7"), "grip": Color("f2c14e"), "steel": Color("e8ecf2"),
		"steel_dark": Color("a5b1c2"), "leash": Color("2ec4b6")},
}

## Which axe this is (an id from LOOKS, or empty for the base ice axe).
var look: StringName = &""

var _steel: StandardMaterial3D
var _steel_dark: StandardMaterial3D


## Switches to another axe's colours, rebuilding the meshes if already shown.
func set_look(item_id: StringName) -> void:
	var next: StringName = item_id if LOOKS.has(item_id) else &""
	if next == look:
		return
	look = next
	if is_inside_tree():
		for c in get_children():
			c.free()
		_build()


func _ready() -> void:
	_build()


func _col(key: String, fallback: Color) -> Color:
	return LOOKS.get(look, {}).get(key, fallback)


func _build() -> void:
	_steel = _mat(_col("steel", STEEL), 0.45, 0.35)
	_steel_dark = _mat(_col("steel_dark", STEEL_DARK), 0.45, 0.45)
	var base := -BELOW_GRIP
	# Shaft: slightly oval and tapered, orange with a dark rubber grip.
	_cyl(0.017, 0.015, LENGTH - 0.08, Vector3(0, base + 0.04 + (LENGTH - 0.08) * 0.5, 0), _mat(_col("shaft", SHAFT), 0.3, 0.45))
	_cyl(0.02, 0.02, 0.17, Vector3(0, base + 0.13, 0), _mat(_col("grip", GRIP), 0.0, 0.9))
	# Spike at the bottom.
	_cone(0.018, 0.08, Vector3(0, base, 0), _steel)
	_cyl(0.019, 0.019, 0.025, Vector3(0, base + 0.045, 0), _steel_dark)
	# Head: a steel block on top of the shaft.
	var top := base + LENGTH
	_box(Vector3(0.026, 0.06, 0.07), Vector3(0, top - 0.02, 0), _steel)
	# Pick: a curved row of tapering segments, drooping like a real pick.
	var pos := Vector3(0, top - 0.005, -0.035)
	var angle := 0.15
	for i in 6:
		var seg_len := 0.034
		var h := lerpf(0.034, 0.012, i / 5.0)
		var seg := _box(Vector3(0.012, h, seg_len + 0.012), Vector3.ZERO, _steel)
		seg.rotation.x = -angle  # tips the -Z end downwards
		seg.position = pos + Vector3(0, -sin(angle), -cos(angle)) * seg_len * 0.5
		pos += Vector3(0, -sin(angle), -cos(angle)) * seg_len
		angle += 0.11
	# Teeth under the pick.
	for i in 3:
		var t := _box(Vector3(0.011, 0.012, 0.012), Vector3(0, top - 0.022 - i * 0.016, -0.08 - i * 0.03), _steel_dark)
		t.rotation.x = 0.8
	# Adze: a flat blade on the other side, widening at the end.
	var adze := _box(Vector3(0.05, 0.01, 0.075), Vector3(0, top - 0.012, 0.07), _steel)
	adze.rotation.x = -0.25
	# A wrist leash loop hanging from the head.
	var ring := TorusMesh.new()
	ring.inner_radius = 0.008
	ring.outer_radius = 0.016
	var leash := MeshInstance3D.new()
	leash.mesh = ring
	leash.material_override = _mat(_col("leash", LEASH), 0.0, 0.8)
	leash.position = Vector3(0, top - 0.06, 0.012)
	leash.rotation.z = PI * 0.5
	add_child(leash)


## Point at the tip of the pick, in this node's space (where hits are measured).
static func pick_tip() -> Vector3:
	return Vector3(0, LENGTH - BELOW_GRIP - 0.06, -0.2)


func _mat(col: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	return m


func _cyl(r_top: float, r_bottom: float, h: float, at: Vector3, mat: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bottom
	c.height = h
	c.radial_segments = 12
	return _add(c, at, mat)


## A cone pointing down, its tip at `at`.
func _cone(r: float, h: float, at: Vector3, mat: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = 0.0
	c.height = h
	c.radial_segments = 10
	return _add(c, at + Vector3(0, h * 0.5, 0), mat)


func _box(size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _add(b, at, mat)


func _add(mesh: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)
	return mi
