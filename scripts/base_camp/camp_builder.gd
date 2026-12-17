@tool
class_name CampBuilder
extends Node3D
## Builds the Base Camp village in code: plaza and campfire, the Gear Loft,
## the route board, Lucky Ray's dice stall, tents, prayer flags, the Camp
## Boulder, the shuttle truck and its road, and a ring of big boulders.
## The NPCs are nodes in base_camp.tscn so they can be moved in the editor.
## About 90 m across: roomy for 20 climbers at once.

const CANYON_PANORAMA := "res://assets/sky/cloudy_skyboxes/canyon_haze.png"
const KIT := "res://assets/nature/stylized_nature_megakit/"
## Quaternius Fantasy Props MegaKit (CC0): barrels, stalls, benches, lanterns...
const PROPS := "res://assets/props/fantasy_props_megakit/"
## Quaternius Medieval Village MegaKit (CC0): fences, wagon, wooden supports.
const VILLAGE := "res://assets/props/medieval_village_megakit/"
## Kenney Racing Kit pickup truck (CC0): the Canyon Shuttle. The model is 2.8 m long.
const TRUCK := "res://assets/vehicles/kenney_racing/vehicle-truck-yellow.glb"
const TRUCK_SCALE := 1.9
## The model's origin is where its tyres touch the ground, so it needs no lift. (It
## used to be raised 0.3 m, which left the Shuttle floating over the road.)
const TRUCK_LIFT := 0.0
## Where the logo goes on the truck's cab doors, in the truck's own metres (measured with
## rays against the model): the flat door skin is 1.14 m out from the centre line, the
## door is about 1.5 m up, and the cab sits around the middle of the truck.
const TRUCK_LOGO_SIZE := 0.7
const TRUCK_LOGO_POS := Vector3(1.14, 1.4, -0.1)
const ROCKS: Array[String] = ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"]

## Where things are. base_camp.gd reads these too.
const BOULDER_POS := Vector3(0, 0, -24)
const BOULDER_SIZE := Vector3(8, 4, 5)
const VAN_POS := Vector3(21, 0, 15)
const PLAZA_RADIUS := 15.0
const RING_RADIUS := 44.0

const TIMBER := Color("a8714a")
const TIMBER_DARK := Color("7a4e34")
const CANVAS := Color("f08a3c")
const CREAM := Color("f3e9dc")
const TEAL := Color("4fb2a8")
const CORAL := Color("e4572e")
const LAVENDER := Color("a98bc9")
const PEACH := Color("f2b48c")
const YELLOW := Color("f2c14e")

@export var seed_value: int = 11:
	set(value):
		seed_value = value
		if is_inside_tree():
			_build()


func _ready() -> void:
	_build()


func _build() -> void:
	for child in get_children():
		child.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_environment()
	_plaza()
	_campfire()
	_gear_loft(Vector3(-16, 0, -3))
	_route_board(Vector3(-4, 0, -10.5))
	_dice_stall(Vector3(16, 0, -3))
	_camp_boulder()
	_van_and_road()
	_tents(rng)
	_flags()
	_ring(rng)
	_greenery(rng)
	_tag_night_lights()


# --- Pieces -------------------------------------------------------------------

func _plaza() -> void:
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = PLAZA_RADIUS
	cyl.bottom_radius = PLAZA_RADIUS
	cyl.height = 0.02
	cyl.radial_segments = 48
	disc.mesh = cyl
	disc.position = Vector3(0, 0.01, 0)
	disc.material_override = _mat(Color("b07655"))
	add_child(disc)
	# Paths of flat stones out to the boulder and the van.
	for i in 7:
		_prop("RockPath_Round_Wide", Vector3(0.4 * sin(i), 0.02, -PLAZA_RADIUS - 0.5 - i * 1.0), i * 1.3, Vector3.ONE * 0.9, "")
	for i in 5:
		_prop("RockPath_Round_Thin", Vector3(PLAZA_RADIUS * 0.7 + i * 1.1, 0.02, PLAZA_RADIUS * 0.7 + i * 0.6), i * 0.9, Vector3.ONE * 0.9, "")


