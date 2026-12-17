class_name InventoryScreen
extends CanvasLayer
## I: the inventory screen. Belt (hotbar), pack and chalk pouch on the left,
## stash on the right. Click an item to see it, then use it or move it.
## The stash can only be reached at Base Camp (between expeditions).
## Drag items between containers; drag one off the window (or press Drop) to put it
## on the ground as an ItemPickup anyone can take.
## Also handles the hotbar keys (1-5, mouse wheel) and quick use (Q chalk, H heal).

const SLOT := 74.0
## Slot "container id" for the open backpack/chest panel (not an Inventory container).
const EXT := 9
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
var _hold: UseHold
var _menu: Control  # the left-click item menu (and its click catcher), or null
var _feet_icon: TextureRect
var _feet_name: Label
var _feet_text: Label
var _feet_button: Button
var _loading := false  # a right-click move is "loading"
# An open backpack/chest: its stacks ({id, count}) are shown instead of the stash.
var _ext: Array = []
var _ext_open := false
var _ext_title := ""
var _ext_changed := Callable()  # called after stacks leave it
var _ext_take_all := Callable()
var _stash_box: VBoxContainer
var _ext_box: VBoxContainer
var _ext_head: Label
var _ext_grid: GridContainer


func _ready() -> void:
	layer = 8
	_build()
	_hold = UseHold.new()
	add_child(_hold)
	_root.visible = false
	_catcher.visible = false
	any_open = false
	Autoloads.inventory().changed.connect(_refresh)
	Autoloads.inventory().changed.connect(_close_menu)  # the menu holds slot numbers: don't let them go stale
	Autoloads.inventory().item_dropped.connect(_on_item_dropped)
	Autoloads.inventory().use_feedback.connect(_on_use_feedback)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"inventory"):
		toggle()
		get_viewport().set_input_as_handled()
		return
	if is_open and _ext_open and event.is_action_pressed(&"interact"):
		# Hold E in the backpack panel to take everything.
		if not _hold.active:
			_hold.begin_custom("Taking everything", 1.0, &"interact", _take_all_ext, 0.2)
		get_viewport().set_input_as_handled()
		return
	if is_open and event.is_action_pressed(&"free_mouse"):
		toggle()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"quick_chalk"):
		_hold_item(&"chalk", &"quick_chalk")
	elif event.is_action_pressed(&"quick_heal"):
		var on_body := 0
		for c: int in [InvIds.BELT, InvIds.POUCH, InvIds.PACK]:
			on_body += Autoloads.inventory().count_in(c, &"bandage")
		_hold_item(&"bandage" if on_body > 0 else &"first_aid", &"quick_heal")
	elif not is_open and event.is_action_pressed(&"hotbar_next"):
		_hold.cancel()
		Autoloads.inventory().cycle_slot(1)
	elif not is_open and event.is_action_pressed(&"hotbar_prev"):
		_hold.cancel()
		Autoloads.inventory().cycle_slot(-1)
	else:
		for i in InvIds.BELT_SLOTS:
			var act := StringName("hotbar_%d" % (i + 1))
			if event.is_action_pressed(act):
				_hold.cancel()
				var s: Dictionary = Autoloads.inventory().slots(InvIds.BELT)[i]
				if not s.is_empty() and ItemDB.kind(s.id) == ItemDB.Kind.CONSUMABLE \
						and str(ItemDB.info(s.id).get("use", "")) != "":
					# Consumables: holding the key uses it (begin says why if it can't).
					_hold.begin(InvIds.BELT, i, act)
				else:
					Autoloads.inventory().select_slot(i)
				get_viewport().set_input_as_handled()
				return
	if _hold.active and event.is_action_released(_hold.action):
		_hold.cancel()


