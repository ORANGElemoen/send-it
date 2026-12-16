class_name TutorialHud
extends Hud
## The Getting Started HUD: the normal climbing HUD (grip ring, messages,
## prompt, aim dot) plus a tutorial card on the left that shows one step at a
## time: what to do, and the keys for it as they are bound right now.
## The card is a tip: it hides when tips are off in the settings (the steps
## still tick along, so you can play through without it).

const CARD_WIDTH := 360.0

var card: PanelContainer
var _step_label: Label
var _title: Label
var _body: Label
var _keys: HBoxContainer
var _bar: ProgressBar
var _skip: Label
var _skip_bar: ProgressBar
var _card_tween: Tween
var _settings: Node


func _ready() -> void:
	super._ready()
	_route.visible = false
	_hint.visible = false
	_build_card()
	_settings = get_node_or_null(^"/root/Settings")


## Per frame: grip ring while climbing, aim dot on foot.
func update_view() -> void:
	if climber == null:
		return
	var climbing := player == null or player.climbing
	_grip_meter.visible = climbing or climber.grip_ratio() < 1.0
	_dot.visible = not climbing
	# The card is a tip: tips off in the settings hides it.
	card.visible = _settings == null or bool(_settings.get(&"show_tips"))


func set_prompt(text: String) -> void:
	_prompt.text = text


## Shows a step. keys: key names to draw as keycaps, e.g. ["W", "A", "S", "D"].
func show_step(index: int, total: int, title: String, body: String, keys: PackedStringArray) -> void:
	_step_label.text = "GETTING STARTED   %d / %d" % [index + 1, total]
	_title.text = title
	_body.text = body
	for child in _keys.get_children():
		child.queue_free()
	for k in keys:
		_keys.add_child(_keycap(k))
	_keys.visible = not keys.is_empty()
	_bar.value = float(index) / float(total)
	# Slide in from the left.
	if _card_tween:
		_card_tween.kill()
	card.position.x = -40.0
	card.modulate.a = 0.0
	_card_tween = create_tween().set_parallel()
	_card_tween.tween_property(card, "position:x", 24.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_card_tween.tween_property(card, "modulate:a", 1.0, 0.25)


## A quick green tick on the card before the next step slides in.
func step_done() -> void:
	_title.add_theme_color_override("font_color", UiStyle.GRIP)
	_title.text = "✓  " + _title.text
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_callback(func() -> void: _title.add_theme_color_override("font_color", UiStyle.ORANGE))


func finish() -> void:
	_bar.value = 1.0
	_title.text = "All set!"
	_body.text = "Have a good climb."
	_keys.visible = false


## 0..1 while the skip key is held. Both ways out are always on the card:
## a key to skip this step, and a hold to skip everything.
func set_skip(ratio: float, key: String, next_key: String) -> void:
	_skip.text = "%s  skip this step     Hold %s  skip the tutorial" % [next_key, key]
	_skip_bar.value = ratio
	_skip_bar.visible = ratio > 0.0


func _build_card() -> void:
	card = PanelContainer.new()
	var style := UiStyle.panel(Color(0.1, 0.085, 0.15, 0.86), 16, Color(UiStyle.ORANGE, 0.45))
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", style)
	card.custom_minimum_size = Vector2(CARD_WIDTH, 0)
	card.position = Vector2(24, 150)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	_step_label = _label(12, HORIZONTAL_ALIGNMENT_LEFT)
	_step_label.add_theme_color_override("font_color", UiStyle.MUTED)
	box.add_child(_step_label)
	_bar = _progress(UiStyle.ORANGE, 4)
	box.add_child(_bar)
	_title = _label(24, HORIZONTAL_ALIGNMENT_LEFT)
	_title.add_theme_color_override("font_color", UiStyle.ORANGE)
	box.add_child(_title)
	_body = _label(16, HORIZONTAL_ALIGNMENT_LEFT)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(CARD_WIDTH - 40, 0)
	box.add_child(_body)
	_keys = HBoxContainer.new()
	_keys.add_theme_constant_override("separation", 6)
	box.add_child(_keys)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 2)
	box.add_child(gap)
	_skip = _label(12, HORIZONTAL_ALIGNMENT_LEFT)
	_skip.add_theme_color_override("font_color", UiStyle.MUTED)
	box.add_child(_skip)
	_skip_bar = _progress(UiStyle.CREAM, 3)
	_skip_bar.visible = false
	box.add_child(_skip_bar)


## A key drawn as a little keycap.
func _keycap(text: String) -> PanelContainer:
	var cap := PanelContainer.new()
	var s := UiStyle.panel(Color("2a2438"), 6, Color(1, 0.95, 0.88, 0.35))
	s.border_width_bottom = 3
	s.content_margin_left = 9
	s.content_margin_right = 9
	s.content_margin_top = 3
	s.content_margin_bottom = 4
	cap.add_theme_stylebox_override("panel", s)
	cap.custom_minimum_size = Vector2(32, 0)
	var l := _label(15, HORIZONTAL_ALIGNMENT_CENTER)
	l.text = text
	cap.add_child(l)
	return cap


func _progress(col: Color, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.custom_minimum_size = Vector2(CARD_WIDTH - 40, height)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.1)
	bg.set_corner_radius_all(2)
	var fg := StyleBoxFlat.new()
	fg.bg_color = col
	fg.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar
