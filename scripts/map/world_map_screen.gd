class_name WorldMapScreen
extends CanvasLayer
## M: the world map. A painted top-down view of the 1 km world (drawn from the
## terrain's height map), with only the places you have been to: stages,
## climbing routes, caves and trails appear once you have visited them. The
## extraction summit is always marked because it is the goal.
##
## Click the map to drop a pin, right-click a pin to remove it. Pins show on
## the compass and float in the world with their distance (MapData autoload).
## Wheel zooms, drag pans, Space centres on you.
##
## Also does the visiting: every half second it checks which place you are at.
## Added by Expedition.attach in any scene that has a WorldTerrain.

## Map size in pixels: one pixel per terrain cell (2 m).
const TEX := WorldTerrain.CELLS
const ZOOM_MIN := 1.0
const ZOOM_MAX := 6.0
const PAPER := Color("f4e4c6")
const INK := Color("4a2c22")

## True while any world map is open, so clicks don't grab the mouse.
static var any_open := false

var player: Player
var terrain: WorldTerrain
var stages: MapStages
var is_open := false

var _root: Control
var _view: MapView
var _side: VBoxContainer
var _pins_list: VBoxContainer
var _quests_list: VBoxContainer
var _found_label: Label
var _world_pins: WorldPins
var _visit_t := 0.0
var _texture: Texture2D
var _image: Image
var _paint_task := -1


func _ready() -> void:
	layer = 9
	any_open = false
	_build()
	_root.visible = false
	_world_pins = WorldPins.new()
	_world_pins.screen = self
	_world_pins.set_anchors_preset(Control.PRESET_FULL_RECT)
	_world_pins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pins_layer := CanvasLayer.new()
	pins_layer.layer = 4
	pins_layer.add_child(_world_pins)
	add_child(pins_layer)
	data().changed.connect(_refresh_side)
	# Paint the map in the background so opening it is instant.
	if terrain != null:
		_paint_task = WorkerThreadPool.add_task(func() -> void: _image = WorldMapScreen.paint(terrain))


## The MapData autoload (reached by path so tests compile without autoloads).
func data() -> MapMemory:
	return get_node(^"/root/MapData") as MapMemory


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"world_map"):
		if not is_open and InventoryScreen.any_open:
			return
		toggle()
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed(&"free_mouse"):
		toggle()
		get_viewport().set_input_as_handled()
	elif is_open and event is InputEventKey and event.pressed and (event as InputEventKey).physical_keycode == KEY_SPACE:
		_view.centre_on_player()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	is_open = not is_open
	any_open = is_open
	if is_open:
		_ensure_texture()
		# A square map as tall as the screen allows.
		var side := clampf(_root.get_viewport_rect().size.y - 80.0, 360.0, 1400.0)
		_view.custom_minimum_size = Vector2(side, side)
		_view.centre_on_player()
		_refresh_side()
	_root.visible = is_open
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_open else Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if _paint_task >= 0 and WorkerThreadPool.is_task_completed(_paint_task):
		WorkerThreadPool.wait_for_task_completion(_paint_task)
		_paint_task = -1
	_visit_t -= delta
	if _visit_t <= 0.0:
		_visit_t = 0.5
		check_visits()
	if is_open:
		_view.queue_redraw()
	_world_pins.queue_redraw()


# --- Places ------------------------------------------------------------------

## Every place the map knows about: {"name", "pos" (Vector3), "kind", "radius"}.
## kind is "stage", "cave", "route" (a cliff route stage) or "extraction".
func places() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if stages == null:
		return list
	for s in stages.stages():
		var kind := "stage"
		if s is Cave:
			kind = "cave"
		elif s.has_method(&"summit_point"):
			kind = "extraction"
		elif s is RouteWall:
			kind = "route"
		list.append({"name": s.stage_name, "pos": s.global_position, "kind": kind, "radius": s.radius, "node": s})
	return list


## Marks the place you are standing at (and any trail you are on) as visited.
func check_visits() -> void:
	if not is_instance_valid(player):
		return
	var p := player.global_position
	for pl in places():
		var at: Vector3 = pl.pos
		if Vector2(p.x - at.x, p.z - at.z).length() < float(pl.radius) + MapMemory.VISIT_MARGIN \
				and absf(p.y - at.y) < 40.0:
			data().visit(pl.name)
	if terrain != null:
		var t := terrain.trail_at(p.x, p.z, 2.0)
		if t >= 0:
			data().visit(trail_key(t))


