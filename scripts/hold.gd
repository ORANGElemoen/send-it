@tool
class_name Hold
extends Node3D
## A hold on the wall. Drag instances around in the editor to build routes.
## Place holds on the wall plane (z = 0); they stick out towards the camera.
## JUG: big, easy to grab, drains slowly. EDGE: normal. CRIMP: tiny, needs a
## precise release and drains fast. SLOPER: round, drains fairly fast.
## FOOT: a small chip only feet can use. LOOSE: yellow, hands only; it
## crumbles a moment after a hand takes it, so keep moving.

enum Type { JUG, EDGE, CRIMP, SLOPER, FOOT, LOOSE }

const COLORS := {
	Type.JUG: Color("2fb89a"),
	Type.EDGE: Color("dfe6ee"),
	Type.CRIMP: Color("e0457b"),
	Type.SLOPER: Color("8a7be0"),
	Type.FOOT: Color("5e5a57"),
	Type.LOOSE: Color("f2c230"),
}
## How forgiving a hold is to grab: multiplies Tuning.snap_radius.
const SNAP_SCALE := {
	Type.JUG: 1.4,
	Type.EDGE: 1.0,
	Type.CRIMP: 0.6,
	Type.SLOPER: 1.0,
	Type.FOOT: 0.9,
	Type.LOOSE: 1.0,
}

@export var type: Type = Type.EDGE:
	set(value):
		type = value
		if is_inside_tree():
			_build()

var highlighted := false:
	set(value):
		if value != highlighted:
			highlighted = value
			_update_material()

var chalked := false:
	set(value):
		if value != chalked:
			chalked = value
			_update_material()

## Holds further from the camera than this (m) are not drawn. The map has over a
## thousand, and each one is its own draw call.
const DRAW_RANGE := 60.0

## Holds that look the same share one material, so the renderer can batch them.
static var _mats := {}

## Every hold in the tree, bucketed by GRID_CELL so the climber can find the
## few near a hand without looking at all of them. Holds don't move once
## placed; the grid is rebuilt lazily when one is added or removed.
const GRID_CELL := 2.0
static var _all: Array[Hold] = []
static var _grid: Dictionary[Vector3i, Array] = {}
static var _grid_dirty := true

var _mesh: MeshInstance3D
## LOOSE holds: seconds until it gives way (< 0 = nobody is on it), and whether
## it has. A crumbled hold can't be grabbed until it grows back.
var _crumble_left := -1.0
var crumbled := false
var _regrow_left := 0.0

signal crumbled_away


func _enter_tree() -> void:
	if not crumbled:
		_all.append(self)
	_grid_dirty = true


func _exit_tree() -> void:
	_all.erase(self)
	_grid_dirty = true


func _ready() -> void:
	add_to_group("holds")
	_build()
	set_process(false)


## A hand took this hold. Only LOOSE holds care: they start to crumble.
func touched(crumble_sec: float, regrow_sec: float) -> void:
	if type != Type.LOOSE or crumbled or _crumble_left >= 0.0:
		return
	_crumble_left = crumble_sec
	_regrow_left = regrow_sec
	set_process(true)


func _process(delta: float) -> void:
	if crumbled:
		_regrow_left -= delta
		if _regrow_left <= 0.0:
			crumbled = false
			_crumble_left = -1.0
			visible = true
			if _mesh != null:
				_mesh.position.x = 0.0
			if not _all.has(self):
				_all.append(self)
			_grid_dirty = true
			set_process(false)
		return
	_crumble_left -= delta
	# Shake before it goes, so you can see it coming.
	if _mesh != null:
		_mesh.position.x = sin(Time.get_ticks_msec() * 0.06) * 0.012 * clampf(1.0 - _crumble_left, 0.0, 1.0)
	if _crumble_left <= 0.0:
		crumbled = true
		visible = false
		_all.erase(self)
		_grid_dirty = true
		crumbled_away.emit()
		var audio := get_node_or_null(^"/root/Audio")
		if audio != null:
			audio.call(&"rock_break_at", global_position)


## Holds within `radius` of `pos`, in no particular order.
static func near(pos: Vector3, radius: float) -> Array[Hold]:
	if _grid_dirty:
		_rebuild_grid()
	var found: Array[Hold] = []
	var lo := _cell_of(pos - Vector3.ONE * radius)
	var hi := _cell_of(pos + Vector3.ONE * radius)
	var r2 := radius * radius
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			for z in range(lo.z, hi.z + 1):
				var bucket: Array = _grid.get(Vector3i(x, y, z), [])
				for h: Hold in bucket:
					if h.global_position.distance_squared_to(pos) <= r2:
						found.append(h)
	return found


static func _cell_of(p: Vector3) -> Vector3i:
	return Vector3i((p / GRID_CELL).floor())


static func _rebuild_grid() -> void:
	_grid.clear()
	for h in _all:
		var key := _cell_of(h.global_position)
		if not _grid.has(key):
			_grid[key] = []
		_grid[key].append(h)
	_grid_dirty = false


func for_hands() -> bool:
	return type != Type.FOOT


func snap_radius(t: Tuning) -> float:
	return t.snap_radius * float(SNAP_SCALE[type])


func _build() -> void:
	if _mesh != null:
		_mesh.queue_free()
	_mesh = MeshInstance3D.new()
	_mesh.visibility_range_end = DRAW_RANGE
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match type:
		Type.JUG:
			var m := SphereMesh.new()
			m.radial_segments = 16
			m.rings = 8
			m.radius = 0.075
			m.height = 0.11
			_mesh.mesh = m
			_mesh.position = Vector3(0, 0, 0.04)
		Type.EDGE:
			var m := BoxMesh.new()
			m.size = Vector3(0.18, 0.04, 0.09)
			_mesh.mesh = m
			_mesh.position = Vector3(0, 0, 0.045)
		Type.CRIMP:
			var m := BoxMesh.new()
			m.size = Vector3(0.1, 0.025, 0.05)
			_mesh.mesh = m
			_mesh.position = Vector3(0, 0, 0.025)
		Type.SLOPER:
			var m := SphereMesh.new()
			m.radial_segments = 16
			m.rings = 8
			m.radius = 0.1
			m.height = 0.1
			_mesh.mesh = m
			_mesh.scale = Vector3(1, 0.8, 0.7)
			_mesh.position = Vector3(0, 0, 0.02)
		Type.LOOSE:
			var m := BoxMesh.new()
			m.size = Vector3(0.2, 0.06, 0.1)
			_mesh.mesh = m
			_mesh.position = Vector3(0, 0, 0.05)
			_mesh.rotation_degrees = Vector3(0, 0, 8)
		Type.FOOT:
			var m := BoxMesh.new()
			m.size = Vector3(0.08, 0.035, 0.06)
			_mesh.mesh = m
			_mesh.position = Vector3(0, 0, 0.03)
	_mesh.scale *= 1.35
	_mesh.position.z *= 1.35
	add_child(_mesh)
	_update_material()


func _update_material() -> void:
	if _mesh == null:
		return
	var key := [type, chalked, highlighted]
	if not _mats.has(key):
		var col: Color = COLORS[type]
		if chalked:
			col = col.lerp(Color.WHITE, 0.3)
		var mat := StandardMaterial3D.new()
		mat.roughness = 0.8
		mat.albedo_color = col
		# A little self-glow keeps holds readable against bright rock.
		mat.emission_enabled = true
		mat.emission = Color(1, 1, 1) if highlighted else col
		mat.emission_energy_multiplier = 0.9 if highlighted else 0.25
		_mats[key] = mat
	_mesh.material_override = _mats[key]