func _campfire() -> void:
	for i in 10:
		var a := TAU * i / 10.0
		_prop("Pebble_Round_%d" % (1 + i % 3), Vector3(sin(a), 0, cos(a)) * 1.1, a, Vector3.ONE * 0.75, "")
	# Crossed logs, nothing hanging over the fire.
	for i in 4:
		var log := _cylinder(0.11, 1.3, Vector3(0, 0.14, 0), TIMBER_DARK)
		log.rotation = Vector3(PI * 0.5, i * PI * 0.25, 0.25)
	# Folding camp chairs round the fire, some with a mug in the cup holder.
	var chair_cols := [TEAL, CORAL, YELLOW, Color("4f6d8f"), Color("5d8a4e"), CANVAS, LAVENDER]
	for i in 7:
		var a := TAU * i / 7.0 + 0.25
		var pos := Vector3(sin(a), 0, cos(a)) * 3.4
		var chair := _gear(CampGear.camp_chair(chair_cols[i]), pos, atan2(-pos.x, -pos.z), Vector3(0.65, 0.9, 0.6))
		if i % 2 == 0:
			var m := CampGear.mug([CREAM, TEAL, CORAL][i % 3])
			m.position = Vector3(0.36, CampGear.CHAIR_SEAT + 0.22, 0.15)
			chair.add_child(m)
	# Coolers double as seats further out.
	for i in 3:
		var a := TAU * i / 3.0 + 1.0
		var pos := Vector3(sin(a), 0, cos(a)) * 5.4
		_gear(CampGear.cooler([CORAL, TEAL, Color("4f6d8f")][i]), pos, atan2(-pos.x, -pos.z), Vector3(0.72, 0.43, 0.44))
	# A cook table: stove with a kettle on, mugs, a thermos and a water jug.
	var cook := Vector3(-4.6, 0, -2.6)
	var turn := atan2(-cook.x, -cook.z)
	_gear(CampGear.folding_table(1.4, 0.65), cook, turn, Vector3(1.4, CampGear.TABLE_H, 0.65))
	var on_top := func(node: Node3D, local: Vector3) -> void:
		_gear(node, cook + local.rotated(Vector3.UP, turn) + Vector3(0, CampGear.TABLE_H, 0), turn)
	on_top.call(CampGear.camp_stove(), Vector3(-0.3, 0, 0))
	on_top.call(CampGear.mug(CREAM), Vector3(0.25, 0, 0.12))
	on_top.call(CampGear.mug(TEAL), Vector3(0.4, 0, -0.05))
	on_top.call(CampGear.thermos(), Vector3(0.55, 0, 0.15))
	_gear(CampGear.water_jug(), cook + Vector3(0.9, 0, 0.6), turn)
	# Firewood stacked by the fire.
	for i in 5:
		var wood := _cylinder(0.09, 0.9, Vector3(-4.0 + (i % 3) * 0.19 + (i / 3) * 0.095, 0.09 + (i / 3) * 0.165, 3.2), TIMBER_DARK)
		wood.rotation.x = PI * 0.5
	var light := OmniLight3D.new()
	light.position = Vector3(0, 1.0, 0)
	light.light_color = Color("ff9a4a")
	light.light_energy = 2.2
	light.omni_range = 9.0
	add_child(light)
	var fire := CPUParticles3D.new()
	fire.position = Vector3(0, 0.25, 0)
	fire.amount = 48
	fire.lifetime = 0.9
	fire.direction = Vector3.UP
	fire.spread = 12.0
	fire.gravity = Vector3(0, 1.5, 0)
	fire.initial_velocity_min = 0.4
	fire.initial_velocity_max = 0.9
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = 0.3
	fire.scale_amount_min = 0.6
	fire.scale_amount_max = 1.4
	var ramp := Gradient.new()
	ramp.set_color(0, Color("ffd36a"))
	ramp.set_color(1, Color(0.9, 0.25, 0.1, 0.0))
	fire.color_ramp = ramp
	var flame := SphereMesh.new()
	flame.radius = 0.14
	flame.height = 0.28
	fire.mesh = flame
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.vertex_color_use_as_albedo = true
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fire.material_override = fm
	add_child(fire)
	var smoke := CPUParticles3D.new()
	smoke.position = Vector3(0, 1.4, 0)
	smoke.amount = 14
	smoke.lifetime = 3.0
	smoke.direction = Vector3.UP
	smoke.spread = 8.0
	smoke.gravity = Vector3(0.25, 0.3, 0)
	smoke.initial_velocity_min = 0.3
	smoke.initial_velocity_max = 0.6
	smoke.scale_amount_min = 1.0
	smoke.scale_amount_max = 2.5
	var sramp := Gradient.new()
	sramp.set_color(0, Color(0.85, 0.8, 0.75, 0.35))
	sramp.set_color(1, Color(0.9, 0.85, 0.8, 0.0))
	smoke.color_ramp = sramp
	var puff := SphereMesh.new()
	puff.radius = 0.25
	puff.height = 0.5
	smoke.mesh = puff
	smoke.material_override = fm
	add_child(smoke)


## The outfitter: a big canvas wall tent, open at the front (+x) with no beam,
## and a counter of folding tables. Juniper stands between counter and tent.
func _gear_loft(at: Vector3) -> void:
	_wall_tent(at + Vector3(-2.0, 0, 0), Vector3(5.0, 2.4, 7.0), Color("e8d4ae"), Color("c7613a"))
	# Counter: two folding tables end to end, gear for sale on top.
	for z in [-0.85, 0.85]:
		_gear(CampGear.folding_table(1.6, 0.7), at + Vector3(2.4, 0, z), PI * 0.5, Vector3(1.6, CampGear.TABLE_H, 0.7))
	var top := at + Vector3(2.4, CampGear.TABLE_H, 0)
	_gear(CampGear.rope_coil(Color("d9473b")), top + Vector3(0, 0, -1.3), 0.0)
	_gear(CampGear.rope_coil(TEAL), top + Vector3(0.05, 0, -0.85), 0.0)
	_item("chalk", top + Vector3(0, 0.15, -0.35), 0.3)
	_item("first_aid", top + Vector3(0, 0.1, 0.35), 1.2)
	_item("energy_bar", top + Vector3(0.05, 0.06, 0.8), 0.4)
	var axe := _item("ice_axe", top + Vector3(0, 0.04, 1.3), PI * 0.5)
	axe.rotation.x = PI * 0.5
	_gear(CampGear.lantern(1.0), top + Vector3(-0.1, 0, 0.05), 0.0)
	# Stock inside the tent and by the door: gear bins stacked square, coolers, duffels.
	var back := at + Vector3(-3.6, 0, 0)
	for z in [-2.2, -1.4]:
		_gear(CampGear.gear_bin(Color("4f6d8f")), back + Vector3(0, 0, z), PI * 0.5, Vector3(0.7, 0.4, 0.45))
		_gear(CampGear.gear_bin(Color("e0b13a")), back + Vector3(0, 0.4, z), PI * 0.5, Vector3(0.7, 0.4, 0.45))
	_gear(CampGear.duffel(CORAL), back + Vector3(0.1, 0, 1.6), PI * 0.5, Vector3(0.8, 0.4, 0.4))
	_gear(CampGear.duffel(Color("3f6b4a")), back + Vector3(0.1, 0.38, 1.6), PI * 0.5 + 0.2)
	_gear(CampGear.cooler(TEAL), at + Vector3(1.3, 0, 2.9), 0.1, Vector3(0.72, 0.43, 0.44))
	_gear(CampGear.water_jug(), at + Vector3(2.1, 0, 3.0), 0.4, Vector3(0.28, 0.4, 0.24))
	for i in 2:
		_gear(CampGear.gear_bin(Color("5d8a4e"), Vector3(0.8, 0.45, 0.55)), at + Vector3(1.3, i * 0.45, -3.2), 0.0, Vector3(0.8, 0.45, 0.55))
	_gear(CampGear.gear_bin(Color("4f6d8f"), Vector3(0.8, 0.45, 0.55)), at + Vector3(2.3, 0, -3.3), 0.1, Vector3(0.8, 0.45, 0.55))
	_signboard("JUNIPER'S GEAR LOFT", at + Vector3(3.0, 0, 4.7), PI * 0.5 - 0.5, 2.6, true)


