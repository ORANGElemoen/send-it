extends Node
## Autoload "Settings": the player's options (brightness, key and mouse
## bindings, mouse look, on-screen tips), saved to user://settings.cfg.
##
## Controls: every action that Game registers (scripts/game.gd) shows up in the
## Settings > Controls tab by itself. Game's bindings are the defaults; only the
## ones the player changed are saved.
##
## Other scripts read:
##   Settings.look_scale()     multiply mouse motion by this (sensitivity, invert Y)
##   Settings.register_tip(n)  n hides when the player turns tips off
##   Settings.action_label(a)  friendly name of an input action
##   Settings.binding_text(a)  "W / Up" style text for hints

signal changed

const PATH := "user://settings.cfg"
const TIPS_GROUP := &"settings_tips"
## Each action can hold this many key / mouse bindings in the Controls tab.
const SLOTS := 2

## Friendly names for the Controls tab. Actions not listed here still appear,
## with their name tidied up.
const ACTION_NAMES := {
	&"move_forward": "Forward / climb up",
	&"move_back": "Back / climb down",
	&"walk_left": "Left",
	&"walk_right": "Right",
	&"sprint": "Sprint",
	&"walk_slow": "Walk slowly",
	&"jump": "Jump / leap",
	&"crouch": "Crouch / let go",
	&"place_piton": "Hammer in a piton",
	&"interact": "Talk / interact",
	&"inventory": "Inventory",
	&"world_map": "World map",
	&"quest_toggle": "Quest list: minimise / expand",
	&"quest_next": "Quest list: next quest",
	&"quest_abandon": "Quest list: hold to abandon",
	&"quick_chalk": "Quick chalk",
	&"quick_heal": "Quick heal",
	&"attack": "Use item in hand (swing, fire)",
	&"aim": "Aim flare pistol",
	&"headlamp": "Headlamp on / off",
	&"throw_rock": "Throw rock",
	&"axe_swing": "Swing ice axe",
	&"return_to_camp": "Ride back to camp",
	&"restart": "New run",
	&"reload": "Reload",
	&"holster": "Holster (empty hands)",
	&"free_mouse": "Pause menu",
	&"debug_panel": "Tuning panel",
	&"cycle_look": "Change outfit",
	&"cycle_shader_look": "Change graphics look",
	&"hotbar_1": "Hotbar slot 1",
	&"hotbar_2": "Hotbar slot 2",
	&"hotbar_3": "Hotbar slot 3",
	&"hotbar_4": "Hotbar slot 4",
	&"hotbar_5": "Hotbar slot 5",
	&"hotbar_next": "Next hotbar slot",
	&"hotbar_prev": "Previous hotbar slot",
}

const MOUSE_NAMES := {
	MOUSE_BUTTON_LEFT: "Left click",
	MOUSE_BUTTON_RIGHT: "Right click",
	MOUSE_BUTTON_MIDDLE: "Middle click",
	MOUSE_BUTTON_WHEEL_UP: "Wheel up",
	MOUSE_BUTTON_WHEEL_DOWN: "Wheel down",
	MOUSE_BUTTON_XBUTTON1: "Mouse 4",
	MOUSE_BUTTON_XBUTTON2: "Mouse 5",
}

