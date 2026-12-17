class_name TraderDesk
extends Node
## Lets the player talk to the people on the map (E). They use the same talk
## card as Base Camp: traders offer their sell screen, campers give random tips.
## Shows the "E  Talk to ..." prompt on the HUD.
## One per scene, added by `TraderDesk.attach(scene, player, hud)`.

var player: Player
var hud: Hud
var screen: TraderScreen
## The same talk card as Base Camp (portrait, choices).
var box: DialogueBox
var tuning: Tuning = preload("res://tuning/tuning.tres")

var _near: WorldTrader


static func attach(scene: Node, p: Player, h: Hud) -> TraderDesk:
	if scene.get_tree().get_nodes_in_group(WorldTrader.GROUP).is_empty():
		return null
	var d := TraderDesk.new()
	d.name = "TraderDesk"
	d.player = p
	d.hud = h
	scene.add_child(d)
	return d


func _ready() -> void:
	screen = TraderScreen.new()
	screen.name = "TraderScreen"
	add_child(screen)
	screen.closed.connect(_on_closed)
	box = DialogueBox.new()
	box.name = "TalkCard"
	box.top_offset = 210.0  # under the climb watch
	box.closed.connect(_on_talk_closed)
	box.shop_requested.connect(_on_trade_requested)
	add_child(box)


func _process(_delta: float) -> void:
	_near = null
	if screen.is_open or box.is_open():
		return
	if not player.climbing and player.input_enabled:
		var best := INF
		for n in get_tree().get_nodes_in_group(WorldTrader.GROUP):
			var t := n as WorldTrader
			if t != null and t.can_talk_from(player.global_position, tuning):
				var d := t.global_position.distance_squared_to(player.global_position)
				if d < best:
					best = d
					_near = t
	hud.world_prompt = "" if _near == null else "E  Talk to %s" % _near.display_name()


func _unhandled_input(event: InputEvent) -> void:
	if _near == null or screen.is_open or box.is_open() or not event.is_action_pressed(&"interact"):
		return
	talk_to(_near)
	get_viewport().set_input_as_handled()


func talk_to(t: WorldTrader) -> void:
	t.face(player.global_position)
	player.input_enabled = false
	player.velocity = Vector3.ZERO
	hud.world_prompt = ""
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	box.open(t.npc)


## "What are you buying?": the card closes and the sell screen opens.
func _on_trade_requested(npc_id: StringName) -> void:
	for n in get_tree().get_nodes_in_group(WorldTrader.GROUP):
		var t := n as WorldTrader
		if t != null and t.npc != null and t.npc.npc_id == npc_id and t.is_trader():
			player.input_enabled = false
			player.velocity = Vector3.ZERO
			if DisplayServer.get_name() != "headless":
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			screen.open(t)
			return
	_on_talk_closed()


func _on_talk_closed() -> void:
	if screen.is_open:
		return
	if not Autoloads.vitals().is_downed:
		player.input_enabled = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_closed() -> void:
	if not Autoloads.vitals().is_downed:  # going down while trading: the "you went down" panel owns the controls
		player.input_enabled = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
