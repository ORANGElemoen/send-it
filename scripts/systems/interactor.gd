class_name Interactor
extends CanvasLayer
## Press E on things in the world: loose items, rocks and guns, backpacks. Nothing is
## picked up by walking over it any more.
##
## Anything in group "interactables" with these methods can be used:
##   interact_prompt() -> String      what E does ("Pick up Bandage")
##   interact_tap(who, screen)        E pressed and let go quickly
## and optionally
##   interact_hold_prompt() -> String ("Take all"), interact_hold_seconds() -> float,
##   interact_hold(who, screen)       E held until the bar fills
##   interact_range() -> float, can_interact() -> bool
## Add one to a scene with Interactor.attach(scene, player, inventory_screen).

const GROUP := &"interactables"
const DEFAULT_RANGE := 1.8
## Let go before this and it counts as a tap.
const TAP_SECONDS := 0.25

var player: Node3D
var screen: InventoryScreen
var target: Node

var _label: Label
var _pill: PanelContainer
var _hold: UseHold
var _scan := 0.0
var _pressing := false
var _press_t := 0.0
var _fired := false


static func attach(scene: Node, who: Node3D, inv_screen: InventoryScreen) -> Interactor:
	var it := Interactor.new()
	it.player = who
	it.screen = inv_screen
	scene.add_child(it)
	return it


func _ready() -> void:
	layer = 6
	# The prompt sits in a small dark pill so it reads against any rock or sky.
	var row := CenterContainer.new()
	row.anchor_left = 0.0
	row.anchor_right = 1.0
	row.anchor_top = 0.72
	row.anchor_bottom = 0.72
	row.grow_vertical = Control.GROW_DIRECTION_BOTH
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_pill = PanelContainer.new()
	var box := UiStyle.panel(Color(UiStyle.INK, 0.82), 18)
	box.content_margin_left = 20
	box.content_margin_right = 20
	box.content_margin_top = 6
	box.content_margin_bottom = 8
	_pill.add_theme_stylebox_override("panel", box)
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill.visible = false
	row.add_child(_pill)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 20)
	_label.add_theme_color_override("font_color", UiStyle.CREAM)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill.add_child(_label)
	_hold = UseHold.new()
	add_child(_hold)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact"):
		if press():
			get_viewport().set_input_as_handled()
	elif event.is_action_released(&"interact"):
		release()


func _process(delta: float) -> void:
	if _pressing:
		_press_t += delta
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.1
		target = _nearest()
		_label.text = _prompt_text() if target != null else ""
		_pill.visible = _label.text != ""


## E went down. Returns true if it was meant for something in the world.
func press() -> bool:
	if _pressing or not _active():
		return false
	target = _nearest()
	if target == null:
		return false
	_pressing = true
	_press_t = 0.0
	_fired = false
	if _hold_seconds(target) > 0.0:
		var t := target
		_hold.begin_custom(str(t.call(&"interact_hold_prompt")) if t.has_method(&"interact_hold_prompt") else "Hold",
			_hold_seconds(t), &"interact", func() -> void: _fire_hold(t), TAP_SECONDS)
	else:
		_fired = true
		target.call(&"interact_tap", player, screen)
	return true


## E came up. A quick press on something with a hold action is a tap.
func release() -> void:
	if not _pressing:
		return
	_pressing = false
	_hold.cancel()
	if not _fired and _press_t < TAP_SECONDS and is_instance_valid(target) and target.has_method(&"interact_tap"):
		target.call(&"interact_tap", player, screen)
	_fired = false


func _fire_hold(t: Node) -> void:
	_fired = true
	if is_instance_valid(t) and t.has_method(&"interact_hold"):
		t.call(&"interact_hold", player, screen)


func _active() -> bool:
	if not is_instance_valid(player) or (screen != null and screen.is_open):
		return false
	if bool(player.get("climbing")) or player.get("input_enabled") == false:
		return false
	return true


func _hold_seconds(t: Node) -> float:
	return float(t.call(&"interact_hold_seconds")) if t.has_method(&"interact_hold_seconds") else 0.0


func _nearest() -> Node:
	if not _active():
		return null
	var best: Node = null
	var best_d := INF
	for n in get_tree().get_nodes_in_group(GROUP):
		if not (n is Node3D) or not n.is_visible_in_tree() or not n.has_method(&"interact_tap"):
			continue
		if n.has_method(&"can_interact") and not bool(n.call(&"can_interact")):
			continue
		var r := float(n.call(&"interact_range")) if n.has_method(&"interact_range") else DEFAULT_RANGE
		var d := (n as Node3D).global_position.distance_to(player.global_position)
		if d < r and d < best_d:
			best = n
			best_d = d
	return best


func _prompt_text() -> String:
	var key := OS.get_keycode_string(InputMap.action_get_events(&"interact")[0].physical_keycode) \
		if InputMap.has_action(&"interact") and not InputMap.action_get_events(&"interact").is_empty() \
		and InputMap.action_get_events(&"interact")[0] is InputEventKey else "E"
	var s := "%s  %s" % [key, str(target.call(&"interact_prompt"))]
	if _hold_seconds(target) > 0.0 and target.has_method(&"interact_hold_prompt"):
		s += "      hold %s  %s" % [key, str(target.call(&"interact_hold_prompt"))]
	return s
