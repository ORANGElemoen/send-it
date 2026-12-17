class_name WorldTrader
extends Node3D
## A trader (or just a friendly climber) standing at a camp somewhere on the open
## map. Traders buy what is in your pack for Loose Bolts, on the spot. The Bolts
## land in your pack, so they are lost with it if you go down before you extract
## (tuck them in the chalk pouch to keep them). Campers don't trade: they pass on tips.
##
## Look and prices come from a def in WorldTraders.TRADERS / CAMPERS.

const GROUP := &"world_traders"

## The def this one was built from (see WorldTraders).
var def: Dictionary = {}

var npc: CampNpc
var _tips_given := 0


func is_trader() -> bool:
	return bool(def.get("trades", false))


func display_name() -> String:
	return str(def.get("name", "Climber"))


func role() -> String:
	return str(def.get("role", ""))


## Share of an item's value this trader pays (1.0 = what Base Camp pays): the base
## rate, plus a little more up the mountain, plus a bonus for the kind of thing they
## collect. Out here it is above 1, the reward for carrying loot and risking it.
## Pass an empty id for the rate without the specialty bonus.
func pay_rate(item_id: StringName, tuning: Tuning) -> float:
	var rate := tuning.trader_pay_rate + float(def.get("rate_bonus", 0.0))
	if item_id != &"" and int(def.get("likes", -1)) == int(ItemDB.kind(item_id)):
		rate += tuning.trader_specialty_bonus
	return rate


## Bolts paid for one of this item (at least 1 for anything worth something).
func offer(item_id: StringName, tuning: Tuning) -> int:
	var v := ItemDB.value(item_id)
	if v <= 0:
		return 0
	# Same base as the stash and Juniper (tuning.sell_ratio), plus this trader's rate.
	return maxi(1, roundi(v * tuning.sell_ratio * pay_rate(item_id, tuning)))


func can_talk_from(pos: Vector3, tuning: Tuning) -> bool:
	var d := global_position - pos
	d.y = 0.0
	return d.length() <= tuning.trader_talk_radius


## The kind of thing this trader collects, for the window's sub-title.
func likes_text() -> String:
	match int(def.get("likes", -1)):
		ItemDB.Kind.GEAR: return "gear"
		ItemDB.Kind.VALUABLE: return "valuables"
		ItemDB.Kind.CONSUMABLE: return "food and medicine"
	return "nothing in particular"


func greeting() -> String:
	return str(def.get("greeting", ""))


## A line to say: a greeting for traders, the next tip for campers.
func line() -> String:
	var tips: Array = def.get("tips", [])
	if tips.is_empty():
		return str(def.get("greeting", "Hello."))
	var t: String = tips[_tips_given % tips.size()]
	_tips_given += 1
	return "%s: \"%s\"" % [display_name(), t]


func face(pos: Vector3) -> void:
	if npc != null:
		npc.face(pos)


## Builds the person and their little camp. Call once, after setting def.
func build(rng: RandomNumberGenerator) -> void:
	add_to_group(GROUP)
	var look := ClimberLook.new()
	look.display_name = display_name()
	var tone: Color = def.get("tone", Color("2f7f86"))
	look.top = tone
	look.sleeve = tone.darkened(0.1)
	look.bottom = Color(def.get("trousers", Color("4a5563")))
	look.shin = look.bottom
	look.skin = Color(def.get("skin", Color("b97a56")))
	look.neck = tone.lightened(0.3)
	look.shoe_trim = tone.lightened(0.2)
	npc = CampNpc.new()
	npc.npc_id = StringName(def.get("id", "trader"))
	npc.display_name = display_name()
	npc.role = role()
	npc.look = look
	npc.hat = str(def.get("hat", "cap"))
	npc.hat_color = Color(def.get("hat_color", tone.darkened(0.2)))
	npc.wear_pack = not is_trader()
	npc.tag_range = 22.0
	npc.position = Vector3(0, 0, 0)
	add_child(npc)
	# The camp: an awning, crates, a barrel and a banner so you can spot it from afar.
	var col: Color = def.get("camp", tone)
	MapKit.tent(self, Vector3(-2.6, 0, -0.8), rng.randf_range(-0.4, 0.4), col, 2.6)
	MapKit.prop(self, "Rock_Medium_1", Vector3(2.2, 0, -1.4), rng.randf() * TAU, Vector3.ONE * 0.5, "hull")
	_prop("Crate_Wooden", Vector3(1.3, 0, -0.9), rng.randf() * TAU, 1.0)
	if is_trader():
		_prop("Crate_Wooden", Vector3(1.0, 0.0, -1.7), rng.randf() * TAU, 1.0)
		_prop("Barrel", Vector3(-0.9, 0, -1.4), 0.0, 1.0)
		_prop("Bag", Vector3(1.8, 0.0, 0.3), rng.randf() * TAU, 1.0)
		MapKit.flag(self, Vector3(2.0, 0, -2.4), col, 4.2)
	else:
		_prop("Bench", Vector3(-0.2, 0, -1.6), PI, 1.0)
		_prop("Bucket_Wooden_1", Vector3(1.6, 0, 0.2), 0.0, 1.0)
	MapKit.limit_range(self, 160.0)


func _prop(model: String, pos: Vector3, rot_y: float, scl: float) -> void:
	var packed := load("res://assets/props/fantasy_props_megakit/%s.gltf" % model) as PackedScene
	if packed == null:
		return
	var node := packed.instantiate() as Node3D
	node.position = pos
	node.rotation.y = rot_y
	node.scale = Vector3.ONE * scl
	add_child(node)