## Starts the hold bar for the first carried item of this id.
func _hold_item(item_id: StringName, act: StringName) -> void:
	var at = Autoloads.inventory().find_on_body(item_id)
	if at.x < 0:
		Autoloads.inventory().use_feedback.emit("No %s on you" % ItemDB.display_name(item_id).to_lower(), false)
		return
	_hold.cancel()
	_hold.begin(at.x, at.y, act)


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
	_close_menu()
	_hold.cancel()
	is_open = not is_open
	if not is_open:
		_ext_open = false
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
	_section(left, InvIds.BELT, 5)
	_section(left, InvIds.PACK, 6)
	_section(left, InvIds.POUCH, 2)
	_build_feet(left)

	var sep := ColorRect.new()
	sep.color = UiStyle.LINE
	sep.custom_minimum_size = Vector2(1, 0)
	cols.add_child(sep)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	_stash_box = VBoxContainer.new()
	_stash_box.add_theme_constant_override("separation", 8)
	right.add_child(_stash_box)
	_section(_stash_box, InvIds.STASH, 5, true)
	_ext_box = VBoxContainer.new()
	_ext_box.add_theme_constant_override("separation", 8)
	_ext_box.visible = false
	right.add_child(_ext_box)
	var ehead := HBoxContainer.new()
	ehead.add_theme_constant_override("separation", 8)
	_ext_box.add_child(ehead)
	ehead.add_child(_icon("ui_backpack", 26))
	_ext_head = _label("", 13, UiStyle.MUTED)
	_ext_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ehead.add_child(_ext_head)
	var take_all := Button.new()
	take_all.text = "Take all  (hold E)"
	take_all.focus_mode = Control.FOCUS_NONE
	take_all.pressed.connect(_take_all_ext)
	ehead.add_child(take_all)
	_ext_grid = GridContainer.new()
	_ext_grid.columns = 5
	_ext_grid.add_theme_constant_override("h_separation", 6)
	_ext_grid.add_theme_constant_override("v_separation", 6)
	var esc := ScrollContainer.new()
	esc.custom_minimum_size = Vector2((SLOT + 6) * 5 + 14, (SLOT + 6) * 4.6)
	esc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	esc.add_child(_ext_grid)
	_ext_box.add_child(esc)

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


## The worn shoes: one row under the pouch.
func _build_feet(parent: Control) -> void:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", UiStyle.panel(Color(1, 1, 1, 0.05), 10))
	parent.add_child(row)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	row.add_child(h)
	_feet_icon = _icon("ui_backpack", 44)
	h.add_child(_feet_icon)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	_feet_name = _label("", 15, UiStyle.CREAM)
	v.add_child(_feet_name)
	_feet_text = _label("", 12, UiStyle.MUTED)
	_feet_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feet_text.custom_minimum_size = Vector2(230, 0)
	v.add_child(_feet_text)
	_feet_button = Button.new()
	_feet_button.text = "Take off"
	_feet_button.focus_mode = Control.FOCUS_NONE
	_feet_button.pressed.connect(_take_off)
	h.add_child(_feet_button)


func _refresh_feet() -> void:
	if _feet_name == null:
		return
	var id = Autoloads.inventory().shoes
	_feet_icon.texture = UiStyle.item_icon(id) if id != &"" else UiStyle.icon("ui_backpack")
	_feet_icon.modulate.a = 1.0 if id != &"" else 0.25
	_feet_name.text = "FEET   %s" % (ItemDB.display_name(id) if id != &"" else "bare")
	_feet_text.text = shoe_summary(id) if id != &"" else "Right-click a pair of shoes to wear them. You keep them if you go down."
	_feet_button.visible = id != &""