static func trail_key(index: int) -> String:
	return "trail:%d" % index


## Shown on the map (and the compass): visited, or the extraction goal.
func is_known(place: Dictionary) -> bool:
	return place.kind == "extraction" or data().is_visited(place.name)


# --- The painted map ---------------------------------------------------------

func _ensure_texture() -> void:
	if _texture != null or terrain == null:
		return
	if _paint_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_paint_task)
		_paint_task = -1
	if _image == null:
		_image = paint(terrain)
	_texture = ImageTexture.create_from_image(_image)


func _exit_tree() -> void:
	if _paint_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_paint_task)
		_paint_task = -1


## Paints the terrain as a warm, hand-drawn style map: hill shading, a colour
## per mountain level, contour lines, darker cliffs and the forest as dots.
static func paint(t: WorldTerrain) -> Image:
	var n := TEX
	var row := WorldTerrain.CELLS + 1
	var h := t.heights
	var bytes := PackedByteArray()
	bytes.resize(n * n * 3)
	var light := Vector3(-0.55, 0.75, -0.4).normalized()
	var level_cols: Array[Color] = [Color("e5bd8c"), Color("eecb9e"), Color("f5d9b1"), Color("fbe8c8")]
	var valley := Color("cdbb84")
	var ridge := Color("a8694a")
	var cliff := Color("c0643f")
	for j in n:
		for i in n:
			var k := j * row + i
			var hc := h[k]
			var hl := h[k - 1] if i > 0 else hc
			var hr := h[k + 1]
			var hu := h[k - row] if j > 0 else hc
			var hd := h[k + row]
			var nrm := Vector3(hl - hr, 2.0 * WorldTerrain.CELL, hu - hd).normalized()
			var shade := clampf(nrm.dot(light), 0.0, 1.0)
			var steep := 1.0 - nrm.y
			var x := WorldTerrain.CENTER.x - WorldTerrain.SIZE * 0.5 + i * WorldTerrain.CELL
			var z := WorldTerrain.CENTER.y - WorldTerrain.SIZE * 0.5 + j * WorldTerrain.CELL
			var col := valley
			var on_ridge := t.edge_distance(x, z) < WorldTerrain.RIDGE_FOOT + 5.0 and hc > 12.0
			if on_ridge:
				col = ridge.lerp(Color("c98a62"), clampf(hc / WorldTerrain.RIDGE_HEIGHT, 0.0, 1.0))
			else:
				for li in WorldTerrain.LEVELS.size():
					if hc > WorldTerrain.LEVELS[li].y - 6.0:
						col = level_cols[li]
			col = col.lerp(cliff, smoothstep(0.25, 0.6, steep))
			col = col * (0.72 + 0.4 * shade)
			# Contour every 10 m, a bit darker.
			if floori(hc / 10.0) != floori(hr / 10.0) or floori(hc / 10.0) != floori(hd / 10.0):
				col = col.darkened(0.12)
			var b := (j * n + i) * 3
			bytes[b] = clampi(int(col.r * 255.0), 0, 255)
			bytes[b + 1] = clampi(int(col.g * 255.0), 0, 255)
			bytes[b + 2] = clampi(int(col.b * 255.0), 0, 255)
	var img := Image.create_from_data(n, n, false, Image.FORMAT_RGB8, bytes)
	# Forest: small dark-green dots where the trees are thick.
	if t.forest != null:
		var tree := Color("6f8a45")
		for j in range(2, n - 2, 5):
			for i in range(2, n - 2, 5):
				var x := WorldTerrain.CENTER.x - WorldTerrain.SIZE * 0.5 + i * WorldTerrain.CELL
				var z := WorldTerrain.CENTER.y - WorldTerrain.SIZE * 0.5 + j * WorldTerrain.CELL
				if t.forest.density_at(x, z) > 0.35 and t.height_at(x, z) < WorldTerrain.RIDGE_HEIGHT * 0.5:
					var oi := i + (j * 7) % 3 - 1
					for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, -1)]:
						var px := clampi(oi + d.x, 0, n - 1)
						var py := clampi(j + d.y, 0, n - 1)
						img.set_pixel(px, py, img.get_pixel(px, py).lerp(tree, 0.7))
	img.generate_mipmaps()
	return img


