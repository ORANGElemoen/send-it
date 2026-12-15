class_name Hud
extends CanvasLayer
## On-screen info: grip meter, height, time, weight and messages.
## Built in code so it is easy to read and change.

var climber: Climber

var _grip_meter: GripMeter
var _stats: Label
var _message: Label
var _hint: Label
var _win_panel: PanelContainer
var _win_label: Label
var _msg_tween: Tween


func setup(c: Climber) -> void:
	climber = c
	_grip_meter.climber = c


func _ready() -> void:
	layer = 5
	_grip_meter = GripMeter.new()
	_grip_meter.position = Vector2(24, 24)
	_grip_meter.size = Vector2(300, 64)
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
	_hint.position = Vector2(24, -96)
	_hint.size = Vector2(900, 80)
	_hint.text = "Arrows / WASD / stick: reach for the next hold (hold to keep climbing)\n" \
		+ "Space: dyno from a hold, jump from a ledge. Hold Space in the air to catch a hold\n" \
		+ "X: let go     R: restart     F1: tuning panel"
	_hint.modulate.a = 0.75
	add_child(_hint)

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
	_stats.text = "Height  %.1f m\nTime  %s   Best  %s\nPack  %.1f kg   Loot  $%d" % [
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
	var lines := "SENT IT!\n\nTime  %s%s\nBest  %s\nLoot extracted  $%d  (%.1f kg)\n\nPress R to climb again" % [
		_fmt_time(time_s), "   NEW BEST" if new_best else "", _fmt_time(best_s), value, weight]
	_win_label.text = lines
	_win_panel.visible = true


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
	var climber: Climber
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if climber == null:
			return
		var ratio := climber.grip_ratio()
		var pumped := climber.is_pumped()
		var shake := Vector2.ZERO
		if pumped:
			shake = Vector2(sin(_t * 60.0), cos(_t * 47.0)) * 3.0
		# Hand icon
		var hc := Vector2(22, 24) + shake
		var hand_col := Color("e4572e") if pumped else Color("f3e9dc")
		draw_circle(hc + Vector2(0, 6), 12.0, hand_col)
		for i in 4:
			draw_rect(Rect2(hc.x - 11 + i * 6, hc.y - 14, 5, 14), hand_col)
		draw_rect(Rect2(hc.x + 9, hc.y - 2, 6, 10), hand_col)
		# Bar
		var bar := Rect2(50, 12, 240, 22)
		draw_rect(bar.grow(3), Color(0, 0, 0, 0.5))
		var fill_col := Color("4fb286").lerp(Color("f2c14e"), 1.0 - ratio)
		if pumped:
			fill_col = Color("e4572e")
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), fill_col)
		var warn_x := bar.position.x + bar.size.x * climber.tuning.pump_warning
		draw_line(Vector2(warn_x, bar.position.y), Vector2(warn_x, bar.end.y), Color(1, 1, 1, 0.5), 1.0)
		var font := ThemeDB.fallback_font
		var drain := climber.current_drain_per_sec()
		var sub := "GRIP %d" % int(climber.grip)
		if drain > 0.0:
			sub += "   -%.1f/s" % drain
		elif climber.state == Climber.State.STANDING:
			sub += "   resting"
		draw_string(font, Vector2(52, 54), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.85))
