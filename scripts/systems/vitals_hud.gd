class_name VitalsHud
extends CanvasLayer
## The player's HUD (with hud.gd's route card and grip ring):
## top-left wallet and pack, top-centre compass, bottom-centre the 5-slot belt
## hotbar (keys 1-5), bottom-right health and stamina. Also the red flash when
## you get hurt and the "you went down" card.

const MARGIN := 20.0
## Found places further than this (metres) stay off the compass; the map (M) has them all.
const NEAR_PLACES := 250.0

var player: Player
var climber: Climber
## Set by Expedition.attach when the scene has combat: rock and flare counts come from its PlayerCombat.
var combat_world: Node

var _view: HudView
var _flash: ColorRect
var _down_panel: PanelContainer
var _down_label: Label
var _down_icons: HBoxContainer
var _down_stats: GridContainer
var _flash_tween: Tween


func _ready() -> void:
	layer = 6
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(0.9, 0.15, 0.1, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)

	_view = HudView.new()
	_view.hud = self
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)
	var tracker := QuestTracker.new()
	tracker.position = Vector2(MARGIN, MARGIN + 66.0)
	add_child(tracker)

	_build_down_panel()
	Autoloads.vitals().damaged.connect(_on_damaged)
	Autoloads.vitals().downed.connect(_on_downed)


func _process(_delta: float) -> void:
	_view.queue_redraw()


## Went down: stop the player, drop the pack where they fell, show what was lost.
func _on_downed() -> void:
	var where := Vector3.ZERO
	if is_instance_valid(player):
		player.input_enabled = false
		where = player.global_position
		if player.climbing and is_instance_valid(climber):
			climber.let_go()
	# Only a real expedition costs you anything (the tutorial, or the walk after
	# extracting, leaves your belt and pack alone).
	if Autoloads.inventory().in_expedition:
		show_downed(Autoloads.inventory().lose_pack(where))
	else:
		show_downed([])
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func show_downed(lost: Array) -> void:
	var v := 0
	for child in _down_icons.get_children():
		child.queue_free()
	for s: Dictionary in lost:
		v += ItemDB.value(s.id) * int(s.count)
		_down_icons.add_child(item_tile(s.id, int(s.count), 52))
	if lost.is_empty():
		var none := Label.new()
		none.text = "Your pack was empty."
		none.add_theme_color_override("font_color", UiStyle.MUTED)
		_down_icons.add_child(none)
	if lost.is_empty():
		_down_label.text = "Your chalk pouch and stash are safe."
	else:
		_down_label.text = "Your pack (worth %s) lies where you fell, marked by a light. Go back for it before you go down again, or it's gone. Your chalk pouch and stash are safe." % Autoloads.wallet().format(v)
	if _down_stats != null:
		_down_stats.queue_free()
		_down_stats = null
	var scene := get_tree().current_scene
	if scene != null and scene.has_method(&"run_stats"):
		_down_stats = RunSummary.grid(scene.call(&"run_stats", "died") as Dictionary)
		_down_label.get_parent().add_child(_down_stats)
		_down_label.get_parent().move_child(_down_stats, _down_label.get_index() + 1)
	_down_panel.visible = true


func _on_damaged(amount: float, _source: String) -> void:
	_view.hurt_time = 0.0
	if _flash_tween:
		_flash_tween.kill()
	_flash.color.a = clampf(amount / 60.0, 0.15, 0.45)
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, "color:a", 0.0, 0.6)


func _build_down_panel() -> void:
	_down_panel = PanelContainer.new()
	_down_panel.add_theme_stylebox_override("panel", UiStyle.panel(Color(0.12, 0.06, 0.08, 0.94), 18, Color(UiStyle.HEALTH, 0.6)))
	_down_panel.custom_minimum_size = Vector2(560, 0)
	_down_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_down_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_down_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_down_panel.add_child(box)
	var title := Label.new()
	title.text = "YOU WENT DOWN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", UiStyle.HEALTH)
	box.add_child(title)
	_down_icons = HBoxContainer.new()
	_down_icons.alignment = BoxContainer.ALIGNMENT_CENTER
	_down_icons.add_theme_constant_override("separation", 8)
	box.add_child(_down_icons)
	_down_label = Label.new()
	_down_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_down_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_down_label.custom_minimum_size = Vector2(520, 0)
	_down_label.add_theme_font_size_override("font_size", 16)
	_down_label.add_theme_color_override("font_color", UiStyle.CREAM)
	box.add_child(_down_label)
	var keys := Label.new()
	keys.text = "/  try again        I  repack        B  Base Camp"
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keys.add_theme_font_size_override("font_size", 15)
	keys.add_theme_color_override("font_color", UiStyle.MUTED)
	box.add_child(keys)
	_down_panel.visible = false
	add_child(_down_panel)


