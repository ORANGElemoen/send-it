class_name LootModel
extends RefCounted
## The 3D model for each item lying around in the world. Coins and pebbles come
## from the CC0 packs; everything else is built from simple shapes in the warm,
## flat-coloured VERTEX style.
## Every model is centred on its origin and about SIZE metres across.
## Inventory icons are rendered from these same models by tools/item_icons.gd
## (assets/ui/item_icons/), so re-run that tool after changing a model.

const SIZE := 0.34
const PROPS := "res://assets/props/fantasy_props_megakit/"
const PEBBLES := "res://assets/nature/stylized_nature_megakit/"
## Items with a ready-made model.
const MODELS: Dictionary[StringName, String] = {
	&"bolts": "res://assets/third_party/kaykit_dungeon_remastered/coin_stack_small.glb",
}

## Items other threads are adding that aren't in ItemDB yet. They already have a
## model and an icon (named after the id), so they look right as soon as they're added.
const UPCOMING: Array[StringName] = [&"headlamp", &"flashlight", &"battery",
	&"steel_axe", &"titanium_axe", &"liquid_chalk", &"trail_mix", &"chalk_bucket", &"big_pack"]

## Icon angles that differ from the default three-quarter view.
const ICON_TURNS: Dictionary[StringName, Vector3] = {
	&"rocks": Vector3(40, -20, 0),
	&"geode": Vector3(10, -35, 0),
	&"pistol": Vector3(16, 62, 0),
	&"rifle": Vector3(16, 62, 0),
	&"flares": Vector3(60, -25, 0),
}

const WHITE := Color("f7f2e8")
const RED := Color("d8412f")
const DARK := Color("2b2d42")
const STEEL := Color("aeb8c2")
const STEEL_DARK := Color("6c7a89")
const ORANGE := Color("e4572e")
const TEAL := Color("2a9d8f")
const TEAL_DARK := Color("1f7268")
const SAND := Color("e9c46a")
const NET := Color("8d8579")
const GOLD := Color("f2c14e")


static func build(id: StringName) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	if MODELS.has(id):
		body.add_child((load(MODELS[id]) as PackedScene).instantiate())
	else:
		match id:
			&"climbing_axe", &"steel_axe", &"titanium_axe":
				var axe := IceAxeModel.new()
				axe.look = id
				body.add_child(axe)
				body.position.y = -0.16
				body.rotation.z = 0.6
				body.scale = Vector3.ONE * 0.8
				return root  # builds itself once it's in the tree, so it can't be measured here
			&"bandage": _bandage(body)
			&"first_aid": _first_aid(body)
			&"energy_bar": _energy_bars(body)
			&"lost_camera": _camera(body)
			&"old_watch": _watch(body)
			&"geode": _geode(body)
			&"pitons": _pitons(body)
			&"chalk": _chalk_ball(body)
			&"water": _water_bottle(body)
			&"rope": _rope(body)
			&"rocks": _rocks(body)
			&"flare_pistol": _flare_pistol(body)
			&"pistol", &"rifle":
				# The same CC0 gun you hold (GunDB), so the pickup and the icon match it.
				body.add_child(GunDB.make_model(id))
				_fit(body, 0.46 if id == &"rifle" else SIZE)
				return root
			&"flares": _flares(body)
			&"pistol_ammo": _ammo_box(body, false)
			&"rifle_ammo": _ammo_box(body, true)
			&"ice_axe": _old_axe(body)
			&"headlamp": _headlamp(body)
			&"liquid_chalk": _liquid_chalk(body)
			&"trail_mix": _trail_mix(body)
			&"summit_ration": _summit_ration(body)
			&"chalk_bucket": _chalk_bucket(body)
			&"big_pack": _big_pack(body)
			&"alpine_pack": _alpine_pack(body)
			&"rental_shoes": _shoe(body, &"climb", SAND, ORANGE)
			&"crag_shoes": _shoe(body, &"climb", ORANGE, DARK)
			&"comp_shoes": _shoe(body, &"climb", RED, GOLD)
			&"trail_runners": _shoe(body, &"run", TEAL, SAND)
			&"fell_runners": _shoe(body, &"run", ORANGE, TEAL_DARK)
			&"peak_runners": _shoe(body, &"run", GOLD, DARK)
			&"approach_shoes": _shoe(body, &"approach", TEAL_DARK, ORANGE)
			&"haul_boots": _shoe(body, &"boot", NET, ORANGE)
			&"send_kicks": _shoe(body, &"climb", TEAL, GOLD)
			&"flashlight": _flashlight(body)
			&"battery": _battery(body)
			_: body.add_child((load(PROPS + "Bag.gltf") as PackedScene).instantiate())
	_fit(body)
	return root