## "+1 grip ring, 14% faster" for a pair of shoes.
static func shoe_summary(id: StringName) -> String:
	var st := ItemDB.shoe(id)
	var parts: Array[String] = []
	if st.has("grip"):
		parts.append("+%s grip ring%s" % [String.num(float(st.grip), 1).trim_suffix(".0"), "" if float(st.grip) == 1.0 else "s"])
	if st.has("speed"):
		parts.append("%d%% faster" % roundi(float(st.speed) * 100.0))
	if st.has("stamina"):
		parts.append("%d%% more stamina" % roundi(float(st.stamina) * 100.0))
	if st.has("carry"):
		parts.append("%d%% more carrying" % roundi(float(st.carry) * 100.0))
	return ", ".join(parts)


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
	var away = not Autoloads.inventory().stash_reachable()
	_money.text = str(Autoloads.wallet().get_money())
	if Autoloads.inventory().in_expedition:
		_status.text = "On expedition: your stash is back in your tent"
	elif away:
		_status.text = "Stash is in your tent's chest"
	else:
		_status.text = "At your tent: pack for the next run"
	_stash_box.visible = not _ext_open
	_ext_box.visible = _ext_open
	if _ext_open:
		_ext_head.text = "%s   %d stack%s" % [_ext_title, _ext.size(), "" if _ext.size() == 1 else "s"]
		for child in _ext_grid.get_children():
			child.queue_free()
		for i in maxi(_ext.size(), 15):
			var s: Dictionary = _ext[i] if i < _ext.size() else {}
			_ext_grid.add_child(_ext_slot(i, s))
	for c in 4:
		_heads[c].text = TITLES[c] + "   " + _head_info(c)
		for child in _grids[c].get_children():
			child.queue_free()
		var list = Autoloads.inventory().slots(c)
		for i in Autoloads.inventory().capacity(c):
			var s: Dictionary = list[i] if i < list.size() else {}
			_grids[c].add_child(_slot(c, i, s, away and c == InvIds.STASH))
	_refresh_feet()
	_refresh_detail()


func _head_info(c: int) -> String:
	match c:
		InvIds.PACK:
			var felt = Autoloads.vitals().felt_weight()
			return "%d/%d   %.1f kg on you (heavy at %.0f)   grip drain +%d%%" % [Autoloads.inventory().used_slots(c), Autoloads.inventory().capacity(c),
				Autoloads.inventory().carried_weight(), Autoloads.vitals().heavy_limit_kg(),
				roundi(felt * Autoloads.inventory().tuning.weight_drain_per_kg * 100.0)]
		InvIds.POUCH:
			return "never lost"
		InvIds.BELT:
			return ""
		_:
			return "%d/%d   worth %s" % [Autoloads.inventory().used_slots(c), Autoloads.inventory().capacity(c), Autoloads.wallet().format(Autoloads.inventory().value(c))]


func _slot(c: int, i: int, s: Dictionary, locked: bool) -> Control:
	var style := {"picked": _selected == Vector2i(c, i), "dim": locked}
	if c == InvIds.BELT:
		style["key"] = i + 1
		if i == Autoloads.inventory().selected:
			style["ring"] = UiStyle.STAMINA
	var b := SlotButton.make(c, i, s, style)
	b.can_drop = func(data: Dictionary) -> bool: return _can_take(data, c, i)
	b.on_drop = _on_slot_drop
	if s.is_empty():
		return b
	b.pressed.connect(_open_menu.bind(c, i, b))
	b.right_clicked.connect(quick_move_slot.bind(c, i, b))
	return b


## Can the item being dragged go into container c?
func _can_take(data: Dictionary, c: int, to_slot := -1) -> bool:
	var from := int(data.get("area", -1))
	if from == EXT:
		return _ext_open and c != InvIds.STASH and Autoloads.inventory().room_for(c, StringName(data.id)) > 0
	if from < 0 or from > InvIds.BELT:
		return false
	if not Autoloads.inventory().stash_reachable() and (from == InvIds.STASH or c == InvIds.STASH):
		return false
	if from == c:
		return to_slot != int(data.get("index", -1))  # moving or swapping inside one container
	# Into an empty slot, onto the same item or onto a different one (swap): let the
	# inventory decide; it says if it can't.
	return c == InvIds.BELT or to_slot >= 0 or Autoloads.inventory().room_for(c, StringName(data.id)) > 0


func _on_slot_drop(data: Dictionary, onto: SlotButton) -> void:
	_selected = Vector2i(-1, -1)
	if int(data.area) == EXT:
		take_ext(int(data.index), -1, onto.area)
		return
	if not Autoloads.inventory().move_to_slot(int(data.area), int(data.index), onto.area, onto.index):
		_on_use_feedback("Can't put that there", false)
	_refresh()


## Dropped outside the window, or the Drop button.
func drop_to_ground(c: int, i: int) -> void:
	_selected = Vector2i(-1, -1)
	Autoloads.inventory().drop_slot(c, i)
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


# --- Backpack / chest panel -----------------------------------------------------------

