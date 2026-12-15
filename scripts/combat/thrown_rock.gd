class_name ThrownRock
extends MeshInstance3D
## A thrown rock: flies on a ballistic arc and hits the first climber it
## passes close to (except whoever threw it).

const LIFETIME := 5.0
const COLOR := Color("8a5a44")

var velocity := Vector3.ZERO
var thrower: Climber = null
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
	global_position = to
	for c in combat.climbers():
		if c == thrower:
			continue
		if _segment_distance(from, to, Combat.body_pos(c)) < combat.tuning.rock_hit_radius:
			combat.hit(c, Combat.ROCK, from, thrower)
			queue_free()
			return
	if not Combat.can_see(self, from, to) or _age > LIFETIME:
		queue_free()


static func _segment_distance(a: Vector3, b: Vector3, p: Vector3) -> float:
	var ab := b - a
	var t := 0.0 if ab.length_squared() < 0.000001 else clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)