## How an item is turned for its inventory icon (degrees): a three-quarter view
## from slightly above unless the item reads better from another side.
static func icon_turn(id: StringName) -> Vector3:
	return ICON_TURNS.get(id, Vector3(22, -32, 0))


## Scales and centres whatever is in body.
static func _fit(body: Node3D, size := SIZE) -> void:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != body:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var b := xf * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	var s := size / maxf(box.get_longest_axis_size(), 0.001)
	body.scale = Vector3.ONE * s
	body.position = -box.get_center() * s


# --- Built from shapes -------------------------------------------------------

static func _bandage(p: Node3D) -> void:
	_cyl(p, 0.12, 0.13, Vector3.ZERO, WHITE, Vector3(90, 0, 0))
	_cyl(p, 0.085, 0.134, Vector3.ZERO, Color("e3d9c6"), Vector3(90, 0, 0))
	_cyl(p, 0.035, 0.138, Vector3.ZERO, Color("a08c74"), Vector3(90, 0, 0))
	_box(p, Vector3(0.15, 0.012, 0.13), Vector3(0.07, -0.114, 0), WHITE)  # loose end


static func _first_aid(p: Node3D) -> void:
	_box(p, Vector3(0.36, 0.25, 0.13), Vector3.ZERO, RED)
	_box(p, Vector3(0.365, 0.012, 0.135), Vector3(0, 0.04, 0), Color("8f2419"))  # lid seam
	for side in [-1.0, 1.0]:
		_box(p, Vector3(0.14, 0.045, 0.01), Vector3(0, -0.04, 0.068 * side), WHITE)
		_box(p, Vector3(0.045, 0.14, 0.01), Vector3(0, -0.04, 0.068 * side), WHITE)
		_box(p, Vector3(0.02, 0.05, 0.025), Vector3(0.06 * side, 0.145, 0), DARK)
	_box(p, Vector3(0.14, 0.02, 0.025), Vector3(0, 0.17, 0), DARK)


static func _energy_bars(p: Node3D) -> void:
	for i in 2:
		var bar := Node3D.new()
		bar.position = Vector3(0.02 * i, 0.06 * i, -0.02 * i)
		bar.rotation_degrees = Vector3(0, 0, 14 - 22 * i)
		p.add_child(bar)
		var col := Color("e4572e") if i == 0 else Color("2fb89a")
		_box(bar, Vector3(0.3, 0.09, 0.045), Vector3.ZERO, col)
		_box(bar, Vector3(0.17, 0.093, 0.048), Vector3.ZERO, GOLD)
		for side in [-1.0, 1.0]:
			_box(bar, Vector3(0.035, 0.105, 0.012), Vector3(0.165 * side, 0, 0), STEEL)


static func _camera(p: Node3D) -> void:
	_box(p, Vector3(0.32, 0.17, 0.1), Vector3.ZERO, DARK)
	_box(p, Vector3(0.324, 0.05, 0.104), Vector3(0, 0.075, 0), STEEL)
	_box(p, Vector3(0.1, 0.05, 0.09), Vector3(0, 0.12, 0), STEEL)
	_cyl(p, 0.075, 0.08, Vector3(0, -0.01, 0.08), Color("3d4058"), Vector3(90, 0, 0))
	_cyl(p, 0.08, 0.02, Vector3(0, -0.01, 0.115), STEEL, Vector3(90, 0, 0))
	_cyl(p, 0.055, 0.006, Vector3(0, -0.01, 0.126), Color("5fb4d9"), Vector3(90, 0, 0))
	_cyl(p, 0.02, 0.025, Vector3(0.11, 0.11, 0), RED)
	_box(p, Vector3(0.045, 0.03, 0.01), Vector3(0.12, 0.07, 0.052), GOLD)


static func _watch(p: Node3D) -> void:
	_cyl(p, 0.13, 0.04, Vector3.ZERO, GOLD, Vector3(90, 0, 0), 0.6)
	_cyl(p, 0.108, 0.044, Vector3.ZERO, WHITE, Vector3(90, 0, 0))
	_box(p, Vector3(0.012, 0.075, 0.006), Vector3(0, 0.032, 0.024), DARK)
	_box(p, Vector3(0.055, 0.012, 0.006), Vector3(0.024, 0, 0.024), DARK)
	_cyl(p, 0.018, 0.035, Vector3(0, 0.145, 0), GOLD, Vector3.ZERO, 0.6)
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.026
	t.outer_radius = 0.038
	ring.mesh = t
	_place(p, ring, Vector3(0, 0.19, 0), GOLD, Vector3(90, 0, 0), 0.6)


