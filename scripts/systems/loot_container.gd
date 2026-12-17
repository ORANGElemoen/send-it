class_name LootContainer
extends Node3D
## A chest, a supply crate or an abandoned backpack lying out on the map. Press E to
## open it next to your inventory (take what you want), or hold E to take it all.
## Rivals loot them too (RivalBrain), so reach them first. A looted one stays on the
## map, empty and dark, and is refilled after tuning.loot_respawn_sec.
##
## What is inside depends on the kind and the tier (1 valley .. 3 high up):
##   chest   supplies and Bolts, now and then a flare pistol
##   crate   the guns: pistols, rifles, flares and their ammo
##   pack    a bit of everything, light on weapons

enum Kind { CHEST, CRATE, PACK }

const MODELS := {
	Kind.CHEST: "res://assets/props/fantasy_props_megakit/Chest_Wood.gltf",
	Kind.CRATE: "res://assets/props/fantasy_props_megakit/Crate_Metal.gltf",
}
const NAMES := {Kind.CHEST: "chest", Kind.CRATE: "supply crate", Kind.PACK: "backpack"}
const TITLES := {Kind.CHEST: "CHEST", Kind.CRATE: "SUPPLY CRATE", Kind.PACK: "ABANDONED BACKPACK"}
const GLOW := Color("ffb347")
const TAKE_ALL_SECONDS := 1.0
const BEAM_HEIGHT := 3.5

signal looted

@export var kind: Kind = Kind.CHEST
@export_range(1, 3, 1) var tier := 1

var items: Array = []
var respawn_sec := 420.0
## A rival is on its way here (so two rivals don't queue for one chest).
var claimed_by: Node

var _rng := RandomNumberGenerator.new()
var _model: Node3D
var _light: OmniLight3D
var _beam: MeshInstance3D
var _t := 0.0
var _empty_t := -1.0
var _opened_once := false


## Puts a container on the ground below `at`.
static func spawn(parent: Node3D, container_kind: Kind, container_tier: int, at: Vector3, seed_value := 0) -> LootContainer:
	var c := LootContainer.new()
	c.kind = container_kind
	c.tier = container_tier
	c.name = "%s%d" % [String(NAMES[container_kind]).capitalize().replace(" ", ""), parent.get_child_count()]
	c._rng.seed = seed_value if seed_value != 0 else randi()
	parent.add_child(c)
	c.global_position = ItemPickup._ground_below(parent, at)
	c.rotation.y = c._rng.randf() * TAU
	return c


func _ready() -> void:
	add_to_group(&"interactables")
	add_to_group(&"loot_containers")
	if items.is_empty():
		items = roll(kind, tier, _rng)
	_build()
	_refresh_look()


func _process(delta: float) -> void:
	_t += delta
	if _beam != null and not is_empty():
		_beam.scale.x = 1.0 + sin(_t * 2.0) * 0.15
		_beam.scale.z = _beam.scale.x


func _physics_process(delta: float) -> void:
	if _empty_t >= 0.0:
		_empty_t -= delta
		if _empty_t < 0.0:
			items.clear()  # in place: an open loot panel holds this same array
			items.append_array(roll(kind, tier, _rng))
			_opened_once = false
			claimed_by = null
			_refresh_look()


func is_empty() -> bool:
	return items.is_empty()


# --- What is inside ---------------------------------------------------------------

