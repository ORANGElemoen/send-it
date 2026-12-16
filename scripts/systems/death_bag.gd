class_name DeathBag
extends Node3D
## The pack you dropped when you went down: a real hiking backpack lying where you fell,
## with a tall beam of light so you can see it from far away. Walking over it does
## nothing: press E to open it next to your inventory (see everything inside, right-click
## or drag items across), or hold E to take it all. Go down again before you get there and
## it is gone for good. The bag is remembered by Inventory.death_bag, so it is still
## there after you press / to go again.

const BEAM_HEIGHT := 30.0
const MODEL := "res://assets/props/camping/backpack.obj"
## The model is about 1.3 m tall as drawn; a real pack is about 0.65 m.
const MODEL_SCALE := 0.5
const TAKE_ALL_SECONDS := 1.0

var items: Array = []

var _t := 0.0
var _body: Node3D
var _recovered := false


## Puts the remembered bag in the world, if there is one.
static func spawn_saved(parent: Node3D) -> DeathBag:
	var inv := parent.get_node_or_null(^"/root/Inventory")
	if inv == null:
		return null
	var saved: Dictionary = inv.get(&"death_bag")
	if saved.is_empty():
		return null
	return spawn(parent, saved.items, saved.where)


static func spawn(parent: Node3D, bag_items: Array, at: Vector3) -> DeathBag:
	var bag := DeathBag.new()
	bag.name = "DeathBag"
	bag.items = bag_items
	parent.add_child(bag)
	bag.global_position = ItemPickup._ground_below(parent, at)
	return bag


func _ready() -> void:
	add_to_group(&"death_bags")
	add_to_group(&"interactables")
	_body = Node3D.new()
	add_child(_body)
	_body.add_child(_pack_model())
	# A beam of light, the landmark.
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.2
	cyl.bottom_radius = 0.5
	cyl.height = BEAM_HEIGHT
	beam.mesh = cyl
	beam.position.y = BEAM_HEIGHT * 0.5
	var m := _flat(Color("ffb347"), 1.2)
	m.albedo_color.a = 0.5
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = m
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)


## The Saraskau backpack (CC0), lying on its back; a plain box if the file is missing.
func _pack_model() -> Node3D:
	var holder := Node3D.new()
	var mesh := load(MODEL) as Mesh
	var mi := MeshInstance3D.new()
	if mesh != null:
		mi.mesh = mesh
		mi.scale = Vector3.ONE * MODEL_SCALE
		# Tipped back so it rests on the ground like a dropped pack.
		mi.rotation_degrees = Vector3(-78, 20, 0)
		mi.position = Vector3(0, 0.22, 0)
		# The file's colours are muddy in the warm canyon light; recolour the big areas with
		# the game's palette (orange body, teal pocket, yellow trim) and keep the dark straps.
		for i in mesh.get_surface_count():
			var src := mesh.surface_get_material(i) as StandardMaterial3D
			if src == null:
				continue
			var m := src.duplicate() as StandardMaterial3D
			var nm := src.resource_name
			if nm.begins_with("marromalaranjando"):
				m.albedo_color = Color("e4572e")
			elif nm.begins_with("verde"):
				m.albedo_color = Color("2a9d8f")
			elif nm.begins_with("marromclaro"):
				m.albedo_color = Color("f2c14e")
			elif nm.begins_with("marrom"):
				m.albedo_color = Color("8a4b2a")
			m.emission_enabled = true
			m.emission = m.albedo_color
			m.emission_energy_multiplier = 0.12
			mi.set_surface_override_material(i, m)
	else:
		var box := BoxMesh.new()
		box.size = Vector3(0.5, 0.65, 0.3)
		mi.mesh = box
		mi.position.y = 0.33
		mi.material_override = _flat(Color("e4572e"), 0.0)
	holder.add_child(mi)
	return holder


func _process(delta: float) -> void:
	_t += delta
	_body.position.y = sin(_t * 2.0) * 0.03


# --- Interactor hooks --------------------------------------------------------------

func interact_prompt() -> String:
	return "Open backpack"


func interact_hold_prompt() -> String:
	return "Take all"


func interact_hold_seconds() -> float:
	return TAKE_ALL_SECONDS


func interact_range() -> float:
	return 2.2


## E: opens the contents next to your inventory.
func interact_tap(_who: Node3D, screen: Node) -> void:
	if screen != null and screen.has_method(&"open_container"):
		screen.call(&"open_container", "YOUR BACKPACK", items, sync, take_all)


## Hold E: takes everything that fits.
func interact_hold(_who: Node3D, _screen: Node) -> void:
	take_all()


## Older name for take_all (rivals and tests).
func take() -> int:
	return take_all()


## Takes everything that fits into your pack and belt. Returns how many stacks are left.
func take_all() -> int:
	var inv := get_node_or_null(^"/root/Inventory")
	if inv == null:
		return items.size()
	var left: Array = []
	var got_any := false
	for s: Dictionary in items:
		var got: int = inv.call(&"receive", s.id, int(s.count))
		got_any = got_any or got > 0
		if got < int(s.count):
			left.append({"id": s.id, "count": int(s.count) - got})
	items.clear()
	items.append_array(left)
	sync()
	if left.is_empty():
		inv.use_feedback.emit("Got everything back", true)
	elif got_any:
		inv.use_feedback.emit("Pack full: %d stack%s left in the bag" % [left.size(), "" if left.size() == 1 else "s"], false)
	else:
		inv.use_feedback.emit("No room: free up some space first", false)
	return left.size()


## Remembers what is left in the bag (Inventory.death_bag) and removes the bag when empty.
func sync() -> void:
	var inv := get_node_or_null(^"/root/Inventory")
	if inv != null:
		inv.call(&"set_death_bag", items, global_position)
	if items.is_empty():
		var quests := get_node_or_null(^"/root/Quests")
		if not _recovered and quests != null:
			_recovered = true
			quests.call(&"report_event", &"bag_recovered")  # the "Go back for it" quest
		remove_from_group(&"interactables")
		queue_free()


static func _flat(col: Color, glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m