static func _geode(p: Node3D) -> void:
	# Half a rough stone, cut face towards the viewer, with crystals inside.
	var shell := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.16
	s.height = 0.16
	s.is_hemisphere = true
	s.radial_segments = 9
	s.rings = 4
	shell.mesh = s
	_place(p, shell, Vector3.ZERO, Color("8a7565"), Vector3(-90, 0, 0))
	_cyl(p, 0.16, 0.012, Vector3(0, 0, 0.004), Color("e9dcf5"), Vector3(90, 0, 0))
	_cyl(p, 0.13, 0.014, Vector3(0, 0, 0.006), Color("6a3fb0"), Vector3(90, 0, 0))
	for i in 9:
		var a := i * 2.4
		var r := 0.03 * sqrt(float(i)) + 0.005
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 0.026
		c.height = 0.1 - i * 0.005
		c.radial_segments = 6
		m.mesh = c
		var col := Color("b98cff") if i % 2 == 0 else Color("8a5be0")
		_place(p, m, Vector3(cos(a) * r, sin(a) * r, 0.05), col, Vector3(90 - sin(a) * 18, cos(a) * 18, 0), 0.2, 0.5)


static func _pitons(p: Node3D) -> void:
	# Three knife-blade pitons fanned out, each with an eye for the carabiner.
	for i in 3:
		var one := Node3D.new()
		one.rotation_degrees = Vector3(0, 0, -24 + 24 * i)
		one.position = Vector3(-0.04 + 0.04 * i, 0, 0.02 * i)
		p.add_child(one)
		_cone(one, 0.02, 0.24, Vector3(0, -0.02, 0), STEEL, Vector3(180, 0, 0), 0.7, 4, Vector3(1.6, 1, 0.35))
		_box(one, Vector3(0.05, 0.03, 0.03), Vector3(0, 0.11, 0), STEEL_DARK, 0.7)
		_torus(one, 0.022, 0.036, Vector3(0.0, 0.15, 0), STEEL_DARK, Vector3(90, 0, 0), 0.7)
	# A bright carabiner clipped through all three eyes.
	_torus(p, 0.012, 0.024, Vector3(0, 0.16, 0.02), RED, Vector3(0, 0, 90), 0.5, Vector3(1.8, 1, 1))


static func _chalk_ball(p: Node3D) -> void:
	# A chalk ball: a soft white lump of chalk in a mesh sock, tied off on top.
	_sphere(p, 0.13, Vector3.ZERO, WHITE, Vector3(1.0, 0.92, 1.0))
	for lump in [Vector3(0.07, 0.06, 0.07), Vector3(-0.08, 0.03, 0.06), Vector3(0.02, -0.07, 0.09), Vector3(-0.05, 0.08, -0.03)]:
		_sphere(p, 0.065, lump, Color("fffdf7"))
	for i in 4:
		_torus(p, 0.126, 0.14, Vector3.ZERO, NET, Vector3(0, i * 45, 90), 0.0, Vector3(1, 0.92, 1))
	_torus(p, 0.126, 0.14, Vector3.ZERO, NET, Vector3.ZERO, 0.0, Vector3(1, 0.92, 1))
	_cyl(p, 0.03, 0.05, Vector3(0, 0.135, 0), NET)
	_torus(p, 0.006, 0.02, Vector3(0, 0.16, 0), ORANGE, Vector3(90, 0, 0))  # drawstring
	_box(p, Vector3(0.012, 0.07, 0.012), Vector3(0.03, 0.13, 0.02), ORANGE, 0.0, Vector3(0, 0, -40))