## Opens a container's stacks next to your pack and belt (a death-bag backpack, later
## chests). `stacks` is edited in place as things are taken; on_change runs after each
## take so the owner can save and remove itself when empty; take_all is its "everything".
func open_container(title: String, stacks: Array, on_change: Callable, take_all := Callable()) -> void:
	_ext = stacks
	_ext_title = title
	_ext_changed = on_change
	_ext_take_all = take_all
	_ext_open = true
	if not is_open:
		toggle()
	_ext_open = true
	_selected = Vector2i(-1, -1)
	_refresh()


func _ext_slot(i: int, s: Dictionary) -> Control:
	var b := SlotButton.make(EXT, i, s, {})
	if s.is_empty():
		return b
	b.pressed.connect(_open_ext_menu.bind(i, b))
	b.right_clicked.connect(quick_take_ext.bind(i, b))
	return b


## Takes `count` (-1 = the whole stack) of stack i into your carried gear: into container
## `to` if given, otherwise where it belongs (weapons to the belt, the rest to the pack).
## Returns how many were taken.
func take_ext(i: int, count := -1, to := -1) -> int:
	if not _ext_open or i < 0 or i >= _ext.size() or to == InvIds.STASH:
		return 0
	var s: Dictionary = _ext[i]
	var n := int(s.count) if count < 0 else mini(count, int(s.count))
	var got = Autoloads.inventory().receive(s.id, n) if to < 0 else Autoloads.inventory().add_to(to, s.id, n)
	if got <= 0:
		_on_use_feedback("No room for %s" % ItemDB.display_name(s.id).to_lower(), false)
		return 0
	s.count = int(s.count) - got
	if int(s.count) <= 0:
		_ext.remove_at(i)
	if _ext_changed.is_valid():
		_ext_changed.call()
	if _ext.is_empty():
		_ext_open = false
		if is_open:
			toggle()
		return got
	_refresh()
	return got


## Right-click on a backpack item: short load bar, then it moves to your pack or belt.
func quick_take_ext(i: int, tile: SlotButton = null) -> void:
	if _loading or not _ext_open or i >= _ext.size():
		return
	_close_menu()
	var id: StringName = _ext[i].id
	_loading = true
	var secs = Autoloads.inventory().tuning.quick_move_seconds
	if tile != null and is_instance_valid(tile) and secs > 0.0 and DisplayServer.get_name() != "headless":
		var t := 0.0
		while t < secs and is_instance_valid(tile):
			tile.set_load(t / secs)
			await get_tree().process_frame
			t += get_process_delta_time()
	_loading = false
	if _ext_open and i < _ext.size() and _ext[i].id == id:
		var got := take_ext(i)
		if got > 0:
			_on_use_feedback("Took %s" % ItemDB.display_name(id), true)


func _take_all_ext() -> void:
	if _ext_take_all.is_valid():
		_ext_take_all.call()
	if _ext.is_empty() and is_open:
		_ext_open = false
		toggle()
	else:
		_refresh()


func _open_ext_menu(i: int, tile: Control = null) -> void:
	_close_menu()
	if i >= _ext.size():
		return
	var catcher := Control.new()
	catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	catcher.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_close_menu())
	add_child(catcher)
	_menu = catcher
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel(Color(0.1, 0.085, 0.16, 0.99), 12, Color(1, 0.95, 0.88, 0.25)))
	catcher.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	_fill_ext_menu(box, i, false)
	var at := get_viewport().get_mouse_position()
	if tile != null:
		at = tile.get_global_rect().position + Vector2(tile.size.x + 4, 0)
	panel.position = at
	panel.resized.connect(func() -> void:
		var vp := get_viewport().get_visible_rect().size
		panel.position = Vector2(minf(panel.position.x, vp.x - panel.size.x - 8), minf(panel.position.y, vp.y - panel.size.y - 8)))


