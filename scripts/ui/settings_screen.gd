class_name SettingsScreen
extends PanelContainer
## The Settings panel inside the pause menu: Display, Controls, Mouse and
## Gameplay tabs. Every change applies and saves straight away.

signal back_requested

var _tabs: TabContainer
var _brightness: HSlider
var _brightness_value: Label
var _fullscreen: CheckButton
var _sensitivity: HSlider
var _sensitivity_value: Label
var _invert: CheckButton
var _tips: CheckButton
var _controls: VBoxContainer
var _status: Label
## The Settings autoload, by path so test scripts can compile this class.
var _s: Node

## Set while waiting for a key: [action, slot, button].
var _capture: Array = []


func _ready() -> void:
	_s = get_node(^"/root/Settings")
	theme = MenuStyle.theme()
	add_theme_stylebox_override(&"panel", MenuStyle.panel_box())
	custom_minimum_size = Vector2(760, 560)
	_build()
	_s.changed.connect(refresh)
	refresh()


func is_capturing() -> bool:
	return not _capture.is_empty()


func show_tab(index: int) -> void:
	_tabs.current_tab = index


## Keys are caught here, before the game or the pause menu sees them.
func _input(event: InputEvent) -> void:
	if not visible or _capture.is_empty():
		return
	if event is InputEventKey and (event as InputEventKey).pressed:
		var k := event as InputEventKey
		var code := k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		get_viewport().set_input_as_handled()
		if code == KEY_ESCAPE:
			_end_capture("Cancelled.")
		elif code == KEY_BACKSPACE or code == KEY_DELETE:
			_s.unbind(_capture[0], _capture[1])
			_end_capture("Cleared.")
		else:
			_finish_capture(k)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		get_viewport().set_input_as_handled()
		_finish_capture(event)


func refresh() -> void:
	_brightness.set_value_no_signal(_s.brightness)
	_brightness_value.text = "%d%%" % roundi(_s.brightness * 100.0)
	_fullscreen.set_pressed_no_signal(_s.fullscreen)
	_sensitivity.set_value_no_signal(_s.mouse_sensitivity)
	_sensitivity_value.text = "%.2fx" % _s.mouse_sensitivity
	_invert.set_pressed_no_signal(_s.invert_y)
	_tips.set_pressed_no_signal(_s.show_tips)
	if _capture.is_empty():
		_rebuild_controls()


# --- Building ---------------------------------------------------------------

func _build() -> void:
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override(&"separation", 14)
	add_child(outer)
	outer.add_child(MenuStyle.label("SETTINGS", 28, MenuStyle.ACCENT_SOFT))

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.custom_minimum_size = Vector2(0, 400)
	outer.add_child(_tabs)
	_tabs.add_child(_display_tab())
	_tabs.add_child(_audio_tab())
	_tabs.add_child(_controls_tab())
	_tabs.add_child(_mouse_tab())
	_tabs.add_child(_gameplay_tab())

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override(&"separation", 12)
	outer.add_child(foot)
	_status = MenuStyle.label("", 15, MenuStyle.MUTED)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_status)
	var back := MenuStyle.button("Back", 160)
	back.name = "Back"
	back.pressed.connect(func() -> void: back_requested.emit())
	foot.add_child(back)