func _route_board(at: Vector3) -> void:
	for x in [-1.7, 1.7]:
		_cylinder(0.1, 3.7, at + Vector3(x, 1.85, 0), TIMBER_DARK, true)
	_box(Vector3(3.4, 2.0, 0.12), at + Vector3(0, 1.8, 0), TIMBER)
	_box(Vector3(3.6, 0.1, 0.14), at + Vector3(0, 2.84, 0), TIMBER_DARK)
	_box(Vector3(3.6, 0.1, 0.14), at + Vector3(0, 0.76, 0), TIMBER_DARK)
	# A little shingle roof over the board.
	var roof := _box(Vector3(4.2, 0.08, 1.1), at + Vector3(0, 3.62, 0.25), CORAL)
	roof.rotation.x = 0.35
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 10:
		var note := _box(Vector3(0.5, 0.6, 0.02), at + Vector3(-1.25 + (i % 5) * 0.62, 2.3 - (i / 5) * 0.8, 0.08), [CREAM, PEACH, YELLOW, Color("dfe8f0")][i % 4])
		note.rotation.z = rng.randf_range(-0.15, 0.15)
		_cylinder(0.025, 0.03, note.position + Vector3(0, 0.24, 0.02), CORAL).rotation.x = PI * 0.5
	_plank("ROUTE BOARD", at + Vector3(0, 3.2, 0.0), 0.0, 3.3, 0.55)
	# The back of the board is bare planks, so the club's logo is painted there (the
	# front is covered in notes).
	VertexLogo.stick(self, at + Vector3(0, 1.8, -0.06), Vector3(0, 0, -1), 1.5)
	# Old Mags' planning table: a topo map, a thermos, mugs and a lantern.
	var t := at + Vector3(-3.6, 0, 1.4)
	_gear(CampGear.folding_table(1.4, 0.7), t, 0.4, Vector3(1.4, CampGear.TABLE_H, 0.7))
	var top := t + Vector3(0, CampGear.TABLE_H, 0)
	_gear(CampGear.map_sheet(), top + Vector3(0.05, 0, 0.0), 0.5)
	_gear(CampGear.thermos(), top + Vector3(-0.5, 0, 0.1), 0.0)
	_gear(CampGear.mug(CORAL), top + Vector3(-0.35, 0, -0.15), 1.0)
	_gear(CampGear.lantern(0.6), top + Vector3(0.5, 0, -0.1), 0.0)
	_gear(CampGear.camp_chair(Color("4f6d8f")), t + Vector3(0.3, 0, 1.0), PI + 0.4, Vector3(0.65, 0.9, 0.6))
	_lamp(at + Vector3(0, 3.5, 0.6))