static func _water_bottle(p: Node3D) -> void:
	# A wide-mouth trail bottle: teal body, dark lid, tether loop, sand label.
	_cyl(p, 0.075, 0.26, Vector3.ZERO, TEAL, Vector3.ZERO, 0.1)
	_sphere(p, 0.075, Vector3(0, -0.13, 0), TEAL, Vector3(1, 0.25, 1))
	_cyl(p, 0.0765, 0.09, Vector3(0, -0.02, 0), SAND)
	_cyl(p, 0.0768, 0.012, Vector3(0, -0.02, 0), ORANGE)
	_cyl(p, 0.064, 0.035, Vector3(0, 0.145, 0), TEAL_DARK)  # shoulder
	_cyl(p, 0.062, 0.05, Vector3(0, 0.185, 0), DARK)  # lid
	_cyl(p, 0.066, 0.01, Vector3(0, 0.165, 0), DARK)
	_torus(p, 0.01, 0.03, Vector3(0, 0.235, 0), DARK, Vector3(90, 0, 0), 0.0, Vector3(1.5, 1, 1))  # lid loop
	_torus(p, 0.006, 0.016, Vector3(0.05, 0.21, 0.0), STEEL_DARK, Vector3(0, 0, 0), 0.7, Vector3(1, 1.6, 1))  # mini carabiner


static func _rope(p: Node3D) -> void:
	# A coiled dynamic rope in climbing colours, tied off around its middle.
	for i in 5:
		var col := RED if i % 2 == 0 else Color("e36a4f")
		_torus(p, 0.135 - i * 0.004, 0.17 - i * 0.004, Vector3(0.004 * i, 0.02 * i - 0.04, 0), col, Vector3(4 * i - 8, 0, 3 - 2 * i))
	for side in [-1.0, 1.0]:
		_box(p, Vector3(0.045, 0.13, 0.05), Vector3(0.152 * side, 0.0, 0), TEAL, 0.0, Vector3(0, 0, 0))
	# Tail ends hanging out of the coil.
	_cyl(p, 0.014, 0.11, Vector3(0.19, -0.08, 0.02), RED, Vector3(0, 0, 18))
	_cyl(p, 0.014, 0.09, Vector3(0.17, -0.08, 0.05), Color("e36a4f"), Vector3(10, 0, -12))


static func _rocks(p: Node3D) -> void:
	# A handful of throwing stones: pebbles from the nature pack.
	var picks := [["Pebble_Round_1", Vector3(-0.07, 0, 0), 1.0], ["Pebble_Round_2", Vector3(0.08, 0.0, 0.04), 0.9],
		["Pebble_Round_3", Vector3(0.0, 0.07, -0.03), 0.85]]
	for one: Array in picks:
		var r := (load(PEBBLES + str(one[0]) + ".gltf") as PackedScene).instantiate() as Node3D
		var holder := Node3D.new()
		p.add_child(holder)
		holder.add_child(r)
		_fit(holder, 0.17 * float(one[2]))
		holder.position += one[1]


static func _flare_pistol(p: Node3D) -> void:
	# A chunky orange flare pistol with a fat barrel and a red cartridge showing.
	_cyl(p, 0.05, 0.26, Vector3(0.03, 0.05, 0), ORANGE, Vector3(0, 0, 90))  # barrel
	_cyl(p, 0.054, 0.035, Vector3(0.155, 0.05, 0), Color("c74723"), Vector3(0, 0, 90))  # muzzle ring
	_cyl(p, 0.036, 0.01, Vector3(0.175, 0.05, 0), DARK, Vector3(0, 0, 90))  # bore
	_cyl(p, 0.046, 0.02, Vector3(-0.1, 0.05, 0), RED, Vector3(0, 0, 90))  # cartridge rim
	_box(p, Vector3(0.09, 0.07, 0.07), Vector3(-0.115, 0.04, 0), ORANGE)  # frame
	_box(p, Vector3(0.075, 0.17, 0.065), Vector3(-0.15, -0.07, 0), DARK, 0.0, Vector3(0, 0, -18))  # grip
	_box(p, Vector3(0.012, 0.15, 0.07), Vector3(-0.115, -0.065, 0), ORANGE, 0.0, Vector3(0, 0, -18))  # grip strap
	_torus(p, 0.006, 0.032, Vector3(-0.065, -0.015, 0), DARK, Vector3(90, 0, 0))  # trigger guard
	_box(p, Vector3(0.012, 0.04, 0.012), Vector3(-0.07, -0.005, 0), STEEL_DARK, 0.6)  # trigger
	_box(p, Vector3(0.03, 0.045, 0.02), Vector3(-0.165, 0.095, 0), STEEL_DARK, 0.6, Vector3(0, 0, 25))  # hammer


