class_name ClimbWatch
extends Control
## The climbing watch: one card at the top right that holds everything a climber
## would read off their wrist. Altitude, run time and best time, a GPS bearing,
## the time of day (sun or moon), the headlamp's battery, and a row of counters
## for the consumables you carry (flares, chalk, medkits, pitons).
## Drawn by Hud, which feeds it height_m, time_s and best_s each frame.
##
## Later gadgets plug in by adding a line to COUNTERS or a new row in _draw.

## Hours on the 24 h clock (0..24). The day-night cycle sets this; -1 hides the slot.
static var clock_hours := -1.0

## Items shown as counters when you carry any. Medkits add up the listed ids.
const COUNTERS: Array[Dictionary] = [
	{"ids": [&"flares"], "icon": &"flares", "tint": Color("ff8a4a")},
	{"ids": [&"chalk", &"liquid_chalk", &"chalk_bucket"], "icon": &"chalk", "tint": Color("e8e4d8")},
	{"ids": [&"bandage", &"first_aid"], "icon": &"first_aid", "tint": Color("ff5a4a")},
	{"ids": [&"pitons"], "icon": &"pitons", "tint": Color("9fb4c4")},
]

const WIDTH := 252.0
const PAD := 14.0
const DIRS: Array[String] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]

var height_m := 0.0
var time_s := 0.0
var best_s := 0.0

var _lamp: Headlamp
var _scan := 0.0


func _process(delta: float) -> void:
	# Cheap lookup: the lamp is added to the scene after the HUD.
	_scan -= delta
	if _scan <= 0.0 and not is_instance_valid(_lamp):
		_scan = 1.0
		_lamp = get_tree().get_first_node_in_group(&"headlamp") as Headlamp
	queue_redraw()


## Labels for the counters you have something of: [{icon, count, tint}].
static func counters() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var inv := (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"Inventory")
	if inv == null:
		return out
	for c in COUNTERS:
		var n := 0
		for id: StringName in c.ids:
			n += int(inv.call(&"carried_count", id))
		if n > 0:
			out.append({"icon": c.icon, "count": n, "tint": c.tint})
	return out


static func bearing_text(deg: float) -> String:
	var d := wrapf(deg, 0.0, 360.0)
	return "%s %03d°" % [DIRS[int(round(d / 45.0)) % 8], int(round(d)) % 360]


static func _fmt_time(t: float) -> String:
	return "%d:%04.1f" % [int(t) / 60, fmod(t, 60.0)]


static func clock_text(hours: float) -> String:
	var h := wrapf(hours, 0.0, 24.0)
	return "%02d:%02d" % [int(h), int((h - floorf(h)) * 60.0)]


