class_name ClimberDresser
extends Node3D
## Dresses a Universal Animation Library mannequin as a VERTEX climber: paints
## clothes onto the body by bone (climber_body.gdshader) and bolts on gear built
## from simple shapes (helmet, goggles, backpack with rope coil, harness, chalk
## bag) using BoneAttachment3D, so everything follows animation and IK.
##
## Usage, right after instancing the mannequin:
##   ClimberDresser.dress(model)            # current look
##   ClimberDresser.dress(model, some_look) # a specific ClimberLook
## F3 cycles through LOOKS in game, so outfits can be compared side by side.

const LOOKS: Array[String] = [
	"res://characters/climber_look/looks/canyon_scout.tres",
	"res://characters/climber_look/looks/sunburst_guide.tres",
	"res://characters/climber_look/looks/dusk_drifter.tres",
]
const BODY_SHADER := preload("res://characters/climber_look/climber_body.gdshader")
const GROUP := &"climber_dressers"

enum Zone { SKIN, TOP, SLEEVE, GLOVE, BOTTOM, SHIN, SHOE, SHOE_TRIM, NECK }

## Which clothing zone each bone paints; any bone not listed is SKIN.
const BONE_ZONES := {
	"root": Zone.BOTTOM,
	"DEF-hips": Zone.BOTTOM,
	"DEF-spine.001": Zone.TOP,
	"DEF-spine.002": Zone.TOP,
	"DEF-spine.003": Zone.TOP,
	"DEF-neck": Zone.NECK,
	"DEF-shoulder.L": Zone.TOP,
	"DEF-shoulder.R": Zone.TOP,
	"DEF-upper_arm.L": Zone.TOP,
	"DEF-upper_arm.R": Zone.TOP,
	"DEF-forearm.L": Zone.SLEEVE,
	"DEF-forearm.R": Zone.SLEEVE,
	"DEF-hand.L": Zone.GLOVE,
	"DEF-hand.R": Zone.GLOVE,
	"DEF-thigh.L": Zone.BOTTOM,
	"DEF-thigh.R": Zone.BOTTOM,
	"DEF-shin.L": Zone.SHIN,
	"DEF-shin.R": Zone.SHIN,
	"DEF-foot.L": Zone.SHOE,
	"DEF-foot.R": Zone.SHOE,
	"DEF-toe.L": Zone.SHOE_TRIM,
	"DEF-toe.R": Zone.SHOE_TRIM,
}

## Index into LOOKS used by every climber that doesn't ask for a specific look.
static var current_index := 0

var look: ClimberLook
var _follows_current := true
var _skeleton: Skeleton3D
var _body_mat: ShaderMaterial
## Gear materials by ClimberLook property name, so a new look just recolours them.
var _gear_mats: Dictionary[String, ShaderMaterial] = {}


static func load_look(index: int) -> ClimberLook:
	return load(LOOKS[posmod(index, LOOKS.size())]) as ClimberLook


## Adds a dresser to `model` (an instanced UAL mannequin) and returns it, or
## null if the model has no skeleton.
static func dress(model: Node3D, with_look: ClimberLook = null) -> ClimberDresser:
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		return null
	var d := ClimberDresser.new()
	d.name = "ClimberDresser"
	d._skeleton = skeleton
	d._follows_current = with_look == null
	d.look = with_look if with_look != null else load_look(current_index)
	model.add_child(d)
	return d


func _ready() -> void:
	add_to_group(GROUP)
	_paint_body()
	_build_gear()
	apply_look(look)


func _unhandled_input(event: InputEvent) -> void:
	if _follows_current and event.is_action_pressed("cycle_look"):
		# Handled once here; the input is consumed so other dressers don't
		# advance the index again.
		get_viewport().set_input_as_handled()
		current_index = posmod(current_index + 1, LOOKS.size())
		var next := load_look(current_index)
		for node in get_tree().get_nodes_in_group(GROUP):
			var d := node as ClimberDresser
			if d._follows_current:
				d.apply_look(next)
		print("Climber look: %s" % next.display_name)


func apply_look(new_look: ClimberLook) -> void:
	look = new_look
	if look == null or _body_mat == null:
		return
	var colors := PackedVector3Array()
	colors.resize(10)
	var by_zone := [look.skin, look.top, look.sleeve, look.glove, look.bottom,
		look.shin, look.shoe, look.shoe_trim, look.neck]
	for z in by_zone.size():
		var c: Color = (by_zone[z] as Color).srgb_to_linear()
		colors[z] = Vector3(c.r, c.g, c.b)
	_body_mat.set_shader_parameter("zone_color", colors)
	for key in _gear_mats:
		_gear_mats[key].set_shader_parameter(&"albedo", look.get(key))