static func _flares(p: Node3D) -> void:
	# Three flares fanned out: orange tubes, a dark striker cap, a white band, a red burning tip
	# glowing at the top. Slimmer than road flares so they don't read as anything explosive.
	for i in 3:
		var ang := (i - 1) * -14.0
		var tilt := Vector3(0, 0, ang)
		var up := Vector3(-sin(deg_to_rad(ang)), cos(deg_to_rad(ang)), 0.0)  # along the tube
		var c := Vector3((i - 1) * 0.07, 0, 0)
		_cyl(p, 0.02, 0.3, c, ORANGE, tilt)  # tube
		_cyl(p, 0.0215, 0.04, c - up * 0.13, DARK, tilt)  # striker cap
		_cyl(p, 0.0212, 0.02, c - up * 0.06, WHITE, tilt)  # band
		_cone(p, 0.02, 0.05, c + up * 0.175, Color("ff9d3b"), tilt)  # flare head
		_sphere(p, 0.016, c + up * 0.21, Color("ffd166"))  # glow


## A small crate of brass rounds: brown box, rounds standing in rows. Rifle rounds are
## longer, with a steel band, in an olive box.
static func _ammo_box(p: Node3D, rifle: bool) -> void:
	var crate_col := Color("5f6b45") if rifle else Color("8a5a44")
	_box(p, Vector3(0.22, 0.1, 0.16), Vector3(0, -0.05, 0), crate_col)
	_box(p, Vector3(0.23, 0.02, 0.17), Vector3(0, -0.005, 0), crate_col.darkened(0.25))  # rim
	var h := 0.15 if rifle else 0.1
	var cols := 5
	for r in 2:
		for i in cols:
			var pos := Vector3(-0.088 + i * 0.044, 0.02 + h * 0.5, -0.035 + r * 0.07)
			_cyl(p, 0.017, h, pos, GOLD, Vector3.ZERO, 0.6)  # case
			_cone(p, 0.0165, 0.035, pos + Vector3(0, h * 0.5 + 0.015, 0), STEEL if rifle else Color("c8794a"), Vector3.ZERO, 0.5)  # bullet
	_box(p, Vector3(0.1, 0.05, 0.004), Vector3(0, -0.05, 0.082), WHITE)  # label
	_box(p, Vector3(0.07, 0.012, 0.005), Vector3(0, -0.05, 0.0845), RED if rifle else DARK)


static func _old_axe(p: Node3D) -> void:
	# A long, heavy old-school axe: wooden shaft, leather wrap, dull iron head.
	var wood := Color("9a6a3f")
	var iron := Color("6f6a66")
	_cyl(p, 0.016, 0.78, Vector3.ZERO, wood)
	for i in 4:
		_cyl(p, 0.019, 0.025, Vector3(0, -0.2 - i * 0.035, 0), Color("5a3b26"), Vector3(0, 0, 8))  # leather wrap
	_cyl(p, 0.019, 0.03, Vector3(0, -0.37, 0), iron, Vector3.ZERO, 0.5)  # ferrule
	_cone(p, 0.019, 0.07, Vector3(0, -0.42, 0), iron, Vector3(180, 0, 0), 0.5)
	_box(p, Vector3(0.05, 0.075, 0.035), Vector3(0, 0.39, 0), iron, 0.5)
	var pos := Vector3(-0.025, 0.4, 0)
	var angle := 0.1
	for i in 6:
		var seg_len := 0.04
		var h := lerpf(0.04, 0.014, i / 5.0)
		var dir := Vector3(-cos(angle), -sin(angle), 0)
		_box(p, Vector3(seg_len + 0.012, h, 0.016), pos + dir * seg_len * 0.5, iron, 0.5, Vector3(0, 0, rad_to_deg(angle)))
		pos += dir * seg_len
		angle += 0.1
	_box(p, Vector3(0.1, 0.012, 0.06), Vector3(0.07, 0.395, 0), iron, 0.5, Vector3(0, 0, -10))  # adze
	_box(p, Vector3(0.03, 0.03, 0.005), Vector3(0.05, 0.398, 0.031), Color("a5552c"))  # rust patch
	_torus(p, 0.006, 0.03, Vector3(0.0, 0.3, 0), Color("5a3b26"), Vector3(90, 0, 0))  # leash ring


