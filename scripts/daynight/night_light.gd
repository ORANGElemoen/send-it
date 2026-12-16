class_name NightLight
extends RefCounted
## Lights that belong to the night: camp lanterns, lamps on rest ledges, a
## rival's headlamp, fireflies' glow. Tag a light and DayNight fades it in at
## dusk and out at dawn, hides it by day (a hidden light costs nothing) and
## flickers the ones that should. Without a DayNight in the scene tagged lights
## simply stay on.

const GROUP := &"night_lights"


## Marks `light` as a night light. flicker is 0 for a steady lamp, up to about
## 0.3 for a campfire. Lights further than fade_m from the camera switch off.
static func tag(light: Light3D, flicker := 0.0, fade_m := 45.0) -> Light3D:
	light.set_meta(&"night_energy", light.light_energy)
	light.set_meta(&"night_flicker", flicker)
	if light is OmniLight3D or light is SpotLight3D:
		light.distance_fade_enabled = true
		light.distance_fade_begin = fade_m
		light.distance_fade_length = 15.0
	light.add_to_group(GROUP)
	return light


## A hanging camp lantern: a glowing glass lamp that lights up at night.
static func lantern(parent: Node3D, pos: Vector3, energy := 1.6, range_m := 7.0) -> Node3D:
	var node := CampGear.lantern(0.0)
	node.position = pos
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.16, 0)
	light.light_color = Color("ffc47a")
	light.light_energy = energy
	light.omni_range = range_m
	node.add_child(light)
	tag(light, 0.08)
	parent.add_child(node)
	return node


## A rival's headlamp: a small bright bulb on the forehead and a soft pool of
## light around the climber, on after dark so you can see them coming.
static func headlamp(body: Node3D) -> void:
	var bulb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.04
	sphere.height = 0.08
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("fff1d6")
	mat.emission_enabled = true
	mat.emission = Color("fff1d6")
	mat.emission_energy_multiplier = 4.0
	sphere.material = mat
	bulb.mesh = sphere
	bulb.position = Vector3(0, 1.72, -0.2)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(bulb)
	var beam := SpotLight3D.new()
	beam.position = Vector3(0, 1.72, -0.25)
	beam.light_color = Color("fff1d6")
	beam.light_energy = 3.0
	beam.spot_range = 14.0
	beam.spot_angle = 34.0
	beam.shadow_enabled = false
	body.add_child(beam)
	tag(beam, 0.0, 40.0)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 1.6, -0.3)
	glow.light_color = Color("fff1d6")
	glow.light_energy = 0.5
	glow.omni_range = 3.5
	body.add_child(glow)
	tag(glow, 0.0, 40.0)
	# The bulb only glows after dark.
	bulb.add_to_group(&"night_bulbs")