func _page(title: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.name = title
	v.add_theme_constant_override(&"separation", 16)
	return v


func _display_tab() -> Control:
	var v := _page("Display")
	_brightness = _slider(0.5, 1.6, 0.05)
	_brightness_value = MenuStyle.label("", 18, MenuStyle.ACCENT_SOFT)
	_brightness.value_changed.connect(_s.set_brightness)
	v.add_child(_row("Brightness", _brightness, _brightness_value))
	v.add_child(_note("Lifts or darkens the shadows. 100% is how the game is lit."))
	_fullscreen = CheckButton.new()
	_fullscreen.toggled.connect(_s.set_fullscreen)
	v.add_child(_row("Fullscreen", _fullscreen))
	var reset := MenuStyle.button("Reset display, mouse and tips", 320)
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	reset.pressed.connect(_s.reset_options)
	v.add_child(reset)
	return v


## Volume sliders for the Audio autoload (scripts/audio/audio_manager.gd).
func _audio_tab() -> Control:
	var v := _page("Audio")
	var audio := get_node_or_null(^"/root/Audio")
	if audio == null:
		return v
	for bus: StringName in [&"Master", &"Music", &"SFX", &"Ambience"]:
		var sl := _slider(0.0, 1.0, 0.05)
		var val := MenuStyle.label("", 18, MenuStyle.ACCENT_SOFT)
		sl.set_value_no_signal(audio.call(&"get_volume", bus))
		val.text = "%d%%" % roundi(sl.value * 100.0)
		sl.value_changed.connect(func(x: float) -> void:
			audio.call(&"set_volume", bus, x)
			val.text = "%d%%" % roundi(x * 100.0))
		v.add_child(_row(String(bus), sl, val))
	return v


func _controls_tab() -> Control:
	var v := _page("Controls")
	v.add_child(_note("Click a key to change it, then press the new key or mouse button. Esc cancels, Backspace clears."))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_controls = VBoxContainer.new()
	_controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_controls.add_theme_constant_override(&"separation", 4)
	scroll.add_child(_controls)
	var reset := MenuStyle.button("Reset all keys", 220)
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	reset.pressed.connect(func() -> void:
		_s.reset_controls()
		_status.text = "Keys back to default.")
	v.add_child(reset)
	return v


func _mouse_tab() -> Control:
	var v := _page("Mouse")
	_sensitivity = _slider(0.1, 3.0, 0.05)
	_sensitivity_value = MenuStyle.label("", 18, MenuStyle.ACCENT_SOFT)
	_sensitivity.value_changed.connect(_s.set_mouse_sensitivity)
	v.add_child(_row("Look sensitivity", _sensitivity, _sensitivity_value))
	_invert = CheckButton.new()
	_invert.toggled.connect(_s.set_invert_y)
	v.add_child(_row("Invert look up / down", _invert))
	v.add_child(_note("Mouse buttons (left and right click for weapons) are set in the Controls tab."))
	return v


func _gameplay_tab() -> Control:
	var v := _page("Gameplay")
	_tips = CheckButton.new()
	_tips.toggled.connect(_s.set_show_tips)
	v.add_child(_row("Show on-screen tips", _tips))
	v.add_child(_note("The movement and key reminders at the bottom left of the screen."))
	return v


func _rebuild_controls() -> void:
	for c in _controls.get_children():
		c.queue_free()
	for a in _s.actions():
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 8)
		var name_l := MenuStyle.label(_s.action_label(a), 17)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_l)
		var list: Array = _s.bindings(a)
		for slot in _s.SLOTS:
			var b := MenuStyle.button(_s.event_text(list[slot]) if slot < list.size() else "-", 170)
			b.custom_minimum_size.y = 36
			b.name = "%s_%d" % [a, slot]
			b.pressed.connect(_start_capture.bind(a, slot, b))
			row.add_child(b)
		_controls.add_child(row)


func _row(text: String, control: Control, value: Control = null) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 16)
	var l := MenuStyle.label(text, 18)
	l.custom_minimum_size.x = 240
	h.add_child(l)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(control)
	if value != null:
		value.custom_minimum_size.x = 70
		h.add_child(value)
	return h


func _slider(lo: float, hi: float, step: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.custom_minimum_size = Vector2(260, 24)
	return s


func _note(text: String) -> Label:
	var l := MenuStyle.label(text, 14, MenuStyle.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


# --- Rebinding --------------------------------------------------------------

func _start_capture(action: StringName, slot: int, b: Button) -> void:
	if not _capture.is_empty():
		(_capture[2] as Button).text = "..."
	_capture = [action, slot, b]
	b.text = "Press a key..."
	_status.text = "New key for \"%s\"" % _s.action_label(action)


func _finish_capture(ev: InputEvent) -> void:
	var action: StringName = _capture[0]
	var taken: StringName = _s.bind(action, _capture[1], ev)
	var msg := "%s set to %s." % [_s.action_label(action), _s.event_text(ev)]
	if taken != &"":
		msg += " Taken off \"%s\"." % _s.action_label(taken)
	_end_capture(msg)


func _end_capture(msg: String) -> void:
	_capture = []
	_status.text = msg
	_rebuild_controls()