static func _liquid_chalk(p: Node3D) -> void:
	# A squeeze bottle of liquid chalk: white body, teal flip cap, orange label.
	_cyl(p, 0.06, 0.22, Vector3.ZERO, WHITE)
	_sphere(p, 0.06, Vector3(0, 0.11, 0), WHITE, Vector3(1, 0.45, 1))
	_cyl(p, 0.0605, 0.09, Vector3(0, -0.01, 0), ORANGE)
	_cyl(p, 0.061, 0.012, Vector3(0, 0.03, 0), DARK)
	_box(p, Vector3(0.06, 0.03, 0.01), Vector3(0, -0.015, 0.058), WHITE)  # label patch
	_cyl(p, 0.035, 0.05, Vector3(0, 0.15, 0), TEAL)
	_cone(p, 0.022, 0.05, Vector3(0, 0.2, 0), TEAL)
	_box(p, Vector3(0.05, 0.012, 0.03), Vector3(0.0, 0.175, -0.03), TEAL_DARK, 0.0, Vector3(30, 0, 0))  # flip lid
	_sphere(p, 0.018, Vector3(0, 0.23, 0), WHITE)  # a drip of chalk


static func _trail_mix(p: Node3D) -> void:
	# A zip bag of trail mix: sand pouch with a window full of nuts and sweets.
	_box(p, Vector3(0.26, 0.3, 0.07), Vector3.ZERO, SAND)
	_box(p, Vector3(0.262, 0.03, 0.074), Vector3(0, 0.13, 0), ORANGE)  # zip strip
	_box(p, Vector3(0.2, 0.17, 0.004), Vector3(0, -0.03, 0.036), Color("f7f2e8"))  # window
	var bits: Array[Color] = [Color("8b5a2b"), Color("c68642"), RED, Color("2fb89a"), Color("f2c14e"), Color("6b3e26")]
	for i in 22:
		# Scattered, not in rows: a cheap hash for each bit's spot, size and tilt.
		var at := Vector3(fposmod(sin(i * 12.9898) * 437.58, 1.0) * 0.17 - 0.085,
			fposmod(sin(i * 78.233) * 437.58, 1.0) * 0.13 - 0.1, 0.04)
		var r := 0.015 + fposmod(sin(i * 3.7) * 91.3, 1.0) * 0.01
		_sphere(p, r, at, bits[i % bits.size()], Vector3(1.3, 0.8, 0.6))


static func _summit_ration(p: Node3D) -> void:
	# A tin ration: red-banded can with a gold pull-lid and a little steam mark.
	_cyl(p, 0.1, 0.2, Vector3.ZERO, Color("c9cdd3"))
	_cyl(p, 0.102, 0.08, Vector3(0, 0.0, 0), RED)  # label band
	_cyl(p, 0.104, 0.018, Vector3(0, 0.1, 0), Color("f2c14e"))  # lid rim
	_torus(p, 0.035, 0.05, Vector3(0, 0.118, 0), DARK, Vector3(90, 0, 0))  # pull ring
	_cyl(p, 0.06, 0.01, Vector3(0, -0.05, 0), WHITE)


static func _chalk_bucket(p: Node3D) -> void:
	# A bouldering chalk bucket: wide fabric tub, rolled cuff, chalk heaped inside, brush.
	_cyl(p, 0.15, 0.2, Vector3.ZERO, TEAL)
	_torus(p, 0.135, 0.17, Vector3(0, 0.1, 0), TEAL_DARK)  # cuff
	_cyl(p, 0.138, 0.02, Vector3(0, 0.08, 0), WHITE)
	_sphere(p, 0.13, Vector3(0, 0.09, 0), WHITE, Vector3(1, 0.3, 1))
	_cyl(p, 0.151, 0.03, Vector3(0, -0.04, 0), ORANGE)  # band
	_box(p, Vector3(0.03, 0.12, 0.03), Vector3(0.17, -0.02, 0), DARK)  # brush holder
	_cyl(p, 0.012, 0.16, Vector3(0.17, 0.07, 0), Color("9a6a3f"))  # brush handle
	_box(p, Vector3(0.035, 0.04, 0.02), Vector3(0.17, 0.16, 0), SAND)  # bristles
	for side in [-1.0, 1.0]:
		_box(p, Vector3(0.02, 0.06, 0.04), Vector3(-0.15, 0.0, 0.05 * side), DARK)  # belt loops