func _paint_body() -> void:
	var zones := PackedInt32Array()
	zones.resize(64)
	for i in mini(_skeleton.get_bone_count(), 64):
		zones[i] = BONE_ZONES.get(_skeleton.get_bone_name(i), Zone.SKIN)
	_body_mat = ShaderMaterial.new()
	_body_mat.shader = BODY_SHADER
	_body_mat.set_shader_parameter("bone_zone", zones)
	for child in _skeleton.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).material_override = _body_mat


# --- Gear -------------------------------------------------------------------
# Positions are in the mannequin's rest (T-pose) skeleton space: metres, +y up,
# the character faces +z, its back is -z. Head top is y 1.83, shoulders 1.44,
# hips 0.92.

func _build_gear() -> void:
	# Helmet: a dome over the top of the head, a dark rim and a headlamp.
	_part("DEF-head", _sphere(0.135, true), "helmet", Vector3(0, 1.70, -0.005), Vector3.ZERO, Vector3(1.0, 1.0, 1.12))
	_part("DEF-head", _torus(0.128, 0.148), "helmet_trim", Vector3(0, 1.70, -0.005), Vector3.ZERO, Vector3(1.0, 1.0, 1.12))
	_part("DEF-head", _box(Vector3(0.05, 0.035, 0.03)), "hardware", Vector3(0, 1.755, 0.145), Vector3(-15, 0, 0))
	# Goggles: strap round the head, lens across the eyes.
	_part("DEF-head", _cylinder(0.092, 0.018), "helmet_trim", Vector3(0, 1.655, 0.0), Vector3.ZERO, Vector3(1.0, 1.0, 1.22))
	_part("DEF-head", _box(Vector3(0.15, 0.036, 0.025)), "lens", Vector3(0, 1.655, 0.114))

	# Backpack: body, lid, bedroll on top, rope coil on the back, shoulder straps.
	_part("DEF-spine.003", _capsule(0.12, 0.42), "pack", Vector3(0, 1.20, -0.265), Vector3.ZERO, Vector3(1.25, 1.0, 0.8))
	_part("DEF-spine.003", _sphere(0.13, false), "pack_lid", Vector3(0, 1.385, -0.265), Vector3.ZERO, Vector3(1.22, 0.45, 0.82))
	_part("DEF-spine.003", _capsule(0.06, 0.30), "bedroll", Vector3(0, 1.48, -0.27), Vector3(0, 0, 90))
	_part("DEF-spine.003", _torus(0.085, 0.125), "rope", Vector3(0, 1.19, -0.365), Vector3(90, 0, 0))
	for side in [-1.0, 1.0]:
		_part("DEF-spine.003", _box(Vector3(0.055, 0.025, 0.30)), "pack", Vector3(0.085 * side, 1.465, -0.03))
		_part("DEF-spine.003", _box(Vector3(0.055, 0.22, 0.025)), "pack", Vector3(0.085 * side, 1.34, 0.10))
	_part("DEF-spine.003", _box(Vector3(0.20, 0.025, 0.02)), "pack_lid", Vector3(0, 1.30, 0.11))

	# Harness: waist belt, leg loops, chalk bag at the back, carabiners on the sides.
	_part("DEF-hips", _torus(0.13, 0.158), "harness", Vector3(0, 0.97, -0.004), Vector3.ZERO, Vector3(1.0, 1.0, 0.9))
	for side in [-1.0, 1.0]:
		var thigh := "DEF-thigh.L" if side > 0.0 else "DEF-thigh.R"
		_part(thigh, _torus(0.076, 0.096), "harness", Vector3(0.094 * side, 0.86, 0.005), Vector3(-8, 0, 0))
		for k in 2:
			_part("DEF-hips", _torus(0.012, 0.02), "hardware", Vector3(0.15 * side, 0.93, 0.03 - 0.06 * k), Vector3(0, 0, 90))
	# Chalk bag (tapered, chalk showing at the open mouth) hung low on the back.
	_part("DEF-hips", _cone(0.066, 0.05, 0.13), "chalk_bag", Vector3(0, 0.915, -0.18), Vector3(8, 0, 0))
	_part("DEF-hips", _torus(0.055, 0.07), "harness", Vector3(0, 0.985, -0.18), Vector3.ZERO, Vector3(1.0, 1.0, 0.9))
	_part("DEF-hips", _cylinder(0.052, 0.012), "bedroll", Vector3(0, 0.975, -0.18))
	# The rack: quickdraws on both gear loops, a few cams up front. Colours follow the
	# look's sling/rack slots, so every climber carries a different jangle of gear.
	for side in [-1.0, 1.0]:
		for k in 3:
			_quickdraw(Vector3(0.17 * side, 0.93, 0.07 - 0.07 * k), RACK_KEYS[(k + (0 if side > 0.0 else 1)) % RACK_KEYS.size()])
		for k in 2:
			_cam(Vector3(0.15 * side, 0.93, 0.115 + 0.05 * k), RACK_KEYS[(k + 1) % RACK_KEYS.size()])


