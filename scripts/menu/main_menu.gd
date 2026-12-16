class_name MainMenu
extends Control
## The first scene: Orange's canyon art with Start, Settings and Quit.
## Start loads the tutorial on a first play and Base Camp after that, behind a
## loading bar on the same art. Music comes from the Audio autoload by itself
## (no player in the scene means menu music); call Audio.set_music_override
## here if it ever needs forcing.

const ART := preload("res://Vertex loading screens/Loading Screen 1.png")
const TUTORIAL_SCENE := "res://scenes/getting_started.tscn"
const BASE_CAMP_SCENE := "res://scenes/base_camp.tscn"

var start_button: Button
var settings_button: Button
var quit_button: Button

## Logo beside the title (px).
const LOGO_SIZE := 120

var _menu: Control
var _title_row: HBoxContainer
var _buttons: VBoxContainer
var _settings: SettingsScreen
var _bar: ProgressBar
var _loading_label: Label
var _target := ""
var _loading := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = MenuStyle.theme()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build()
	start_button.grab_focus.call_deferred()


## Where Start leads: the tutorial the first time, Base Camp after.
func next_scene() -> String:
	return BASE_CAMP_SCENE if TutorialProgress.is_done() else TUTORIAL_SCENE


func start_game() -> void:
	if _loading:
		return
	_loading = true
	_target = next_scene()
	# Title and logo stay; only the buttons give way to the loading bar.
	_buttons.visible = false
	_bar.visible = true
	_loading_label.visible = true
	ResourceLoader.load_threaded_request(_target)
	set_process(true)


func _process(_delta: float) -> void:
	if not _loading:
		set_process(false)
		return
	var progress: Array = []
	var status := ResourceLoader.load_threaded_get_status(_target, progress)
	if not progress.is_empty():
		_bar.value = lerpf(_bar.value, float(progress[0]) * 100.0, 0.3)
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		_loading = false
		_bar.value = 100.0
		var packed := ResourceLoader.load_threaded_get(_target) as PackedScene
		get_tree().change_scene_to_packed(packed)
	elif status == ResourceLoader.THREAD_LOAD_FAILED:
		_loading = false
		get_tree().change_scene_to_file(_target)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"free_mouse"):
		# Esc here backs out of Settings instead of opening the pause menu.
		get_viewport().set_input_as_handled()
		if _settings.visible and not _settings.is_capturing():
			_show_menu()


func _show_menu() -> void:
	_settings.visible = false
	_menu.visible = true
	start_button.grab_focus.call_deferred()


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
	settings_button = _button(_buttons, "Settings", func() -> void:
		_menu.visible = false
		_settings.visible = true)
	quit_button = _button(_buttons, "Quit", func() -> void: get_tree().quit())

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

	_loading_label = MenuStyle.label("Loading...", 22, Color("fff3e0"))
	_loading_label.visible = false
	_loading_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_loading_label.position = Vector2(90, -120)
	add_child(_loading_label)
	_bar = ProgressBar.new()
	_bar.visible = false
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 10)
	_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bar.offset_left = 90
	_bar.offset_right = -90
	_bar.offset_top = -80
	_bar.offset_bottom = -70
	add_child(_bar)
	set_process(false)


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