## Lucky Ray's dice table: a folding table with green felt, chairs for players
## on the plaza side (-x), Ray behind it with his coolers. Nothing hangs over him.
func _dice_stall(at: Vector3) -> void:
	var t := at + Vector3(-1.9, 0, 0)
	_gear(CampGear.folding_table(2.2, 0.9), t, PI * 0.5, Vector3(2.2, CampGear.TABLE_H, 0.9))
	var top := CampGear.TABLE_H
	_box(Vector3(0.84, 0.012, 2.14), t + Vector3(0, top + 0.006, 0), Color("2f6b5a"))  # felt
	for i in 2:
		var die := _box(Vector3(0.16, 0.16, 0.16), t + Vector3(0, top + 0.09, -0.2 + i * 0.35), Color.WHITE)
		die.rotation = Vector3(0.3 * i, 0.7 + i, 0.2)
		for k in 3:
			var pip := _cylinder(0.022, 0.01, die.position + Vector3(0, 0.082, 0) + Vector3(-0.04 + k * 0.04, 0, -0.04 + k * 0.04).rotated(Vector3.UP, die.rotation.y), Color("1d2430"))
			pip.rotation = die.rotation
	_item("bolts", t + Vector3(0.1, top + 0.12, 0.7), 0.0)
	_item("bolts", t + Vector3(-0.1, top + 0.12, -0.8), 1.0)
	_gear(CampGear.mug(YELLOW), t + Vector3(0.25, top, 0.95), 0.0)
	_gear(CampGear.lantern(0.9), t + Vector3(0.25, top, -1.0), 0.0)
	# Chairs for the players, Ray's own chair and his kit behind him.
	for z in [-0.75, 0.75]:
		_gear(CampGear.camp_chair([TEAL, CORAL][int(z > 0)]), at + Vector3(-3.1, 0, z), PI * 0.5, Vector3(0.65, 0.9, 0.6))
	_gear(CampGear.camp_chair(LAVENDER), at + Vector3(0.0, 0, 0.9), -PI * 0.5 - 0.3, Vector3(0.65, 0.9, 0.6))
	_gear(CampGear.cooler(Color("6b4a8a")), at + Vector3(0.4, 0, -1.2), PI * 0.5, Vector3(0.72, 0.43, 0.44))
	_gear(CampGear.cooler(YELLOW, Vector3(0.5, 0.35, 0.35)), at + Vector3(0.4, 0.43, -1.25), PI * 0.5 + 0.2)
	_gear(CampGear.duffel(TEAL), at + Vector3(0.6, 0, 2.2), 0.3, Vector3(0.8, 0.4, 0.4))
	# Name board standing beside the table, not in front of Ray.
	_signboard("LUCKY RAY'S DICE", at + Vector3(-2.6, 0, 2.6), -PI * 0.5 + 0.5, 2.4, true)


## A practice block to climb in camp: bare rock, about 4 m.
func _camp_boulder() -> void:
	var rock := _box(BOULDER_SIZE, BOULDER_POS + Vector3(0, BOULDER_SIZE.y * 0.5, 0), PEACH, true)
	rock.material_override = _rock_material(Color("ffc9a0"), 0.25)
	for side in [-1.0, 1.0]:
		_prop(ROCKS[0 if side < 0 else 2], BOULDER_POS + Vector3(side * (BOULDER_SIZE.x * 0.5 + 1.2), 0, -0.5), side, Vector3.ONE * 1.8, "hull")
	# Crash pads in front (flat, no collision).
	for i in 3:
		_box(Vector3(1.8, 0.12, 1.3), BOULDER_POS + Vector3(-2.2 + i * 2.2, 0.06, BOULDER_SIZE.z * 0.5 + 0.9), [TEAL, CORAL, LAVENDER][i])
	_signboard("CAMP BOULDER  V0", BOULDER_POS + Vector3(-BOULDER_SIZE.x * 0.5 - 0.6, 0, BOULDER_SIZE.z * 0.5 + 2.0), 0.25, 2.8, false)


func _van_and_road() -> void:
	var road := _box(Vector3(46, 0.02, 5), Vector3(VAN_POS.x + 20, 0.015, VAN_POS.z), Color("b98a63"))
	road.material_override.roughness = 1.0
	var v := VAN_POS
	# Kenney Racing Kit pickup (CC0), scaled up to real size, nose towards the gate (+x).
	var truck := _asset(TRUCK, v + Vector3(0, TRUCK_LIFT * TRUCK_SCALE, 0), PI * 0.5, Vector3.ONE * TRUCK_SCALE, "box")
	if truck != null and truck.has_meta("body"):
		(truck.get_meta("body") as Node).add_to_group(Climber.NO_CLIMB)
	_truck_logos(v)
	# Gear waiting to be loaded.
	_gear(CampGear.gear_bin(Color("4f6d8f"), Vector3(0.8, 0.45, 0.55)), v + Vector3(-4.0, 0, 1.9), 0.0, Vector3(0.8, 0.45, 0.55))
	_gear(CampGear.gear_bin(Color("e0b13a"), Vector3(0.8, 0.45, 0.55)), v + Vector3(-4.0, 0.45, 1.9), 0.1, Vector3(0.8, 0.45, 0.55))
	_gear(CampGear.cooler(CORAL), v + Vector3(-4.9, 0, 1.2), 0.4, Vector3(0.72, 0.43, 0.44))
	_gear(CampGear.duffel(TEAL), v + Vector3(-4.6, 0, 2.6), 2.0, Vector3(0.8, 0.4, 0.4))
	for i in 8:
		for z in [-1.0, 1.0]:
			_asset(VILLAGE + ("Prop_WoodenFence_Single.gltf" if i % 3 == 0 else "Prop_WoodenFence_Extension1.gltf"),
				Vector3(v.x + 4.5 + i * 2.05, 0, v.z + z * 3.0), 0.0, Vector3.ONE, "")
	_signboard("CANYON SHUTTLE", v + Vector3(-4.6, 0, -2.0), 0.5, 2.6, true)
	# A gate where the road leaves camp, so you go by van.
	for z in [-2.8, 2.8]:
		_box(Vector3(0.3, 1.4, 0.3), Vector3(RING_RADIUS - 2, 0.7, VAN_POS.z + z), TIMBER_DARK, true)
	_box(Vector3(0.25, 0.25, 6.0), Vector3(RING_RADIUS - 2, 1.2, VAN_POS.z), CORAL)
	var wall := _box(Vector3(0.5, 4.0, 12.0), Vector3(RING_RADIUS - 2, 2.0, VAN_POS.z), CORAL, true)
	wall.visible = false
	if wall.has_meta("body"):
		(wall.get_meta("body") as Node).add_to_group(Climber.NO_CLIMB)