func _draw() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var has_lamp := is_instance_valid(_lamp) and _lamp.has_lamp()
	var toast := _lamp.toast_text() if is_instance_valid(_lamp) else ""
	var chips := ClimbWatch.counters()
	var show_row := has_lamp or clock_hours >= 0.0
	var h := 92.0
	if show_row:
		h += 34.0
	if not chips.is_empty() or toast != "":
		h += 34.0
	var r := Rect2(size.x - 20.0 - WIDTH, 20.0, WIDTH, h)
	draw_style_box(UiStyle.panel(), r)
	# Altitude, big, with the GPS bearing on the right.
	draw_texture_rect(UiStyle.icon("ui_height"), Rect2(r.position + Vector2(PAD, 12), Vector2(34, 34)), false)
	var hs := "%.1f" % height_m
	UiStyle.text(self, r.position + Vector2(58, 44), hs, 32)
	UiStyle.text(self, r.position + Vector2(62 + UiStyle.text_width(hs, 32), 44), "m", 16, UiStyle.MUTED)
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var f := -cam.global_basis.z
		var deg := rad_to_deg(atan2(f.x, -f.z))
		UiStyle.text(self, r.position + Vector2(0, 26), ClimbWatch.bearing_text(deg), 12, UiStyle.TEAL.lightened(0.2),
			HORIZONTAL_ALIGNMENT_RIGHT, WIDTH - PAD)
		UiStyle.text(self, r.position + Vector2(0, 40), "GPS", 9, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_RIGHT, WIDTH - PAD)
	_rule(r, 56.0)
	draw_texture_rect(UiStyle.icon("ui_timer"), Rect2(r.position + Vector2(PAD, 62), Vector2(20, 20)), false)
	UiStyle.text(self, r.position + Vector2(40, 79), _fmt_time(time_s), 15)
	draw_texture_rect(UiStyle.icon("ui_best"), Rect2(r.position + Vector2(124, 62), Vector2(20, 20)), false)
	UiStyle.text(self, r.position + Vector2(150, 79), "--" if best_s <= 0.0 else _fmt_time(best_s), 15,
		UiStyle.STAMINA if best_s > 0.0 else UiStyle.MUTED)
	var y := 92.0
	if show_row:
		_rule(r, y)
		if clock_hours >= 0.0:
			_draw_clock(r.position + Vector2(PAD, y + 5.0))
		if has_lamp:
			_draw_lamp(Rect2(r.position + Vector2(104, y + 5.0), Vector2(WIDTH - 104.0 - PAD, 24)))
		y += 34.0
	if toast != "":
		_rule(r, y)
		UiStyle.text(self, r.position + Vector2(PAD, y + 22), toast, 12, UiStyle.ORANGE, HORIZONTAL_ALIGNMENT_LEFT, WIDTH - 2.0 * PAD)
	elif not chips.is_empty():
		_rule(r, y)
		var x := PAD
		var slot := (WIDTH - 2.0 * PAD) / float(COUNTERS.size())
		for c in chips:
			draw_texture_rect(UiStyle.item_icon(c.icon), Rect2(r.position + Vector2(x, y + 5), Vector2(24, 24)), false)
			UiStyle.text(self, r.position + Vector2(x + 27, y + 22), "%d" % c.count, 13, UiStyle.CREAM)
			x += slot


func _rule(r: Rect2, y: float) -> void:
	draw_line(r.position + Vector2(PAD, y), r.position + Vector2(WIDTH - PAD, y), UiStyle.LINE, 1.0)


## A little sun by day, a crescent moon by night, and the clock.
func _draw_clock(at: Vector2) -> void:
	var day := clock_hours >= 6.0 and clock_hours < 18.0
	var c := at + Vector2(12, 12)
	if day:
		draw_circle(c, 6.0, UiStyle.STAMINA)
		for i in 8:
			var a := TAU * i / 8.0
			draw_line(c + Vector2.from_angle(a) * 8.5, c + Vector2.from_angle(a) * 11.0, UiStyle.STAMINA, 1.6, true)
	else:
		draw_circle(c, 8.0, Color("cfd8ff"))
		draw_circle(c + Vector2(4, -3), 7.0, Color(0.1, 0.085, 0.15, 1.0))
	UiStyle.text(self, at + Vector2(30, 17), ClimbWatch.clock_text(clock_hours), 14)


## Headlamp: icon (glows when on), charge bar for the cell in use, total light left.
func _draw_lamp(r: Rect2) -> void:
	var on := _lamp.on
	var ic := Rect2(r.position, Vector2(24, 24))
	if on:
		draw_circle(ic.get_center(), 15.0, Color(1, 0.9, 0.6, 0.18))
	draw_texture_rect(UiStyle.item_icon(&"headlamp"), ic, false, Color(1, 1, 1, 1.0 if on else 0.5))
	var left := Headlamp.charge + _lamp.batteries() * _lamp.tuning.battery_seconds
	var low := left < 60.0
	var col := UiStyle.ORANGE if low else UiStyle.STAMINA
	var bar := Rect2(r.position + Vector2(30, 5), Vector2(r.size.x - 30.0, 7))
	UiStyle.bar(self, bar, clampf(Headlamp.charge / _lamp.tuning.battery_seconds, 0.0, 1.0), col, Color(col.darkened(0.6), 0.85))
	var txt := ("ON  " if on else "L  ") + "%d:%02d" % [int(left) / 60, int(left) % 60]
	UiStyle.text(self, r.position + Vector2(30, 22), txt, 11, UiStyle.CREAM if on else UiStyle.MUTED)
	UiStyle.text(self, r.position + Vector2(30, 22), "+%d" % _lamp.batteries(), 11, UiStyle.MUTED,
		HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 30.0)