const BRIGHTNESS_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float brightness = 1.0;
void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	// A gamma curve: lifts or deepens the shadows without blowing out the sky.
	COLOR = vec4(pow(max(c, vec3(0.0)), vec3(1.0 / brightness)), 1.0);
}
"""

## Tests point this somewhere else so they never touch the real file.
const SavePaths := preload("res://scripts/save_paths.gd")
var save_path := SavePaths.resolve(PATH)

var brightness := 1.0
var fullscreen := false
var mouse_sensitivity := 1.0
var invert_y := false
var show_tips := true

## action -> Array[InputEvent] as Game registered them.
var _defaults := {}
var _overlay: ColorRect
var _overlay_mat: ShaderMaterial


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_snapshot_defaults()
	_build_overlay()
	load_settings()
	# The HUDs keep their tips in a `_hint` label; pick those up as they appear.
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if node is CanvasLayer and "_hint" in node:
		_register_hint.call_deferred(node)


func _register_hint(hud: Node) -> void:
	if is_instance_valid(hud) and hud.get("_hint") is CanvasItem:
		register_tip(hud.get("_hint"))


# --- Values -----------------------------------------------------------------

func set_brightness(v: float) -> void:
	brightness = clampf(v, 0.5, 1.6)
	_apply_display()
	_changed()


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	_apply_display()
	_changed()


func set_mouse_sensitivity(v: float) -> void:
	mouse_sensitivity = clampf(v, 0.1, 3.0)
	_changed()


func set_invert_y(on: bool) -> void:
	invert_y = on
	_changed()


func set_show_tips(on: bool) -> void:
	show_tips = on
	_apply_tips()
	_changed()


## Multiply mouse motion by this before turning the camera.
func look_scale() -> Vector2:
	return Vector2(mouse_sensitivity, mouse_sensitivity * (-1.0 if invert_y else 1.0))


## Hint labels call this once; they hide whenever tips are off.
func register_tip(node: CanvasItem) -> void:
	node.add_to_group(TIPS_GROUP)
	node.self_modulate.a = 1.0 if show_tips else 0.0


# --- Controls ---------------------------------------------------------------

## Game's actions in registration order (Godot's own ui_* actions left out).
func actions() -> Array[StringName]:
	var out: Array[StringName] = []
	for a: StringName in InputMap.get_actions():
		if not String(a).begins_with("ui_"):
			out.append(a)
	return out


func action_label(action: StringName) -> String:
	return ACTION_NAMES.get(action, String(action).capitalize())


## The key and mouse bindings of an action, in order.
func bindings(action: StringName) -> Array[InputEvent]:
	var out: Array[InputEvent] = []
	if not InputMap.has_action(action):
		return out
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey or ev is InputEventMouseButton:
			out.append(ev)
	return out


## "W / Up": every binding of an action, for hints.
func binding_text(action: StringName) -> String:
	var names := PackedStringArray()
	for ev in bindings(action):
		names.append(event_text(ev))
	return " / ".join(names) if not names.is_empty() else "unbound"


static func event_text(ev: InputEvent) -> String:
	if ev is InputEventKey:
		var k := ev as InputEventKey
		var code := k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		return OS.get_keycode_string(code)
	if ev is InputEventMouseButton:
		var b := (ev as InputEventMouseButton).button_index
		return MOUSE_NAMES.get(b, "Mouse %d" % b)
	return "?"


## True for events that can be bound: a key (not a bare modifier release) or a mouse button.
static func bindable(ev: InputEvent) -> bool:
	if ev is InputEventKey:
		return (ev as InputEventKey).pressed and not (ev as InputEventKey).echo
	if ev is InputEventMouseButton:
		return (ev as InputEventMouseButton).pressed
	return false


## Puts `ev` in `slot` of `action`. If another action used the same input it
## is taken off that action; returns that action's name ("" if none).
func bind(action: StringName, slot: int, ev: InputEvent) -> StringName:
	var clean := _clean_event(ev)
	var taken_from: StringName = &""
	for other in actions():
		if other == action:
			continue
		for old in bindings(other):
			if _same(old, clean):
				InputMap.action_erase_event(other, old)
				taken_from = other
	var list := bindings(action)
	for old in list:
		if _same(old, clean):
			list.erase(old)
			break
	if slot < list.size():
		list[slot] = clean
	else:
		list.append(clean)
	_set_bindings(action, list)
	save_settings()
	changed.emit()
	return taken_from


func unbind(action: StringName, slot: int) -> void:
	var list := bindings(action)
	if slot < list.size():
		list.remove_at(slot)
		_set_bindings(action, list)
		_changed()


func reset_controls() -> void:
	for a: StringName in _defaults:
		_set_bindings(a, _defaults[a])
	_changed()


## Brightness, mouse and tips back to how they started (controls stay).
func reset_options() -> void:
	brightness = 1.0
	fullscreen = false
	mouse_sensitivity = 1.0
	invert_y = false
	show_tips = true
	_apply_display()
	_apply_tips()
	_changed()


# --- Save / load ------------------------------------------------------------

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("display", "brightness", brightness)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("mouse", "sensitivity", mouse_sensitivity)
	cfg.set_value("mouse", "invert_y", invert_y)
	cfg.set_value("gameplay", "show_tips", show_tips)
	for a: StringName in _defaults:
		var now := bindings(a)
		if not _same_list(now, _defaults[a]):
			var list: Array = []
			for ev in now:
				list.append(_to_dict(ev))
			cfg.set_value("controls", String(a), list)
	cfg.save(save_path)


func load_settings() -> void:
	reset_controls_silently()
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		brightness = 1.0
		fullscreen = false
		mouse_sensitivity = 1.0
		invert_y = false
		show_tips = true
	else:
		brightness = clampf(float(cfg.get_value("display", "brightness", 1.0)), 0.5, 1.6)
		fullscreen = bool(cfg.get_value("display", "fullscreen", false))
		mouse_sensitivity = clampf(float(cfg.get_value("mouse", "sensitivity", 1.0)), 0.1, 3.0)
		invert_y = bool(cfg.get_value("mouse", "invert_y", false))
		show_tips = bool(cfg.get_value("gameplay", "show_tips", true))
		if cfg.has_section("controls"):
			for key in cfg.get_section_keys("controls"):
				var a := StringName(key)
				if not InputMap.has_action(a):
					continue  # an action that no longer exists
				var list: Array[InputEvent] = []
				for d in cfg.get_value("controls", key, []):
					var ev := _from_dict(d)
					if ev != null:
						list.append(ev)
				_set_bindings(a, list)
	_apply_display()
	_apply_tips()
	changed.emit()


func reset_controls_silently() -> void:
	for a: StringName in _defaults:
		_set_bindings(a, _defaults[a])


# --- Internals --------------------------------------------------------------

func _changed() -> void:
	save_settings()
	changed.emit()


func _snapshot_defaults() -> void:
	for a in actions():
		var list: Array[InputEvent] = []
		for ev in bindings(a):
			list.append(ev.duplicate())
		_defaults[a] = list


func _set_bindings(action: StringName, list: Array) -> void:
	# Keep any joypad or other events; replace keys and mouse buttons.
	for ev in bindings(action):
		InputMap.action_erase_event(action, ev)
	for ev: InputEvent in list:
		InputMap.action_add_event(action, ev.duplicate())


func _clean_event(ev: InputEvent) -> InputEvent:
	if ev is InputEventKey:
		var k := InputEventKey.new()
		var src := ev as InputEventKey
		k.physical_keycode = src.physical_keycode if src.physical_keycode != KEY_NONE else src.keycode
		return k
	var m := InputEventMouseButton.new()
	m.button_index = (ev as InputEventMouseButton).button_index
	return m


func _same(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		var ka := a as InputEventKey
		var kb := b as InputEventKey
		var ca := ka.physical_keycode if ka.physical_keycode != KEY_NONE else ka.keycode
		var cb := kb.physical_keycode if kb.physical_keycode != KEY_NONE else kb.keycode
		return ca == cb
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return (a as InputEventMouseButton).button_index == (b as InputEventMouseButton).button_index
	return false


func _same_list(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if not _same(a[i], b[i]):
			return false
	return true


func _to_dict(ev: InputEvent) -> Dictionary:
	if ev is InputEventKey:
		var k := ev as InputEventKey
		return {"key": k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode}
	return {"mouse": (ev as InputEventMouseButton).button_index}


func _from_dict(d: Variant) -> InputEvent:
	if not d is Dictionary:
		return null
	if d.has("key"):
		var k := InputEventKey.new()
		k.physical_keycode = int(d["key"]) as Key
		return k
	if d.has("mouse"):
		var m := InputEventMouseButton.new()
		m.button_index = int(d["mouse"]) as MouseButton
		return m
	return null


## Brightness is a full-screen shader over the game and HUD (layer 120). The
## pause menu sits just under it so you can see the change while you drag.
func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	_overlay = ColorRect.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = BRIGHTNESS_SHADER
	_overlay_mat = ShaderMaterial.new()
	_overlay_mat.shader = sh
	_overlay.material = _overlay_mat
	_overlay.visible = false
	layer.add_child(_overlay)


func _apply_display() -> void:
	_overlay_mat.set_shader_parameter(&"brightness", brightness)
	_overlay.visible = absf(brightness - 1.0) > 0.01
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.window_get_mode()
	var is_full := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if fullscreen != is_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


func _apply_tips() -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group(TIPS_GROUP):
		(n as CanvasItem).self_modulate.a = 1.0 if show_tips else 0.0
