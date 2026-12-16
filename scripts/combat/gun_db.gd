class_name GunDB
extends RefCounted
## The guns you can carry: which item, which ammo, which model, how they shoot.
## Guns only fire from a planted stance (ground, ledges), never on the wall
## (combat design, option B). Models are the CC0 Quaternius Ultimate Gun Pack.

const FLARE_PISTOL := &"flare_pistol"
const PISTOL := &"pistol"
const RIFLE := &"rifle"
const ALL: Array[StringName] = [FLARE_PISTOL, PISTOL, RIFLE]

const DIR := "res://assets/third_party/quaternius_lowpoly_guns/"

## model: fbx file (empty = the hand-built flare pistol). length: metres, muzzle to
## the rear. grip: where the hand holds it, as a fraction from the rear and from
## the top. auto: hold left click to keep firing.
const SPECS: Dictionary[StringName, Dictionary] = {
	FLARE_PISTOL: {"kind": &"gun", "ammo": &"flares", "model": "", "auto": false,
		"cooldown": "gun_cooldown_sec", "range": "gun_range", "damage": "gun_grip_damage",
		"mag": "flare_mag_size", "reload": "flare_reload_sec",
		"sound": &"pop", "kick": 1.0, "spread": 0.0},
	PISTOL: {"kind": &"pistol", "ammo": &"pistol_ammo", "model": "pistol_1.fbx", "length": 0.25,
		"grip": Vector2(0.27, 0.5), "auto": false,
		"cooldown": "pistol_cooldown_sec", "range": "pistol_range", "damage": "pistol_grip_damage",
		"mag": "pistol_mag_size", "reload": "pistol_reload_sec",
		"sound": &"shot", "kick": 1.0, "spread": 0.0},
	RIFLE: {"kind": &"rifle", "ammo": &"rifle_ammo", "model": "assaultrifle_1.fbx", "length": 0.8,
		"grip": Vector2(0.2, 0.5), "auto": true,
		"cooldown": "rifle_cooldown_sec", "range": "rifle_range", "damage": "rifle_grip_damage",
		"mag": "rifle_mag_size", "reload": "rifle_reload_sec",
		"sound": &"rifle", "kick": 0.6, "spread": 1.0},
}


static func is_gun(item_id: StringName) -> bool:
	return SPECS.has(item_id)


static func ammo_of(gun: StringName) -> StringName:
	return SPECS[gun].ammo


## Which gun uses this ammo item (&"" if none).
static func gun_for_ammo(ammo_id: StringName) -> StringName:
	for gun: StringName in SPECS:
		if SPECS[gun].ammo == ammo_id:
			return gun
	return &""


## A gun model for the hand: origin at the grip, barrel along -Z, up is +Y. The
## node's "muzzle" meta is the muzzle in its own space.
static func make_model(gun: StringName) -> Node3D:
	var spec: Dictionary = SPECS[gun]
	if str(spec.model) == "":
		var flare := FlarePistolModel.new()
		flare.set_meta(&"muzzle", FlarePistolModel.MUZZLE * 1.3)
		flare.scale = Vector3.ONE * 1.3
		var holder := Node3D.new()
		holder.add_child(flare)
		holder.set_meta(&"muzzle", FlarePistolModel.MUZZLE * 1.3)
		return holder
	var holder := Node3D.new()
	var scene := load(DIR + str(spec.model)) as PackedScene
	if scene == null:
		return holder
	var inner := scene.instantiate() as Node3D
	# The mesh is imported lying flat at x100 scale with the barrel along +X.
	var mi := inner.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var box := _local_aabb(inner, mi)
	var s := float(spec.length) / box.size.x
	var grip: Vector2 = spec.grip
	var anchor := Vector3(box.position.x + box.size.x * grip.x, box.end.y - box.size.y * grip.y, box.position.z + box.size.z * 0.5)
	var model := Node3D.new()
	model.add_child(inner)
	inner.position = -anchor
	model.scale = Vector3.ONE * s
	model.rotation.y = PI * 0.5  # barrel +X becomes -Z
	holder.add_child(model)
	var tip := Vector3(box.end.x, box.end.y - box.size.y * 0.2, anchor.z) - anchor
	holder.set_meta(&"muzzle", Vector3(0, tip.y * s, -tip.x * s))
	return holder


## The mesh's box in the model root's space (the importer scales and turns it).
static func _local_aabb(root: Node3D, mi: MeshInstance3D) -> AABB:
	var t := root.transform.inverse() * mi.transform
	var a := mi.get_aabb()
	var out := AABB()
	for i in 8:
		var corner := t * a.get_endpoint(i)
		out = AABB(corner, Vector3.ZERO) if i == 0 else out.expand(corner)
	return out
