class_name DeathBag
extends Node3D
## The pack you dropped when you went down, lying where you fell, with a tall
## beam of light so you can see it from far away. Walk onto it to take the items
## back (whatever doesn't fit stays). Go down again before you get there and it is
## gone for good. The bag is remembered by Inventory.death_bag, so it is still
## there after you press / to go again.

## How close you walk to open it.
const RADIUS := 1.1
const BEAM_HEIGHT := 30.0

var items: Array = []

var _t := 0.0
var _scan := 0.0
## After a pickup that didn't take everything (full pack), wait before trying again.
var _wait := 0.0
var _players: Array[Node3D] = []
var _body: Node3D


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
	_body = Node3D.new()
	add_child(_body)
	var pack := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.5, 0.65, 0.3)
	pack.mesh = box
	pack.position.y = 0.33
	pack.rotation_degrees = Vector3(0, 0, 14)
	pack.material_override = _flat(Color("e4572e"), 0.0)
	_body.add_child(pack)
	var flap := MeshInstance3D.new()
	var fbox := BoxMesh.new()
	fbox.size = Vector3(0.46, 0.18, 0.34)
	flap.mesh = fbox
	flap.position = Vector3(0, 0.7, 0)
	flap.rotation_degrees = Vector3(0, 0, 14)
	flap.material_override = _flat(Color("f2c14e"), 0.0)
	_body.add_child(flap)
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


func _process(delta: float) -> void:
	_t += delta
	_wait -= delta
	_body.position.y = sin(_t * 2.0) * 0.04
	_body.rotation.y += delta * 0.6
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.4
		_players.clear()
		for n in get_tree().root.find_children("*", "Player", true, false):
			if not bool(n.get("is_bot")):
				_players.append(n as Node3D)
	for p in _players:
		if _wait <= 0.0 and is_instance_valid(p) and not bool(p.get("input_enabled") == false) \
				and p.global_position.distance_to(global_position) < RADIUS:
			take()
			return


## Gives the items back to the player's pack. Returns how many stacks were not taken.
func take() -> int:
	var inv := get_node_or_null(^"/root/Inventory")
	if inv == null:
		return items.size()
	var had_items := not items.is_empty()
	var left: Array = []
	for s: Dictionary in items:
		var got: int = inv.call(&"add_item", s.id, int(s.count))
		if got < int(s.count):
			left.append({"id": s.id, "count": int(s.count) - got})
	if left.size() == items.size() and not left.is_empty():
		_wait = 1.0
	items = left
	inv.call(&"set_death_bag", left, global_position)
	if left.is_empty():
		var quests := get_node_or_null(^"/root/Quests")
		if had_items and quests != null:
			quests.call(&"report_event", &"bag_recovered")
		queue_free()
	return left.size()


static func _flat(col: Color, glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m
