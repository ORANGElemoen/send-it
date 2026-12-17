class_name TentInterior
extends Node3D
## Inside your tent: out of the playing area, just you and your things.
## - Chest (E): your stash. The inventory opens with stash and pack side by side.
## - Cot (E): rest, health and stamina back to full.
## - Learning bench (E): spend Bolts on blueprints and skills (LearningScreen).
## - Door (E): back out to Base Camp, by your tent.
## The room is built in code: canvas A-frame from primitives, furniture from CC0 packs
## (Quaternius Fantasy Props, KayKit Furniture Bits).

const CAMP_SCENE := "res://scenes/base_camp.tscn"
const PROPS := "res://assets/props/fantasy_props_megakit/"
const FURNITURE := "res://assets/third_party/kaykit_furniture_bits/"
const USE_RADIUS := 1.9

## Room size: width (x), ridge height, depth (z). The door is at +z.
const W := 9.0
const H := 5.2
const D := 10.0

const CANVAS := Color("2ec4b6")
const CANVAS_IN := Color("3e9e94")
const TRIM := Color("ff6b3d")
const TIMBER := Color("7a4e34")
const FLOOR := Color("b98a5a")

## Where each thing you can use stands, in room space.
const CHEST_POS := Vector3(-2.9, 0, -3.6)
const COT_POS := Vector3(-3.0, 0, 0.6)
const BENCH_POS := Vector3(2.9, 0, -2.2)
const DOOR_POS := Vector3(0, 0, D * 0.5 - 0.6)
const SPAWN_POS := Vector3(0, 0.05, D * 0.5 - 1.6)

@onready var climber: Climber = $Climber
@onready var player: Player = $Player
@onready var hud: CampHud = $CampHud

var bag: InventoryScreen
var bench: LearningScreen
var _spots: Array[Dictionary] = []
var _near: Dictionary = {}
var _fade: ColorRect
var _leaving := false


func _ready() -> void:
	hud.set_texts("YOUR TENT", "WASD move   Mouse look   E use   I inventory\n"
		+ "Chest: your stash   Cot: rest   Bench: learn gear and skills   Door: back to camp\nEsc menu")
	hud.setup(climber)
	DebugPanel.attach(self, climber)
	_build_room()
	get_node(^"/root/Inventory").set(&"stash_open", true)
	Expedition.apply_skills(climber)
	bag = InventoryScreen.new()
	add_child(bag)
	bench = LearningScreen.new()
	add_child(bench)
	bench.closed.connect(func() -> void: player.input_enabled = true)
	_spots = [
		{"id": &"chest", "pos": CHEST_POS + Vector3(0, 0, 0.9), "prompt": "E  Open your chest (stash)"},
		{"id": &"cot", "pos": COT_POS + Vector3(1.0, 0, 0), "prompt": "E  Rest on the cot"},
		{"id": &"bench", "pos": BENCH_POS + Vector3(-1.0, 0, 0), "prompt": "E  Use the learning bench"},
		{"id": &"door", "pos": DOOR_POS, "prompt": "E  Leave the tent"},
	]
	player.teleport(SPAWN_POS)
	_fade = ColorRect.new()
	_fade.color = Color(0.08, 0.06, 0.1, 1.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.add_child(_fade)
	add_child(layer)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.4)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.flash("Your tent", Color("fff3e0"))


func _process(_delta: float) -> void:
	var quests: Node = get_node(^"/root/Quests")
	var lines := PackedStringArray()
	for id: StringName in quests.call(&"tracked"):
		lines.append("- " + str(quests.call(&"describe", id)))
	hud.update_info(int(get_node(^"/root/Wallet").call(&"get_money")), lines, false)
	_near = {} if bench.is_open or bag.is_open else nearest_spot()
	hud.set_prompt(str(_near.get("prompt", "")))


func _unhandled_input(event: InputEvent) -> void:
	if _leaving or bench.is_open or bag.is_open:
		return
	if event.is_action_pressed(&"interact") and not _near.is_empty():
		use(_near["id"])
		get_viewport().set_input_as_handled()