static func _big_pack(p: Node3D) -> void:
	# A big expedition pack: teal body, orange lid, side pockets, rolled sleeping mat.
	_box(p, Vector3(0.26, 0.36, 0.17), Vector3.ZERO, TEAL)
	_sphere(p, 0.13, Vector3(0, 0.18, 0), ORANGE, Vector3(1.0, 0.35, 0.68))  # lid
	_box(p, Vector3(0.2, 0.12, 0.04), Vector3(0, -0.06, 0.1), TEAL_DARK)  # front pocket
	_box(p, Vector3(0.21, 0.015, 0.045), Vector3(0, 0.0, 0.1), ORANGE)  # pocket zip
	for side in [-1.0, 1.0]:
		_box(p, Vector3(0.04, 0.16, 0.12), Vector3(0.15 * side, -0.07, 0), TEAL_DARK)  # side pockets
		_box(p, Vector3(0.03, 0.3, 0.012), Vector3(0.07 * side, 0.0, 0.088), DARK)  # compression straps
	_cyl(p, 0.05, 0.34, Vector3(0, -0.21, 0.02), SAND, Vector3(0, 0, 90))  # sleeping mat
	for side in [-1.0, 1.0]:
		_cyl(p, 0.052, 0.02, Vector3(0.1 * side, -0.21, 0.02), DARK, Vector3(0, 0, 90))
	_torus(p, 0.008, 0.025, Vector3(0, 0.25, 0), DARK, Vector3(90, 0, 0))  # haul loop


static func _alpine_pack(p: Node3D) -> void:
	# A mid-size alpine pack: orange body, teal lid and side pockets, no sleeping mat yet.
	_box(p, Vector3(0.22, 0.3, 0.15), Vector3.ZERO, ORANGE)
	_sphere(p, 0.11, Vector3(0, 0.15, 0), TEAL, Vector3(1.0, 0.35, 0.68))  # lid
	_box(p, Vector3(0.16, 0.1, 0.035), Vector3(0, -0.05, 0.09), Color("b8421f"))  # front pocket
	for side in [-1.0, 1.0]:
		_box(p, Vector3(0.035, 0.12, 0.1), Vector3(0.125 * side, -0.07, 0), TEAL_DARK)
		_box(p, Vector3(0.025, 0.24, 0.01), Vector3(0.06 * side, 0.0, 0.077), DARK)  # straps
	_torus(p, 0.007, 0.022, Vector3(0, 0.21, 0), DARK, Vector3(90, 0, 0))  # haul loop


## A shoe seen from the side, toe to the right. style: climb (low, downturned toe, velcro),
## run (thick sole, mesh), approach (low hiker) or boot (tall, laced to the ankle).
## main is the upper's colour, trim the sole stripe and laces.
static func _shoe(p: Node3D, style: StringName, main: Color, trim: Color) -> void:
	var tall := 0.07 if style == &"boot" else 0.0
	var sole_h := 0.045 if style == &"run" else 0.03
	_box(p, Vector3(0.3, sole_h, 0.11), Vector3(0, -0.06, 0), DARK)  # sole
	_box(p, Vector3(0.3, 0.012, 0.113), Vector3(0, -0.06 + sole_h * 0.5, 0), trim)  # stripe
	_box(p, Vector3(0.16, 0.07 + tall, 0.1), Vector3(-0.07, -0.01 + tall * 0.5, 0), main)  # heel and ankle
	_sphere(p, 0.07, Vector3(0.07, -0.02, 0), main, Vector3(1.5, 0.75, 0.75))  # toe box
	if style == &"climb":
		_sphere(p, 0.05, Vector3(0.14, -0.045, 0), DARK, Vector3(1.2, 0.5, 0.9))  # rubber toe rand
		_box(p, Vector3(0.1, 0.02, 0.112), Vector3(0.0, 0.0, 0), trim)  # velcro strap
		_box(p, Vector3(0.08, 0.02, 0.112), Vector3(-0.07, 0.025, 0), trim)
	else:
		for i in 3:
			_box(p, Vector3(0.012, 0.012, 0.075), Vector3(0.0 + i * 0.03, 0.025 + tall * 0.2, 0), trim)  # laces
		_box(p, Vector3(0.06, 0.03, 0.105), Vector3(-0.1, 0.035 + tall, 0), trim)  # ankle collar
	if style == &"run":
		_box(p, Vector3(0.12, 0.02, 0.112), Vector3(-0.05, -0.02, 0), WHITE)  # side swoosh


