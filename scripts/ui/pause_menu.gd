extends CanvasLayer
## Autoload "PauseMenu": Esc (the "free_mouse" action) pauses the game and frees
## the mouse. Resume, Settings, back to Base Camp (from the canyon) and Quit.
##
## Esc reaches this last: inventory, dialogue and other open panels close
## themselves first, so one press closes them and the next one pauses.

const BASE_CAMP_SCENE := "res://scenes/base_camp.tscn"
const TUTORIAL_SCENE := "res://scenes/getting_started.tscn"
const MENU_SCENE := "res://scenes/main_menu.tscn"

var is_open := false

var _root: Control
var _main: PanelContainer
var _settings: SettingsScreen
var _confirm: PanelContainer
var _save_panel: PanelContainer
var _save_name: LineEdit
var _save_new: Button
var _save_note: Label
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
	# No pause menu over the loading screen (it would stay open over the new scene).
	var loading := get_node_or_null(^"/root/Loading")
	if loading != null and bool(loading.get("active")):
		return
	get_viewport().set_input_as_handled()
	if not is_open:
		open()
	elif _settings.visible:
		_show(_main)
	elif _confirm.visible or _save_panel.visible:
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
	LoadingScreen.go_to(get_tree(), BASE_CAMP_SCENE)


## Getting Started is offered from Base Camp only, never mid-expedition.
func _in_base_camp() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path == BASE_CAMP_SCENE


func _ask_tutorial() -> void:
	_ask("Replay the Getting Started tutorial?\nThe van at the end brings you back to Base Camp.", "Replay", replay_tutorial)


func replay_tutorial() -> void:
	close()
	LoadingScreen.go_to(get_tree(), TUTORIAL_SCENE)


## Save Run: name it (the date and time are stamped on it) and save over the
## current slot, or into a new one.
func open_save() -> void:
	var meta: Dictionary = _saves().current_meta()
	_save_name.text = str(meta.get("name", _saves().default_name()))
	_save_new.visible = not meta.is_empty()
	_save_note.text = "Saves under today's date and time."
	_show(_save_panel)
	_save_name.grab_focus.call_deferred()
	_save_name.select_all.call_deferred()


func do_save(as_new: bool) -> void:
	_saves().save_run(_save_name.text, as_new)
	var meta: Dictionary = _saves().current_meta()
	_save_note.text = "Saved \"%s\" at %s" % [meta.get("name", ""), meta.get("saved_text", "")]
	_save_new.visible = true


func _saves() -> Node:
	return get_node(^"/root/Saves")


func _ask_menu() -> void:
	var text := "Back to the main menu?\nYour run is saved first."
	if Inventory.in_expedition:
		text += "\nYou're on an expedition: leaving now loses your pack."
	_ask(text, "Main menu", to_main_menu)


func to_main_menu() -> void:
	if Inventory.in_expedition:
		Quests.clear_run()
		Inventory.lose_pack()
	_saves().autosave()
	close()
	LoadingScreen.go_to(get_tree(), MENU_SCENE)


func _ask_quit() -> void:
	var text := "Quit VERTEX?"
	if Inventory.in_expedition:
		text += "\nYou're on an expedition: quitting now loses your pack."
	_ask(text, "Quit", _quit)


## The economy already treats a quit mid-expedition as not making it out.
func _quit() -> void:
	_saves().quit_game()  # autosaves, then closes


func _ask(text: String, yes: String, action: Callable) -> void:
	_confirm_text.text = text
	_confirm_yes.text = yes
	_on_confirm = action
	_show(_confirm)
	_confirm_yes.grab_focus.call_deferred()


func _show(panel: Control) -> void:
	for p: Control in [_main, _settings, _confirm, _save_panel]:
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
	_menu_button(v, "Save Run", open_save)
	_menu_button(v, "Settings", open_settings)
	_camp_button = _menu_button(v, "Return to Base Camp", _ask_leave)
	_tutorial_button = _menu_button(v, "Replay Tutorial", _ask_tutorial)
	_menu_button(v, "Main Menu", _ask_menu)
	_menu_button(v, "Quit Game", _ask_quit)
	var hint := MenuStyle.label("Esc to resume", 14, MenuStyle.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)

	_settings = SettingsScreen.new()
	_settings.name = "Settings"
	_settings.back_requested.connect(func() -> void: _show(_main))
	center.add_child(_settings)

	_save_panel = PanelContainer.new()
	_save_panel.name = "SavePanel"
	center.add_child(_save_panel)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override(&"separation", 14)
	_save_panel.add_child(sv)
	var st := MenuStyle.label("SAVE RUN", 30, MenuStyle.ACCENT_SOFT)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sv.add_child(st)
	sv.add_child(MenuStyle.label("Name your run:", 18, MenuStyle.MUTED))
	_save_name = LineEdit.new()
	_save_name.name = "SaveName"
	_save_name.max_length = 32
	_save_name.custom_minimum_size = Vector2(420, 44)
	_save_name.text_submitted.connect(func(_t: String) -> void: do_save(false))
	sv.add_child(_save_name)
	_save_note = MenuStyle.label("", 16, MenuStyle.MUTED)
	sv.add_child(_save_note)
	var srow := HBoxContainer.new()
	srow.alignment = BoxContainer.ALIGNMENT_CENTER
	srow.add_theme_constant_override(&"separation", 12)
	sv.add_child(srow)
	var save_b := MenuStyle.button("Save", 160)
	save_b.name = "Save"
	save_b.pressed.connect(do_save.bind(false))
	srow.add_child(save_b)
	_save_new = MenuStyle.button("Save as new", 180)
	_save_new.name = "SaveNew"
	_save_new.pressed.connect(do_save.bind(true))
	srow.add_child(_save_new)
	var sback := MenuStyle.button("Back", 140)
	sback.pressed.connect(func() -> void: _show(_main))
	srow.add_child(sback)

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
