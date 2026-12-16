class_name Hud
extends CanvasLayer
## On-screen info: grip meter, height, time, weight and messages.
## Built in code so it is easy to read and change.

var climber: Climber
var player: Player

const CLIMB_HINT := "WASD climb  ·  Space + direction leap\nS + Space jump off  ·  C let go  ·  X piton  ·  F throw rock\n" \
	+ "Coloured holds save grip, bare rock burns it, yellow holds crumble\n/ new run  ·  B back to camp  ·  Esc menu"
const GROUND_HINT := "WASD move  ·  Shift sprint  ·  Ctrl walk\nC crouch  ·  Space jump  ·  1-5 hotbar  ·  Left click use\n" \
	+ "Run or jump at a wall to climb  ·  I inventory\n/ new run  ·  B back to camp  ·  Esc menu"

var _grip_meter: GripMeter
var _stats: Label
var _message: Label
var _hint: Label
var _win_panel: PanelContainer
var _win_label: Label
var _prompt: Label
## A hint from the world ("E  Trade with ..."), shown when there is no grip warning.
var world_prompt := ""
var _msg_tween: Tween
var _crosshair: Label
var _route: RouteCard
var _msg_box: PanelContainer
var _dot: Dot
var _win_title: Label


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

	# Top-right route card: height, time, best (drawn by RouteCard).
	_route = RouteCard.new()
	_route.set_anchors_preset(Control.PRESET_FULL_RECT)
	_route.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_route)
	_stats = _label(1, HORIZONTAL_ALIGNMENT_RIGHT)  # kept for old callers; not shown
	_stats.visible = false
	add_child(_stats)

	# Messages: a pill under the top edge.
	_msg_box = PanelContainer.new()
	var pill := UiStyle.panel(Color(0.1, 0.085, 0.15, 0.78), 22)
	pill.content_margin_left = 22
	pill.content_margin_right = 22
	pill.content_margin_top = 6
	pill.content_margin_bottom = 8
	_msg_box.add_theme_stylebox_override("panel", pill)
	_msg_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_msg_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_msg_box.position.y = 116  # below the compass and its faced-marker label
	_msg_box.modulate.a = 0.0
	_msg_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_msg_box)
	_message = _label(24, HORIZONTAL_ALIGNMENT_CENTER)
	_msg_box.add_child(_message)

	# Controls: small, bottom-left, fading once you know them.
	_hint = _label(13, HORIZONTAL_ALIGNMENT_LEFT)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_left = 22
	_hint.offset_bottom = -20
	_hint.add_theme_color_override("font_color", UiStyle.MUTED)
	_hint.text = GROUND_HINT
	add_child(_hint)

	_prompt = _label(18, HORIZONTAL_ALIGNMENT_CENTER)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt.offset_bottom = -150
	_prompt.add_theme_color_override("font_color", UiStyle.ORANGE)
	add_child(_prompt)

	# A small dot instead of a "+".
	_crosshair = _label(1, HORIZONTAL_ALIGNMENT_CENTER)
	_crosshair.visible = false
	add_child(_crosshair)
	_dot = Dot.new()
	_dot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dot)

	_win_panel = PanelContainer.new()
	_win_panel.add_theme_stylebox_override("panel", UiStyle.panel(Color(0.08, 0.07, 0.13, 0.94), 18, Color(UiStyle.STAMINA, 0.6)))
	_win_panel.custom_minimum_size = Vector2(440, 0)
	_win_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_win_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_win_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_win_panel.add_child(box)
	_win_title = _label(30, HORIZONTAL_ALIGNMENT_CENTER)
	_win_title.add_theme_color_override("font_color", UiStyle.STAMINA)
	box.add_child(_win_title)
	_win_label = _label(18, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(_win_label)
	_win_panel.visible = false
	add_child(_win_panel)


func update_stats(height_m: float, time_s: float, best_s: float) -> void:
	if climber == null:
		return
	var climbing := player == null or player.climbing
	_grip_meter.visible = climbing or climber.grip_ratio() < 1.0
	_hint.text = CLIMB_HINT if climbing else GROUND_HINT
	_hint.modulate.a = 1.0 if time_s < 20.0 else 0.55
	_dot.visible = not climbing
	_prompt.text = "Low grip! Find a ledge or a big teal hold" if climbing and climber.is_pumped() else (world_prompt if not climbing else "")
	_route.height_m = height_m
	_route.time_s = time_s
	_route.best_s = best_s
	_route.queue_redraw()


func flash(text: String, color: Color = Color.WHITE) -> void:
	_message.text = text
	_message.add_theme_color_override("font_color", color)
	if _msg_tween:
		_msg_tween.kill()
	_msg_box.modulate.a = 1.0
	_msg_box.reset_size()
	_msg_tween = create_tween()
	_msg_tween.tween_interval(1.2)
	_msg_tween.tween_property(_msg_box, "modulate:a", 0.0, 0.6)


func show_win(time_s: float, best_s: float, new_best: bool, weight: float, value: int) -> void:
	_win_title.text = "EXTRACTED!"
	_win_label.text = "Time  %s%s\nBest  %s\nLoot  %s   %.1f kg\n\nB  ride the van back to Base Camp\n/  new run, or just keep exploring" % [
		_fmt_time(time_s), "   NEW BEST" if new_best else "", "--" if best_s <= 0.0 else _fmt_time(best_s),
		Wallet.format(value), weight]
	_win_panel.visible = true
	get_tree().create_timer(10.0).timeout.connect(_win_panel.hide)


static func _fmt_time(t: float) -> String:
	return "%d:%04.1f" % [int(t) / 60, fmod(t, 60.0)]


func _label(font_size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", UiStyle.CREAM)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l


class GripMeter extends Control:
	## A ring beside the character: how much grip is left. The faint tick is the
	## most grip you can get back right now (stamina and injuries lower it).
	var climber: Climber
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if climber == null:
			return
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var ratio := climber.grip_ratio()
		# Firmly on the right side, at mid height.
		var centre := Vector2(size.x - 70.0, size.y * 0.5)
		var col := UiStyle.GRIP.lerp(UiStyle.STAMINA, clampf((1.0 - ratio) * 1.4, 0.0, 1.0))
		if climber.is_pumped():
			col = UiStyle.ORANGE
			if climber.active:
				centre += Vector2(sin(_t * 60.0), cos(_t * 47.0)) * 2.0
		var rad := 24.0
		draw_circle(centre, rad + 7.0, Color(0.1, 0.085, 0.15, 0.55))
		draw_arc(centre, rad, 0, TAU, 64, Color(1, 1, 1, 0.12), 5.0, true)
		if ratio > 0.0:
			draw_arc(centre, rad, -PI * 0.5, -PI * 0.5 + TAU * ratio, 64, col, 5.0, true)
		var cap := Vitals.grip_cap()
		if cap < 0.99:
			var a := -PI * 0.5 + TAU * cap
			draw_arc(centre, rad, a, -PI * 0.5 + TAU, 32, Color(0.05, 0.04, 0.08, 0.7), 5.0, true)
			draw_line(centre + Vector2.from_angle(a) * (rad - 6), centre + Vector2.from_angle(a) * (rad + 6), UiStyle.CREAM, 2.0, true)
		draw_texture_rect(UiStyle.icon("ui_grip"), Rect2(centre - Vector2(13, 13), Vector2(26, 26)), false)


class RouteCard extends Control:
	## Top-right: height (big), run time and best time.
	var height_m := 0.0
	var time_s := 0.0
	var best_s := 0.0

	func _draw() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var w := 236.0
		var r := Rect2(size.x - 20.0 - w, 20.0, w, 92.0)
		draw_style_box(UiStyle.panel(), r)
		draw_texture_rect(UiStyle.icon("ui_height"), Rect2(r.position + Vector2(14, 12), Vector2(34, 34)), false)
		var h := "%.1f" % height_m
		UiStyle.text(self, r.position + Vector2(58, 44), h, 32)
		UiStyle.text(self, r.position + Vector2(62 + UiStyle.text_width(h, 32), 44), "m", 16, UiStyle.MUTED)
		draw_line(r.position + Vector2(14, 56), r.position + Vector2(w - 14, 56), UiStyle.LINE, 1.0)
		draw_texture_rect(UiStyle.icon("ui_timer"), Rect2(r.position + Vector2(14, 62), Vector2(20, 20)), false)
		UiStyle.text(self, r.position + Vector2(40, 79), Hud._fmt_time(time_s), 15)
		draw_texture_rect(UiStyle.icon("ui_best"), Rect2(r.position + Vector2(124, 62), Vector2(20, 20)), false)
		UiStyle.text(self, r.position + Vector2(150, 79), "--" if best_s <= 0.0 else Hud._fmt_time(best_s), 15,
			UiStyle.STAMINA if best_s > 0.0 else UiStyle.MUTED)


class Dot extends Control:
	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c, 3.5, Color(0, 0, 0, 0.45), true, -1.0, true)
		draw_circle(c, 2.2, UiStyle.CREAM, true, -1.0, true)