## A fresh set of stacks for this kind and tier.
static func roll(container_kind: Kind, container_tier: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	var t := clampi(container_tier, 1, 3)
	match container_kind:
		Kind.CHEST:
			out.append({"id": &"bolts", "count": _bolts(rng.randi_range(25, 70) * t)})
			_add_picks(out, rng, _supplies(t), rng.randi_range(2, 3))
			if rng.randf() < 0.2 + 0.05 * t:
				out.append({"id": &"flare_pistol", "count": 1})
				out.append({"id": &"flares", "count": rng.randi_range(3, 6)})
			elif rng.randf() < 0.3:
				out.append({"id": &"pistol_ammo", "count": rng.randi_range(8, 16)})
		Kind.CRATE:
			var r := rng.randf()
			if r < 0.15 + 0.12 * (t - 1):
				out.append({"id": &"rifle", "count": 1})
				out.append({"id": &"rifle_ammo", "count": rng.randi_range(20, 40)})
			elif r < 0.65:
				out.append({"id": &"pistol", "count": 1})
				out.append({"id": &"pistol_ammo", "count": rng.randi_range(12, 24)})
			else:
				out.append({"id": &"flare_pistol", "count": 1})
				out.append({"id": &"flares", "count": rng.randi_range(4, 8)})
			if rng.randf() < 0.6:
				out.append({"id": &"pistol_ammo" if rng.randf() < 0.5 else &"rifle_ammo", "count": rng.randi_range(12, 30)})
			_add_picks(out, rng, [&"bandage", &"energy_bar", &"water"], 1)
		Kind.PACK:
			out.append({"id": &"bolts", "count": _bolts(rng.randi_range(15, 45) * t)})
			_add_picks(out, rng, _supplies(t), rng.randi_range(2, 3))
			var g := rng.randf()
			if g < 0.12:
				out.append({"id": &"pistol", "count": 1})
				out.append({"id": &"pistol_ammo", "count": 12})
			elif g < 0.45:
				out.append({"id": &"pistol_ammo" if rng.randf() < 0.6 else &"rifle_ammo", "count": rng.randi_range(8, 24)})
	return out.filter(func(s: Dictionary) -> bool: return ItemDB.has(s.id))


## Loose Bolts found, scaled by tuning.loot_bolts_scale.
static func _bolts(n: int) -> int:
	var tn := load("res://tuning/tuning.tres") as Tuning
	return maxi(1, roundi(n * (tn.loot_bolts_scale if tn != null else 1.0)))


static func _supplies(t: int) -> Array:
	var list: Array = [&"energy_bar", &"chalk", &"bandage", &"water", &"pitons", &"battery"]
	if t >= 2:
		list.append_array([&"rope", &"old_watch", &"trail_mix", &"liquid_chalk"])
	if t >= 3:
		list.append_array([&"first_aid", &"summit_ration"])
	return list


static func _add_picks(out: Array, rng: RandomNumberGenerator, pool: Array, n: int) -> void:
	var bag := pool.duplicate()
	bag.shuffle()
	for i in mini(n, bag.size()):
		var id: StringName = bag[i]
		var count := 1
		match id:
			&"energy_bar", &"chalk", &"pitons":
				count = rng.randi_range(1, 3)
			&"battery":
				count = 2
		out.append({"id": id, "count": count})


# --- Looks ---------------------------------------------------------------------------

func _build() -> void:
	_model = Node3D.new()
	add_child(_model)
	if kind == Kind.PACK:
		var pack := DeathBag.new()
		_model.add_child(pack._pack_model())
		pack.free()
	else:
		var scene := load(str(MODELS[kind])) as PackedScene
		if scene != null:
			var inst := scene.instantiate() as Node3D
			inst.scale = Vector3.ONE * (1.2 if kind == Kind.CHEST else 1.0)
			_model.add_child(inst)
		else:
			_model.add_child(_fallback_box())
	_light = OmniLight3D.new()
	_light.light_color = GLOW
	_light.light_energy = 0.9
	_light.omni_range = 2.6
	_light.position = Vector3.UP * 0.8
	add_child(_light)
	# A soft amber column, low, so a find is spotted from across a clearing.
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.04
	cyl.bottom_radius = 0.12
	cyl.height = BEAM_HEIGHT
	_beam = MeshInstance3D.new()
	_beam.mesh = cyl
	_beam.position.y = BEAM_HEIGHT * 0.5
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(GLOW, 0.2)
	_beam.material_override = mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)


func _fallback_box() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.9, 0.6, 0.6)
	mi.mesh = box
	mi.position.y = 0.3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("8a5a44")
	mi.material_override = mat
	return mi


## Lit and glowing while there is something inside, dark once emptied.
func _refresh_look() -> void:
	var full := not is_empty()
	if _light != null:
		_light.visible = full
	if _beam != null:
		_beam.visible = full
	if full:
		add_to_group(&"interactables")
	else:
		remove_from_group(&"interactables")


# --- Interactor hooks ----------------------------------------------------------------

func can_interact() -> bool:
	return not is_empty()


func interact_prompt() -> String:
	return "Open %s" % NAMES[kind]


func interact_hold_prompt() -> String:
	return "Take all"


func interact_hold_seconds() -> float:
	return TAKE_ALL_SECONDS


func interact_range() -> float:
	return 2.2


## E: opens the contents next to your inventory.
func interact_tap(_who: Node3D, screen: Node) -> void:
	if screen != null and screen.has_method(&"open_container"):
		_opened_once = true
		screen.call(&"open_container", TITLES[kind], items, sync, take_all)


## Hold E: takes everything that fits.
func interact_hold(_who: Node3D, _screen: Node) -> void:
	take_all()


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
		inv.use_feedback.emit("Took everything from the %s" % NAMES[kind], true)
	elif got_any:
		inv.use_feedback.emit("Pack full: %d stack%s left in the %s" % [left.size(), "" if left.size() == 1 else "s", NAMES[kind]], false)
	else:
		inv.use_feedback.emit("No room: free up some space first", false)
	return left.size()


## Called whenever the contents change: goes dark and starts the refill timer when empty.
func sync() -> void:
	if items.is_empty() and _empty_t < 0.0:
		_empty_t = respawn_sec if respawn_sec > 0.0 else 1.0e9
		_refresh_look()
		looted.emit()


## A rival rummages through it: hands over every stack.
func rival_loot() -> Array:
	var all := items.duplicate(true)
	items.clear()
	sync()
	return all
