class_name DialogueBox
extends CanvasLayer
## The talk card at the right edge of the screen, with the speaker's face. Click a choice or press its
## number key; Esc closes. Content comes from CampDialogue.

signal closed
signal travel_requested
## "shop" action: open the trade window for this NPC (BaseCamp shows a ShopScreen).
signal shop_requested(npc_id: StringName)
## The talker said (or showed) a new line. Audio uses it for their voice.
signal spoke(npc_id: StringName)
## A choice ran an action; `result` is the line shown for it ("" for none).
signal acted(action: String, result: String)

const CARD_WIDTH := 340.0

var npc: CampNpc
## Distance from the top of the screen. Scenes with the climb watch top-right
## (the canyon) set this lower so the card sits under it.
var top_offset := 24.0
var _node_id := ""
var _choices: Array = []
var _panel: PanelContainer
var _name: Label
var _role: Label
var _portrait: PortraitView
var _fade: Tween
var _text: Label
var _result: Label
var _list: VBoxContainer


func _ready() -> void:
	layer = 8
	_panel = PanelContainer.new()
	# A card at the right edge, under the climb watch: you see who is talking
	# and nothing covers the middle of the screen.
	_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.offset_right = -24
	_panel.offset_left = -24 - CARD_WIDTH
	_panel.offset_top = top_offset
	_panel.offset_bottom = top_offset
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.085, 0.15, 0.92)
	style.border_color = Color("f08a3c")
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(14)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	box.add_child(head)
	var frame := PanelContainer.new()
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color("2a2a45")
	fs.border_color = Color("ffb35c")
	fs.set_border_width_all(2)
	fs.set_corner_radius_all(10)
	fs.set_content_margin_all(2)
	fs.set_expand_margin_all(0)
	frame.add_theme_stylebox_override("panel", fs)
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	head.add_child(frame)
	_portrait = PortraitView.new()
	frame.add_child(_portrait)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(names)
	_name = _label(22, Color("ffb35c"), 160)
	names.add_child(_name)
	_role = _label(14, Color("c9bfae"), 160)
	names.add_child(_role)
	_result = _label(15, Color("7fe0b0"), CARD_WIDTH - 28)
	box.add_child(_result)
	_text = _label(16, Color("fff3e0"), CARD_WIDTH - 28)
	box.add_child(_text)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 2)
	box.add_child(_list)
	visible = false


func is_open() -> bool:
	return visible


func open(who: CampNpc) -> void:
	npc = who
	_name.text = who.display_name
	_role.text = who.role
	_result.text = ""
	_portrait.show_npc(who)
	_panel.offset_top = top_offset
	_panel.offset_bottom = top_offset  # forget the last card's height
	_panel.modulate.a = 0.0
	visible = true
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_panel, "modulate:a", 1.0, 0.18)
	_show("start")


func close() -> void:
	if not visible:
		return
	visible = false
	npc = null
	_portrait.clear()
	closed.emit()


## Picks choice number `index` (0-based), like a click or number key.
func choose(index: int) -> void:
	if not visible or index < 0 or index >= _choices.size():
		return
	var c: Dictionary = _choices[index]
	var action: String = c.get("action", "")
	if action == "travel":
		close()
		travel_requested.emit()
		return
	if action == "shuttle_ride":
		# A Canyon Shuttle driver takes the fare and drives you home; "" means it worked.
		var driver := npc.get_parent() if npc != null else null
		if driver != null and driver.has_method(&"ride_for_fare"):
			var why: String = driver.call(&"ride_for_fare")
			if why == "":
				close()
				return
			_result.text = why
			_show(c["next"])
		return
	if action == "shop":
		var who: StringName = npc.npc_id
		close()
		shop_requested.emit(who)
		return
	var result := ""
	if action != "":
		result = CampDialogue.act(action, get_node(^"/root/Quests"))
		acted.emit(action, result)
	if c["next"] == "":
		close()
		return
	_result.text = result
	_show(c["next"])


## The current choices' text, for tests.
func choice_texts() -> PackedStringArray:
	var out := PackedStringArray()
	for c: Dictionary in _choices:
		out.append(c["text"])
	return out


func current_text() -> String:
	return _text.text


func last_result() -> String:
	return _result.text


func _show(id: String) -> void:
	_node_id = id
	_result.visible = _result.text != ""
	var data := CampDialogue.node(npc.npc_id, id)
	_text.text = data["text"]
	_choices = data["choices"]
	if npc != null:
		spoke.emit(npc.npc_id)
	for child in _list.get_children():
		_list.remove_child(child)  # out of the layout now, not at the end of the frame
		child.queue_free()
	for i in _choices.size():
		var b := Button.new()
		b.text = "%d.  %s" % [i + 1, _choices[i]["text"]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.flat = true
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = CARD_WIDTH - 28
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_color_override("font_color", Color("f3e9dc"))
		b.add_theme_color_override("font_hover_color", Color("ffb35c"))
		b.pressed.connect(choose.bind(i))
		_list.add_child(b)
	# Shrink back to fit the new content.
	_panel.reset_size.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"free_mouse"):
		close()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).physical_keycode
		if k >= KEY_1 and k <= KEY_9:
			choose(k - KEY_1)
			get_viewport().set_input_as_handled()


func _label(font_size: int, col: Color, width: float) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l
