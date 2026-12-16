class_name DebugPanel
extends CanvasLayer
## F1 / Tab: live tuning panel. Builds a slider for every number in Tuning,
## so new tuning values show up here automatically. "Save" writes them back to
## tuning.tres (works when you run the game from the Godot editor).

const TUNING_PATH := "res://tuning/tuning.tres"

var climber: Climber

var _panel: PanelContainer
var _rows: VBoxContainer
var _readout: Label


func setup(c: Climber) -> void:
	climber = c
	_build_rows()


func _ready() -> void:
	layer = 10
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_panel.offset_left = -400
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.08, 0.14, 0.9)
	style.set_content_margin_all(10)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)

	var outer := VBoxContainer.new()
	_panel.add_child(outer)
	var title := Label.new()
	title.text = "Tuning (F1, ` or Tab to close)"
	title.add_theme_font_size_override("font_size", 18)
	outer.add_child(title)

	_readout = Label.new()
	_readout.add_theme_font_size_override("font_size", 13)
	outer.add_child(_readout)

	var buttons := HBoxContainer.new()
	outer.add_child(buttons)
	var save := Button.new()
	save.text = "Save to tuning.tres"
	save.focus_mode = Control.FOCUS_NONE
	save.pressed.connect(_save)
	buttons.add_child(save)
	var reload := Button.new()
	reload.text = "Revert"
	reload.focus_mode = Control.FOCUS_NONE
	reload.pressed.connect(_revert)
	buttons.add_child(reload)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_panel"):
		visible = not visible
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not visible or climber == null:
		return
	var hands: Array[String] = []
	for i in 2:
		var h := climber.hold_of(i)
		hands.append(Hold.Type.keys()[h.type] if h != null else "ROCK")
	_readout.text = "climbing %s   grip %.0f (%+.1f/s)\nhands %s / %s   weight x%.2f   fps %d" % [
		climber.active, climber.grip, climber.grip_rate(), hands[0], hands[1],
		climber.weight_factor(), Engine.get_frames_per_second()]


func _build_rows() -> void:
	for child in _rows.get_children():
		child.queue_free()
	var t := climber.tuning
	for prop in t.get_property_list():
		var usage: int = prop["usage"]
		if usage & PROPERTY_USAGE_GROUP:
			if prop["name"] == "Resource":
				continue
			var header := Label.new()
			header.text = String(prop["name"]).to_upper()
			header.add_theme_color_override("font_color", Color("f2c14e"))
			_rows.add_child(header)
			continue
		if not (usage & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var pname: String = prop["name"]
		if prop["type"] == TYPE_FLOAT and prop["hint"] == PROPERTY_HINT_RANGE:
			_rows.add_child(_slider_row(t, pname, String(prop["hint_string"])))
		elif prop["type"] == TYPE_BOOL:
			var cb := CheckBox.new()
			cb.text = pname.capitalize()
			cb.button_pressed = t.get(pname)
			cb.focus_mode = Control.FOCUS_NONE
			cb.toggled.connect(func(on: bool) -> void: t.set(pname, on))
			_rows.add_child(cb)


func _slider_row(t: Tuning, pname: String, hint: String) -> Control:
	var parts := hint.split(",")
	var row := VBoxContainer.new()
	var top := HBoxContainer.new()
	row.add_child(top)
	var name_label := Label.new()
	name_label.text = pname.capitalize()
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override("font_size", 13)
	top.add_child(name_label)
	var value_label := Label.new()
	value_label.add_theme_font_size_override("font_size", 13)
	top.add_child(value_label)
	var slider := HSlider.new()
	slider.min_value = float(parts[0])
	slider.max_value = float(parts[1])
	slider.step = float(parts[2]) if parts.size() > 2 else 0.01
	slider.value = t.get(pname)
	slider.focus_mode = Control.FOCUS_NONE
	value_label.text = str(slider.value)
	slider.value_changed.connect(func(v: float) -> void:
		t.set(pname, v)
		value_label.text = str(snappedf(v, 0.001)))
	row.add_child(slider)
	return row


func _save() -> void:
	if not OS.has_feature("editor"):
		_readout.text = "Saving only works when run from the Godot editor (res:// is read-only in a built game)."
		return
	var err := ResourceSaver.save(climber.tuning, TUNING_PATH)
	_readout.text = "Saved to %s" % TUNING_PATH if err == OK else "Save failed (%d)" % err


func _revert() -> void:
	var fresh := ResourceLoader.load(TUNING_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as Tuning
	if fresh == null:
		return
	for prop in fresh.get_property_list():
		if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			climber.tuning.set(prop["name"], fresh.get(prop["name"]))
	_build_rows()
