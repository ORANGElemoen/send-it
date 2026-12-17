class_name DebugPanel
extends CanvasLayer
## F1 / ` / Tab: the tuning panel. Builds a control for every number in Tuning,
## so new tuning values show up here automatically.
##
## Sections fold open and shut, the search box finds any setting by name,
## group or its doc comment, and the mouse wheel only scrolls the list (it never
## changes a slider). "Save" writes values back to tuning.tres (editor only).

const TUNING_PATH := "res://tuning/tuning.tres"
const TUNING_SCRIPT := "res://tuning/tuning.gd"

const C_BG := Color(0.075, 0.07, 0.09, 0.95)
const C_CARD := Color(0.13, 0.12, 0.15)
const C_ACCENT := Color("ff8a3d")
const C_GOLD := Color("f2c14e")
const C_TEXT := Color("e8e2d6")
const C_DIM := Color("8f8a9a")
const C_CHANGED := Color("ffb86b")

## Quick switches pinned at the top: [property, label].
const QUICK: Array = [
	["god_mode", "God mode"],
	["infinite_grip", "Infinite grip"],
	["fly_enabled", "Fly (double-tap Space)"],
	["noclip", "Noclip while flying"],
]

## Which sections are open. Static so it survives scene reloads.
static var _open: Dictionary = {}

var climber: Climber

var _panel: PanelContainer
var _rows: VBoxContainer
var _readout: Label
var _status: Label
var _search: LineEdit
var _save_button: Button
var _sections: Array[Dictionary] = []  # {name, header, body, rows: Array[Dictionary]}
var _quick_refreshers: Dictionary = {}  # pinned cheat boxes: built once
var _row_refreshers: Dictionary = {}  # section rows: rebuilt with the list
var _baseline: Dictionary = {}  # property name -> value when the panel was set up / reverted
var _docs: Dictionary = {}  # property name -> doc comment


func setup(c: Climber) -> void:
	climber = c
	_docs = _read_docs()
	_snapshot_baseline()
	_build_rows()
	_refresh_quick()


func _refresh_quick() -> void:
	for pname: String in _quick_refreshers.keys():
		for r: Callable in _quick_refreshers[pname]:
			r.call(climber.tuning.get(pname))


func _ready() -> void:
	layer = 10
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_panel.offset_left = -470
	_panel.offset_top = 12
	_panel.offset_bottom = -12
	_panel.offset_right = -12
	var theme := Theme.new()
	theme.default_font_size = 14
	_panel.theme = theme
	_panel.add_theme_stylebox_override("panel", _box(C_BG, 10, Color(C_ACCENT, 0.55), 2))
	add_child(_panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	_panel.add_child(outer)

	var title_row := HBoxContainer.new()
	outer.add_child(title_row)
	var title := Label.new()
	title.text = "TUNING"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", C_ACCENT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	var hint := Label.new()
	hint.text = "F1 or ` closes"
	hint.add_theme_color_override("font_color", C_DIM)
	title_row.add_child(hint)

	_readout = Label.new()
	_readout.add_theme_font_size_override("font_size", 12)
	_readout.add_theme_color_override("font_color", C_DIM)
	outer.add_child(_readout)

	# Cheats you reach for all the time stay on top, whatever is folded.
	var quick := PanelContainer.new()
	quick.add_theme_stylebox_override("panel", _box(C_CARD, 6))
	outer.add_child(quick)
	var quick_box := VBoxContainer.new()
	quick.add_child(quick_box)
	var quick_title := Label.new()
	quick_title.text = "CHEATS"
	quick_title.add_theme_font_size_override("font_size", 12)
	quick_title.add_theme_color_override("font_color", C_GOLD)
	quick_box.add_child(quick_title)
	var grid := GridContainer.new()
	grid.columns = 2
	quick_box.add_child(grid)
	for q: Array in QUICK:
		var cb := _bool_box(String(q[0]), String(q[1]), true)
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(cb)

	var search_row := HBoxContainer.new()
	outer.add_child(search_row)
	_search = LineEdit.new()
	_search.placeholder_text = "Search settings (name, section or what it does)"
	_search.clear_button_enabled = true
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.text_changed.connect(func(_t: String) -> void: _apply_filter())
	search_row.add_child(_search)
	var expand := _small_button("Open all", func() -> void: _set_all_open(true))
	search_row.add_child(expand)
	var collapse := _small_button("Fold all", func() -> void: _set_all_open(false))
	search_row.add_child(collapse)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 4)
	scroll.add_child(_rows)

	var bottom := HBoxContainer.new()
	outer.add_child(bottom)
	_save_button = _small_button("Save to tuning.tres", _save)
	bottom.add_child(_save_button)
	bottom.add_child(_small_button("Revert all", _revert))
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 12)
	_status.add_theme_color_override("font_color", C_DIM)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bottom.add_child(_status)
	visible = false
	visibility_changed.connect(func() -> void:
		if not visible and _search != null:
			_search.release_focus())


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
	var fly := ""
	if climber.player != null and climber.player.flying:
		fly = "   FLYING"
	_readout.text = "climbing %s   grip %.0f (%+.1f/s)   fps %d%s\nhands %s / %s   weight x%.2f" % [
		climber.active, climber.grip, climber.grip_rate(), Engine.get_frames_per_second(), fly,
		hands[0], hands[1], climber.weight_factor()]
	var changed := _changed_count()
	_save_button.text = "Save (%d changed)" % changed if changed > 0 else "Save to tuning.tres"


