class_name VertexLogo
extends RefCounted
## Orange's VERTEX logo (pickaxe over a red-orange peak, cut out of its dark background as vertex_logo_cutout.png) and the helpers that put it
## on things in the world. Rule: the logo only ever goes ON a surface that could carry
## it (a vehicle door, tent canvas, a board, a rock plaque or a painted stencil), flat
## and a few millimetres proud. It never floats in the air.

const TEXTURE: Texture2D = preload("res://assets/branding/vertex_logo_cutout.png")
## How far a decal sits off the surface it is on, so it doesn't z-fight.
const LIFT := 0.006

static var _materials: Dictionary = {}


## The logo as a cut-out material (alpha scissor, so no sorting trouble). `tint`
## lets a painted stencil sit slightly muted on rock.
static func material(tint: Color = Color.WHITE) -> StandardMaterial3D:
	if _materials.has(tint):
		return _materials[tint]
	var m := StandardMaterial3D.new()
	m.albedo_texture = TEXTURE
	m.albedo_color = tint
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_BACK
	_materials[tint] = m
	return m


## A flat square logo `size` metres wide, facing +z. No shadow.
static func quad(size: float, tint: Color = Color.WHITE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "VertexLogo"
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	mi.mesh = q
	mi.material_override = material(tint)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Put a logo on a surface: `pos` is on the surface in the parent's space and `normal`
## is the direction the surface faces (the logo faces that way, upright where it can).
static func stick(parent: Node3D, pos: Vector3, normal: Vector3, size: float, tint: Color = Color.WHITE) -> MeshInstance3D:
	var mi := quad(size, tint)
	parent.add_child(mi)
	var n := normal.normalized()
	var up := Vector3.UP if absf(n.dot(Vector3.UP)) < 0.95 else Vector3.BACK
	var right := up.cross(n).normalized()
	var true_up := n.cross(right)
	mi.transform = Transform3D(Basis(right, true_up, n), pos + n * LIFT)
	return mi
