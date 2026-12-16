class_name LearningScreen
extends CanvasLayer
## The learning bench in your tent: three tier columns of cards. Click "Learn" to spend
## Bolts on a blueprint (unlocks an item in Juniper's shop) or a skill (works at once).
## Esc or E closes it.

signal closed

const CARD_W := 340.0

var is_open := false

var tuning: Tuning = preload("res://tuning/tuning.tres")
var _learning: Node
var _wallet: Node
var _root: PanelContainer
var _money: Label
var _status: Label
var _columns: Array[VBoxContainer] = []


func _ready() -> void:
	layer = 9
	_learning = get_node(^"/root/Learning")
	_wallet = get_node(^"/root/Wallet")
	_build()
	_root.visible = false
	_learning.changed.connect(_refresh)


func _unhandled_input(event: InputEvent) -> void:
	if is_open and (event.is_action_pressed(&"free_mouse") or event.is_action_pressed(&"interact")):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	is_open = true
	_root.visible = true
	_status.text = "Blueprints unlock gear in Juniper's shop. Skills work straight away."
	_refresh()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	if not is_open:
		return
	is_open = false
	_root.visible = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()


## Learns an entry (the card buttons call this; tests too).
func learn(id: StringName) -> bool:
	var why: String = _learning.call(&"why_not", id)
	if why != "":
		_status.text = why
		return false
	var ok: bool = _learning.call(&"learn", id)
	var info := LearnTree.info(id)
	if ok:
		_status.text = ("Learned %s. Juniper can sell it now." if info["kind"] == "blueprint" \
			else "Learned %s.") % info["name"]
	return ok


# --- Layout ------------------------------------------------------------------------

func _build() -> void:
	_root = PanelContainer.new()
	var st := UiStyle.panel(Color(0.085, 0.075, 0.13, 0.97), 20, Color(1, 0.95, 0.88, 0.16))
	st.set_content_margin_all(22)
	st.shadow_color = Color(0, 0, 0, 0.4)
	st.shadow_size = 24
	_root.add_theme_stylebox_override("panel", st)
	_root.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_root)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 14)
	_root.add_child(outer)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	outer.add_child(head)
	head.add_child(_label("LEARNING BENCH", 24, UiStyle.CREAM))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	head.add_child(_icon("bolts", 26))
	_money = _label("", 20, UiStyle.STAMINA)
	head.add_child(_money)

	# Ten cards a column is more than a screen: the columns scroll together.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(CARD_W * 3 + 36 + 14, 540)
	outer.add_child(scroll)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	scroll.add_child(cols)
	var tier_names := ["TIER 1   known", "TIER 2   %d Bolts each", "TIER 3   %d Bolts each"]
	for t in 3:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		col.custom_minimum_size = Vector2(CARD_W, 0)
		col.set_meta("title", tier_names[t])
		cols.add_child(col)
		_columns.append(col)

	var foot := HBoxContainer.new()
	outer.add_child(foot)
	_status = _label("", 15, UiStyle.MUTED)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_status)
	foot.add_child(_label("Esc / E  close", 14, UiStyle.MUTED))


func _refresh() -> void:
	if not is_open:
		return
	_money.text = str(_wallet.call(&"get_money"))
	for t in 3:
		var col := _columns[t]
		for c in col.get_children():
			c.queue_free()
		var title := str(col.get_meta("title"))
		if t == 1:
			title = title % tuning.learn_cost_tier_2
		elif t == 2:
			title = title % tuning.learn_cost_tier_3
		col.add_child(_label(title, 15, UiStyle.ORANGE if t > 0 else UiStyle.MUTED))
		if t == 0:
			for item: StringName in LearnTree.STARTER_ITEMS:
				col.add_child(_card(ItemDB.icon_name(item), ItemDB.display_name(item), "BLUEPRINT",
					"In Juniper's shop from the start.", "Known", &""))
			continue
		for id in LearnTree.ids_in_tier(t + 1):
			var info := LearnTree.info(id)
			var why: String = _learning.call(&"why_not", id)
			var state := "Learn   %d" % int(_learning.call(&"cost", id))
			if why == "Learned":
				state = "Learned"
			elif why != "" and why != "Not enough Bolts":
				state = "Locked"
			col.add_child(_card(str(info["icon"]), str(info["name"]), str(info["kind"]).to_upper(),
				_desc(id), state, id if why == "" else &""))


## Card text plus what it needs, for locked tier 3 entries.
func _desc(id: StringName) -> String:
	var info := LearnTree.info(id)
	var text := str(info["desc"])
	var needs: Array = info.get("needs", [])
	if not needs.is_empty() and not bool(_learning.call(&"prerequisites_met", id)):
		if needs.size() == 1:
			text += "\nNeeds: %s" % LearnTree.info(needs[0])["name"]
		else:
			text += "\nNeeds: any tier 2"
	return text


func _card(icon_name: String, title: String, kind: String, desc: String, state: String, learn_id: StringName) -> Control:
	var learned := state == "Learned" or state == "Known"
	var locked := state == "Locked"
	var card := PanelContainer.new()
	var fill := Color(1, 1, 1, 0.05)
	var edge := UiStyle.LINE
	if learned:
		fill = Color(UiStyle.GRIP, 0.12)
		edge = Color(UiStyle.GRIP, 0.6)
	elif learn_id != &"":
		edge = Color(UiStyle.ORANGE, 0.7)
	var st := UiStyle.panel(fill, 12, edge)
	st.set_content_margin_all(8)
	card.add_theme_stylebox_override("panel", st)
	card.custom_minimum_size = Vector2(CARD_W, 0)
	card.modulate.a = 0.55 if locked else 1.0

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var pic := _icon(icon_name, 38)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pic)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	text.add_child(top)
	top.add_child(_label(title, 15, UiStyle.CREAM))
	var tag := _label(kind, 10, UiStyle.TEAL if kind == "SKILL" else UiStyle.STAMINA)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(tag)
	var d := _label(desc, 12, UiStyle.MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(CARD_W - 170, 0)
	text.add_child(d)

	var b := Button.new()
	b.text = state
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = learn_id == &""
	b.custom_minimum_size = Vector2(88, 30)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 13)
	var bs := UiStyle.panel(Color(UiStyle.ORANGE, 0.3), 8)
	bs.set_content_margin_all(4)
	var hv := bs.duplicate() as StyleBoxFlat
	hv.bg_color = Color(UiStyle.ORANGE, 0.55)
	var off := bs.duplicate() as StyleBoxFlat
	off.bg_color = Color(1, 1, 1, 0.04)
	b.add_theme_stylebox_override("normal", bs)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", hv)
	b.add_theme_stylebox_override("disabled", off)
	b.add_theme_color_override("font_disabled_color", UiStyle.GRIP if learned else UiStyle.MUTED)
	if learn_id != &"":
		b.pressed.connect(learn.bind(learn_id))
	row.add_child(b)
	return card


func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _icon(icon_name: String, px: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = UiStyle.icon(icon_name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