# --- building -------------------------------------------------------------

func _build_rows() -> void:
	for child in _rows.get_children():
		child.queue_free()
	_sections.clear()
	var t := climber.tuning
	_row_refreshers.clear()
	var current: Dictionary = {}
	for prop in t.get_property_list():
		var usage: int = prop["usage"]
		if usage & PROPERTY_USAGE_GROUP:
			if prop["name"] == "Resource" or String(prop["name"]).is_empty():
				continue
			current = _new_section(String(prop["name"]))
			continue
		if current.is_empty() or not (usage & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var pname: String = prop["name"]
		var control: Control = null
		if (prop["type"] == TYPE_FLOAT or prop["type"] == TYPE_INT) and prop["hint"] == PROPERTY_HINT_RANGE:
			control = _slider_row(t, pname, String(prop["hint_string"]), prop["type"] == TYPE_INT)
		elif prop["type"] == TYPE_BOOL:
			control = _toggle_row(pname)
		if control == null:
			continue
		var doc: String = _docs.get(pname, "")
		if not doc.is_empty():
			control.tooltip_text = doc
		var body: VBoxContainer = current["body"]
		body.add_child(control)
		var rows: Array = current["rows"]
		rows.append({
			"control": control,
			"text": ("%s %s %s %s" % [pname, pname.capitalize(), current["name"], doc]).to_lower(),
		})
	for s in _sections:
		var rows: Array = s["rows"]
		(s["header"] as Button).text = _header_text(s, rows.size())
		_sync_open(s)
	_apply_filter()


func _new_section(section_name: String) -> Dictionary:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	_rows.add_child(box)
	var header := Button.new()
	header.alignment = HORIZONTAL_ALIGNMENT_LEFT
	header.focus_mode = Control.FOCUS_NONE
	header.add_theme_font_size_override("font_size", 15)
	header.add_theme_color_override("font_color", C_GOLD)
	header.add_theme_color_override("font_hover_color", C_ACCENT)
	header.add_theme_stylebox_override("normal", _box(C_CARD, 6))
	header.add_theme_stylebox_override("hover", _box(C_CARD.lightened(0.12), 6))
	header.add_theme_stylebox_override("pressed", _box(C_CARD.lightened(0.06), 6))
	box.add_child(header)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_bottom", 6)
	box.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	margin.add_child(body)
	var s := {"name": section_name, "box": box, "header": header, "body": margin, "rows": [] as Array}
	header.pressed.connect(func() -> void:
		_open[section_name] = not _open.get(section_name, false)
		_sync_open(s))
	_sections.append(s)
	return {"name": section_name, "body": body, "rows": s["rows"]}


func _header_text(s: Dictionary, shown: int) -> String:
	var arrow := "▾" if _is_open(s) else "▸"
	return "%s  %s   (%d)" % [arrow, String(s["name"]).to_upper(), shown]


func _is_open(s: Dictionary) -> bool:
	return _searching() or _open.get(s["name"], false)


func _sync_open(s: Dictionary) -> void:
	(s["body"] as Control).visible = _is_open(s)
	var rows: Array = s["rows"]
	var shown := 0
	for r: Dictionary in rows:
		if (r["control"] as Control).visible:
			shown += 1
	(s["header"] as Button).text = _header_text(s, shown)


func _set_all_open(on: bool) -> void:
	for s in _sections:
		_open[s["name"]] = on
		_sync_open(s)


func _slider_row(t: Tuning, pname: String, hint: String, is_int: bool) -> Control:
	var parts := hint.split(",")
	var lo := float(parts[0])
	var hi := float(parts[1])
	var step := float(parts[2]) if parts.size() > 2 else (1.0 if is_int else 0.01)
	var decimals := 0 if (is_int or step >= 1.0) else clampi(ceili(-log(step) / log(10.0) - 0.0001), 1, 4)
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var top := HBoxContainer.new()
	row.add_child(top)
	var name_label := Label.new()
	name_label.text = pname.capitalize()
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	name_label.mouse_filter = Control.MOUSE_FILTER_PASS
	top.add_child(name_label)
	var reset := _small_button("↺", func() -> void: _apply(pname, _baseline.get(pname, t.get(pname))))
	reset.tooltip_text = "Back to the saved value"
	reset.visible = false
	top.add_child(reset)
	var edit := LineEdit.new()
	edit.custom_minimum_size = Vector2(70, 0)
	edit.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(edit)
	var slider := HSlider.new()
	slider.min_value = lo
	slider.max_value = hi
	slider.step = step
	slider.scrollable = false  # the mouse wheel scrolls the list, never the value
	slider.focus_mode = Control.FOCUS_NONE
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)

	var refresh := func(v: Variant) -> void:
		slider.set_value_no_signal(float(v))
		edit.text = String.num(float(v), decimals)
		var base: Variant = _baseline.get(pname, v)
		var changed := not is_equal_approx(float(v), float(base))
		reset.visible = changed
		name_label.add_theme_color_override("font_color", C_CHANGED if changed else C_TEXT)
	_register(pname, refresh)
	refresh.call(t.get(pname))

	slider.value_changed.connect(func(v: float) -> void: _apply(pname, int(v) if is_int else v))
	edit.text_submitted.connect(func(text: String) -> void:
		if text.is_valid_float():
			var v := clampf(text.to_float(), lo, hi)
			_apply(pname, int(roundf(v)) if is_int else v)
		else:
			refresh.call(t.get(pname))
		edit.release_focus())
	edit.focus_exited.connect(func() -> void: refresh.call(t.get(pname)))
	return row


