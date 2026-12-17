class_name ShuttleDriver
extends Node3D
## The Canyon Shuttle driver parked at a road tunnel. A quick press of E gets the fare,
## holding E pays it and drives you back to Base Camp. It is a paid early exit: your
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
	return tuning.shuttle_fare if tuning != null else 120


## Bolts you could pay with: carried (pack, belt, pouch) plus the wallet.
func bolts_available() -> int:
	return _carried_bolts() + int(get_node(^"/root/Wallet").call(&"get_money"))


func _carried_bolts() -> int:
	var inv := _inv()
	return int(inv.call(&"count_in", inv.PACK, &"bolts")) + int(inv.call(&"count_in", inv.BELT, &"bolts")) \
			+ int(inv.call(&"count_in", inv.POUCH, &"bolts"))


func can_interact() -> bool:
	return not _busy


func interact_range() -> float:
	return 3.6


func interact_prompt() -> String:
	return "Talk to %s" % driver_name


func interact_hold_prompt() -> String:
	return "Pay %d Bolts, ride to Base Camp" % fare()


func interact_hold_seconds() -> float:
	return 1.0


func interact_tap(_who: Node, _screen: Node) -> void:
	if npc != null and _who is Node3D:
		npc.face((_who as Node3D).global_position)
	_say("%s: \"Shuttle to Base Camp. %d Bolts, and your pack stays yours. Hold E to pay.\"" % [driver_name, fare()],
		Color("fff3e0"))


func interact_hold(_who: Node, _screen: Node) -> void:
	if not pay():
		return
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


## Takes the fare. Returns false (and says why) if you can't cover it.
func pay() -> bool:
	var cost := fare()
	if bolts_available() < cost:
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
