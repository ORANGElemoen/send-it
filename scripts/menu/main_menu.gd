class_name MainMenu
extends Control
## The first scene: Orange's canyon art with Start, Settings and Quit.
## Start loads the tutorial on a first play and Base Camp after that, through
## the Loading screen. Music comes from the Audio autoload by itself
## (no player in the scene means menu music); call Audio.set_music_override
## here if it ever needs forcing.

const ART := preload("res://Vertex loading screens/Loading Screen 1.png")
const TUTORIAL_SCENE := "res://scenes/getting_started.tscn"
const BASE_CAMP_SCENE := "res://scenes/base_camp.tscn"

var start_button: Button
var new_run_button: Button
var load_button: Button
var settings_button: Button
var quit_button: Button

## Logo beside the title (px).
const LOGO_SIZE := 120

var _menu: Control
var _title_row: HBoxContainer
var _buttons: VBoxContainer
var _settings: SettingsScreen
var _runs: Control
var _runs_list: VBoxContainer
var _new_run_note: Label
var _pending_delete := ""
var _target := ""
var _loading := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = MenuStyle.theme()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build()
	_refresh_buttons()
	start_button.grab_focus.call_deferred()


func _saves() -> Node:
	return get_node(^"/root/Saves")


## Where Start leads: the tutorial the first time, Base Camp after.
func next_scene() -> String:
	return BASE_CAMP_SCENE if TutorialProgress.is_done() else TUTORIAL_SCENE


func start_game() -> void:
	if _loading:
		return
	_loading = true
	_target = next_scene()
	# The shared loading screen (random artwork, tip, progress bar) takes over.
	LoadingScreen.go_to(get_tree(), _target)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"free_mouse"):
		# Esc here backs out of Settings instead of opening the pause menu.
		get_viewport().set_input_as_handled()
		if (_settings.visible and not _settings.is_capturing()) or _runs.visible:
			_show_menu()


func _show_menu() -> void:
	_settings.visible = false
	_runs.visible = false
	_menu.visible = true
	_refresh_buttons()
	start_button.grab_focus.call_deferred()


## Continue only makes sense once there is a run to continue; Load Run likewise.
func _refresh_buttons() -> void:
	var any: bool = _saves().has_slots()
	start_button.text = "Continue" if any else "Start"
	load_button.visible = any


## New Run: autosaves the run you were on, then starts clean (tutorial first).
func new_run() -> void:
	if _loading:
		return
	_saves().new_run()
	start_game()


func load_run(id: String) -> void:
	if _loading or not _saves().load_run(id):
		return
	start_game()


func _show_runs() -> void:
	_menu.visible = false
	_settings.visible = false
	_runs.visible = true
	_pending_delete = ""
	_fill_runs()


func _fill_runs() -> void:
	for c in _runs_list.get_children():
		c.queue_free()
	var slots: Array[Dictionary] = _saves().list_slots()
	if slots.is_empty():
		_runs_list.add_child(MenuStyle.label("No saved runs yet.", 20, MenuStyle.MUTED))
	for s in slots:
		_runs_list.add_child(_run_row(s))


func _run_row(s: Dictionary) -> Control:
	var id: String = s.id
	var row := HBoxContainer.new()
	row.name = "Run_" + id
	row.add_theme_constant_override(&"separation", 12)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var is_current: bool = id == _saves().current_id
	var title := MenuStyle.label(str(s.name) + ("  (current)" if is_current else ""), 22, MenuStyle.ACCENT_SOFT)
	info.add_child(title)
	info.add_child(MenuStyle.label("%s   %s" % [s.saved_text, s.summary], 15, MenuStyle.MUTED))
	row.add_child(info)
	var load_b := MenuStyle.button("Load", 120)
	load_b.name = "Load"
	load_b.pressed.connect(load_run.bind(id))
	row.add_child(load_b)
	var del := MenuStyle.button("Sure?" if _pending_delete == id else "Delete", 120)
	del.name = "Delete"
	for c: StringName in [&"font_color", &"font_focus_color"]:
		del.add_theme_color_override(c, MenuStyle.DANGER)
	del.pressed.connect(func() -> void:
		if _pending_delete == id:
			_saves().delete_slot(id)
			_pending_delete = ""
		else:
			_pending_delete = id
		_fill_runs())
	row.add_child(del)
	return row