## The closest thing you're standing by, or {}.
func nearest_spot() -> Dictionary:
	var best: Dictionary = {}
	var best_d := USE_RADIUS
	var p := player.global_position
	for s: Dictionary in _spots:
		var at: Vector3 = to_global(s["pos"])
		var d := Vector2(p.x - at.x, p.z - at.z).length()
		if d < best_d:
			best_d = d
			best = s
	return best


## Uses one of the tent's things: &"chest", &"cot", &"bench" or &"door".
func use(id: StringName) -> void:
	match id:
		&"chest":
			if not bag.is_open:
				bag.toggle()
		&"cot":
			get_node(^"/root/Vitals").call(&"reset")
			get_node(^"/root/Audio").call(&"play_sfx", &"tent_cot_rest")
			hud.flash("Rested. Health and stamina full.", Color("7fe0b0"))
		&"bench":
			player.input_enabled = false
			player.velocity = Vector3.ZERO
			bench.open()
		&"door":
			leave()


func leave() -> void:
	if _leaving:
		return
	_leaving = true
	player.input_enabled = false
	TentPitch.came_out = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.4)
	tw.tween_callback(func() -> void: LoadingScreen.go_to(get_tree(), CAMP_SCENE))


# --- The room ----------------------------------------------------------------------

func _build_room() -> void:
	var room := Node3D.new()
	room.name = "Room"
	add_child(room)
	# Light and mood: warm lantern light, dim teal canvas glow.
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("1a1626")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d9c6a8")
	e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	room.add_child(env)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffc27a")
	lamp.light_energy = 2.2
	lamp.omni_range = 11.0
	lamp.shadow_enabled = true
	lamp.position = Vector3(0, H - 1.6, -0.5)
	room.add_child(lamp)
	var bench_light := OmniLight3D.new()
	bench_light.light_color = Color("ffd9a0")
	bench_light.light_energy = 1.0
	bench_light.omni_range = 4.0
	bench_light.position = BENCH_POS + Vector3(0, 2.0, 0)
	room.add_child(bench_light)

	# Floor: wooden boards with a striped rug.
	_solid_box(room, Vector3(W + 2, 0.2, D + 2), Vector3(0, -0.1, 0), FLOOR)
	for i in 9:
		_box(room, Vector3(W, 0.005, 0.02), Vector3(0, 0.003, -D * 0.5 + (i + 1) * D / 10.0), FLOOR.darkened(0.2))

	# Canvas A-frame: two slanted sides, back wall, front wall with the door.
	var half_angle := atan2(W * 0.5, H)
	var slant := sqrt(H * H + W * W * 0.25)
	for side in [-1.0, 1.0]:
		var panel := _solid_box(room, Vector3(0.08, slant, D), Vector3(side * W * 0.25, H * 0.5, 0), CANVAS_IN)
		panel.rotation.z = side * half_angle
		(panel.get_meta("body") as Node3D).rotation.z = side * half_angle
		var seam := _box(room, Vector3(0.1, 0.3, D), Vector3(side * (W * 0.5 - 0.1), 0.15, 0), TRIM)
		seam.rotation.z = side * half_angle
	var back := _prism(room, Vector3(W, H, 0.1), Vector3(0, H * 0.5, -D * 0.5), CANVAS)
	back.name = "BackWall"
	_solid_box(room, Vector3(W, 4.0, 0.1), Vector3(0, 2.0, -D * 0.5 - 0.05), CANVAS).visible = false
	# Front wall in two halves around the door, plus the bright doorway itself.
	_prism(room, Vector3(W, H, 0.1), Vector3(0, H * 0.5, D * 0.5), CANVAS)
	var doorway := _prism(room, Vector3(1.9, 2.6, 0.04), Vector3(0, 1.3, D * 0.5 - 0.07), Color("ffe2b0"))
	(doorway.material_override as StandardMaterial3D).emission_enabled = true
	(doorway.material_override as StandardMaterial3D).emission = Color("ffcf8a")
	(doorway.material_override as StandardMaterial3D).emission_energy_multiplier = 0.8
	_solid_box(room, Vector3(W, 4.0, 0.1), Vector3(0, 2.0, D * 0.5 + 0.05), CANVAS).visible = false
	# Doormat inside, poles and ridge.
	_box(room, Vector3(1.6, 0.02, 1.0), Vector3(0, 0.01, D * 0.5 - 0.8), Color("8a5a2b"))
	for z in [-D * 0.5 + 0.1, D * 0.5 - 0.1]:
		_cyl(room, 0.07, H, Vector3(0, H * 0.5, z), TIMBER)
	var ridge := _cyl(room, 0.06, D, Vector3(0, H - 0.05, 0), TIMBER)
	ridge.rotation.x = PI * 0.5
	# Hanging lantern from the ridge.
	_model(room, PROPS + "Lantern_Wall.gltf", Vector3(0, H - 1.2, -0.5), 0.0, 0.6)

	# Chest (stash) at the back left, with a barrel and crate stacked flush beside it.
	_model(room, PROPS + "Chest_Wood.gltf", CHEST_POS, 0.0, 1.3, true)
	_model(room, PROPS + "Barrel.gltf", CHEST_POS + Vector3(-1.3, 0, 0.1), 0.4, 0.9, true)
	_model(room, FURNITURE + "rug_oval_a.gltf", CHEST_POS + Vector3(0, 0.01, 1.1), 0.0, 1.0)

	# Cot along the left wall with a pillow and a little table.
	_model(room, FURNITURE + "bed_single_a.gltf", COT_POS, PI * 0.5, 0.75, true)
	_model(room, PROPS + "Bag.gltf", COT_POS + Vector3(0.3, 0, 1.7), 0.4, 0.8)

	# Learning bench on the right: workbench, scrolls and books, a shelf of gear behind.
	_model(room, PROPS + "Workbench.gltf", BENCH_POS, -PI * 0.5, 1.2, true)
	_model(room, PROPS + "Scroll_1.gltf", BENCH_POS + Vector3(-0.15, 1.05, 0.3), 0.6, 1.0)
	_model(room, FURNITURE + "book_set.gltf", BENCH_POS + Vector3(-0.1, 1.05, -0.5), 0.3, 0.7)
	_model(room, PROPS + "Chair_1.gltf", BENCH_POS + Vector3(-1.1, 0, 0), PI * 0.5, 1.0)
	_model(room, PROPS + "Peg_Rack.gltf", BENCH_POS + Vector3(0.55, 1.4, 2.0), -PI * 0.5, 1.0)
	_model(room, PROPS + "Rope_1.gltf", BENCH_POS + Vector3(0.1, 0, 2.2), 0.0, 1.0)

	# Big striped rug in the middle.
	_model(room, FURNITURE + "rug_rectangle_stripes_b.gltf", Vector3(0, 0.01, 0.4), PI * 0.5, 1.0)