func _toggle_row(pname: String) -> Control:
	return _bool_box(pname, pname.capitalize())


## A checkbox bound to a bool in Tuning. All boxes for one setting stay in step.
func _bool_box(pname: String, label: String, quick: bool = false) -> CheckBox:
	var t := climber.tuning if climber != null else null
	var cb := CheckBox.new()
	cb.text = label
	cb.focus_mode = Control.FOCUS_NONE
	if t != null:
		cb.button_pressed = t.get(pname)
	var refresh := func(v: Variant) -> void:
		cb.set_pressed_no_signal(bool(v))
		var base: Variant = _baseline.get(pname, v)
		cb.add_theme_color_override("font_color", C_CHANGED if bool(v) != bool(base) else C_TEXT)
	_register(pname, refresh, quick)
	cb.toggled.connect(func(on: bool) -> void: _apply(pname, on))
	return cb


func _small_button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", _box(C_CARD.lightened(0.05), 5))
	b.add_theme_stylebox_override("hover", _box(C_CARD.lightened(0.18), 5))
	b.add_theme_stylebox_override("pressed", _box(C_ACCENT.darkened(0.4), 5))
	b.pressed.connect(on_press)
	return b


func _box(color: Color, radius: int, border: Color = Color.TRANSPARENT, border_w: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(8 if radius >= 6 else 5)
	if border_w > 0:
		sb.border_color = border
		sb.set_border_width_all(border_w)
	return sb


# --- values ---------------------------------------------------------------

func _register(pname: String, refresh: Callable, quick: bool = false) -> void:
	var book := _quick_refreshers if quick else _row_refreshers
	if not book.has(pname):
		book[pname] = []
	(book[pname] as Array).append(refresh)
	if climber != null:
		refresh.call(climber.tuning.get(pname))


## Sets a tuning value and brings every control showing it up to date.
func _apply(pname: String, value: Variant) -> void:
	climber.tuning.set(pname, value)
	var now: Variant = climber.tuning.get(pname)
	for book: Dictionary in [_quick_refreshers, _row_refreshers]:
		for r: Callable in book.get(pname, []):
			r.call(now)


func _snapshot_baseline() -> void:
	_baseline.clear()
	var fresh := ResourceLoader.load(TUNING_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as Tuning
	var source: Tuning = fresh if fresh != null else climber.tuning
	for prop in source.get_property_list():
		if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			_baseline[prop["name"]] = source.get(prop["name"])


func _changed_count() -> int:
	var n := 0
	for pname: String in _baseline.keys():
		var now: Variant = climber.tuning.get(pname)
		var base: Variant = _baseline[pname]
		if typeof(now) == TYPE_FLOAT:
			if not is_equal_approx(float(now), float(base)):
				n += 1
		elif now != base:
			n += 1
	return n


## Doc comments (## lines above each @export) become tooltips and search text.
## Empty in an exported game that strips script source: search still has names.
func _read_docs() -> Dictionary:
	var docs: Dictionary = {}
	var script := load(TUNING_SCRIPT) as GDScript
	if script == null:
		return docs
	var lines: PackedStringArray = script.source_code.split("\n")
	var pending: PackedStringArray = []
	for raw in lines:
		var line := raw.strip_edges()
		if line.begins_with("##"):
			pending.append(line.trim_prefix("##").strip_edges())
			continue
		if line.begins_with("@export") and " var " in line:
			var after := line.get_slice(" var ", 1)
			var pname := after.get_slice(":", 0).get_slice("=", 0).strip_edges()
			if not pending.is_empty():
				docs[pname] = " ".join(pending)
		pending.clear()
	return docs


# --- search ---------------------------------------------------------------

func _searching() -> bool:
	return _search != null and not _search.text.strip_edges().is_empty()


func _apply_filter() -> void:
	var words := _search.text.strip_edges().to_lower().split(" ", false) if _search != null else PackedStringArray()
	var any := false
	for s in _sections:
		var rows: Array = s["rows"]
		var shown := 0
		for r: Dictionary in rows:
			var ok := true
			for w in words:
				if not String(r["text"]).contains(w):
					ok = false
					break
			(r["control"] as Control).visible = ok
			if ok:
				shown += 1
		(s["box"] as Control).visible = words.is_empty() or shown > 0
		any = any or shown > 0
		_sync_open(s)
	if _status != null and _searching() and not any:
		_status.text = "Nothing matches \"%s\"" % _search.text.strip_edges()
	elif _status != null and _status.text.begins_with("Nothing matches"):
		_status.text = ""


# --- save / revert --------------------------------------------------------

func _save() -> void:
	if not OS.has_feature("editor"):
		_status.text = "Saving only works when run from the Godot editor (res:// is read-only in a built game)."
		return
	var err := ResourceSaver.save(climber.tuning, TUNING_PATH)
	if err == OK:
		_status.text = "Saved to %s" % TUNING_PATH
		_snapshot_baseline()
		_build_rows()
		_refresh_quick()
	else:
		_status.text = "Save failed (%d)" % err


func _revert() -> void:
	var fresh := ResourceLoader.load(TUNING_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as Tuning
	if fresh == null:
		return
	for pname: String in _baseline.keys():
		_apply(pname, _baseline[pname])
	_status.text = "Back to the saved values"
