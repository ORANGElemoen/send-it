class_name UiStyle
extends RefCounted
## Shared look for the HUD and the inventory: colours, panels, icons and text.
## Icons are flat SVGs in assets/ui/icons/ (drawn for VERTEX, CC0). Items use the
## picture rendered from their 3D model in assets/ui/item_icons/ when there is one
## (tools/item_icons.gd), so the icon matches what lies on the ground.

const ICON_DIR := "res://assets/ui/icons/"
const ITEM_ICON_DIR := "res://assets/ui/item_icons/"

const INK := Color("1f0f33")             # panel fill: plum, from the art style guide
const INK_SOFT := Color(0.12, 0.06, 0.2, 0.7)
const LINE := Color(1, 0.77, 0.48, 0.28) # thin panel border: apricot hairline
const CREAM := Color("fff0d2")
const MUTED := Color(1, 0.9, 0.78, 0.6)
const ORANGE := Color("ff6b3d")
const HEALTH := Color("ff5a4a")
const HEALTH_DARK := Color("7a2320")
const STAMINA := Color("ffc93c")
const STAMINA_DARK := Color("6e5418")
const GRIP := Color("45c4a0")
const TEAL := Color("2fa7a0")

## Background tint of an inventory slot per ItemDB.Kind.
const KIND_COLS: Array[Color] = [Color("8a4f2b"), Color("2a5f66"), Color("4a6a32"), Color("7a2f55")]

static var _icons: Dictionary[String, Texture2D] = {}


static func icon(icon_name: String) -> Texture2D:
	if not _icons.has(icon_name):
		var path := ITEM_ICON_DIR + icon_name + ".png"
		if not ResourceLoader.exists(path):
			path = ICON_DIR + icon_name + ".svg"
		_icons[icon_name] = load(path) if ResourceLoader.exists(path) else load(ICON_DIR + "unknown.svg")
	return _icons[icon_name]


static func item_icon(item_id: StringName) -> Texture2D:
	return icon(ItemDB.icon_name(item_id))


static func font() -> Font:
	return ThemeDB.fallback_font


static func panel(fill: Color = INK_SOFT, radius: int = 12, border: Color = LINE) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(1)
	s.set_content_margin_all(12)
	s.anti_aliasing = true
	return s


## Text with a soft shadow, drawn at the baseline position.
static func text(ci: CanvasItem, pos: Vector2, s: String, size: int, col: Color = CREAM,
		align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var f := font()
	ci.draw_string(f, pos + Vector2(1, 2), s, align, width, size, Color(0, 0, 0, 0.45 * col.a))
	ci.draw_string(f, pos, s, align, width, size, col)


static func text_width(s: String, size: int) -> float:
	return font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## A rounded bar. ratio 0..1; ghost is a lighter trail behind it (recent damage).
static func bar(ci: CanvasItem, r: Rect2, ratio: float, col: Color, back: Color, ghost := 0.0) -> void:
	var rad := int(r.size.y * 0.5)
	ci.draw_style_box(_flat(back, rad), r)
	if ghost > ratio:
		ci.draw_style_box(_flat(Color(1, 1, 1, 0.55), rad), Rect2(r.position, Vector2(maxf(r.size.x * ghost, r.size.y), r.size.y)))
	if ratio > 0.0:
		var fill := Rect2(r.position, Vector2(maxf(r.size.x * ratio, r.size.y), r.size.y))
		ci.draw_style_box(_flat(col, rad), fill)
		# Top sheen.
		ci.draw_style_box(_flat(Color(1, 1, 1, 0.18), rad), Rect2(fill.position + Vector2(2, 1), Vector2(fill.size.x - 4, fill.size.y * 0.4)))


## A small key cap, e.g. "Q", drawn with its centre at pos.
static func key_cap(ci: CanvasItem, pos: Vector2, key: String) -> void:
	var w := maxf(text_width(key, 12) + 10, 20)
	var r := Rect2(pos - Vector2(w * 0.5, 10), Vector2(w, 20))
	ci.draw_style_box(_flat(CREAM, 5), r)
	ci.draw_string(font(), Vector2(r.position.x, pos.y + 4.5), key, HORIZONTAL_ALIGNMENT_CENTER, w, 12, INK)


static func _flat(col: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	return s