# --- Layout ------------------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.04, 0.08, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 28)
	row.add_theme_constant_override("separation", 20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_root.add_child(row)

	var frame := PanelContainer.new()
	var st := UiStyle.panel(Color("3a2620"), 16, Color(PAPER, 0.35))
	st.set_content_margin_all(10)
	st.shadow_color = Color(0, 0, 0, 0.45)
	st.shadow_size = 22
	frame.add_theme_stylebox_override("panel", st)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(frame)
	_view = MapView.new()
	_view.screen = self
	_view.clip_contents = true
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_view.custom_minimum_size = Vector2(560, 560)
	frame.add_child(_view)

	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", UiStyle.panel(Color(0.085, 0.075, 0.13, 0.95), 16))
	side.custom_minimum_size = Vector2(280, 0)
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(side)
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", 10)
	side.add_child(_side)
	_side.add_child(_label("WORLD MAP", 24, UiStyle.CREAM))
	_found_label = _label("", 14, UiStyle.MUTED)
	_side.add_child(_found_label)
	_side.add_child(HSeparator.new())
	_side.add_child(_label("QUESTS", 15, QuestMarkers.GOLD))
	_quests_list = VBoxContainer.new()
	_quests_list.add_theme_constant_override("separation", 4)
	_side.add_child(_quests_list)
	_side.add_child(HSeparator.new())
	_side.add_child(_label("YOUR PINS", 15, UiStyle.STAMINA))
	_pins_list = VBoxContainer.new()
	_pins_list.add_theme_constant_override("separation", 4)
	_side.add_child(_pins_list)
	_side.add_child(HSeparator.new())
	var help := _label("Click  drop a pin\nRight-click  remove a pin\nWheel  zoom     Drag  move\nSpace  find yourself\nM or Esc  close", 13, UiStyle.MUTED)
	_side.add_child(help)


func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


func _refresh_side() -> void:
	if _pins_list == null:
		return
	var found := 0
	var total := 0
	for pl in places():
		if pl.kind == "extraction":
			continue
		total += 1
		if data().is_visited(pl.name):
			found += 1
	_found_label.text = "Places found: %d / %d" % [found, total]
	for c in _quests_list.get_children():
		c.queue_free()
	var marks := quest_marks()
	if marks.is_empty():
		_quests_list.add_child(_label("No quest spots right now.", 13, UiStyle.MUTED))
	for qm in marks:
		_quests_list.add_child(_label("?  %s    %d m" % [qm.title, roundi(ground_distance(qm.pos))], 15, QuestMarkers.GOLD.lightened(0.15)))
	for c in _pins_list.get_children():
		c.queue_free()
	var md := data()
	if md.markers.is_empty():
		_pins_list.add_child(_label("None yet. Click the map to mark\nloot, a route or a way up.", 13, UiStyle.MUTED))
	for i in md.markers.size():
		var p: Vector3 = md.markers[i].pos
		var d := 0.0
		if is_instance_valid(player):
			d = Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()
		var l := _label("●  Pin %d    %d m" % [i + 1, roundi(d)], 15, md.marker_color(i))
		_pins_list.add_child(l)


## A map pin: a coloured round head with a point at the bottom (at `tip`).
static func draw_pin(ci: CanvasItem, tip: Vector2, col: Color, s := 1.0) -> void:
	var head := tip - Vector2(0, 16 * s)
	ci.draw_colored_polygon(PackedVector2Array([tip, head + Vector2(-6.5 * s, 2 * s), head + Vector2(6.5 * s, 2 * s)]), INK)
	ci.draw_circle(head, 8.5 * s, INK)
	ci.draw_colored_polygon(PackedVector2Array([tip - Vector2(0, 2 * s), head + Vector2(-5 * s, 2 * s), head + Vector2(5 * s, 2 * s)]), col)
	ci.draw_circle(head, 7 * s, col)
	ci.draw_circle(head + Vector2(-2, -2) * s, 2.2 * s, Color(1, 1, 1, 0.55))


## A quest marker: a gold disc with a "?" (centred on `at`).
static func draw_quest_mark(ci: CanvasItem, at: Vector2, s := 1.0, alpha := 1.0) -> void:
	ci.draw_circle(at, 12.0 * s, Color(INK, alpha))
	ci.draw_circle(at, 10.0 * s, Color(QuestMarkers.GOLD, alpha))
	ci.draw_arc(at, 7.5 * s, PI * 1.05, PI * 2.0, 10, Color(1, 1, 1, 0.35 * alpha), 1.5 * s, true)
	UiStyle.text(ci, at + Vector2(-12, 6.5) * s, "?", int(18 * s), Color(INK, alpha), HORIZONTAL_ALIGNMENT_CENTER, 24.0 * s)


## Your active quests with a place (QuestMarkers).
func quest_marks() -> Array[Dictionary]:
	var bag: Dictionary = {}
	var inv := get_node_or_null(^"/root/Inventory")
	if inv != null:
		bag = inv.get(&"death_bag")
	return QuestMarkers.list(stages, get_node_or_null(^"/root/Quests"), bag)


## Distance on the ground (x, z) from the player.
func ground_distance(to: Vector3) -> float:
	if not is_instance_valid(player):
		return 0.0
	return Vector2(to.x - player.global_position.x, to.z - player.global_position.z).length()


# --- The map view ------------------------------------------------------------

class MapView extends Control:
	var screen: WorldMapScreen
	## World (x, z) at the middle of the view, and pixels per metre over the base fit.
	var centre := WorldTerrain.CENTER
	var zoom := 1.0
	var _press := Vector2(-1, -1)
	var _dragging := false
	var _hover := Vector2(-1, -1)

	func base_scale() -> float:
		return minf(size.x, size.y) / WorldTerrain.SIZE

	func to_screen(x: float, z: float) -> Vector2:
		return size * 0.5 + (Vector2(x, z) - centre) * base_scale() * zoom

	func to_world(p: Vector2) -> Vector2:
		return centre + (p - size * 0.5) / (base_scale() * zoom)

	func centre_on_player() -> void:
		if is_instance_valid(screen.player) and zoom > 1.01:
			var p := screen.player.global_position
			centre = Vector2(p.x, p.z)
		else:
			centre = WorldTerrain.CENTER
		_clamp()

	func _clamp() -> void:
		var half := WorldTerrain.SIZE * 0.5 * (1.0 - 1.0 / zoom)
		centre.x = clampf(centre.x, WorldTerrain.CENTER.x - half, WorldTerrain.CENTER.x + half)
		centre.y = clampf(centre.y, WorldTerrain.CENTER.y - half, WorldTerrain.CENTER.y + half)

	func _gui_input(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb != null and mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			var before := to_world(mb.position)
			zoom = clampf(zoom * (1.2 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.2), WorldMapScreen.ZOOM_MIN, WorldMapScreen.ZOOM_MAX)
			centre += before - to_world(mb.position)
			_clamp()
			accept_event()
		elif mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_press = mb.position
				_dragging = false
			else:
				if not _dragging and _press.x >= 0.0:
					var w := to_world(mb.position)
					screen.place_pin(w)
				_press = Vector2(-1, -1)
			accept_event()
		elif mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
			var w := to_world(mb.position)
			screen.remove_pin_near(w, 14.0 / (base_scale() * zoom))
			accept_event()
		var mm := event as InputEventMouseMotion
		if mm != null:
			_hover = mm.position
			if _press.x >= 0.0 and (_dragging or mm.position.distance_to(_press) > 6.0):
				_dragging = true
				centre -= mm.relative / (base_scale() * zoom)
				_clamp()

	func _draw() -> void:
		var tex := screen._texture
		var full := Rect2(Vector2.ZERO, size)
		draw_rect(full, Color("2b1d18"))
		if tex != null:
			var tl := to_screen(WorldTerrain.CENTER.x - WorldTerrain.SIZE * 0.5, WorldTerrain.CENTER.y - WorldTerrain.SIZE * 0.5)
			var side := WorldTerrain.SIZE * base_scale() * zoom
			draw_texture_rect(tex, Rect2(tl, Vector2(side, side)), false)
		_draw_grid()
		_draw_trails()
		_draw_places()
		_draw_quests()
		_draw_pins()
		_draw_player()
		_draw_scale_bar()
		# North arrow.
		var na := Vector2(size.x - 34, 40)
		draw_colored_polygon(PackedVector2Array([na + Vector2(0, -18), na + Vector2(9, 10), na + Vector2(0, 4), na + Vector2(-9, 10)]), WorldMapScreen.INK)
		UiStyle.text(self, na + Vector2(-20, 30), "N", 15, WorldMapScreen.INK, HORIZONTAL_ALIGNMENT_CENTER, 40)

	func _draw_grid() -> void:
		var col := Color(WorldMapScreen.INK, 0.12)
		var x0 := WorldTerrain.CENTER.x - WorldTerrain.SIZE * 0.5
		var z0 := WorldTerrain.CENTER.y - WorldTerrain.SIZE * 0.5
		for k in 11:
			var a := to_screen(x0 + k * 100.0, z0)
			var b := to_screen(x0 + k * 100.0, z0 + WorldTerrain.SIZE)
			draw_line(a, b, col, 1.0)
			a = to_screen(x0, z0 + k * 100.0)
			b = to_screen(x0 + WorldTerrain.SIZE, z0 + k * 100.0)
			draw_line(a, b, col, 1.0)

	func _draw_trails() -> void:
		var t := screen.terrain
		if t == null:
			return
		for i in WorldTerrain.TRAILS.size():
			if not screen.data().is_visited(WorldMapScreen.trail_key(i)):
				continue
			var pts := t.trail_points(i)
			for k in pts.size() - 1:
				if k % 2 == 0:
					draw_line(to_screen(pts[k].x, pts[k].y), to_screen(pts[k + 1].x, pts[k + 1].y), Color("6b3a24"), 3.0, true)

	func _draw_places() -> void:
		# Start clearing: where every expedition begins.
		var s := to_screen(0, 0)
		draw_circle(s, 6.0, WorldMapScreen.INK)
		draw_circle(s, 4.0, Color("fff3e0"))
		UiStyle.text(self, s + Vector2(-60, 22), "Start", 13, WorldMapScreen.INK, HORIZONTAL_ALIGNMENT_CENTER, 120)
		for pl in screen.places():
			if not screen.is_known(pl):
				continue
			var at: Vector3 = pl.pos
			var p := to_screen(at.x, at.z)
			var icon_name := "ui_height"
			var sz := 26.0
			match pl.kind:
				"extraction":
					icon_name = "ui_best"
					sz = 34.0
				"cave":
					icon_name = "geode"
			draw_circle(p, sz * 0.62, Color(WorldMapScreen.PAPER, 0.85))
			draw_arc(p, sz * 0.62, 0, TAU, 28, WorldMapScreen.INK, 1.5, true)
			draw_texture_rect(UiStyle.icon(icon_name), Rect2(p - Vector2(sz, sz) * 0.4, Vector2(sz, sz) * 0.8), false)
			var label: String = pl.name
			if pl.kind == "extraction":
				label = "EXTRACTION"
			_label_at(p + Vector2(0, sz * 0.62 + 15), label, 13)
			# The routes on this place, as a short bold line along the wall.
			var node: Node = pl.node
			for f in node.find_children("*", "ClimbFace", true, false):
				var face := f as ClimbFace
				var a := face.global_transform * Vector3(-face.width * 0.5, 0, 0)
				var b := face.global_transform * Vector3(face.width * 0.5, 0, 0)
				var col: Color = [Color("4fa36b"), Color("e0a030"), Color("d0453a")][clampi(face.grade - 1, 0, 2)]
				draw_line(to_screen(a.x, a.z), to_screen(b.x, b.z), col, 4.0, true)

	func _label_at(p: Vector2, text: String, fs: int) -> void:
		var w := UiStyle.text_width(text, fs) + 10
		draw_rect(Rect2(p - Vector2(w * 0.5, fs + 1), Vector2(w, fs + 7)), Color(WorldMapScreen.PAPER, 0.75))
		draw_string(UiStyle.font(), p - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, WorldMapScreen.INK)

	func _draw_quests() -> void:
		for qm in screen.quest_marks():
			var at: Vector3 = qm.pos
			var p := to_screen(at.x, at.z)
			var rad: float = qm.radius
			if rad > 0.0:
				var r := rad * base_scale() * zoom
				draw_circle(p, r, Color(QuestMarkers.GOLD, 0.14))
				draw_arc(p, r, 0, TAU, 40, Color(QuestMarkers.GOLD, 0.9), 2.0, true)
				draw_arc(p, r, 0, TAU, 40, Color(WorldMapScreen.INK, 0.5), 1.0, true)
			WorldMapScreen.draw_quest_mark(self, p, 1.2)
			_label_at(p + Vector2(0, 28), "%s  %d m" % [qm.title, roundi(screen.ground_distance(at))], 12)

	func _draw_pins() -> void:
		var md := screen.data()
		for i in md.markers.size():
			var at: Vector3 = md.markers[i].pos
			var p := to_screen(at.x, at.z)
			WorldMapScreen.draw_pin(self, p, md.marker_color(i), 1.2)
			_label_at(p + Vector2(0, 16), "%d m" % roundi(screen.ground_distance(at)), 12)
		# Where a click would drop the next pin.
		if _hover.x >= 0.0 and Rect2(Vector2.ZERO, size).has_point(_hover) and not _dragging:
			draw_arc(_hover, 5.0, 0, TAU, 16, Color(WorldMapScreen.INK, 0.6), 1.5, true)

	func _draw_player() -> void:
		var pl := screen.player
		if not is_instance_valid(pl):
			return
		var p := to_screen(pl.global_position.x, pl.global_position.z)
		var heading := 0.0
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var fwd := -cam.global_basis.z
			heading = atan2(fwd.x, -fwd.z)
		var pts := PackedVector2Array()
		for v: Vector2 in [Vector2(0, -14), Vector2(9, 9), Vector2(0, 4), Vector2(-9, 9)]:
			pts.append(p + v.rotated(heading))
		draw_circle(p, 16.0, Color(UiStyle.ORANGE, 0.25))
		var outline := pts.duplicate()
		outline.append(pts[0])
		draw_colored_polygon(pts, UiStyle.ORANGE)
		draw_polyline(outline, WorldMapScreen.INK, 2.0, true)

	func _draw_scale_bar() -> void:
		var px := 100.0 * base_scale() * zoom
		var at := Vector2(18, size.y - 22)
		draw_line(at, at + Vector2(px, 0), WorldMapScreen.INK, 3.0)
		draw_line(at + Vector2(0, -5), at + Vector2(0, 5), WorldMapScreen.INK, 2.0)
		draw_line(at + Vector2(px, -5), at + Vector2(px, 5), WorldMapScreen.INK, 2.0)
		draw_string(UiStyle.font(), at + Vector2(0, -8), "100 m", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, WorldMapScreen.INK)


func place_pin(world_xz: Vector2) -> void:
	var y := terrain.height_at(world_xz.x, world_xz.y) if terrain != null else 0.0
	data().add_marker(Vector3(world_xz.x, y, world_xz.y))


func remove_pin_near(world_xz: Vector2, reach: float) -> void:
	data().remove_marker(data().marker_near(world_xz.x, world_xz.y, reach))


# --- Pins floating in the world ---------------------------------------------

class WorldPins extends Control:
	var screen: WorldMapScreen

	func _draw() -> void:
		if screen.is_open or not is_instance_valid(screen.player):
			return
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return
		for qm in screen.quest_marks():
			var qat: Vector3 = qm.pos
			var qd := screen.ground_distance(qat)
			var qlift := qat + Vector3.UP * 4.0
			if qd < 12.0 or cam.is_position_behind(qlift):
				continue
			var qp := cam.unproject_position(qlift)
			qp.y = maxf(qp.y, 150.0)
			qp.x = clampf(qp.x, 30.0, size.x - 30.0)
			WorldMapScreen.draw_quest_mark(self, qp - Vector2(0, 8), 1.2)
			var qtxt := "%d m" % roundi(qd)
			draw_string_outline(UiStyle.font(), qp + Vector2(-50, 20), qtxt, HORIZONTAL_ALIGNMENT_CENTER, 100, 15, 6, Color(0.25, 0.12, 0.07, 0.9))
			draw_string(UiStyle.font(), qp + Vector2(-50, 20), qtxt, HORIZONTAL_ALIGNMENT_CENTER, 100, 15, QuestMarkers.GOLD.lightened(0.3))
		var md := screen.data()
		for i in md.markers.size():
			var at: Vector3 = md.markers[i].pos
			var d := screen.ground_distance(at)
			if d < 4.0:
				continue
			var lift := at + Vector3.UP * 3.0
			if cam.is_position_behind(lift):
				continue
			var p := cam.unproject_position(lift)
			# Keep clear of the compass and the top cards.
			p.y = maxf(p.y, 150.0)
			p.x = clampf(p.x, 30.0, size.x - 30.0)
			WorldMapScreen.draw_pin(self, p, md.marker_color(i), 1.3)
			var txt := "%d m" % roundi(d)
			draw_string_outline(UiStyle.font(), p + Vector2(-50, 20), txt, HORIZONTAL_ALIGNMENT_CENTER, 100, 15, 6, Color(0.25, 0.12, 0.07, 0.9))
			draw_string(UiStyle.font(), p + Vector2(-50, 20), txt, HORIZONTAL_ALIGNMENT_CENTER, 100, 15, Color("fff3e0"))
