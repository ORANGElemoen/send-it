class_name InventoryScreen
extends CanvasLayer
## I: the inventory screen. Belt (hotbar), pack and chalk pouch on the left,
## stash on the right. Click an item to see it, then use it or move it.
## The stash can only be reached at Base Camp (between expeditions).
## Drag items between containers; drag one off the window (or press Drop) to put it
## on the ground as an ItemPickup anyone can take.
## Also handles the hotbar keys (1-5, mouse wheel) and quick use (Q chalk, H heal).

const SLOT := 74.0
const TITLES: Array[String] = ["PACK", "CHALK POUCH", "STASH", "BELT  (hotbar, keys 1-5)"]
const HEAD_ICONS: Array[String] = ["ui_backpack", "ui_pouch", "ui_stash", "climbing_axe"]

var is_open := false
## Who drops things: dropped items land at this player's feet. Found by itself if unset.
var player: Node3D
## True while any inventory screen is open, so clicks don't grab the mouse.
static var any_open := false

var _root: PanelContainer
var _catcher: DropCatcher
var _money: Label
var _status: Label
var _feedback: Label
var _feedback_tween: Tween
var _grids: Array[GridContainer] = [null, null, null, null]
var _heads: Array[Label] = [null, null, null, null]
var _detail_icon: TextureRect
var _detail_name: Label
var _detail_text: Label
var _buttons: HBoxContainer
var _selected := Vector2i(-1, -1)  # (container, slot)


func _ready() -> void:
	layer = 8
	_build()
	_root.visible = false
	_catcher.visible = false
	any_open = false
	Inventory.changed.connect(_refresh)
	Inventory.item_dropped.connect(_on_item_dropped)
	Inventory.use_feedback.connect(_on_use_feedback)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"inventory"):
		toggle()
		get_viewport().set_input_as_handled()
		return
	if is_open and event.is_action_pressed(&"free_mouse"):
		toggle()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"quick_chalk"):
		Inventory.use_item(&"chalk")
	elif event.is_action_pressed(&"quick_heal"):
		var on_body := 0
		for c: int in [Inventory.BELT, Inventory.POUCH, Inventory.PACK]:
			on_body += Inventory.count_in(c, &"bandage")
		Inventory.use_item(&"bandage" if on_body > 0 else &"first_aid")
	elif not is_open and event.is_action_pressed(&"hotbar_next"):
		Inventory.cycle_slot(1)
	elif not is_open and event.is_action_pressed(&"hotbar_prev"):
		Inventory.cycle_slot(-1)
	else:
		for i in Inventory.BELT_SLOTS:
			if event.is_action_pressed(StringName("hotbar_%d" % (i + 1))):
				Inventory.select_slot(i)
				get_viewport().set_input_as_handled()
				return


## Says what using an item did, or why it did nothing: in this window when it's open,
## and on the scene's HUD (any sibling with a flash() method) either way.
func _on_use_feedback(text: String, ok: bool) -> void:
	var col := Color("7fe0b0") if ok else Color("ffb35c")
	if is_open:
		_feedback.text = text
		_feedback.add_theme_color_override("font_color", col)
		_feedback.modulate.a = 1.0
		if _feedback_tween:
			_feedback_tween.kill()
		_feedback_tween = create_tween()
		_feedback_tween.tween_interval(1.6)
		_feedback_tween.tween_property(_feedback, "modulate:a", 0.0, 0.6)
		return
	var parent := get_parent()
	if parent == null:
		return
	for sib in parent.get_children():
		if sib != self and sib.has_method(&"flash"):
			sib.call(&"flash", text, col)
			return


func toggle() -> void:
	is_open = not is_open
	any_open = is_open
	_root.visible = is_open
	_catcher.visible = is_open
	_selected = Vector2i(-1, -1)
	_refresh()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_open else Input.MOUSE_MODE_CAPTURED


# --- Layout ------------------------------------------------------------------------