## An item picture on a tinted tile, with its count. Used here and in the inventory.
static func item_tile(id: StringName, count: int, px: float) -> PanelContainer:
	var tile := PanelContainer.new()
	var st := UiStyle.panel(UiStyle.KIND_COLS[ItemDB.kind(id)].darkened(0.15), 10)
	st.set_content_margin_all(4)
	tile.add_theme_stylebox_override("panel", st)
	tile.tooltip_text = ItemDB.display_name(id)
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stack := Control.new()
	stack.custom_minimum_size = Vector2(px, px)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(stack)
	var pic := TextureRect.new()
	pic.texture = UiStyle.item_icon(id)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	stack.add_child(pic)
	if count > 1:
		var n := Label.new()
		n.text = "x%d" % count
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n.add_theme_font_size_override("font_size", 12)
		n.add_theme_color_override("font_outline_color", UiStyle.INK)
		n.add_theme_constant_override("outline_size", 5)
		n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		n.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		n.grow_vertical = Control.GROW_DIRECTION_BEGIN
		stack.add_child(n)
	return tile


class HudView extends Control:
	## Everything is drawn here each frame: cheap, crisp, and easy to move around.
	var hud: VitalsHud
	var hurt_time := 99.0
	var _ghost := 1.0
	var _t := 0.0
	## Compass icons closer than this (px) are culled, keeping the more important one.
	const BONUS_COL := Color("8fd8ff")
	const MARKER_GAP := 22.0
	var _markers: Array[Dictionary] = []
	var _marker_scan := 0.0
	## The hotbar item name shows for NAME_SECONDS after you pick a slot (or the
	## item in it changes), then fades; hovering a slot with the mouse shows it too.
	const NAME_SECONDS := 2.5
	const NAME_FADE := 0.6
	var _name_t := 0.0
	var _seen_slot := -1
	var _seen_item: StringName = &""
	var _hover := -1
	var _quest_marks: Array[Dictionary] = []

	func _process(delta: float) -> void:
		_t += delta
		_track_selection(delta)
		hurt_time += delta
		# The white "recent damage" trail catches up after a moment.
		var hp = Autoloads.vitals().health_ratio()
		if hurt_time > 0.5:
			_ghost = move_toward(_ghost, hp, delta * 0.6)
		_ghost = maxf(_ghost, hp)
		_marker_scan -= delta
		if _marker_scan <= 0.0:
			_marker_scan = 2.0
			_find_markers()
			var map := get_tree().current_scene.get_node_or_null(^"WorldMap") if get_tree().current_scene != null else null
			_quest_marks = (map as WorldMapScreen).quest_marks() if map is WorldMapScreen else ([] as Array[Dictionary])

	func _draw() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_draw_wallet()
		_draw_compass()
		_draw_vitals()
		_draw_hotbar()

	# Top-left: money and pack.
	func _draw_wallet() -> void:
		var m := VitalsHud.MARGIN
		var money: String = str(Autoloads.wallet().get_money())
		var kg: float = Autoloads.inventory().carried_weight()
		var used: int = Autoloads.inventory().used_slots(InvIds.PACK)
		var cap: int = Autoloads.inventory().capacity(InvIds.PACK)
		var heavy: bool = Autoloads.vitals().is_heavy()
		var w1 := 46.0 + UiStyle.text_width(money, 20) + 18.0
		var r := Rect2(m, m, w1 + 178.0, 54)
		draw_style_box(UiStyle.panel(), r)
		draw_texture_rect(UiStyle.icon("bolts"), Rect2(r.position + Vector2(12, 13), Vector2(28, 28)), false)
		UiStyle.text(self, r.position + Vector2(46, 34), money, 20)
		var x := r.position.x + w1
		draw_line(Vector2(x - 9, r.position.y + 12), Vector2(x - 9, r.end.y - 12), UiStyle.LINE, 1.0)
		draw_texture_rect(UiStyle.icon("ui_backpack"), Rect2(Vector2(x, r.position.y + 11), Vector2(32, 32)), false)
		UiStyle.text(self, Vector2(x + 40, r.position.y + 25), "%.1f kg" % kg, 15, UiStyle.ORANGE if heavy else UiStyle.CREAM)
		UiStyle.text(self, Vector2(x + 40, r.position.y + 25), "%d/%d" % [used, cap], 11, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_RIGHT, 124)
		# One pip per pack slot.
		var pip := (124.0 - 2.0 * (cap - 1)) / cap
		for i in cap:
			var pr := Rect2(Vector2(x + 40 + i * (pip + 2.0), r.position.y + 34), Vector2(pip, 6))
			draw_rect(pr, UiStyle.TEAL if i < used else Color(1, 1, 1, 0.15))

	# Top-centre: compass strip with markers for each stage and the extraction.
	func _draw_compass() -> void:
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return
		var w := 560.0
		var r := Rect2((size.x - w) * 0.5, VitalsHud.MARGIN, w, 34)
		draw_style_box(UiStyle.panel(UiStyle.INK_SOFT, 17), r)
		var fwd := -cam.global_basis.z
		var heading := atan2(fwd.x, -fwd.z)  # 0 = north (-Z), clockwise
		var half := deg_to_rad(80.0)
		var cx := r.get_center().x
		var px_per_rad := (w * 0.5 - 24.0) / half
		# Ticks every 15 degrees, letters on the main directions.
		const LETTERS := {0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SW", 270: "W", 315: "NW"}
		for deg in range(0, 360, 15):
			var d := wrapf(deg_to_rad(deg) - heading, -PI, PI)
			if absf(d) > half:
				continue
			var x := cx + d * px_per_rad
			var fade := 1.0 - absf(d) / half
			if LETTERS.has(deg):
				var l: String = LETTERS[deg]
				var big := l.length() == 1
				UiStyle.text(self, Vector2(x - 30, r.position.y + 23), l, 15 if big else 11,
					Color(UiStyle.ORANGE if deg == 0 else UiStyle.CREAM, fade), HORIZONTAL_ALIGNMENT_CENTER, 60)
			else:
				draw_line(Vector2(x, r.position.y + 12), Vector2(x, r.position.y + 21), Color(1, 1, 1, 0.3 * fade), 1.0)
		# Markers: icons only. Off the strip they're hidden (the extraction stays pinned
		# to the edge), icons that would overlap keep the more important one (extraction,
		# then the nearest), and only the one you're facing gets its name and distance.
		# Only places you have found (MapData) and that are near; the extraction always.
		var me := hud.player.global_position if is_instance_valid(hud.player) else cam.global_position
		var md := hud.get_node_or_null(^"/root/MapData") as MapMemory
		var shown: Array[Dictionary] = []
		for mk in _markers:
			var node: Node3D = mk.node
			if not is_instance_valid(node):
				continue
			var to: Vector3 = node.global_position - me
			if not mk.extraction and ((md != null and not md.is_visited(mk.place)) \
					or Vector2(to.x, to.z).length() > VitalsHud.NEAR_PLACES):
				continue
			var d := wrapf(atan2(to.x, -to.z) - heading, -PI, PI)
			var edge := absf(d) > half
			if edge and not mk.extraction:
				continue
			shown.append({"mk": mk, "d": d, "edge": edge, "dist": Vector2(to.x, to.z).length(),
				"x": cx + clampf(d, -half, half) * px_per_rad})
		shown.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if a.mk.extraction != b.mk.extraction:
				return a.mk.extraction
			return a.dist < b.dist)
		var placed: Array[Dictionary] = []
		for e in shown:
			var clear := true
			for p in placed:
				if absf(float(p.x) - float(e.x)) < MARKER_GAP:
					clear = false
					break
			if clear:
				placed.append(e)
		var faced: Dictionary = {}
		for e in placed:
			if not e.edge and absf(e.d) < deg_to_rad(10.0) and (faced.is_empty() or absf(e.d) < absf(faced.d)):
				faced = e
		for e in placed:
			var mk: Dictionary = e.mk
			var x: float = e.x
			var col: Color = UiStyle.ORANGE if mk.extraction else UiStyle.TEAL
			var icon_name := "ui_best" if mk.extraction else "ui_height"
			var sz := 22.0 if mk.extraction else 18.0
			if e == faced:
				sz += 4.0
			var alpha := 0.45 if e.edge else (1.0 if e == faced else 0.8)
			draw_texture_rect(UiStyle.icon(icon_name), Rect2(Vector2(x - sz * 0.5, r.end.y + 2), Vector2(sz, sz)), false,
				Color(1, 1, 1, alpha))
			draw_colored_polygon(PackedVector2Array([Vector2(x - 5, r.end.y - 1), Vector2(x + 5, r.end.y - 1), Vector2(x, r.end.y - 7)]),
				Color(col, alpha))
		if not faced.is_empty():
			var col: Color = UiStyle.ORANGE if faced.mk.extraction else UiStyle.TEAL
			var label := "%s  %d m" % [faced.mk.name, roundi(faced.dist)]
			var lw := UiStyle.text_width(label, 12) + 20.0
			var lr := Rect2(Vector2(faced.x - lw * 0.5, r.end.y + 30), Vector2(lw, 20))
			draw_style_box(UiStyle.panel(UiStyle.INK_SOFT, 10), lr)
			UiStyle.text(self, Vector2(lr.position.x, lr.position.y + 15), label, 12,
				col.lightened(0.3), HORIZONTAL_ALIGNMENT_CENTER, lw)
		# Your map pins (M): always shown, in their colour, each with its distance
		# (a distance is left out where it would overlap another).
		if md != null:
			var used: Array[float] = []
			if not faced.is_empty():
				used.append(float(faced.x))
			for i in md.markers.size():
				var to: Vector3 = (md.markers[i].pos as Vector3) - me
				var d := wrapf(atan2(to.x, -to.z) - heading, -PI, PI)
				var edge := absf(d) > half
				var x := cx + clampf(d, -half, half) * px_per_rad
				var col := md.marker_color(i)
				if edge:
					col.a = 0.5
				WorldMapScreen.draw_pin(self, Vector2(x, r.end.y - 2), col, 0.85)
				var free := not edge
				for ux in used:
					if absf(ux - x) < 46.0:
						free = false
				if free:
					used.append(x)
					UiStyle.text(self, Vector2(x - 40, r.end.y + 16), "%d m" % roundi(Vector2(to.x, to.z).length()), 12,
						col.lightened(0.2), HORIZONTAL_ALIGNMENT_CENTER, 80)
		# Quest "?" marks (gold): the active quests that have a place.
		for qm in _quest_marks:
			var qd := Vector2(qm.pos.x - me.x, qm.pos.z - me.z)
			var a := wrapf(atan2(qd.x, -qd.y) - heading, -PI, PI)
			var qedge := absf(a) > half
			var qx := cx + clampf(a, -half, half) * px_per_rad
			WorldMapScreen.draw_quest_mark(self, Vector2(qx, r.end.y + 14), 0.8, 0.45 if qedge else 1.0)
			if absf(a) < deg_to_rad(12.0):
				UiStyle.text(self, Vector2(qx - 40, r.end.y + 38), "%d m" % roundi(qd.length()), 12,
					QuestMarkers.GOLD.lightened(0.2), HORIZONTAL_ALIGNMENT_CENTER, 80)
		# Centre notch.
		draw_line(Vector2(cx, r.position.y + 3), Vector2(cx, r.position.y + 9), UiStyle.CREAM, 2.0)

	func _find_markers() -> void:
		_markers.clear()
		var stages := get_tree().root.find_children("*", "MapStage", true, false)
		for node in get_tree().get_nodes_in_group(&"climb_faces"):
			var face := node as Node3D
			if face == null:
				continue
			# "place": the stage it belongs to, which is what you visit.
			var place := ""
			for st in stages:
				if (st as Node).is_ancestor_of(face):
					place = str(st.get("stage_name"))
			_markers.append({"node": face, "name": str(face.get("route_name")), "place": place,
				"extraction": bool(face.get("is_extraction"))})
		for st in stages:
			var has_face := false
			for mk in _markers:
				if (st as Node).is_ancestor_of(mk.node):
					has_face = true
			if not has_face:
				_markers.append({"node": st, "name": str(st.get("stage_name")), "place": str(st.get("stage_name")),
					"extraction": false})

	# Bottom-right: health and stamina.
	func _draw_vitals() -> void:
		var m := VitalsHud.MARGIN
		var r := Rect2(size.x - m - 320, size.y - m - 96, 320, 96)
		draw_style_box(UiStyle.panel(), r)
		var hurt = Autoloads.vitals().is_injured() and fmod(_t, 1.0) < 0.5
		var hcol := UiStyle.HEALTH.lightened(0.25) if hurt else UiStyle.HEALTH
		_row(r.position + Vector2(0, 6), "ui_health", "HEALTH", "%d" % ceili(Autoloads.vitals().health),
			Autoloads.vitals().health_ratio(), hcol, UiStyle.HEALTH_DARK, _ghost)
		var scol = UiStyle.STAMINA.darkened(0.35) if Autoloads.vitals().exhausted else UiStyle.STAMINA
		_row(r.position + Vector2(0, 50), "ui_stamina", "STAMINA", "%d" % ceili(Autoloads.vitals().stamina),
			Autoloads.vitals().stamina_ratio(), scol, UiStyle.STAMINA_DARK)
		if Autoloads.vitals().stamina_bonus > 0.5:
			# Bonus stamina from good food: a pale blue number and a thin bar over the bar.
			var bx := r.position.x + 50.0
			var by := r.position.y + 50.0
			var bt = "+%d" % ceili(Autoloads.vitals().stamina_bonus)
			UiStyle.text(self, Vector2(bx + 256.0 - 34.0 - UiStyle.text_width(bt, 15), by + 19.0), bt, 15, BONUS_COL)
			var frac = clampf(Autoloads.vitals().stamina_bonus / Autoloads.vitals().tuning.bonus_stamina_max, 0.0, 1.0)
			draw_rect(Rect2(bx, by + 21.0, 256.0 * frac, 3.0), BONUS_COL)
		# Status chip above the card.
		var chip := ""
		var col := UiStyle.HEALTH
		if Autoloads.vitals().is_downed:
			chip = ""
		elif Autoloads.vitals().exhausted:
			chip = "EXHAUSTED  walk it off"
			col = UiStyle.STAMINA
		elif Autoloads.vitals().is_injured():
			chip = "INJURED  H to bandage up"
		elif Autoloads.vitals().is_heavy():
			chip = "HEAVY PACK  no sprinting"
			col = UiStyle.ORANGE
		elif Autoloads.vitals().second_wind_left > 0.0:
			chip = "SECOND WIND  %ds" % ceili(Autoloads.vitals().second_wind_left)
			col = BONUS_COL
		if chip != "":
			var cw := UiStyle.text_width(chip, 13) + 22
			var cr := Rect2(Vector2(r.end.x - cw, r.position.y - 32), Vector2(cw, 24))
			draw_style_box(UiStyle.panel(Color(col, 0.92), 12, Color(0, 0, 0, 0)), cr)
			draw_string(UiStyle.font(), cr.position + Vector2(11, 17), chip, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiStyle.INK)

	func _row(at: Vector2, icon_name: String, label: String, value: String, ratio: float,
			col: Color, back: Color, ghost := 0.0) -> void:
		draw_texture_rect(UiStyle.icon(icon_name), Rect2(at + Vector2(12, 8), Vector2(28, 28)), false)
		UiStyle.text(self, at + Vector2(50, 18), label, 11, UiStyle.MUTED)
		UiStyle.text(self, at + Vector2(50, 19), value, 15, UiStyle.CREAM, HORIZONTAL_ALIGNMENT_RIGHT, 256)
		UiStyle.bar(self, Rect2(at + Vector2(50, 25), Vector2(256, 11)), ratio, col, Color(back, 0.85), ghost)

	# Bottom-centre: the 5-slot belt (keys 1-5, mouse wheel).
	func _draw_hotbar() -> void:
		var s := 64.0
		var gap := 8.0
		var n := InvIds.BELT_SLOTS
		var r := _hotbar_rect()
		draw_style_box(UiStyle.panel(), r)
		var belt = Autoloads.inventory().slots(InvIds.BELT)
		var pc: Node = null
		if is_instance_valid(hud.combat_world):
			pc = hud.combat_world.get("player_combat")
		for i in n:
			var sr := Rect2(r.position.x + 10 + i * (s + gap), r.position.y + 10, s, s)
			_slot(sr, i, belt[i], pc)
		# Name and how to use the item you just picked (or hover), above the bar, then it fades.
		var shown = _hover if _hover >= 0 else Autoloads.inventory().selected
		var alpha := 1.0 if _hover >= 0 else clampf(_name_t / NAME_FADE, 0.0, 1.0)
		var held: Dictionary = belt[shown] if shown >= 0 else {}
		if not held.is_empty() and alpha > 0.0:
			var info := ItemDB.info(held.id)
			var line := ItemDB.display_name(held.id)
			if info.has("hint"):
				line += "  ·  " + str(info.hint)
			UiStyle.text(self, Vector2(r.position.x, r.position.y - 10), line, 14, Color(UiStyle.CREAM, alpha),
				HORIZONTAL_ALIGNMENT_CENTER, r.size.x)

	func _hotbar_rect() -> Rect2:
		var s := 64.0
		var gap := 8.0
		var n := InvIds.BELT_SLOTS
		var w := n * (s + gap) - gap + 20.0
		return Rect2((size.x - w) * 0.5, size.y - VitalsHud.MARGIN - s - 20, w, s + 20)

	## Restarts the name timer when the slot or its item changes; finds the hovered slot.
	func _track_selection(delta: float) -> void:
		var belt = Autoloads.inventory().slots(InvIds.BELT)
		var id: StringName = belt[Autoloads.inventory().selected].get("id", &"") if Autoloads.inventory().selected >= 0 else &""
		if Autoloads.inventory().selected != _seen_slot or id != _seen_item:
			_seen_slot = Autoloads.inventory().selected
			_seen_item = id
			_name_t = NAME_SECONDS
		_name_t = maxf(_name_t - delta, 0.0)
		_hover = -1
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			var r := _hotbar_rect()
			var m := get_local_mouse_position()
			for i in InvIds.BELT_SLOTS:
				if Rect2(r.position.x + 10 + i * 72.0, r.position.y + 10, 64.0, 64.0).has_point(m):
					_hover = i

	func _slot(r: Rect2, i: int, d: Dictionary, pc: Node) -> void:
		var active = i == Autoloads.inventory().selected
		var fill := Color(1, 1, 1, 0.1) if active else Color(1, 1, 1, 0.04)
		var st := UiStyle.panel(fill, 10, UiStyle.STAMINA if active else Color(1, 1, 1, 0.1))
		st.set_border_width_all(2 if active else 1)
		draw_style_box(st, r)
		UiStyle.text(self, r.position + Vector2(6, 14), str(i + 1), 11, UiStyle.STAMINA if active else UiStyle.MUTED)
		if d.is_empty():
			return
		var info := ItemDB.info(d.id)
		var n := int(d.count)
		var label := "x%d" % n if n > 1 else ""
		var empty := false
		# Rocks and flares: the live count from combat.
		if pc != null and info.has("hud_count"):
			if pc.has_method("hud_label"):
				label = pc.hud_label(str(info.hud_count))  # guns: mag / reserve
				empty = pc.hud_empty(str(info.hud_count))
			else:
				var have := int(pc.get(str(info.hud_count)))
				label = "%d/%d" % [have, int(Autoloads.vitals().tuning.rocks_max if info.hud_count == "rocks" else Autoloads.vitals().tuning.gun_ammo)]
				empty = have <= 0
		draw_texture_rect(UiStyle.item_icon(d.id), r.grow(-11), false, Color(1, 1, 1, 0.35 if empty else 1.0))
		if label != "":
			UiStyle.text(self, Vector2(r.position.x + 4, r.end.y - 5), label, 12,
				UiStyle.MUTED if empty else UiStyle.CREAM, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 8)
