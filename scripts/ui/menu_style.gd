class_name MenuStyle
extends RefCounted
## Shared look for menus (pause menu, settings): plum panels (art style guide palette)
## with the orange accent the inventory and dialogue boxes already use.

const PANEL := Color(0.12, 0.06, 0.2, 0.96)
const ACCENT := Color("f08a3c")
const ACCENT_SOFT := Color("ffc47a")
const TEXT := Color("fff0d2")
const MUTED := Color(1.0, 0.9, 0.78, 0.62)
const DANGER := Color("ff6b3d")

static var _theme: Theme


## One Theme for every menu control, built on first use.
static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font_size = 18
	t.set_color(&"font_color", &"Label", TEXT)

	t.set_stylebox(&"panel", &"PanelContainer", panel_box())
	t.set_stylebox(&"normal", &"Button", _box(Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.0)))
	t.set_stylebox(&"hover", &"Button", _box(Color(ACCENT, 0.22), ACCENT))
	t.set_stylebox(&"pressed", &"Button", _box(Color(ACCENT, 0.45), ACCENT))
	t.set_stylebox(&"focus", &"Button", _box(Color(0, 0, 0, 0), Color(ACCENT_SOFT, 0.8)))
	t.set_stylebox(&"disabled", &"Button", _box(Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.0)))
	for c: StringName in [&"font_color", &"font_focus_color"]:
		t.set_color(c, &"Button", TEXT)
	t.set_color(&"font_hover_color", &"Button", ACCENT_SOFT)
	t.set_color(&"font_pressed_color", &"Button", Color.WHITE)
	t.set_color(&"font_disabled_color", &"Button", MUTED)

	# CheckButton is a Button too: keep its background quiet.
	t.set_stylebox(&"normal", &"CheckButton", _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0)))
	t.set_stylebox(&"hover", &"CheckButton", _box(Color(1, 1, 1, 0.04), Color(0, 0, 0, 0)))
	t.set_stylebox(&"pressed", &"CheckButton", _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0)))

	var tab_sel := _box(Color(ACCENT, 0.3), ACCENT)
	t.set_stylebox(&"tab_selected", &"TabContainer", tab_sel)
	t.set_stylebox(&"tab_unselected", &"TabContainer", _box(Color(1, 1, 1, 0.05), Color(0, 0, 0, 0)))
	t.set_stylebox(&"tab_hovered", &"TabContainer", _box(Color(ACCENT, 0.15), Color(0, 0, 0, 0)))
	var tab_panel := StyleBoxFlat.new()
	tab_panel.bg_color = Color(0, 0, 0, 0.18)
	tab_panel.set_corner_radius_all(8)
	tab_panel.set_content_margin_all(16)
	t.set_stylebox(&"panel", &"TabContainer", tab_panel)
	t.set_color(&"font_selected_color", &"TabContainer", Color.WHITE)
	t.set_color(&"font_unselected_color", &"TabContainer", MUTED)
	t.set_color(&"font_hovered_color", &"TabContainer", ACCENT_SOFT)

	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.12)
	track.set_corner_radius_all(4)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	t.set_stylebox(&"slider", &"HSlider", track)
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = ACCENT
	t.set_stylebox(&"grabber_area", &"HSlider", fill)
	t.set_stylebox(&"grabber_area_highlight", &"HSlider", fill)
	_theme = t
	return t


static func panel_box() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL
	s.set_corner_radius_all(14)
	s.set_content_margin_all(26)
	s.border_color = ACCENT
	s.set_border_width_all(2)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 12
	return s


static func label(text: String, font_size: int = 18, col: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", font_size)
	l.add_theme_color_override(&"font_color", col)
	return l


static func button(text: String, min_width: float = 260.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, 46)
	b.focus_mode = Control.FOCUS_ALL
	return b


static func _box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2 if border.a > 0.0 else 0)
	s.set_corner_radius_all(8)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s
