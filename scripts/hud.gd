class_name Hud
extends CanvasLayer
## On-screen info: grip meter, height, time, weight and messages.
## Built in code so it is easy to read and change.

var climber: Climber
var player: Player

const CLIMB_HINT := "WASD climb   Space + direction leap   S + Space jump off   C let go\n" \
	+ "Coloured holds save your grip, bare rock burns it. Stand on a ledge to rest.\n" \
	+ "R new run, B back to camp (both lose your pack)   F1 tuning   F3 outfit   Esc menu"
const GROUND_HINT := "WASD move   Shift sprint   Ctrl walk   C crouch   Space jump   Mouse look\n" \
	+ "Run or jump at a wall to climb it, or at a ledge to pull up onto it\n" \
	+ "R new run, B back to camp (both lose your pack)   F1 tuning   F3 outfit   Esc menu"

var _grip_meter: GripMeter
var _stats: Label
var _message: Label
var _hint: Label
var _win_panel: PanelContainer
var _win_label: Label
var _prompt: Label
var _msg_tween: Tween
var _crosshair: Label


func setup(c: Climber, p: Player = null) -> void:
	climber = c
	player = p
	_grip_meter.climber = c


func _ready() -> void:
	layer = 5
	_grip_meter = GripMeter.new()
	_grip_meter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_grip_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_grip_meter)

	_stats = _label(20, HORIZONTAL_ALIGNMENT_RIGHT)
	_stats.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_stats.position = Vector2(-344, 20)
	_stats.size = Vector2(320, 120)
	add_child(_stats)

	_message = _label(34, HORIZONTAL_ALIGNMENT_CENTER)
	_message.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_message.position = Vector2(-300, 110)
	_message.size = Vector2(600, 50)
	_message.modulate.a = 0.0
	add_child(_message)

	_hint = _label(15, HORIZONTAL_ALIGNMENT_LEFT)
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_hint.position = Vector2(24, -86)
	_hint.size = Vector2(1000, 70)
	_hint.text = GROUND_HINT
	_hint.modulate.a = 0.75
	add_child(_hint)
	if has_node(^"/root/Settings"):
		get_node(^"/root/Settings").register_tip(_hint)  # hides when tips are off

	_prompt = _label(22, HORIZONTAL_ALIGNMENT_CENTER)
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.position = Vector2(-300, -170)
	_prompt.size = Vector2(600, 40)
	_prompt.add_theme_color_override("font_color", Color("ffb35c"))
	add_child(_prompt)

	_crosshair = _label(22, HORIZONTAL_ALIGNMENT_CENTER)
	_crosshair.text = "+"
	_crosshair.modulate.a = 0.7
	add_child(_crosshair)
	_crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

	_win_panel = PanelContainer.new()
	_win_panel.set_anchors_preset(Control.PRESET_CENTER)
	_win_panel.position = Vector2(-230, -120)
	_win_panel.size = Vector2(460, 240)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.12, 0.22, 0.92)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(24)
	_win_panel.add_theme_stylebox_override("panel", style)
	_win_label = _label(24, HORIZONTAL_ALIGNMENT_CENTER)
	_win_panel.add_child(_win_label)
	_win_panel.visible = false
	add_child(_win_panel)


func update_stats(height_m: float, time_s: float, best_s: float) -> void:
	if climber == null:
		return
	var best := "--" if best_s <= 0.0 else _fmt_time(best_s)
	var climbing := player == null or player.climbing
	_grip_meter.visible = climbing or climber.grip_ratio() < 1.0
	_hint.text = CLIMB_HINT if climbing else GROUND_HINT
	_hint.modulate.a = 0.85 if time_s < 20.0 or not climbing else 0.4
	_crosshair.visible = not climbing
	_prompt.text = "Low grip! Find a ledge or a big teal hold" if climbing and climber.is_pumped() else ""
	_stats.text = "Height  %.1f m\nTime  %s   Best  %s\nPack  %.1f kg   Loot  %d Bolts" % [
		height_m, _fmt_time(time_s), best, climber.carried_weight, climber.carried_value]


func flash(text: String, color: Color = Color.WHITE) -> void:
	_message.text = text
	_message.add_theme_color_override("font_color", color)
	if _msg_tween:
		_msg_tween.kill()
	_message.modulate.a = 1.0
	_msg_tween = create_tween()
	_msg_tween.tween_interval(1.0)
	_msg_tween.tween_property(_message, "modulate:a", 0.0, 0.6)


func show_win(time_s: float, best_s: float, new_best: bool, weight: float, value: int) -> void:
	var lines := "EXTRACTED!\n\nTime  %s%s\nBest  %s\nLoot extracted  %d Bolts  (%.1f kg)\n\nB  ride the van back to Base Camp\nR  new run\nor just keep exploring" % [
		_fmt_time(time_s), "   NEW BEST" if new_best else "", "--" if best_s <= 0.0 else _fmt_time(best_s), value, weight]
	_win_label.text = lines
	_win_panel.visible = true
	get_tree().create_timer(10.0).timeout.connect(_win_panel.hide)


static func _fmt_time(t: float) -> String:
	return "%d:%04.1f" % [int(t) / 60, fmod(t, 60.0)]


func _label(font_size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l


class GripMeter extends Control:
	## One ring beside the character: how much grip is left.
	var climber: Climber
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if climber == null:
			return
		var ratio := climber.grip_ratio()
		var centre := size * 0.5 + Vector2(130, -40)
		var col := Color("4fb286").lerp(Color("f2c14e"), 1.0 - ratio)
		if climber.is_pumped():
			col = Color("ff5a36")
			if climber.active:
				centre += Vector2(sin(_t * 60.0), cos(_t * 47.0)) * 2.5
		draw_arc(centre, 26, 0, TAU, 48, Color(0, 0, 0, 0.35), 8.0)
		if ratio > 0.0:
			draw_arc(centre, 26, -PI * 0.5, -PI * 0.5 + TAU * ratio, 48, col, 8.0)
