class_name WorldTraders
extends Node3D
## The people scattered over the open map: five traders who buy what is in your
## pack for Loose Bolts, and a few resting climbers with tips. Built by
## WorldTerrain after the forest, each on flat free ground in its part of the map:
## valley, Lower Shelf, Middle Terraces, High Camp. The higher up, the better
## they pay, and the further from help you are.
##
## The Bolts a trader pays go in your PACK, so a rival who downs you before you
## extract takes them with everything else. Tuck them in the chalk pouch to keep them.

const MIN_FROM_START := 90.0
const MIN_FROM_GEAR := 14.0

## Traders. zone: -1 valley, 0..2 = Lower Shelf, Middle Terraces, High Camp.
## likes: the ItemDB.Kind they pay extra for. rate_bonus: added to the base rate.
const TRADERS: Array[Dictionary] = [
	{"id": "rook", "name": "Rook", "role": "Scrap buyer", "zone": -1, "likes": ItemDB.Kind.GEAR, "rate_bonus": 0.0,
		"tone": Color("c9803a"), "hat": "cap", "camp": Color("c9803a"), "trades": true,
		"greeting": "Rook: \"Gear, rope, old iron. I pay cash, right now. No questions.\""},
	{"id": "wren", "name": "Wren", "role": "Curio hunter", "zone": -1, "likes": ItemDB.Kind.VALUABLE, "rate_bonus": 0.0,
		"tone": Color("8a6bb5"), "hat": "beanie", "camp": Color("8a6bb5"), "trades": true,
		"greeting": "Wren: \"Cameras, watches, shiny rocks. Show me what you found.\""},
	{"id": "bram", "name": "Big Bram", "role": "Provisions", "zone": 0, "likes": ItemDB.Kind.CONSUMABLE, "rate_bonus": 0.05,
		"tone": Color("5aa469"), "hat": "brim", "camp": Color("5aa469"), "trades": true,
		"greeting": "Bram: \"Food and bandages keep people alive up here. I'll take yours.\""},
	{"id": "sable", "name": "Sable", "role": "Gear fence", "zone": 1, "likes": ItemDB.Kind.GEAR, "rate_bonus": 0.1,
		"tone": Color("3f7fb0"), "hat": "bandana", "camp": Color("3f7fb0"), "trades": true,
		"greeting": "Sable: \"Higher up, better prices. Quick, before somebody sees us.\""},
	{"id": "hollis", "name": "Old Hollis", "role": "Collector", "zone": 2, "likes": ItemDB.Kind.VALUABLE, "rate_bonus": 0.15,
		"tone": Color("d8a23a"), "hat": "brim", "camp": Color("d8a23a"), "trades": true,
		"greeting": "Hollis: \"Only the best price this high. Bring me something worth the climb.\""},
]

## Friendly climbers resting at camp. They don't trade; they pass on tips.
const CAMPERS: Array[Dictionary] = [
	{"id": "tess", "name": "Tess", "role": "Resting climber", "zone": -1, "tone": Color("e4572e"), "hat": "beanie",
		"tips": ["Pitons catch you when your grip runs out. Hammer one in before a hard section.",
			"The yellow holds are loose. Use them quickly, or skip them."]},
	{"id": "finn", "name": "Finn", "role": "Resting climber", "zone": 0, "tone": Color("2ec4b6"), "hat": "cap",
		"tips": ["Sold your haul? The cash is in your pack until you extract. Tuck it in the pouch.",
			"Traders pay more the higher you go, but so do the rivals."]},
	{"id": "ida", "name": "Ida", "role": "Resting climber", "zone": 1, "tone": Color("f2c14e"), "hat": "bandana",
		"tips": ["The caves are pitch black. Bring a headlamp and spare batteries.",
			"Rivals go for the loudest climber. Chalk up before you are pumped, not after."]},
	{"id": "otto", "name": "Otto", "role": "Resting climber", "zone": 2, "tone": Color("a98bc9"), "hat": "brim",
		"tips": ["Three towers stand on the summit but only one is the way out each run: the one with the orange smoke.",
			"If you go down, your pack waits where you fell. Follow the light."]},
]

var spots: Array[Vector3] = []
var traders: Array[WorldTrader] = []
var _terrain: WorldTerrain
var _forest: Forest
var _gear: LostGear
var _rng := RandomNumberGenerator.new()


func build(terrain: WorldTerrain, forest: Forest, gear: LostGear) -> void:
	_terrain = terrain
	_forest = forest
	_gear = gear
	_rng.seed = terrain.seed_value + 7
	spots.clear()
	traders.clear()
	for def in TRADERS + CAMPERS:
		var at := _find_spot(int(def.zone))
		if at == Vector3.INF:
			continue
		spots.append(at)
		var person := WorldTrader.new()
		person.name = "Trader_" + str(def.id) if bool(def.get("trades", false)) else "Camper_" + str(def.id)
		person.def = def
		person.position = at
		add_child(person)
		person.build(_rng)
		# Face the way you come from: towards the start.
		person.rotation.y = atan2(-at.x, -(at.z)) + _rng.randf_range(-0.4, 0.4)
		traders.append(person)


func _find_spot(zone: int) -> Vector3:
	var half := WorldTerrain.SIZE * 0.5 - 60.0
	var spacing := 110.0
	var tuning := preload("res://tuning/tuning.tres") as Tuning
	if tuning != null:
		spacing = tuning.trader_spacing
	for _i in 6000:
		var x := WorldTerrain.CENTER.x + _rng.randf_range(-half, half)
		var z := WorldTerrain.CENTER.y + _rng.randf_range(-half, half)
		if _terrain.level_at(x, z) != zone:
			continue
		if zone == -1:
			# In the valley, away from the start clearing and the ridge.
			if Vector2(x, z).length() < MIN_FROM_START or _terrain.edge_distance(x, z) < 70.0:
				continue
		if not _forest._free(x, z, 5.0) or not _forest._flat_enough(x, z, 0.93):
			continue
		var pos := Vector3(x, _terrain.height_at(x, z), z)
		if _too_close(pos, spacing):
			continue
		return pos
	return Vector3.INF


func _too_close(pos: Vector3, spacing: float) -> bool:
	for p in spots:
		if p.distance_to(pos) < spacing:
			return true
	if _gear != null:
		for p in _gear.spots:
			if p.distance_to(pos) < MIN_FROM_GEAR:
				return true
	return false
