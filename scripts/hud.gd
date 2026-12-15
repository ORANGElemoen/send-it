class_name Hud
extends CanvasLayer
## On-screen info: grip meter, height, time, weight and messages.
## Built in code so it is easy to read and change.

var climber: Climber
var player: Player

const CLIMB_HINT := "Hold a limb, move the mouse, release on a hold:  Left mouse = left hand   Right mouse = right hand\n" \
	+ "Q = left foot   E = right foot   (hold a hand button while falling to catch)   A/D walk on ledges\n" \
	+ "Back on the ground: F or S to step off the wall    R restart   F1 tuning   F3 outfit   Esc free the mouse"
const GROUND_HINT := "WASD move   Shift sprint   Ctrl walk   C crouch   Space jump   Mouse look\n" \
	+ "Walk up to the wall and press F (or click) to start climbing\n" \
	+ "R restart   F1 tuning   F3 outfit   Esc free the mouse"

var _grip_meter: GripMeter
var _stats: Label
var _message: Label
var _hint: Label
var _win_panel: PanelContainer
var _win_label: Label
var _prompt: Label
var _msg_tween: Tween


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

	_prompt = _label(22, HORIZONTAL_ALIGNMENT_CENTER)
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.position = Vector2(-300, -170)
	_prompt.size = Vector2(600, 40)
	_prompt.add_theme_color_override("font_color", Color("ffb35c"))
	add_child(_prompt)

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
	_grip_meter.visible = climbing
	_hint.text = CLIMB_HINT if climbing else GROUND_HINT
	_hint.modulate.a = 0.85 if time_s < 20.0 or not climbing else 0.4
	if player != null and player.near_wall():
		_prompt.text = "F / click: start climbing"
	elif player != null and player.climbing and climber.can_step_off():
		_prompt.text = "F / S: step off the wall"
	else:
		_prompt.text = ""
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
	## Two grip rings at the screen centre (left and right hand) and a small
	## body diagram at the bottom showing which limbs are on holds.
	var climber: Climber
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if climber == null:
			return
		var c := size * 0.5 + Vector2(0, -20)
		for hand in 2:
			var ratio := climber.grip_ratio(hand)
			var pumped := climber.is_pumped(hand)
			var side := -1.0 if hand == 0 else 1.0
			var centre := c + Vector2(side * 150, 0)
			var shake := Vector2.ZERO
			if pumped and climber.hold_of(hand) != null:
				shake = Vector2(sin(_t * 60.0 + hand), cos(_t * 47.0)) * 3.0
			centre += shake
			var col := Color("4fb286").lerp(Color("f2c14e"), 1.0 - ratio)
			if pumped:
				col = Color("ff5a36")
			var start := PI * 0.5 + side * PI * 0.15
			var sweep := PI * 1.1 * ratio * -side
			draw_arc(centre, 34, start, start - PI * 1.1 * side, 40, Color(0, 0, 0, 0.35), 7.0)
			if ratio > 0.0:
				draw_arc(centre, 34, start, start + sweep, 40, col, 7.0)
			var font := ThemeDB.fallback_font
			var label := "L" if hand == 0 else "R"
			var drain := climber.drain_of(hand)
			var text := label + ("  -%.0f/s" % drain if drain > 0.0 else "")
			draw_string(font, centre + Vector2(-20, 52), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.85))
		# Body diagram: torso line, 4 limb dots.
		var b := Vector2(size.x * 0.5, size.y - 130)
		draw_line(b + Vector2(0, -18), b + Vector2(0, 14), Color(1, 1, 1, 0.6), 4.0)
		draw_circle(b + Vector2(0, -28), 7, Color(1, 1, 1, 0.6))
		var spots: Array[Vector2] = [Vector2(-26, -34), Vector2(26, -34), Vector2(-18, 40), Vector2(18, 40)]
		var joints: Array[Vector2] = [Vector2(-6, -14), Vector2(6, -14), Vector2(-4, 14), Vector2(4, 14)]
		for i in 4:
			var col := Color(1, 1, 1, 0.3)
			if i == climber.active_limb:
				col = Color.WHITE
			elif climber.is_attached(i):
				col = Color("4fb286")
			draw_line(b + joints[i], b + spots[i], col, 3.0)
			draw_circle(b + spots[i], 7, col)
