extends CanvasLayer
## Autoload "PauseMenu": Esc (the "free_mouse" action) pauses the game and frees
## the mouse. Resume, Settings, back to Base Camp (from the canyon) and Quit.
##
## Esc reaches this last: inventory, dialogue and other open panels close
## themselves first, so one press closes them and the next one pauses.

const BASE_CAMP_SCENE := "res://scenes/base_camp.tscn"
const TUTORIAL_SCENE := "res://scenes/getting_started.tscn"

var is_open := false

var _root: Control
var _main: PanelContainer
var _settings: SettingsScreen
var _confirm: PanelContainer
var _confirm_text: Label
var _confirm_yes: Button
var _camp_button: Button
var _tutorial_button: Button
var _resume_button: Button
var _on_confirm: Callable
var _mouse_before := Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_root.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"free_mouse"):
		return
	get_viewport().set_input_as_handled()
	if not is_open:
		open()
	elif _settings.visible:
		_show(_main)
	elif _confirm.visible:
		_show(_main)
	else:
		close()


func open() -> void:
	if is_open:
		return
	is_open = true
	_mouse_before = Input.mouse_mode
	get_tree().paused = true
	_camp_button.visible = _in_canyon()
	_tutorial_button.visible = _in_base_camp()
	_root.visible = true
	_show(_main)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_resume_button.grab_focus.call_deferred()


func close() -> void:
	if not is_open:
		return
	is_open = false
	_root.visible = false
	get_tree().paused = false
	if DisplayServer.get_name() != "headless":
		# Back to how it was: captured in play, free if a panel was open.
		Input.mouse_mode = _mouse_before if _mouse_before == Input.MOUSE_MODE_VISIBLE \
				else Input.MOUSE_MODE_CAPTURED


func open_settings() -> void:
	_show(_settings)


func settings_screen() -> SettingsScreen:
	return _settings


## The canyon (or any scene that is not Base Camp) offers a ride back.
func _in_canyon() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path != BASE_CAMP_SCENE \
			and scene.scene_file_path != ""


func _ask_leave() -> void:
	var text := "Ride back to Base Camp?"
	if Inventory.in_expedition:
		text += "\nYou haven't extracted, so you lose everything in your pack.\nYour chalk pouch and stash are safe."
	_ask(text, "Ride back", leave_to_camp)


func leave_to_camp() -> void:
	# Same rule as B in the canyon: leaving before extracting costs the pack.
	if Inventory.in_expedition:
		Quests.clear_run()
		Inventory.lose_pack()
	close()
	get_tree().change_scene_to_file(BASE_CAMP_SCENE)


## Getting Started is offered from Base Camp only, never mid-expedition.
func _in_base_camp() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path == BASE_CAMP_SCENE


func _ask_tutorial() -> void:
	_ask("Replay the Getting Started tutorial?\nThe van at the end brings you back to Base Camp.", "Replay", replay_tutorial)


func replay_tutorial() -> void:
	close()
	get_tree().change_scene_to_file(TUTORIAL_SCENE)


func _ask_quit() -> void:
	var text := "Quit VERTEX?"
	if Inventory.in_expedition:
		text += "\nYou're on an expedition: quitting now loses your pack."
	_ask(text, "Quit", _quit)


## The economy already treats a quit mid-expedition as not making it out.
func _quit() -> void:
	get_tree().quit()


func _ask(text: String, yes: String, action: Callable) -> void:
	_confirm_text.text = text
	_confirm_yes.text = yes
	_on_confirm = action
	_show(_confirm)
	_confirm_yes.grab_focus.call_deferred()


func _show(panel: Control) -> void:
	for p: Control in [_main, _settings, _confirm]:
		p.visible = p == panel
	if panel == _main:
		_resume_button.grab_focus.call_deferred()


# --- Building ---------------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = MenuStyle.theme()
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.07, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	_main = PanelContainer.new()
	_main.name = "Main"
	center.add_child(_main)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 12)
	_main.add_child(v)
	var title := MenuStyle.label("PAUSED", 34, MenuStyle.ACCENT_SOFT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var line := ColorRect.new()
	line.color = Color(MenuStyle.ACCENT, 0.7)
	line.custom_minimum_size = Vector2(0, 2)
	v.add_child(line)
	v.add_child(Control.new())  # a little air under the line
	_resume_button = _menu_button(v, "Resume", close)
	_menu_button(v, "Settings", open_settings)
	_camp_button = _menu_button(v, "Return to Base Camp", _ask_leave)
	_tutorial_button = _menu_button(v, "Replay Tutorial", _ask_tutorial)
	_menu_button(v, "Quit Game", _ask_quit)
	var hint := MenuStyle.label("Esc to resume", 14, MenuStyle.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)

	_settings = SettingsScreen.new()
	_settings.name = "Settings"
	_settings.back_requested.connect(func() -> void: _show(_main))
	center.add_child(_settings)

	_confirm = PanelContainer.new()
	_confirm.name = "Confirm"
	center.add_child(_confirm)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override(&"separation", 18)
	_confirm.add_child(cv)
	_confirm_text = MenuStyle.label("", 20)
	_confirm_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(_confirm_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 12)
	cv.add_child(row)
	_confirm_yes = MenuStyle.button("Yes", 180)
	for c: StringName in [&"font_color", &"font_focus_color"]:
		_confirm_yes.add_theme_color_override(c, MenuStyle.DANGER)
	_confirm_yes.pressed.connect(func() -> void: _on_confirm.call())
	row.add_child(_confirm_yes)
	var no := MenuStyle.button("Cancel", 180)
	no.pressed.connect(func() -> void: _show(_main))
	row.add_child(no)


func _menu_button(parent: Control, text: String, action: Callable) -> Button:
	var b := MenuStyle.button(text, 300)
	b.name = text.replace(" ", "")
	b.pressed.connect(action)
	parent.add_child(b)
	return b
