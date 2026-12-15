class_name ThrownRock
extends MeshInstance3D
## A thrown rock: flies on a ballistic arc and hits the first player it passes
## close to (except whoever threw it). Stops when it hits rock or the ground.

const LIFETIME := 5.0
const COLOR := Color("8a5a44")

var velocity := Vector3.ZERO
var thrower: Player = null
var combat: Combat

var _age := 0.0


func _ready() -> void:
	var s := SphereMesh.new()
	s.radius = 0.09
	s.height = 0.15
	mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = COLOR
	material_override = m


func _physics_process(delta: float) -> void:
	_age += delta
	velocity.y -= combat.tuning.rock_gravity * delta
	var from := global_position
	var to := from + velocity * delta
	for p in combat.players():
		if p == thrower:
			continue
		if _segment_distance(from, to, Combat.body_pos(p)) < combat.tuning.rock_hit_radius:
			combat.hit(p, Combat.ROCK, from)
			queue_free()
			return
	# Players' capsules are on another layer, so this only finds the world.
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	if not get_world_3d().direct_space_state.intersect_ray(query).is_empty() or _age > LIFETIME:
		queue_free()
		return
	global_position = to


static func _segment_distance(a: Vector3, b: Vector3, p: Vector3) -> float:
	var ab := b - a
	var t := 0.0 if ab.length_squared() < 0.000001 else clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)