func _build() -> void:
	# Behind the window: dropping an item out here puts it on the ground.
	_catcher = DropCatcher.new()
	_catcher.screen = self
	_catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_catcher)
	_root = PanelContainer.new()
	var st := UiStyle.panel(Color(0.085, 0.075, 0.13, 0.97), 20, Color(1, 0.95, 0.88, 0.16))
	st.set_content_margin_all(22)
	st.shadow_color = Color(0, 0, 0, 0.4)
	st.shadow_size = 24
	_root.add_theme_stylebox_override("panel", st)
	_root.custom_minimum_size = Vector2(1040, 0)
	_root.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_root)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 14)
	_root.add_child(outer)

	# Header: title, where you are, money.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	outer.add_child(head)
	head.add_child(_label("INVENTORY", 24, UiStyle.CREAM))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	_status = _label("", 14, UiStyle.MUTED)
	head.add_child(_status)
	_feedback = _label("", 15, UiStyle.MUTED)
	_feedback.modulate.a = 0.0
	head.add_child(_feedback)
	head.move_child(_feedback, _status.get_index())
	head.add_child(_icon("bolts", 26))
	_money = _label("", 20, UiStyle.STAMINA)
	head.add_child(_money)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 26)
	outer.add_child(cols)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	cols.add_child(left)
	_section(left, Inventory.BELT, 5)
	_section(left, Inventory.PACK, 6)
	_section(left, Inventory.POUCH, 2)

	var sep := ColorRect.new()
	sep.color = UiStyle.LINE
	sep.custom_minimum_size = Vector2(1, 0)
	cols.add_child(sep)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	_section(right, Inventory.STASH, 5, true)

	# Detail bar.
	var detail := PanelContainer.new()
	detail.add_theme_stylebox_override("panel", UiStyle.panel(Color(1, 1, 1, 0.04), 14))
	outer.add_child(detail)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	detail.add_child(row)
	_detail_icon = _icon("unknown", 64)
	row.add_child(_detail_icon)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 2)
	row.add_child(text)
	_detail_name = _label("", 18, UiStyle.CREAM)
	text.add_child(_detail_name)
	_detail_text = _label("", 13, UiStyle.MUTED)
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_text.custom_minimum_size = Vector2(420, 0)
	text.add_child(_detail_text)
	_buttons = HBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 8)
	_buttons.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(_buttons)


func _section(parent: Control, c: int, columns: int, scroll := false) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	parent.add_child(head)
	head.add_child(_icon(HEAD_ICONS[c], 26))
	_heads[c] = _label("", 13, UiStyle.MUTED)
	head.add_child(_heads[c])
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_grids[c] = grid
	if scroll:
		var sc := ScrollContainer.new()
		sc.custom_minimum_size = Vector2((SLOT + 6) * columns + 14, (SLOT + 6) * 4.6)
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.add_child(grid)
		parent.add_child(sc)
	else:
		parent.add_child(grid)


# --- Refresh -----------------------------------------------------------------------

func _refresh() -> void:
	if not is_open:
		return
	var away := not Inventory.stash_reachable()
	_money.text = str(Wallet.get_money())
	if Inventory.in_expedition:
		_status.text = "On expedition: your stash is back in your tent"
	elif away:
		_status.text = "Stash is in your tent's chest"
	else:
		_status.text = "At your tent: pack for the next run"
	for c in 4:
		_heads[c].text = TITLES[c] + "   " + _head_info(c)
		for child in _grids[c].get_children():
			child.queue_free()
		var list := Inventory.slots(c)
		for i in Inventory.capacity(c):
			var s: Dictionary = list[i] if i < list.size() else {}
			_grids[c].add_child(_slot(c, i, s, away and c == Inventory.STASH))
	_refresh_detail()


func _head_info(c: int) -> String:
	match c:
		Inventory.PACK:
			return "%d/%d   %.1f kg on you   grip drain +%d%%" % [Inventory.used_slots(c), Inventory.capacity(c),
				Inventory.carried_weight(), roundi(Inventory.carried_weight() * Inventory.tuning.weight_drain_per_kg * 100.0)]
		Inventory.POUCH:
			return "never lost"
		Inventory.BELT:
			return ""
		_:
			return "%d/%d   worth %s" % [Inventory.used_slots(c), Inventory.capacity(c), Wallet.format(Inventory.value(c))]


func _slot(c: int, i: int, s: Dictionary, locked: bool) -> Control:
	var style := {"picked": _selected == Vector2i(c, i), "dim": locked}
	if c == Inventory.BELT:
		style["key"] = i + 1
		if i == Inventory.selected:
			style["ring"] = UiStyle.STAMINA
	var b := SlotButton.make(c, i, s, style)
	b.can_drop = func(data: Dictionary) -> bool: return _can_take(data, c)
	b.on_drop = _on_slot_drop
	if s.is_empty():
		return b
	b.pressed.connect(_pick.bind(c, i))
	return b


## Can the item being dragged go into container c?
func _can_take(data: Dictionary, c: int) -> bool:
	var from := int(data.get("area", -1))
	if from < 0 or from > Inventory.BELT:
		return false
	if from == c:
		return c == Inventory.BELT  # reordering the belt
	if not Inventory.stash_reachable() and (from == Inventory.STASH or c == Inventory.STASH):
		return false
	return c == Inventory.BELT or Inventory.room_for(c, StringName(data.id)) > 0