## The VERTEX logo on both cab doors of the Shuttle, like a company vehicle. A pivot sits at
## the truck's origin and turns with it, so the positions are in the truck's own metres.
func _truck_logos(at: Vector3) -> void:
	var pivot := Node3D.new()
	pivot.name = "TruckLogos"
	pivot.position = at
	pivot.rotation.y = PI * 0.5
	add_child(pivot)
	for side in [-1.0, 1.0]:
		VertexLogo.stick(pivot, Vector3(TRUCK_LOGO_POS.x * side, TRUCK_LOGO_POS.y, TRUCK_LOGO_POS.z), Vector3(side, 0, 0), TRUCK_LOGO_SIZE)


func _tents(rng: RandomNumberGenerator) -> void:
	var spots := [
		Vector3(-24, 0, 8), Vector3(-27, 0, 14), Vector3(-21, 0, 18), Vector3(-30, 0, 2),
		Vector3(-28, 0, -10), Vector3(-22, 0, -18), Vector3(-14, 0, -24), Vector3(12, 0, -24),
		Vector3(20, 0, -18), Vector3(27, 0, -10), Vector3(29, 0, 2), Vector3(-8, 0, 26),
		Vector3(2, 0, 30), Vector3(10, 0, 27),
	]
	var cols := [TEAL, CANVAS, CORAL, LAVENDER, YELLOW, PEACH]
	for i in spots.size():
		var p: Vector3 = spots[i]
		var face := atan2(-p.x, -p.z)  # door towards the fire
		_tent(p, face + rng.randf_range(-0.3, 0.3), cols[i % cols.size()])


## An A-frame tent with a ridge pole, door flaps, guy ropes and some kit by the door.
func _tent(at: Vector3, rot_y: float, col: Color) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = rot_y
	add_child(root)
	var w := 2.6
	var h := 1.7
	var d := 3.2
	var half_angle := atan2(w * 0.5, h)
	var slant := sqrt(h * h + w * w * 0.25)
	for side in [-1.0, 1.0]:
		var panel := _box(Vector3(0.05, slant, d), Vector3(side * w * 0.25, h * 0.5, 0), col)
		panel.rotation.z = side * half_angle
		_reparent(panel, root)
		# Logo patch on the outer face of one slope (panel-local +x is out, because the
		# panel leans in at the top). Every tent carries it on its right-hand slope.
		if side > 0.0:
			VertexLogo.stick(panel, Vector3(0.027, 0, 0), Vector3.RIGHT, minf(slant * 0.62, 1.0))
	# Back wall and a darker door, flaps tied open.
	var back := MeshInstance3D.new()
	var tri := PrismMesh.new()
	tri.size = Vector3(w, h, 0.04)
	back.mesh = tri
	back.position = Vector3(0, h * 0.5, -d * 0.5)
	back.material_override = _mat(col.darkened(0.15))
	root.add_child(back)
	var door := MeshInstance3D.new()
	var dtri := PrismMesh.new()
	dtri.size = Vector3(w * 0.75, h * 0.8, 0.02)
	door.mesh = dtri
	door.position = Vector3(0, h * 0.4, d * 0.5 - 0.05)
	door.material_override = _mat(Color("3a2f45"))
	root.add_child(door)
	for side in [-1.0, 1.0]:
		var flap := _box(Vector3(0.45, 1.0, 0.03), Vector3(side * 0.75, 0.55, d * 0.5 + 0.05), col.lightened(0.1))
		flap.rotation = Vector3(0, side * 0.6, side * 0.45)
		_reparent(flap, root)
	# Poles, ridge and guy ropes to pegs.
	for z in [-d * 0.5 - 0.02, d * 0.5 + 0.02]:
		_reparent(_cylinder(0.035, h + 0.25, Vector3(0, (h + 0.25) * 0.5, z), TIMBER_DARK), root)
	var ridge := _cylinder(0.03, d + 0.1, Vector3(0, h + 0.01, 0), TIMBER_DARK)
	ridge.rotation.x = PI * 0.5
	_reparent(ridge, root)
	for z in [-1.0, 1.0]:
		var top := Vector3(0, h + 0.2, z * (d * 0.5 + 0.02))
		var peg := Vector3(0, 0.05, z * (d * 0.5 + 1.1))
		_reparent(_rope(top, peg), root)
	for side in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_reparent(_rope(Vector3(side * w * 0.3, h * 0.45, z * d * 0.35), Vector3(side * (w * 0.5 + 0.7), 0.05, z * d * 0.45)), root)
	# Bedroll and a bit of kit by the door.
	var roll := _cylinder(0.16, 0.9, Vector3(0.8, 0.16, d * 0.5 + 0.6), [TEAL, CORAL, YELLOW][int(absf(at.x + at.z)) % 3])
	roll.rotation.z = PI * 0.5
	_reparent(roll, root)
	var pick := int(absf(at.x * 3.0 + at.z)) % 4
	var k: Node3D = [CampGear.duffel(col.darkened(0.3)), CampGear.cooler(Color("4f6d8f")), CampGear.camp_chair(col.darkened(0.2)), CampGear.water_jug()][pick]
	root.add_child(k)
	k.position = Vector3(-0.9, 0, d * 0.5 + 0.5)
	k.rotation.y = 0.4
	if not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		body.add_to_group(Climber.NO_CLIMB)
		var shape := CollisionShape3D.new()
		var cs := ConvexPolygonShape3D.new()
		cs.points = PackedVector3Array([
			Vector3(-w * 0.5, 0, -d * 0.5), Vector3(w * 0.5, 0, -d * 0.5), Vector3(-w * 0.5, 0, d * 0.5),
			Vector3(w * 0.5, 0, d * 0.5), Vector3(0, h, -d * 0.5), Vector3(0, h, d * 0.5)])
		shape.shape = cs
		body.add_child(shape)
		root.add_child(body)