func _build() -> void:
	var art := TextureRect.new()
	art.texture = ART
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(art)

	# A soft shade on the left so the menu reads against the bright rock.
	var shade := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(0.1, 0.05, 0.08, 0.78))
	grad.set_color(1, Color(0.1, 0.05, 0.08, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0.5)
	gt.fill_to = Vector2(0.6, 0.5)
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	_menu = MarginContainer.new()
	_menu.name = "Menu"
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.add_theme_constant_override(&"margin_left", 90)
	_menu.add_theme_constant_override(&"margin_bottom", 80)
	_menu.add_theme_constant_override(&"margin_top", 50)
	add_child(_menu)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 12)
	_menu.add_child(v)
	# The logo sits beside the title and stays up on the loading screen too.
	_title_row = HBoxContainer.new()
	_title_row.name = "TitleRow"
	_title_row.add_theme_constant_override(&"separation", 18)
	v.add_child(_title_row)
	var logo := TextureRect.new()
	logo.name = "Logo"
	logo.texture = VertexLogo.TEXTURE
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(LOGO_SIZE, LOGO_SIZE)
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_title_row.add_child(logo)
	var title := MenuStyle.label("VERTEX", 92, Color("fff3e0"))
	title.add_theme_color_override(&"font_outline_color", Color(0.35, 0.12, 0.05, 0.9))
	title.add_theme_constant_override(&"outline_size", 10)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_title_row.add_child(title)
	var tag := MenuStyle.label("Climb. Loot. Send it.", 24, MenuStyle.ACCENT_SOFT)
	tag.add_theme_color_override(&"font_outline_color", Color(0.2, 0.08, 0.04, 0.9))
	tag.add_theme_constant_override(&"outline_size", 6)
	v.add_child(tag)
	_add_version_label()
	# Title up top, buttons at the foot, the climber left clear in between.
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(gap)
	_buttons = VBoxContainer.new()
	_buttons.name = "Buttons"
	_buttons.add_theme_constant_override(&"separation", 12)
	v.add_child(_buttons)
	start_button = _button(_buttons, "Start", start_game)
	new_run_button = _button(_buttons, "New Run", new_run)
	load_button = _button(_buttons, "Load Run", _show_runs)
	settings_button = _button(_buttons, "Settings", func() -> void:
		_menu.visible = false
		_settings.visible = true)
	quit_button = _button(_buttons, "Quit", func() -> void: _saves().quit_game())

	_settings = SettingsScreen.new()
	_settings.name = "Settings"
	_settings.visible = false
	_settings.set_anchors_preset(Control.PRESET_CENTER)
	_settings.back_requested.connect(_show_menu)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_settings)
	add_child(center)
	_build_runs()


func _build_runs() -> void:
	_runs = PanelContainer.new()
	_runs.name = "Runs"
	_runs.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 12)
	_runs.add_child(v)
	var title := MenuStyle.label("SAVED RUNS", 34, MenuStyle.ACCENT_SOFT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(760, 360)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_runs_list = VBoxContainer.new()
	_runs_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_runs_list.add_theme_constant_override(&"separation", 14)
	scroll.add_child(_runs_list)
	var back := MenuStyle.button("Back", 200)
	back.name = "Back"
	back.pressed.connect(_show_menu)
	v.add_child(back)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_runs)
	add_child(center)


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := MenuStyle.button(text, 260)
	b.name = text
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.add_theme_font_size_override(&"font_size", 24)
	b.custom_minimum_size.y = 56
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## "v0.1.0 prototype" in the bottom-right corner (version lives in project settings).
func _add_version_label() -> void:
	var ver := MenuStyle.label("v%s prototype" % version_text(), 16, MenuStyle.ACCENT_SOFT)
	ver.name = "VersionLabel"
	ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ver.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ver.offset_right = -16
	ver.offset_bottom = -10
	add_child(ver)


static func version_text() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
