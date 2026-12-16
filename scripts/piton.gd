class_name Piton
extends Node3D
## A piton hammered into the rock: a short steel peg with an eye. The Climber
## remembers where it is; a slip catches you at the highest one below you.
## Group "pitons".


static func spawn(parent: Node, at: Vector3, normal: Vector3) -> Piton:
	var p := Piton.new()
	parent.add_child(p)
	p.global_position = at
	var up_hint := Vector3.UP if absf(normal.y) < 0.95 else Vector3.RIGHT
	p.look_at(at + normal, up_hint)
	return p


func _ready() -> void:
	add_to_group(&"pitons")
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("c9d1d9")
	steel.metallic = 0.6
	steel.roughness = 0.35
	steel.emission_enabled = true
	steel.emission = Color("c9d1d9")
	steel.emission_energy_multiplier = 0.25
	# Looking along -Z means the peg sticks out of the wall towards -Z.
	var peg := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.05, 0.1, 0.22)
	peg.mesh = box
	peg.position.z = -0.11
	peg.material_override = steel
	add_child(peg)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.05
	torus.outer_radius = 0.08
	ring.mesh = torus
	ring.rotation_degrees = Vector3(90, 0, 0)
	ring.position.z = -0.22
	var gold := steel.duplicate() as StandardMaterial3D
	gold.albedo_color = Color("ffd24a")
	gold.emission = Color("ffd24a")
	gold.emission_energy_multiplier = 0.8
	ring.material_override = gold
	add_child(ring)
