class_name TraderDesk
extends Node
## Lets the player talk to the people on the map (E): traders open the sell
## screen, campers pass on a tip. Shows the "E  Trade with ..." prompt on the HUD.
## One per scene, added by `TraderDesk.attach(scene, player, hud)`.

var player: Player
var hud: Hud
var screen: TraderScreen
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


func _process(_delta: float) -> void:
	_near = null
	if screen.is_open:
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
	hud.world_prompt = "" if _near == null else ("E  Trade with %s" % _near.display_name() if _near.is_trader() else "E  Talk to %s" % _near.display_name())


func _unhandled_input(event: InputEvent) -> void:
	if _near == null or screen.is_open or not event.is_action_pressed(&"interact"):
		return
	talk_to(_near)
	get_viewport().set_input_as_handled()


func talk_to(t: WorldTrader) -> void:
	t.face(player.global_position)
	var audio := get_node_or_null(^"/root/Audio")
	if audio != null:
		audio.call(&"npc_voice", t.npc.npc_id if t.npc != null else &"trader")
	if t.is_trader():
		player.input_enabled = false
		player.velocity = Vector3.ZERO
		hud.world_prompt = ""
		screen.open(t)
	else:
		hud.flash(t.line(), Color("fff3e0"))


func _on_closed() -> void:
	if not Autoloads.vitals().is_downed:  # going down while trading: the "you went down" panel owns the controls
		player.input_enabled = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