func _fill_ext_menu(box: VBoxContainer, i: int, splitting: bool) -> void:
	for ch in box.get_children():
		box.remove_child(ch)
		ch.queue_free()
	var s: Dictionary = _ext[i]
	var count := int(s.count)
	box.add_child(_label("%s%s" % [ItemDB.display_name(s.id), "  x%d" % count if count > 1 else ""], 14, UiStyle.CREAM))
	if not splitting:
		_menu_button(box, "Take", func() -> void:
			_close_menu()
			take_ext(i))
		for to: int in [InvIds.BELT, InvIds.POUCH, InvIds.PACK]:
			var ok = Autoloads.inventory().room_for(to, s.id) > 0
			_menu_button(box, "To %s" % InvIds.NAMES[to], func() -> void:
				_close_menu()
				take_ext(i, -1, to), not ok)
		_menu_button(box, "Take some…", func() -> void: _fill_ext_menu(box, i, true), count < 2)
		return
	var amount := maxi(1, count / 2)
	var num := _label("Take %d of %d" % [amount, count], 13, UiStyle.MUTED)
	box.add_child(num)
	var slider := HSlider.new()
	slider.min_value = 1
	slider.max_value = count
	slider.step = 1
	slider.value = amount
	slider.custom_minimum_size = Vector2(190, 22)
	slider.focus_mode = Control.FOCUS_NONE
	box.add_child(slider)
	slider.value_changed.connect(func(v: float) -> void:
		amount = int(v)
		num.text = "Take %d of %d" % [amount, count])
	_menu_button(box, "Take these", func() -> void:
		_close_menu()
		take_ext(i, amount))


# --- Right-click quick move -----------------------------------------------------------

## Right-click: sends the stack where Inventory.quick_target says (stash <-> pack, weapons
## to the belt) after a short load bar on the tile. The same result as dragging it there.
## Awaitable; `tile` is the button to animate (optional).
func quick_move_slot(c: int, i: int, tile: SlotButton = null) -> void:
	if _loading:
		return
	_close_menu()
	# Shoes: right-click puts them on (the pair you wear goes back where they came from).
	if _is_shoe_at(c, i):
		_wear(c, i)
		return
	var to = Autoloads.inventory().quick_target(c, i)
	if to < 0:
		_on_use_feedback(_why_stuck(c, i), false)
		return
	if not is_open:
		return
	var id: StringName = Autoloads.inventory().slots(c)[i].id
	var count: int = Autoloads.inventory().slots(c)[i].count
	_loading = true
	var secs = Autoloads.inventory().tuning.quick_move_seconds
	if tile != null and is_instance_valid(tile) and secs > 0.0 and DisplayServer.get_name() != "headless":
		var t := 0.0
		while t < secs and is_instance_valid(tile):
			tile.set_load(t / secs)
			await get_tree().process_frame
			t += get_process_delta_time()
	_loading = false
	# Still open and still the same stack? (Something may have moved while the bar ran.)
	var list = Autoloads.inventory().slots(c)
	if not is_open or i >= list.size() or (list[i] as Dictionary).is_empty() \
			or list[i].id != id or int(list[i].count) != count or Autoloads.inventory().quick_target(c, i) != to:
		_refresh()
		return
	_selected = Vector2i(-1, -1)
	Autoloads.inventory().quick_move(c, i)
	_on_use_feedback("Moved to %s" % InvIds.NAMES[to], true)
	_refresh()


func _is_shoe_at(c: int, i: int) -> bool:
	var list = Autoloads.inventory().slots(c)
	return i < list.size() and not (list[i] as Dictionary).is_empty() and ItemDB.is_shoe(list[i].id)


func _wear(c: int, i: int) -> void:
	var id: StringName = Autoloads.inventory().slots(c)[i].id
	_selected = Vector2i(-1, -1)
	if Autoloads.inventory().wear_from(c, i):
		_on_use_feedback("Wearing %s" % ItemDB.display_name(id), true)
	else:
		_on_use_feedback(_why_stuck(c, i), false)
	_refresh()


func _take_off() -> void:
	if Autoloads.inventory().take_off_shoes():
		_on_use_feedback("Shoes off", true)
	else:
		_on_use_feedback("No room for them in your pack", false)
	_refresh()


func _why_stuck(c: int, i: int) -> String:
	var s: Dictionary = Autoloads.inventory().slots(c)[i]
	if c == InvIds.BELT and i == 0:
		return "The ice axe stays on your belt"
	if c == InvIds.STASH and not Autoloads.inventory().stash_reachable():
		return "The stash is in your tent's chest"
	return "No room for %s" % ItemDB.display_name(s.id).to_lower()


