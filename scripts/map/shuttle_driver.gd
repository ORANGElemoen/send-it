class_name ShuttleDriver
extends Node3D
## The Canyon Shuttle driver parked at a road tunnel. E opens a talk window (like Juniper
## and Old Mags) with the ride, what the place is and how to extract. The ride is a paid
## early exit that drives you back to Base Camp: your
## pack comes home with you (like an extraction), but it does not count as one, so no
## extraction quests, no records, and the run's loot hand-ins are forgotten.
##
## Bolts come out of what you carry first (pack, belt, then pouch), then your wallet.

const GROUP := &"shuttle_drivers"
const BASE_CAMP_SCENE := "res://scenes/base_camp.tscn"

var driver_name := "Marlo"
var tone := Color("2f7f86")
var npc: CampNpc
var _busy := false
var _box: DialogueBox
var _player: Node


func build() -> void:
	add_to_group(GROUP)
	add_to_group(&"interactables")
	var look := ClimberLook.new()
	look.display_name = driver_name
	look.top = tone
	look.sleeve = tone.darkened(0.1)
	look.bottom = Color("4a5563")
	look.shin = look.bottom
	look.skin = Color("b97a56")
	look.neck = tone.lightened(0.3)
	look.shoe_trim = tone.lightened(0.2)
	npc = CampNpc.new()
	npc.npc_id = StringName(driver_name.to_lower())
	npc.display_name = driver_name
	npc.role = "Canyon Shuttle"
	npc.look = look
	npc.hat = "cap"
	npc.hat_color = Color("f2c14e")
	npc.wear_pack = false
	npc.tag_range = 14.0
	add_child(npc)


## Autoloads are reached by path so this class_name script compiles in headless tests
## (where autoload names are not known at parse time).
func _inv() -> Node:
	return get_node(^"/root/Inventory")


func fare() -> int:
	var tuning := preload("res://tuning/tuning.tres") as Tuning
	if tuning == null:
		return 120
	# The larger of the flat fare and a share of what you carry (loose Bolts excluded).
	var inv := _inv()
	var carried := 0
	for c: int in [inv.PACK, inv.BELT, inv.POUCH]:
		carried += int(inv.call(&"value", c)) - int(inv.call(&"count_in", c, &"bolts"))
	return maxi(tuning.shuttle_fare, roundi(carried * tuning.shuttle_fare_share / 10.0) * 10)


## Bolts you could pay with: carried (pack, belt, pouch) plus the wallet.
func bolts_available() -> int:
	return _carried_bolts() + int(get_node(^"/root/Wallet").call(&"get_money"))


func _carried_bolts() -> int:
	var inv := _inv()
	return int(inv.call(&"count_in", inv.PACK, &"bolts")) + int(inv.call(&"count_in", inv.BELT, &"bolts")) \
			+ int(inv.call(&"count_in", inv.POUCH, &"bolts"))


func can_interact() -> bool:
	return not _busy and (_box == null or not _box.is_open())


func interact_range() -> float:
	return 3.6


func interact_prompt() -> String:
	return "Talk to %s" % driver_name


## E: opens the talk window, like Juniper and Old Mags. The ride is one of its choices.
func interact_tap(who: Node, _screen: Node) -> void:
	if npc == null or _busy:
		return
	if who is Node3D:
		npc.face((who as Node3D).global_position)
	if _box == null:
		_box = DialogueBox.new()
		_box.name = "DriverTalk"
		_box.top_offset = 210.0  # under the climb watch
		_box.closed.connect(_on_talk_closed)
		add_child(_box)
	_player = who
	if _player != null and "input_enabled" in _player:
		_player.set("input_enabled", false)
		if "velocity" in _player:
			_player.set("velocity", Vector3.ZERO)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_box.open(npc)


func _on_talk_closed() -> void:
	if _busy:
		return
	if is_instance_valid(_player) and "input_enabled" in _player:
		_player.set("input_enabled", true)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## The "Ride to Base Camp" choice. Returns "" and drives you home if you can pay,
## otherwise a line saying how short you are (the talk window stays open).
func ride_for_fare() -> String:
	if not pay(false):
		return "%d Bolts. You're short by %d." % [fare(), fare() - bolts_available()]
	_busy = true
	_say("%s: \"Hop in.\"" % driver_name, Color("9fe0a0"))
	get_node(^"/root/Quests").call(&"clear_run")
	if _inv().in_expedition:
		var haul: Dictionary = _inv().call(&"end_expedition")
		var scene := get_tree().current_scene
		if scene != null and scene.has_method(&"log_run"):
			scene.call(&"log_run", "shuttle", haul)
	var tree := get_tree()
	LoadingScreen.go_to(tree, BASE_CAMP_SCENE, false, LoadingScreen.ART_BASE_CAMP)
	return ""


## Takes the fare. Returns false (and says why) if you can't cover it.
func pay(announce: bool = true) -> bool:
	var cost := fare()
	if bolts_available() < cost:
		if announce:
			_say("%s: \"%d Bolts. You are short by %d.\"" % [driver_name, cost, cost - bolts_available()], Color("ff6b3d"))
		return false
	var left := cost
	var inv := _inv()
	for c: int in [inv.PACK, inv.BELT, inv.POUCH]:
		if left <= 0:
			break
		left -= int(inv.call(&"remove_from", c, &"bolts", left))
	if left > 0:
		get_node(^"/root/Wallet").call(&"spend_money", left)
	return true


func _say(text: String, color: Color) -> void:
	var hud: Node = get_tree().current_scene.get(&"hud") if get_tree().current_scene != null else null
	if hud != null and hud.has_method(&"flash"):
		hud.call(&"flash", text, color)