func _on_slot_drop(data: Dictionary, onto: SlotButton) -> void:
	_selected = Vector2i(-1, -1)
	Inventory.move_to_slot(int(data.area), int(data.index), onto.area, onto.index)
	_refresh()


## Dropped outside the window, or the Drop button.
func drop_to_ground(c: int, i: int) -> void:
	_selected = Vector2i(-1, -1)
	Inventory.drop_slot(c, i)
	_refresh()


func _on_item_dropped(item_id: StringName, count: int) -> void:
	var who := player
	if not is_instance_valid(who):
		who = _find_player()
	if who == null or count <= 0:
		return
	var fwd := -who.global_basis.z
	ItemPickup.spawn(who.get_parent(), item_id, count, who.global_position + Vector3(fwd.x, 0, fwd.z).normalized() * 0.9, who)


func _find_player() -> Node3D:
	for n in get_tree().root.find_children("*", "Player", true, false):
		if not bool(n.get("is_bot")):
			return n as Node3D
	return null


func _pick(c: int, i: int) -> void:
	_selected = Vector2i(c, i)
	_refresh()


func _refresh_detail() -> void:
	for child in _buttons.get_children():
		child.queue_free()
	var c := _selected.x
	var list: Array = Inventory.slots(c) if c >= 0 else []
	if c < 0 or _selected.y >= list.size() or (list[_selected.y] as Dictionary).is_empty():
		_detail_icon.texture = UiStyle.icon("ui_backpack")
		_detail_name.text = "Click an item"
		_detail_text.text = "Drag items between your belt, pack, pouch and stash. Drag one out of this window to drop it. " \
			+ "Going down loses your pack and belt; the chalk pouch is always safe."
		return
	var s: Dictionary = list[_selected.y]
	var info := ItemDB.info(s.id)
	_detail_icon.texture = UiStyle.item_icon(s.id)
	_detail_name.text = "%s%s" % [ItemDB.display_name(s.id), "   x%d" % int(s.count) if int(s.count) > 1 else ""]
	_detail_text.text = "%s  ·  %.1f kg  ·  worth %s\n%s" % [ItemDB.kind_name(ItemDB.kind(s.id)),
		ItemDB.weight(s.id), Wallet.format(ItemDB.value(s.id)), info.get("desc", "")]
	var slot := _selected.y
	if str(info.get("use", "")) != "" and (c != Inventory.STASH or Inventory.stash_reachable()):
		_button("Use", func() -> void: Inventory.use_slot(c, slot))
	for to: int in [Inventory.BELT, Inventory.PACK, Inventory.POUCH, Inventory.STASH]:
		if to == c:
			continue
		var ok: bool = Inventory.room_for(to, s.id) > 0 \
			and not (not Inventory.stash_reachable() and (to == Inventory.STASH or c == Inventory.STASH))
		_button("To %s" % Inventory.NAMES[to], _move.bind(c, slot, to), not ok)
	_button("Drop", drop_to_ground.bind(c, slot), not Inventory.stash_reachable() and c == Inventory.STASH)


func _move(from: int, slot: int, to: int) -> void:
	_selected = Vector2i(-1, -1)
	Inventory.move(from, slot, to)
	_refresh()


func _button(text: String, action: Callable, disabled := false) -> void:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = disabled
	b.custom_minimum_size = Vector2(0, 36)
	b.add_theme_font_size_override("font_size", 14)
	var st := UiStyle.panel(Color(1, 1, 1, 0.08), 10)
	st.content_margin_left = 14
	st.content_margin_right = 14
	var hv := st.duplicate() as StyleBoxFlat
	hv.bg_color = Color(UiStyle.ORANGE, 0.35)
	var off := st.duplicate() as StyleBoxFlat
	off.bg_color = Color(1, 1, 1, 0.02)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", hv)
	b.add_theme_stylebox_override("disabled", off)
	b.pressed.connect(action)
	_buttons.add_child(b)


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
	t.size = Vector2(px, px)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


class DropCatcher extends Control:
	## Full-screen layer behind the window: items dragged out here are dropped.
	var screen: InventoryScreen

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		if not (data is Dictionary):
			return false
		var c := int((data as Dictionary).get("area", -1))
		return c >= 0 and c <= Inventory.BELT and not (not Inventory.stash_reachable() and c == Inventory.STASH)

	func _drop_data(_at: Vector2, data: Variant) -> void:
		screen.drop_to_ground(int(data.area), int(data.index))
