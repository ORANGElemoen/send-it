class_name VitalsHud
extends CanvasLayer
## Top-left: health and stamina bars, money, pack weight and slots, quick-use keys.
## Also the red flash when you get hurt and the "you went down" panel.

const HEALTH_COL := Color("e4572e")
const STAMINA_COL := Color("f2c14e")
const BACK_COL := Color(0, 0, 0, 0.4)
const TEXT_COL := Color("fff3e0")

var player: Player
var climber: Climber

var _bars: Bars
var _info: Label
var _flash: ColorRect
var _down_panel: PanelContainer
var _down_label: Label
var _flash_tween: Tween


func _ready() -> void:
	layer = 6
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(0.9, 0.15, 0.1, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)

	_bars = Bars.new()
	_bars.position = Vector2(24, 20)
	_bars.size = Vector2(300, 64)
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bars)

	_info = Label.new()
	_info.position = Vector2(24, 84)
	_info.size = Vector2(420, 80)
	_info.add_theme_font_size_override("font_size", 17)
	_info.add_theme_color_override("font_color", TEXT_COL)
	_info.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	_info.add_theme_constant_override("shadow_offset_x", 2)
	_info.add_theme_constant_override("shadow_offset_y", 2)
	add_child(_info)

	_down_panel = PanelContainer.new()
	_down_panel.set_anchors_preset(Control.PRESET_CENTER)
	_down_panel.position = Vector2(-250, -130)
	_down_panel.size = Vector2(500, 260)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.22, 0.08, 0.07, 0.92)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(24)
	_down_panel.add_theme_stylebox_override("panel", style)
	_down_label = Label.new()
	_down_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_down_label.add_theme_font_size_override("font_size", 22)
	_down_panel.add_child(_down_label)
	_down_panel.visible = false
	add_child(_down_panel)

	Vitals.damaged.connect(_on_damaged)
	Vitals.downed.connect(_on_downed)


## Went down: stop the player, drop the pack where they fell, show what was lost.
func _on_downed() -> void:
	var where := Vector3.ZERO
	if is_instance_valid(player):
		player.input_enabled = false
		where = player.global_position
		if player.climbing and is_instance_valid(climber):
			climber.let_go()
	show_downed(Inventory.lose_pack(where))
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(_delta: float) -> void:
	var kg := Inventory.carried_weight()
	var used := Inventory.slots(Inventory.PACK).size()
	var heavy := Vitals.is_heavy()
	var lines := "%s      Pack  %.1f kg%s   %d/%d slots" % [
		Wallet.format(Wallet.get_money()), kg, "  HEAVY" if heavy else "", used, Inventory.capacity(Inventory.PACK)]
	var quick := PackedStringArray()
	var chalk := Inventory.count_in(Inventory.PACK, &"chalk") + Inventory.count_in(Inventory.POUCH, &"chalk")
	if chalk > 0:
		quick.append("Q chalk x%d" % chalk)
	var heals := _count_heals()
	if heals > 0:
		quick.append("H heal x%d" % heals)
	quick.append("I inventory")
	lines += "\n" + "   ".join(quick)
	if Vitals.is_downed:
		pass
	elif Vitals.exhausted:
		lines += "\nExhausted: walk it off"
	elif Vitals.is_injured():
		lines += "\nInjured: bandage up"
	_info.text = lines
	_bars.queue_redraw()


func show_downed(lost: Array) -> void:
	var names := PackedStringArray()
	var v := 0
	for s: Dictionary in lost:
		names.append("%s x%d" % [ItemDB.display_name(s.id), int(s.count)] if int(s.count) > 1 else ItemDB.display_name(s.id))
		v += ItemDB.value(s.id) * int(s.count)
	var lost_text := "nothing" if names.is_empty() else ", ".join(names)
	_down_label.text = "YOU WENT DOWN\n\nPack lost: %s\n(%s)\nYour chalk pouch and stash are safe.\n\nR  try again      I  repack      B  Base Camp" % [
		lost_text, Wallet.format(v)]
	_down_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_down_panel.visible = true


func _count_heals() -> int:
	var n := 0
	for id: StringName in [&"bandage", &"first_aid"]:
		n += Inventory.count_in(Inventory.PACK, id) + Inventory.count_in(Inventory.POUCH, id)
	return n


func _on_damaged(amount: float, _source: String) -> void:
	if _flash_tween:
		_flash_tween.kill()
	_flash.color.a = clampf(amount / 60.0, 0.15, 0.5)
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, "color:a", 0.0, 0.6)


class Bars extends Control:
	## Two chunky bars with labels. The stamina bar shows the grip cap as a tick.
	func _draw() -> void:
		_bar(Vector2(0, 0), "HP", Vitals.health_ratio(), HEALTH_COL, Vitals.is_injured())
		_bar(Vector2(0, 32), "ST", Vitals.stamina_ratio(), STAMINA_COL if not Vitals.exhausted else Color("a0522d"), false)

	func _bar(at: Vector2, label: String, ratio: float, col: Color, warn: bool) -> void:
		var font := ThemeDB.fallback_font
		draw_string(font, at + Vector2(0, 19), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, TEXT_COL)
		var r := Rect2(at + Vector2(34, 2), Vector2(size.x - 34, 20))
		draw_rect(r, BACK_COL)
		var fill := r
		fill.size.x *= ratio
		draw_rect(fill, col.lightened(0.25) if warn and fmod(Time.get_ticks_msec() / 300.0, 2.0) < 1.0 else col)
		draw_rect(r, Color(1, 1, 1, 0.5), false, 1.5)
