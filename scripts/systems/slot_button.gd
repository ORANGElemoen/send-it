class_name SlotButton
extends Button
## One item tile you can click and drag: used by the inventory and the shop.
## The screen that owns it decides what a drop means through the callables.

const SIZE := 74.0

## Where this tile lives: a container (Inventory.PACK, ...) or a screen-defined id.
var area := -1
var index := -1
var item_id := StringName()
## Called with (data: Dictionary, onto: SlotButton) when something is dropped here.
var on_drop: Callable
## Called with (data: Dictionary) -> bool to ask if a drop here is allowed.
var can_drop: Callable
## Right mouse button pressed on a filled tile (quick move).
signal right_clicked
## 0..1 while a quick move is "loading": draws a fill bar over the tile.
var load_fraction := -1.0


static func make(p_area: int, p_index: int, s: Dictionary, style: Dictionary = {}) -> SlotButton:
	var b := SlotButton.new()
	b.area = p_area
	b.index = p_index
	b.item_id = StringName() if s.is_empty() else StringName(s.id)
	b.custom_minimum_size = Vector2(SIZE, SIZE)
	b.focus_mode = Control.FOCUS_NONE
	var picked: bool = style.get("picked", false)
	var ring: Color = style.get("ring", Color(0, 0, 0, 0))
	var dim: bool = style.get("dim", false)
	var fill := Color(1, 1, 1, 0.05)
	var edge := Color(1, 1, 1, 0.08)
	if not s.is_empty():
		var k := UiStyle.KIND_COLS[ItemDB.kind(b.item_id)]
		fill = k.darkened(0.55 if dim else 0.2)
		edge = k.lightened(0.25)
	if ring.a > 0.0:
		edge = ring
	if picked:
		edge = Color.WHITE
	var st := UiStyle.panel(fill, 12, edge)
	st.set_border_width_all(3 if picked or ring.a > 0.0 else 1)
	var hover := st.duplicate() as StyleBoxFlat
	hover.bg_color = fill.lightened(0.12)
	for n in ["normal", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(n, st)
	b.add_theme_stylebox_override("hover", hover)
	if style.has("key"):
		b.add_child(_text(str(style.key), 12, UiStyle.MUTED, Vector2(7, 3)))
	if s.is_empty():
		return b
	b.tooltip_text = ItemDB.display_name(b.item_id)
	var pic := icon_rect(ItemDB.icon_name(b.item_id), SIZE - 24)
	pic.position = Vector2(12, 8)
	pic.modulate.a = 0.45 if dim else 1.0
	b.add_child(pic)
	var n := int(s.get("count", 1))
	if n > 1:
		var count := _text("x%d" % n, 13, UiStyle.CREAM, Vector2(2, SIZE - 22))
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count.size = Vector2(SIZE - 8, 18)
		b.add_child(count)
	if style.has("price"):
		# Price tag along the bottom: red for what you pay, green for what you get.
		var tag := _text(str(style.price), 12, style.get("price_col", UiStyle.CREAM), Vector2(2, SIZE - 21))
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.size = Vector2(SIZE - 4, 18)
		b.add_child(tag)
	if style.has("badge"):
		var badge := _text(str(style.badge), 11, UiStyle.STAMINA, Vector2(0, 3))
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		badge.size = Vector2(SIZE - 7, 16)
		b.add_child(badge)
	return b


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT \
			and item_id != StringName() and not disabled:
		right_clicked.emit()
		accept_event()


## Shows a fill bar over the tile (0..1); pass a negative number to hide it.
func set_load(f: float) -> void:
	load_fraction = f
	queue_redraw()


func _draw() -> void:
	if load_fraction >= 0.0:
		draw_rect(Rect2(6, size.y - 14, (size.x - 12) * clampf(load_fraction, 0.0, 1.0), 8), UiStyle.ORANGE)
		draw_rect(Rect2(6, size.y - 14, size.x - 12, 8), Color(1, 1, 1, 0.25), false, 1.0)


func _get_drag_data(_at: Vector2) -> Variant:
	if item_id == StringName() or disabled:
		return null
	var preview := icon_rect(ItemDB.icon_name(item_id), 56)
	preview.modulate.a = 0.9
	var holder := Control.new()
	holder.add_child(preview)
	preview.position = Vector2(-28, -28)
	set_drag_preview(holder)
	return {"area": area, "index": index, "id": item_id}


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and can_drop.is_valid() and bool(can_drop.call(data))


func _drop_data(_at: Vector2, data: Variant) -> void:
	if on_drop.is_valid():
		on_drop.call(data, self)


static func icon_rect(icon_name: String, px: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = UiStyle.icon(icon_name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.size = Vector2(px, px)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func _text(text: String, size: int, col: Color, at: Vector2) -> Label:
	var l := Label.new()
	l.text = text
	l.position = at
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", UiStyle.INK)
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