## A canvas wall tent: low walls, pitched roof, open front (+x).
func _wall_tent(at: Vector3, size: Vector3, canvas: Color, trim: Color) -> void:
	var wall_h := size.y * 0.6
	_box(Vector3(0.06, wall_h, size.z), at + Vector3(-size.x * 0.5, wall_h * 0.5, 0), canvas, true)
	for z in [-1.0, 1.0]:
		_box(Vector3(size.x, wall_h, 0.06), at + Vector3(0, wall_h * 0.5, z * size.z * 0.5), canvas, true)
	var roof_h := size.y - wall_h + 0.6
	var slant := sqrt(roof_h * roof_h + size.z * size.z * 0.25) + 0.3
	var tilt := atan2(size.z * 0.5, roof_h)
	for z in [-1.0, 1.0]:
		var panel := _box(Vector3(size.x + 0.5, 0.06, slant), at + Vector3(0.2, wall_h + roof_h * 0.5, z * size.z * 0.25), canvas.darkened(0.05))
		panel.rotation.x = z * (PI * 0.5 - tilt)
	var gable := MeshInstance3D.new()
	var tri := PrismMesh.new()
	tri.size = Vector3(size.z, roof_h, 0.06)
	gable.mesh = tri
	gable.rotation.y = PI * 0.5
	gable.position = at + Vector3(-size.x * 0.5, wall_h + roof_h * 0.5, 0)
	gable.material_override = _mat(canvas)
	add_child(gable)
	# Trim stripe along the sides. The front is wide open: no poles or beam across it.
	for z in [-1.0, 1.0]:
		_box(Vector3(size.x + 0.02, 0.18, 0.07), at + Vector3(0, wall_h - 0.12, z * size.z * 0.5), trim)


## Strings of little coloured flags over the plaza.
func _flags() -> void:
	var poles := [Vector3(-11, 0, -9), Vector3(11, 0, -9), Vector3(11, 0, 9), Vector3(-11, 0, 9)]
	for p: Vector3 in poles:
		_cylinder(0.09, 5.2, p + Vector3(0, 2.6, 0), TIMBER_DARK, true)
		_lamp(p + Vector3(-p.x, 0, -p.z).normalized() * 0.3 + Vector3(0, 3.1, 0))
	var cols := [TEAL, YELLOW, CORAL, CREAM, LAVENDER]
	for i in poles.size():
		var a: Vector3 = poles[i] + Vector3(0, 5.0, 0)
		var b: Vector3 = poles[(i + 1) % poles.size()] + Vector3(0, 5.0, 0)
		var n := 18
		for k in n:
			var t := (k + 0.5) / n
			var pos := a.lerp(b, t) + Vector3(0, -1.2 * 4.0 * t * (1.0 - t), 0)
			var flag := _box(Vector3(0.45, 0.5, 0.02), pos + Vector3(0, -0.25, 0), cols[k % cols.size()])
			flag.look_at_from_position(flag.position, flag.position + (b - a).cross(Vector3.UP), Vector3.UP)
			flag.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED


## Big boulders round the edge of camp. You can't climb out over them.
func _ring(rng: RandomNumberGenerator) -> void:
	var n := 46
	for i in n:
		var a := TAU * i / n
		var dir := Vector3(sin(a), 0, cos(a))
		var road_gap := absf(dir.z * RING_RADIUS - VAN_POS.z) < 5.0 and dir.x > 0.8
		if road_gap:
			continue
		var sc := rng.randf_range(4.0, 7.5)
		var r := RING_RADIUS + sc * 1.2 + rng.randf_range(0.0, 4.0)
		var body := _prop(ROCKS[rng.randi() % ROCKS.size()], dir * r + Vector3(0, -0.5, 0), rng.randf_range(0, TAU),
			Vector3(sc, sc * rng.randf_range(1.0, 1.6), sc), "hull")
		if body != null and body.has_meta("body"):
			(body.get_meta("body") as Node).add_to_group(Climber.NO_CLIMB)
	# Invisible fence just inside the rocks, in case of gaps.
	if not Engine.is_editor_hint():
		var fence := StaticBody3D.new()
		fence.add_to_group(Climber.NO_CLIMB)
		for i in 64:
			var a := TAU * i / 64.0
			var shape := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(5.0, 30.0, 1.0)
			shape.shape = bs
			shape.position = Vector3(sin(a), 0, cos(a)) * (RING_RADIUS + 3.0) + Vector3(0, 15, 0)
			shape.rotation.y = a
			fence.add_child(shape)
		add_child(fence)


func _greenery(rng: RandomNumberGenerator) -> void:
	var placed := 0
	var tries := 0
	while placed < 70 and tries < 700:
		tries += 1
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(PLAZA_RADIUS + 3.0, RING_RADIUS - 1.0)
		var p := Vector3(sin(a), 0, cos(a)) * r
		if _blocked(p):
			continue
		var big := placed < 10
		var model: String = ["TwistedTree_1", "TwistedTree_3", "DeadTree_1", "DeadTree_2"][placed % 4] if big \
			else ["Bush_Common", "Grass_Wispy_Tall", "Grass_Wispy_Short", "Plant_1", "Plant_7"][placed % 5]
		var sc := rng.randf_range(0.4, 0.6) if big else rng.randf_range(0.8, 1.4)
		if big and r < 30.0:
			continue
		_prop(model, p, rng.randf_range(0, TAU), Vector3.ONE * sc, "trunk" if big else "")
		placed += 1