# --- Helpers ---------------------------------------------------------------------

func _mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 1.0
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = _mat(col)
	mi.position = pos
	parent.add_child(mi)
	return mi


## A box you can't walk through (and can't climb).
func _solid_box(parent: Node3D, size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	var mi := _box(parent, size, pos, col)
	var body := StaticBody3D.new()
	body.add_to_group(Climber.NO_CLIMB)
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	body.add_child(shape)
	body.position = pos
	parent.add_child(body)
	mi.set_meta("body", body)
	return mi


func _cyl(parent: Node3D, radius: float, height: float, pos: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	mi.mesh = m
	mi.material_override = _mat(col)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _prism(parent: Node3D, size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := PrismMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = _mat(col)
	mi.position = pos
	parent.add_child(mi)
	return mi


## Places a model. solid: adds a box collider from its bounds so you can't walk through it.
func _model(parent: Node3D, path: String, pos: Vector3, rot_y: float, scl: float, solid := false) -> Node3D:
	var packed := load(path) as PackedScene
	if packed == null:
		push_warning("Tent: missing model " + path)
		return null
	var n := packed.instantiate() as Node3D
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * scl
	parent.add_child(n)
	if solid:
		var box := AABB()
		var first := true
		var to_local := n.global_transform.affine_inverse()
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var b := (to_local * mi.global_transform) * mi.get_aabb()
			box = b if first else box.merge(b)
			first = false
		if not first:
			var body := StaticBody3D.new()
			body.add_to_group(Climber.NO_CLIMB)
			var shape := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = box.size
			shape.shape = bs
			shape.position = box.get_center()
			body.add_child(shape)
			n.add_child(body)
	return n