# --- Left-click item menu -------------------------------------------------------------

func _close_menu() -> void:
	if _menu != null and is_instance_valid(_menu):
		_menu.queue_free()
	_menu = null


## Left-click: selects the item and opens a small menu next to it: Use, To belt / pouch /
## pack / stash, Split and Drop. Split asks how many.
func _open_menu(c: int, i: int, tile: Control = null) -> void:
	_close_menu()
	_pick(c, i)
	var list = Autoloads.inventory().slots(c)
	if i >= list.size() or (list[i] as Dictionary).is_empty():
		return
	var s: Dictionary = list[i]
	# Full-screen catcher: a click anywhere else closes the menu.
	var catcher := Control.new()
	catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	catcher.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_close_menu())
	add_child(catcher)
	_menu = catcher
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel(Color(0.1, 0.085, 0.16, 0.99), 12, Color(1, 0.95, 0.88, 0.25)))
	catcher.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	_fill_menu(box, c, i, s, false)
	var at := get_viewport().get_mouse_position()
	if tile != null:
		at = tile.get_global_rect().position + Vector2(tile.size.x + 4, 0)
	panel.position = at
	# Keep it on screen once it has a size.
	panel.resized.connect(func() -> void:
		var vp := get_viewport().get_visible_rect().size
		panel.position = Vector2(minf(panel.position.x, vp.x - panel.size.x - 8), minf(panel.position.y, vp.y - panel.size.y - 8)))


func _fill_menu(box: VBoxContainer, c: int, i: int, s: Dictionary, splitting: bool) -> void:
	for ch in box.get_children():
		box.remove_child(ch)
		ch.queue_free()
	var count := int(s.count)
	var locked = not Autoloads.inventory().stash_reachable() and c == InvIds.STASH
	box.add_child(_label("%s%s" % [ItemDB.display_name(s.id), "  x%d" % count if count > 1 else ""], 14, UiStyle.CREAM))
	if not splitting:
		if str(ItemDB.info(s.id).get("use", "")) != "" and not locked:
			_menu_button(box, "Use", func() -> void:
				_close_menu()
				Autoloads.inventory().use_slot(c, i))
		if ItemDB.is_shoe(s.id):
			_menu_button(box, "Wear", func() -> void:
				_close_menu()
				_wear(c, i), locked)
		for to: int in [InvIds.BELT, InvIds.POUCH, InvIds.PACK, InvIds.STASH]:
			if to == c:
				continue
			var ok := _can_send(c, i, s, to)
			_menu_button(box, "To %s" % InvIds.NAMES[to], func() -> void:
				_close_menu()
				_move(c, i, to), not ok)
		_menu_button(box, "Split…", func() -> void: _fill_menu(box, c, i, s, true), count < 2 or locked)
		_menu_button(box, "Drop", func() -> void:
			_close_menu()
			drop_to_ground(c, i), locked or (c == InvIds.BELT and i == 0))
		return
	# Split: pick how many, then where they go.
	var amount := maxi(1, count / 2)
	var num := _label("Take %d of %d" % [amount, count], 13, UiStyle.MUTED)
	box.add_child(num)
	var slider := HSlider.new()
	slider.min_value = 1
	slider.max_value = count - 1
	slider.step = 1
	slider.value = amount
	slider.custom_minimum_size = Vector2(190, 22)
	slider.focus_mode = Control.FOCUS_NONE
	box.add_child(slider)
	slider.value_changed.connect(func(v: float) -> void:
		amount = int(v)
		num.text = "Take %d of %d" % [amount, count])
	for to: int in [InvIds.BELT, InvIds.POUCH, InvIds.PACK, InvIds.STASH]:
		if to == c:
			continue
		var ok = Autoloads.inventory().room_for(to, s.id) > 0 and not (not Autoloads.inventory().stash_reachable() and to == InvIds.STASH)
		_menu_button(box, "To %s" % InvIds.NAMES[to], func() -> void:
			_close_menu()
			_selected = Vector2i(-1, -1)
			Autoloads.inventory().move_amount(c, i, to, amount)
			_refresh(), not ok)
	_menu_button(box, "Split here", func() -> void:
		_close_menu()
		_selected = Vector2i(-1, -1)
		Autoloads.inventory().split_stack(c, i, amount)
		_refresh(), Autoloads.inventory().used_slots(c) >= Autoloads.inventory().capacity(c))
	_menu_button(box, "Drop these", func() -> void:
		_close_menu()
		_selected = Vector2i(-1, -1)
		Autoloads.inventory().drop_slot(c, i, amount)
		_refresh())


