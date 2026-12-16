class_name CampHud
extends CanvasLayer
## Base Camp's on-screen info: money, quest tracker, "press E" prompt,
## controls and a grip ring for the practice boulder.

const HINT := "WASD move   Shift sprint   Space jump   Mouse look   E talk   I inventory\n" \
	+ "Climb the Camp Boulder behind the fire, or talk to Dusty at the van to ride to the canyon\n" \
	+ "/ restart camp   Esc menu"

var _money: Label
var _quests: Label
var _prompt: Label
var _message: Label
var _hint: Label
var _title: Label
var _grip: Hud.GripMeter
var _msg_tween: Tween


## Big title top-left ("YOUR TENT" inside your tent).
var title_text := "BASE CAMP"
## Controls line bottom-left.
var hint_text := HINT


## Changes the title and controls line (the tent uses its own).
func set_texts(title: String, hint: String) -> void:
	title_text = title
	hint_text = hint
	if _title != null:
		_title.text = title
		_hint.text = hint


func setup(climber: Climber) -> void:
	_grip.climber = climber


func _ready() -> void:
	layer = 5
	_grip = Hud.GripMeter.new()
	_grip.set_anchors_preset(Control.PRESET_FULL_RECT)
	_grip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_grip)

	_title = _label(30, HORIZONTAL_ALIGNMENT_LEFT, Color("ffb35c"))
	_title.text = title_text
	_title.position = Vector2(24, 16)
	add_child(_title)
	_money = _label(22, HORIZONTAL_ALIGNMENT_LEFT, Color("f2c14e"))
	_money.position = Vector2(24, 56)
	add_child(_money)
	_quests = _label(17, HORIZONTAL_ALIGNMENT_LEFT, Color("fff3e0"))
	_quests.position = Vector2(24, 92)
	_quests.size = Vector2(520, 200)
	add_child(_quests)

	_prompt = _label(24, HORIZONTAL_ALIGNMENT_CENTER, Color("ffb35c"))
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.position = Vector2(-300, -200)
	_prompt.size = Vector2(600, 40)
	add_child(_prompt)

	_message = _label(30, HORIZONTAL_ALIGNMENT_CENTER, Color.WHITE)
	_message.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_message.position = Vector2(-400, 110)
	_message.size = Vector2(800, 50)
	_message.modulate.a = 0.0
	add_child(_message)

	_hint = _label(15, HORIZONTAL_ALIGNMENT_LEFT, Color.WHITE)
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_hint.position = Vector2(24, -86)
	_hint.size = Vector2(1000, 70)
	_hint.text = hint_text
	_hint.modulate.a = 0.75
	add_child(_hint)


func update_info(money: int, quest_lines: PackedStringArray, climbing: bool) -> void:
	_money.text = "%d Bolts" % money
	if quest_lines.is_empty():
		_quests.text = "No quests yet. Old Mags at the route board has work."
	else:
		_quests.text = "QUESTS\n" + "\n".join(quest_lines)
	_grip.visible = climbing or (_grip.climber != null and _grip.climber.grip_ratio() < 1.0)


func set_prompt(text: String) -> void:
	_prompt.text = text


func set_talking(talking: bool) -> void:
	_hint.visible = not talking
	_prompt.visible = not talking


func flash(text: String, color: Color = Color.WHITE) -> void:
	_message.text = text
	_message.add_theme_color_override("font_color", color)
	if _msg_tween:
		_msg_tween.kill()
	_message.modulate.a = 1.0
	_msg_tween = create_tween()
	_msg_tween.tween_interval(1.6)
	_msg_tween.tween_property(_message, "modulate:a", 0.0, 0.6)


func _label(font_size: int, align: HorizontalAlignment, col: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l
