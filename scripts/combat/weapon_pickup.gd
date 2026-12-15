class_name WeaponPickup
extends Node3D
## Something lying on the ground that you pick up by walking over it: a throwing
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
	_t = randf() * TAU
	if item_id == PlayerCombat.FLARE_PISTOL:
		_visual = FlarePistolModel.new()
		_visual.scale = Vector3.ONE * 2.2
		add_child(_visual)
		var light := OmniLight3D.new()
		light.light_color = GLOW
		light.light_energy = 1.2
		light.omni_range = 1.6
		light.position = Vector3.UP * 0.5
		add_child(light)
		add_child(_ring())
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
	if item_id == PlayerCombat.FLARE_PISTOL:
		_visual.position.y = 0.45 + sin(_t * 2.0) * 0.08
		_visual.rotation.y += delta * 1.2
	if player == null or combat == null or not visible:
		return
	var feet := player.global_position
	if feet.distance_to(global_position) < 1.0 and combat.pick_up(item_id, count):
		CombatSfx.play(self, &"clink" if item_id == PlayerCombat.FLARE_PISTOL else &"crunch", global_position, -8.0, 1.4)
		if respawn_sec > 0.0:
			visible = false
			_gone_t = respawn_sec
		else:
			queue_free()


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