## Keeps scattered plants off tents, buildings, the boulder and the road.
func _blocked(p: Vector3) -> bool:
	if p.distance_to(TentPitch.SPOT) < 5.0:
		return true
	if p.x > 10.0 and absf(p.z - VAN_POS.z) < 5.0:
		return true
	if absf(p.x) < 9.0 and p.z < -18.0:
		return true
	if absf(p.x) > 12.0 and absf(p.x) < 21.0 and absf(p.z + 3.0) < 6.0:
		return true
	return false


func _environment() -> void:
	# Same sky as the canyon, and the same world clock: stars and moon at night, the
	# camp's lanterns and fire light up, fireflies drift about (see DayNight).
	var sky := Sky.new()
	var pano := load(CANYON_PANORAMA) as Texture2D
	var night_sky: ShaderMaterial = null
	if pano != null and not Engine.is_editor_hint():
		night_sky = ShaderMaterial.new()
		night_sky.shader = load("res://scripts/daynight/night_sky.gdshader")
		night_sky.set_shader_parameter(&"pano", pano)
		sky.sky_material = night_sky
		sky.radiance_size = Sky.RADIANCE_SIZE_64
	else:
		var sky_mat := ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = Color("7fa6d6")
		sky_mat.sky_horizon_color = Color("f6c79a")
		sky_mat.ground_horizon_color = Color("e0a070")
		sky_mat.ground_bottom_color = Color("a0603a")
		sky_mat.sun_angle_max = 20.0
		sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.8
	env.fog_enabled = true
	env.fog_light_color = Color("f2c9a0")
	env.fog_density = 0.005
	env.fog_aerial_perspective = 0.4
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffe2b8")
	sun.light_energy = 0.7
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	sun.rotation_degrees = Vector3(-38, 40, 0)
	add_child(sun)
	if night_sky != null:
		var cycle := DayNight.new()
		cycle.name = "DayNight"
		cycle.env = env
		cycle.sun = sun
		cycle.sky_material = night_sky
		add_child(cycle)


## Every lamp, lantern and the fire in the camp belongs to the night: off by day, on
## after dusk. Built last so all the lights exist.
func _tag_night_lights() -> void:
	for node in find_children("*", "OmniLight3D", true, false):
		var light := node as OmniLight3D
		if light.is_in_group(NightLight.GROUP):
			continue
		var fire := light.light_color.r > 0.95 and light.light_color.g < 0.65  # the campfire's orange
		NightLight.tag(light, 0.25 if fire else 0.08, 60.0)


# --- Helpers --------------------------------------------------------------------

func _signboard(text: String, base: Vector3, rot_y: float, width: float, posts: bool) -> void:
	var board_y := 2.15 if posts else 1.2
	var height := 0.55 if posts else 0.5
	var root := Node3D.new()
	root.position = base
	root.rotation.y = rot_y
	add_child(root)
	if posts:
		for x in [-width * 0.5 + 0.1, width * 0.5 - 0.1]:
			_reparent(_cylinder(0.07, board_y + height * 0.5 + 0.15, Vector3(x, (board_y + height * 0.5 + 0.15) * 0.5, 0), TIMBER_DARK, true), root)
		# A little roof keeps the paint dry.
		var cap := _box(Vector3(width + 0.3, 0.06, 0.35), Vector3(0, board_y + height * 0.5 + 0.2, 0), CORAL)
		_reparent(cap, root)
	else:
		_reparent(_cylinder(0.06, board_y, Vector3(0, board_y * 0.5, -0.06), TIMBER_DARK), root)
	var plank := _plank(text, Vector3(0, board_y, 0), 0.0, width, height)
	_reparent(plank, root)


## A plank with a dark frame and painted letters on both faces. Returns its node.
func _plank(text: String, pos: Vector3, rot_y: float, width: float, height: float) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	add_child(root)
	_reparent(_box(Vector3(width, height, 0.08), Vector3.ZERO, TIMBER), root)
	for y in [-1.0, 1.0]:
		_reparent(_box(Vector3(width + 0.06, 0.06, 0.1), Vector3(0, y * height * 0.5, 0), TIMBER_DARK), root)
	for x in [-1.0, 1.0]:
		_reparent(_box(Vector3(0.06, height + 0.06, 0.1), Vector3(x * width * 0.5, 0, 0), TIMBER_DARK), root)
	for face in [1.0, -1.0]:
		var label := _text(text, width * 0.86, CREAM, Color("4a2c1e"))
		label.position = Vector3(0, 0, face * 0.045)
		label.rotation.y = 0.0 if face > 0.0 else PI
		root.add_child(label)
	return root