static func _headlamp(p: Node3D) -> void:
	# A headlamp: teal elastic strap loop with an orange lamp housing and a glowing lens.
	_torus(p, 0.12, 0.15, Vector3(0, 0, -0.06), TEAL, Vector3(90, 0, 0), 0.0, Vector3(1, 1, 0.45))
	_torus(p, 0.135, 0.14, Vector3(0, 0, -0.06), TEAL_DARK, Vector3(90, 0, 0), 0.0, Vector3(1, 1, 0.47))
	_box(p, Vector3(0.13, 0.09, 0.06), Vector3(0, 0, 0.1), ORANGE)
	_box(p, Vector3(0.1, 0.012, 0.05), Vector3(0, 0.05, 0.1), DARK)  # button strip
	_cyl(p, 0.038, 0.03, Vector3(0, 0, 0.14), STEEL, Vector3(90, 0, 0), 0.6)
	_lens(p, 0.03, Vector3(0, 0, 0.156))


static func _flashlight(p: Node3D) -> void:
	# A chunky torch: dark grippy body, orange head and tail cap, glowing lens.
	_cyl(p, 0.035, 0.22, Vector3(-0.02, 0, 0), DARK, Vector3(0, 0, 90))
	for i in 4:
		_cyl(p, 0.037, 0.012, Vector3(-0.08 + i * 0.03, 0, 0), Color("3d4058"), Vector3(0, 0, 90))  # grip rings
	_cyl(p, 0.038, 0.03, Vector3(-0.14, 0, 0), ORANGE, Vector3(0, 0, 90))  # tail cap
	var head := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.06
	cone.bottom_radius = 0.037
	cone.height = 0.08
	cone.radial_segments = 24
	head.mesh = cone
	_place(p, head, Vector3(0.13, 0, 0), ORANGE, Vector3(0, 0, -90))
	_cyl(p, 0.062, 0.015, Vector3(0.175, 0, 0), STEEL, Vector3(0, 0, 90), 0.6)
	_lens(p, 0.05, Vector3(0.184, 0, 0), Vector3(0, 0, 90))
	_box(p, Vector3(0.03, 0.012, 0.02), Vector3(0.03, 0.038, 0), ORANGE)  # switch


static func _battery(p: Node3D) -> void:
	# Three AA cells: dark body, sand band, steel cap and nub.
	for i in 3:
		var one := Node3D.new()
		one.position = Vector3(-0.07 + 0.07 * i, 0.012 * (i % 2), 0)
		one.rotation_degrees = Vector3(0, 0, -8 + 8 * i)
		p.add_child(one)
		_cyl(one, 0.03, 0.2, Vector3.ZERO, DARK)
		_cyl(one, 0.0305, 0.07, Vector3(0, 0.06, 0), SAND)
		_cyl(one, 0.0307, 0.01, Vector3(0, 0.025, 0), ORANGE)
		_cyl(one, 0.029, 0.012, Vector3(0, 0.104, 0), STEEL, Vector3.ZERO, 0.6)
		_cyl(one, 0.011, 0.02, Vector3(0, 0.118, 0), STEEL, Vector3.ZERO, 0.6)
		_cyl(one, 0.029, 0.01, Vector3(0, -0.103, 0), STEEL, Vector3.ZERO, 0.6)


## A warm glowing lens disc facing along +Z (turn it with rot).
static func _lens(p: Node3D, radius: float, pos: Vector3, rot := Vector3(90, 0, 0)) -> void:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = 0.006
	m.radial_segments = 24
	mi.mesh = m
	_place(p, mi, pos, Color("fff1b8"), rot, 0.0, 1.6)


static func _box(p: Node3D, size: Vector3, pos: Vector3, col: Color, metal := 0.0, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	_place(p, mi, pos, col, rot, metal)


static func _cyl(p: Node3D, radius: float, height: float, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 24
	mi.mesh = m
	_place(p, mi, pos, col, rot, metal)


static func _cone(p: Node3D, radius: float, height: float, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0,
		sides := 16, squash := Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = sides
	mi.mesh = m
	_place(p, mi, pos, col, rot, metal)
	mi.scale = squash


static func _sphere(p: Node3D, radius: float, pos: Vector3, col: Color, squash := Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 14
	m.rings = 8
	mi.mesh = m
	_place(p, mi, pos, col, Vector3.ZERO)
	mi.scale = squash


static func _torus(p: Node3D, inner: float, outer: float, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0,
		squash := Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 32
	m.ring_segments = 10
	mi.mesh = m
	_place(p, mi, pos, col, rot, metal)
	mi.scale = squash


static func _place(p: Node3D, mi: MeshInstance3D, pos: Vector3, col: Color, rot: Vector3, metal := 0.0, glow := 0.0) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = metal
	mat.roughness = 0.8 - metal * 0.4
	if col.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = glow
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	p.add_child(mi)