func _can_send(c: int, i: int, s: Dictionary, to: int) -> bool:
	if c == InvIds.BELT and i == 0:
		return false
	if not Autoloads.inventory().stash_reachable() and (to == InvIds.STASH or c == InvIds.STASH):
		return false
	return Autoloads.inventory().room_for(to, s.id) > 0


func _menu_button(box: VBoxContainer, text: String, action: Callable, disabled := false) -> void:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = disabled
	b.custom_minimum_size = Vector2(190, 32)
	b.add_theme_font_size_override("font_size", 14)
	var st := UiStyle.panel(Color(1, 1, 1, 0.06), 8)
	st.content_margin_left = 12
	var hv := st.duplicate() as StyleBoxFlat
	hv.bg_color = Color(UiStyle.ORANGE, 0.4)
	var off := st.duplicate() as StyleBoxFlat
	off.bg_color = Color(1, 1, 1, 0.015)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", hv)
	b.add_theme_stylebox_override("disabled", off)
	b.pressed.connect(action)
	box.add_child(b)


func _refresh_detail() -> void:
	for child in _buttons.get_children():
		child.queue_free()
	var c := _selected.x
	var list: Array = Autoloads.inventory().slots(c) if c >= 0 else []
	if c < 0 or _selected.y >= list.size() or (list[_selected.y] as Dictionary).is_empty():
		_detail_icon.texture = UiStyle.icon("ui_backpack")
		_detail_name.text = "Click an item"
		_detail_text.text = "Left-click an item for its menu (move, split, drop). Right-click sends it where it belongs. Drag works too. " \
			+ "Going down loses your pack and belt; the chalk pouch is always safe."
		return
	var s: Dictionary = list[_selected.y]
	var info := ItemDB.info(s.id)
	_detail_icon.texture = UiStyle.item_icon(s.id)
	_detail_name.text = "%s%s" % [ItemDB.display_name(s.id), "   x%d" % int(s.count) if int(s.count) > 1 else ""]
	_detail_text.text = "%s  ·  %.1f kg  ·  worth %s\n%s" % [ItemDB.kind_name(ItemDB.kind(s.id)),
		ItemDB.weight(s.id), Autoloads.wallet().format(ItemDB.value(s.id)), info.get("desc", "")]
	var slot := _selected.y
	if str(info.get("use", "")) != "" and (c != InvIds.STASH or Autoloads.inventory().stash_reachable()):
		_button("Use", func() -> void: Autoloads.inventory().use_slot(c, slot))
	if ItemDB.is_shoe(s.id):
		_button("Wear", _wear.bind(c, slot), c == InvIds.STASH and not Autoloads.inventory().stash_reachable())
	for to: int in [InvIds.BELT, InvIds.PACK, InvIds.POUCH, InvIds.STASH]:
		if to == c:
			continue
		var ok: bool = Autoloads.inventory().room_for(to, s.id) > 0 \
			and not (not Autoloads.inventory().stash_reachable() and (to == InvIds.STASH or c == InvIds.STASH))
		_button("To %s" % InvIds.NAMES[to], _move.bind(c, slot, to), not ok)
	_button("Drop", drop_to_ground.bind(c, slot), not Autoloads.inventory().stash_reachable() and c == InvIds.STASH)


func _move(from: int, slot: int, to: int) -> void:
	_selected = Vector2i(-1, -1)
	Autoloads.inventory().move(from, slot, to)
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
		return c >= 0 and c <= InvIds.BELT and not (not Autoloads.inventory().stash_reachable() and c == InvIds.STASH)

	func _drop_data(_at: Vector2, data: Variant) -> void:
		screen.drop_to_ground(int(data.area), int(data.index))