## Flat painted text (not floating, not facing the camera) about `width` metres wide.
func _text(text: String, width: float, col: Color, outline: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.outline_size = 10
	l.modulate = col
	l.outline_modulate = outline
	l.double_sided = false
	l.pixel_size = width / (text.length() * 0.62 * l.font_size)
	return l


## Puts a model squarely on top of another one (by their bounding boxes).
func _stack_on(below: Node3D, path: String, rot_y: float, scl: Vector3, collide: String) -> Node3D:
	if below == null:
		return null
	var top := _bounds(below).end.y
	var node := _asset(path, below.position, below.rotation.y + rot_y, scl, "")
	if node == null:
		return null
	node.position.y += top - _bounds(node).position.y
	if collide != "":
		node.queue_free()
		node = _asset(path, Vector3(below.position.x, node.position.y, below.position.z), below.rotation.y + rot_y, scl, collide)
	return node


## World-space bounding box of a model's meshes.
func _bounds(node: Node3D) -> AABB:
	var box := AABB(node.global_position, Vector3.ZERO)
	var first := true
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var b := mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _lamp(pos: Vector3) -> void:
	var bulb := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.12
	s.height = 0.24
	bulb.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = YELLOW
	m.emission_enabled = true
	m.emission = Color("ffcf70")
	m.emission_energy_multiplier = 2.0
	bulb.material_override = m
	bulb.position = pos
	add_child(bulb)
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = Color("ffc070")
	light.light_energy = 0.8
	light.omni_range = 5.0
	add_child(light)


func _roof(size: Vector3, pos: Vector3, col: Color) -> void:
	var roof := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(size.z, size.y, size.x)
	roof.mesh = prism
	roof.rotation.y = PI * 0.5
	roof.position = pos
	roof.material_override = _mat(col)
	add_child(roof)


## Adds a CampGear piece. solid (size of its footprint and height) gives it a
## box body so you can't walk through it; leave it zero for small things.
func _gear(node: Node3D, pos: Vector3, rot_y: float, solid := Vector3.ZERO) -> Node3D:
	node.position = pos
	node.rotation.y = rot_y
	add_child(node)
	if solid != Vector3.ZERO and not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		body.add_to_group(Climber.NO_CLIMB)
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = solid
		shape.shape = bs
		shape.position = Vector3(0, solid.y * 0.5, 0)
		body.add_child(shape)
		body.position = pos
		body.rotation.y = rot_y
		add_child(body)
	return node


## Adds the pickup model of an item (LootModel), for show only.
func _item(id: StringName, pos: Vector3, rot_y: float) -> Node3D:
	return _gear(LootModel.build(id), pos, rot_y)


## Places a MegaKit model from the nature kit. See _asset.
func _prop(model: String, pos: Vector3, rot_y: float, scl: Vector3, collide: String) -> Node3D:
	return _asset(KIT + model + ".gltf", pos, rot_y, scl, collide)


## Places a model. collide: "hull" (follows its shape), "box" (its bounding
## box), "trunk" (thin cylinder, not climbable) or "". The physics body, if
## any, is kept in the node's "body" meta.
func _asset(path: String, pos: Vector3, rot_y: float, scl: Vector3, collide: String) -> Node3D:
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var node := packed.instantiate() as Node3D
	node.position = pos
	node.rotation.y = rot_y
	node.scale = scl
	add_child(node)
	if collide != "" and not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		if collide == "hull" or collide == "box":
			var points := PackedVector3Array()
			var to_model := node.global_transform.affine_inverse()
			for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
				var xf := to_model * mi.global_transform
				if collide == "box":
					var b := mi.get_aabb()
					for c in 8:
						points.append((xf * b.get_endpoint(c)) * scl)
				else:
					for p in mi.mesh.create_convex_shape().points:
						points.append((xf * p) * scl)
			var hull := ConvexPolygonShape3D.new()
			hull.points = points
			shape.shape = hull
		else:
			var cs := CylinderShape3D.new()
			cs.radius = 0.6 * scl.x
			cs.height = 4.0 * scl.y
			shape.shape = cs
			shape.position = Vector3(0, 2.0 * scl.y, 0)
			body.add_to_group(Climber.NO_CLIMB)
		body.add_child(shape)
		body.position = pos
		body.rotation.y = rot_y
		add_child(body)
		node.set_meta("body", body)
	return node


func _cylinder(radius: float, height: float, pos: Vector3, col: Color, solid := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 10
	mi.mesh = m
	mi.material_override = _mat(col)
	mi.position = pos
	add_child(mi)
	if solid and not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		body.add_to_group(Climber.NO_CLIMB)
		var shape := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = radius
		cs.height = height
		shape.shape = cs
		body.add_child(shape)
		body.position = pos
		add_child(body)
	return mi


## A thin straight rope between two points.
func _rope(a: Vector3, b: Vector3) -> MeshInstance3D:
	var r := _cylinder(0.012, a.distance_to(b), (a + b) * 0.5, CREAM)
	r.look_at_from_position(r.position, b, Vector3.UP if absf((b - a).normalized().y) < 0.99 else Vector3.RIGHT)
	r.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	return r


func _reparent(node: Node3D, parent: Node3D) -> void:
	var xf := node.transform
	node.get_parent().remove_child(node)
	parent.add_child(node)
	node.transform = xf


func _box(size: Vector3, pos: Vector3, col: Color, solid := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = _mat(col)
	mi.position = pos
	add_child(mi)
	if solid and not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		shape.shape = bs
		body.add_child(shape)
		body.position = pos
		add_child(body)
		mi.set_meta("body", body)
	return mi


func _mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 1.0
	return m


func _rock_material(tint: Color, uv_scale: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(KIT + "Rocks_Desert_Diffuse.png")
	mat.albedo_color = tint
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * uv_scale
	mat.roughness = 1.0
	return mat