## Colours of the slings on the rack, in order; each is a ClimberLook property.
const RACK_KEYS: Array[String] = ["rack_a", "rack_b", "rack_c"]


## Gear on the rack is drawn a little oversize so it still reads at game distance.
const RACK_SCALE := 1.9


## Two carabiners joined by a short sling, hanging from a gear loop at `top`.
func _quickdraw(top: Vector3, sling_key: String) -> void:
	var k := RACK_SCALE
	var ring := Vector3(1.0, 1.0, 1.5)
	_part("DEF-hips", _torus(0.011 * k, 0.019 * k), "hardware", top + Vector3(0, -0.02 * k, 0), Vector3(0, 0, 90), ring)
	_part("DEF-hips", _box(Vector3(0.012, 0.06, 0.022) * k), sling_key, top + Vector3(0, -0.062 * k, 0))
	_part("DEF-hips", _torus(0.011 * k, 0.019 * k), "hardware", top + Vector3(0, -0.105 * k, 0), Vector3(0, 0, 90), ring)


## A spring-loaded cam: four-lobed head on a stem, a coloured sling to the harness.
func _cam(top: Vector3, sling_key: String) -> void:
	var k := RACK_SCALE
	_part("DEF-hips", _box(Vector3(0.01, 0.05, 0.02) * k), sling_key, top + Vector3(0, -0.03 * k, 0))
	_part("DEF-hips", _cylinder(0.006 * k, 0.07 * k), "hardware", top + Vector3(0, -0.085 * k, 0))
	_part("DEF-hips", _cylinder(0.022 * k, 0.022 * k), "hardware", top + Vector3(0, -0.125 * k, 0), Vector3(0, 0, 90))


## Adds `mesh` on `bone`, placed at `pos`/`rot_deg`/`scl` in rest skeleton space.
func _part(bone: String, mesh: Mesh, color_key: String, pos: Vector3,
		rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> void:
	var idx := _skeleton.find_bone(bone)
	if idx < 0:
		return
	var attach := _skeleton.get_node_or_null(NodePath("Gear_" + bone)) as BoneAttachment3D
	if attach == null:
		attach = BoneAttachment3D.new()
		attach.name = "Gear_" + bone
		attach.bone_name = bone
		_skeleton.add_child(attach)
	var want := Transform3D(Basis.from_euler(rot_deg * (PI / 180.0)).scaled(scl), pos)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = _skeleton.get_bone_global_rest(idx).affine_inverse() * want
	mi.material_override = _gear_mat(color_key)
	attach.add_child(mi)


func _gear_mat(key: String) -> ShaderMaterial:
	if not _gear_mats.has(key):
		# Hardware is dull metal; the lens catches a little light (glow).
		var m := PropStyle.material(Color.WHITE, 0.6 if key == "hardware" else 0.0, 0.0) as ShaderMaterial
		_gear_mats[key] = m
	return _gear_mats[key]


static func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func _sphere(radius: float, hemisphere: bool) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius if hemisphere else radius * 2.0
	m.is_hemisphere = hemisphere
	m.radial_segments = 24
	m.rings = 12
	return m


static func _cylinder(radius: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 20
	return m


static func _cone(top_radius: float, bottom_radius: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top_radius
	m.bottom_radius = bottom_radius
	m.height = height
	m.radial_segments = 20
	return m


static func _capsule(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	return m


static func _torus(inner: float, outer: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 24
	m.ring_segments = 8
	return m
