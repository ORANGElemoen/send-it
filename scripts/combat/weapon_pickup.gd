class_name WeaponPickup
extends Node3D
## Something lying on the ground that you pick up by pressing E on it: a throwing
## rock, or a flare pistol (which bobs and glows so you spot it). Hands itself
## to PlayerCombat.pick_up(); if that says no (full), it stays where it is.

const ROCK_MODELS: Array[String] = [
	"res://assets/nature/stylized_nature_megakit/Pebble_Round_1.gltf",
	"res://assets/nature/stylized_nature_megakit/Pebble_Round_2.gltf",
	"res://assets/nature/stylized_nature_megakit/Pebble_Square_1.gltf",
]
const GLOW := Color("ffb347")

@export var item_id: StringName = &"rocks"
@export var count := 1
## Seconds before a picked-up pickup comes back (0 = never).
@export var respawn_sec := 0.0

var player: Player
var combat: PlayerCombat

var _visual: Node3D
var _t := 0.0
var _gone_t := -1.0


func _ready() -> void:
	add_to_group(&"interactables")
	_t = randf() * TAU
	if GunDB.is_gun(item_id) or GunDB.gun_for_ammo(item_id) != &"":
		_visual = _gun_visual()
		add_child(_visual)
		var light := OmniLight3D.new()
		light.light_color = GLOW
		light.light_energy = 1.2
		light.omni_range = 1.6
		light.position = Vector3.UP * 0.5
		add_child(light)
		add_child(_ring())
		add_child(_beam())
	else:
		var scene := load(ROCK_MODELS[randi() % ROCK_MODELS.size()]) as PackedScene
		_visual = scene.instantiate() if scene != null else _fallback_rock()
		_visual.scale = Vector3.ONE * randf_range(1.6, 2.1)
		_visual.rotation.y = randf() * TAU
		add_child(_visual)


func _physics_process(delta: float) -> void:
	_t += delta
	if _gone_t >= 0.0:
		_gone_t -= delta
		if _gone_t < 0.0:
			visible = true
		return
	if _glows():
		_visual.position.y = 0.45 + sin(_t * 2.0) * 0.08
		_visual.rotation.y += delta * 1.2


func can_interact() -> bool:
	return visible and _gone_t < 0.0


func interact_prompt() -> String:
	var nm := ItemDB.display_name(item_id) if ItemDB.has(item_id) else String(item_id).capitalize().replace("_", " ")
	return "Pick up %s" % nm


## E: hand it to PlayerCombat.pick_up(); if that says no (full), it stays.
func interact_tap(_who: Node3D, _screen: Node) -> void:
	if combat == null or not visible:
		return
	if combat.pick_up(item_id, count):
		CombatSfx.play(self, &"clink" if _glows() else &"crunch", global_position, -8.0, 1.4)
		if respawn_sec > 0.0:
			visible = false
			_gone_t = respawn_sec
		else:
			queue_free()
	else:
		var inv := get_node_or_null(^"/root/Inventory")
		if inv != null:
			inv.use_feedback.emit("No room for %s" % interact_prompt().trim_prefix("Pick up ").to_lower(), false)


## Guns and ammo boxes bob and glow so you spot them; rocks just lie there.
func _glows() -> bool:
	return GunDB.is_gun(item_id) or GunDB.gun_for_ammo(item_id) != &""


func _gun_visual() -> Node3D:
	if GunDB.is_gun(item_id):
		var holder := Node3D.new()
		var gun := GunDB.make_model(item_id)
		gun.scale = Vector3.ONE * (2.2 if item_id == GunDB.FLARE_PISTOL else 1.9)
		holder.add_child(gun)
		return holder
	# An ammo box: brown crate with brass rounds poking out.
	var box := Node3D.new()
	var crate := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.34, 0.18, 0.22)
	crate.mesh = bm
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color("8a5a44")
	cm.roughness = 0.8
	crate.material_override = cm
	box.add_child(crate)
	for i in 4:
		var round := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.025
		cyl.bottom_radius = 0.025
		cyl.height = 0.12
		round.mesh = cyl
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color("f2c14e")
		rm.metallic = 0.6
		rm.roughness = 0.3
		round.material_override = rm
		round.position = Vector3(-0.1 + i * 0.067, 0.13, 0)
		box.add_child(round)
	return box


## A faint amber light beam so loot can be spotted from far away.
func _beam() -> MeshInstance3D:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.05
	cyl.bottom_radius = 0.09
	cyl.height = 4.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(GLOW, 0.28)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var m := MeshInstance3D.new()
	m.mesh = cyl
	m.material_override = mat
	m.position.y = 2.0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## Puts it back on the ground now.
func respawn() -> void:
	_gone_t = -1.0
	visible = true


func _ring() -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.42
	torus.outer_radius = 0.5
	var m := MeshInstance3D.new()
	m.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(GLOW, 0.7)
	mat.emission_enabled = true
	mat.emission = GLOW
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	m.position = Vector3.UP * 0.03
	return m


func _fallback_rock() -> Node3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.08
	s.height = 0.12
	m.mesh = s
	return m


## A rival grabs it (guns and ammo only; rocks are ignored). Returns the stack, or {}.
func rival_take() -> Dictionary:
	if not can_interact() or item_id == PlayerCombat.ROCK or item_id == &"rocks":
		return {}
	var stack := {"id": item_id, "count": maxi(count, 1)}
	if GunDB.gun_for_ammo(item_id) != &"":
		stack.count = maxi(count, 1) * 12
	if respawn_sec > 0.0:
		visible = false
		_gone_t = respawn_sec
	else:
		queue_free()
	return stack
