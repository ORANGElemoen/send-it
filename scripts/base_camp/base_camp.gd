class_name BaseCamp
extends Node3D
## Base Camp: the safe hub between expeditions. Walk around, talk to people
## (E), take quests, trade, gamble, practise on the Camp Boulder, and ride
## Dusty's shuttle out to the canyon.

## The open world the shuttle drives to.
const OPEN_WORLD_SCENE := "res://scenes/main.tscn"
const CAMP_BOULDER_DIFFICULTY := 0
## Inside your own tent: stash chest, cot and learning bench.
const TENT_SCENE := "res://scenes/tent_interior.tscn"

@onready var climber: Climber = $Climber
@onready var player: Player = $Player
@onready var hud: CampHud = $CampHud
@onready var dialogue: DialogueBox = $DialogueBox

var _quests: Node
var _talk_target: CampNpc
var _on_boulder := false
var _fade: ColorRect
var _leaving := false
var _bag: InventoryScreen
## Your tent (or the empty pitch until you buy one from Juniper).
var pitch: TentPitch
var _near_pitch := false
var _shop: ShopScreen


func _ready() -> void:
	_quests = get_node(^"/root/Quests")
	get_node(^"/root/Inventory").call(&"back_at_camp")
	hud.setup(climber)
	dialogue.closed.connect(_on_dialogue_closed)
	dialogue.travel_requested.connect(ride_to_canyon)
	_quests.quest_changed.connect(_on_quest_changed)
	_fade = ColorRect.new()
	_fade.color = Color(0.08, 0.06, 0.1, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.add_child(_fade)
	add_child(layer)
	# Stash, pack and pouch: pack for the next run here (I).
	_bag = InventoryScreen.new()
	_bag.player = player
	add_child(_bag)
	Interactor.attach(self, player, _bag)
	# The stash is your tent's chest: out here you can't reach it.
	get_node(^"/root/Inventory").set(&"stash_open", false)
	Expedition.apply_skills(climber)
	pitch = TentPitch.new()
	add_child(pitch)
	if TentPitch.came_out:
		TentPitch.came_out = false
		player.teleport(pitch.door_position())
	# Juniper's trade window: drag to buy and sell.
	_shop = ShopScreen.new()
	add_child(_shop)
	_shop.closed.connect(_on_shop_closed)
	dialogue.shop_requested.connect(open_shop)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.flash("Welcome to Base Camp", Color("fff3e0"))


func _process(_delta: float) -> void:
	_quests.refresh()
	var lines := PackedStringArray()
	for id: StringName in _quests.tracked():
		lines.append("- " + _quests.describe(id))
	hud.update_info(EconomyLink.money(), lines, player.climbing)
	_talk_target = null if dialogue.is_open() or player.climbing else nearest_npc()
	_near_pitch = _talk_target == null and not dialogue.is_open() and not player.climbing \
		and pitch.can_use_from(player.global_position)
	if _talk_target != null:
		hud.set_prompt("E  Talk to %s" % _talk_target.display_name)
	else:
		hud.set_prompt(pitch.prompt() if _near_pitch else "")
	_check_boulder()


func _unhandled_input(event: InputEvent) -> void:
	if dialogue.is_open() or _leaving or _bag.is_open or _shop.is_open:
		return
	if event.is_action_pressed(&"interact") and _talk_target != null:
		talk_to(_talk_target)
	elif event.is_action_pressed(&"interact") and _near_pitch:
		use_tent()
	elif event.is_action_pressed(&"restart"):
		LoadingScreen.go_to(get_tree(), get_tree().current_scene.scene_file_path, true)
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## The closest NPC you are near enough to talk to, or null.
func nearest_npc() -> CampNpc:
	var best: CampNpc = null
	var best_d := INF
	for n: CampNpc in get_tree().get_nodes_in_group(CampNpc.GROUP):
		if not n.can_talk_from(player.global_position):
			continue
		var d := n.global_position.distance_squared_to(player.global_position)
		if d < best_d:
			best_d = d
			best = n
	return best


func talk_to(npc: CampNpc) -> void:
	npc.face(player.global_position)
	player.input_enabled = false
	player.velocity = Vector3.ZERO
	hud.set_talking(true)
	_bag.set_process_unhandled_input(false)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	dialogue.open(npc)


func ride_to_canyon() -> void:
	if _leaving:
		return
	_leaving = true
	player.input_enabled = false
	hud.flash("Riding out to the canyon...", Color("ffb35c"))
	# The canyon scene starts the expedition itself when it loads.
	_quests.clear_run()
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.8)
	tw.tween_callback(func() -> void: LoadingScreen.go_to(get_tree(), OPEN_WORLD_SCENE, false, LoadingScreen.ART_WORLD))


## E at your pitch: go into your tent, or a reminder that Juniper sells them.
func use_tent() -> void:
	if _leaving:
		return
	if not pitch.owned():
		hud.flash("Buy a tent from Juniper at the Gear Loft (%d Bolts)" % get_node(^"/root/Learning").call(&"tent_price"),
			Color("ffb35c"))
		return
	_leaving = true
	player.input_enabled = false
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.4)
	tw.tween_callback(func() -> void: LoadingScreen.go_to(get_tree(), TENT_SCENE, true))
func open_shop(npc_id: StringName) -> void:
	player.input_enabled = false
	hud.set_talking(true)
	_bag.set_process_unhandled_input(false)
	_shop.open(npc_id)


func _on_shop_closed() -> void:
	_on_dialogue_closed()


func _on_dialogue_closed() -> void:
	if _shop.is_open:
		return
	hud.set_talking(false)
	_bag.set_process_unhandled_input(true)
	if _leaving:
		return
	player.input_enabled = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_quest_changed(id: StringName) -> void:
	var q: Dictionary = _quests.info(id)
	match _quests.state(id):
		_quests.State.READY:
			hud.flash("Quest ready: %s. Hand it in!" % q["title"], Color("7fe0b0"))
		_quests.State.AVAILABLE:
			hud.flash("New quest on the board: %s" % q["title"], Color("ffb35c"))


## Standing on top of the Camp Boulder after climbing it counts as a send.
func _check_boulder() -> void:
	var top := CampBuilder.BOULDER_POS + Vector3(0, CampBuilder.BOULDER_SIZE.y, 0)
	var p := player.global_position
	var half := CampBuilder.BOULDER_SIZE * 0.5
	var on_top := player.is_on_floor() and not player.climbing and p.y > top.y - 0.3 \
		and absf(p.x - top.x) < half.x + 0.2 and absf(p.z - top.z) < half.z + 0.2
	if on_top and not _on_boulder:
		hud.flash("Sent the Camp Boulder! %s" % _quests.grade_name(CAMP_BOULDER_DIFFICULTY), Color("f2c14e"))
		_quests.report_send("Camp Boulder", "camp", CAMP_BOULDER_DIFFICULTY)
	if on_top:
		_on_boulder = true
	elif player.is_on_floor() and p.y < 0.5:
		_on_boulder = false
