class_name DayNight
extends Node
## The day-night cycle. Moves the sun and moon across the sky, tints the sky,
## fog and ambient light, and switches on every NightLight (lanterns, rival
## headlamps, camp fires) after dark. Made by Canyon next to its sun.
##
## The clock is static, so it carries over between scenes and runs.
## Hours: 0 is midnight, 6 sunrise, 12 noon, 18 sunset.

signal period_changed(period: String)

const SKY_SHADER := preload("res://scripts/daynight/night_sky.gdshader")

## Hour of day (0-24). -1 means "not started": the first DayNight sets it.
static var hour := -1.0
## When the clock last ran (msec). Time keeps passing while you are in Base Camp or a
## menu, so riding out at a different time of day starts the trip at that time of day.
static var _stamp_msec := 0

var tuning: Tuning = preload("res://tuning/tuning.tres")
var env: Environment
var sun: DirectionalLight3D
var sky_material: ShaderMaterial
var moon: DirectionalLight3D

## 0 in full daylight, 1 in the dead of night.
var night := 0.0
## 0 to 1: how deep in the storm the player is (thickens the fog).
var storm := 0.0
## How much of the dawn/dusk glow there is (0 to 1).
var twilight := 0.0

var _base := {}
var _period := ""
var _sky_t := 0.0
var _flicker_t := 0.0
var _clock: Label


func _ready() -> void:
	add_to_group(&"day_night")
	if hour < 0.0:
		hour = tuning.start_hour
	elif _stamp_msec > 0 and tuning.day_cycle_enabled:
		hour = advanced_hour(hour, (Time.get_ticks_msec() - _stamp_msec) / 1000.0, tuning.day_length_minutes)
	_stamp_msec = Time.get_ticks_msec()
	_base = {
		"ambient": env.ambient_light_energy,
		"fog_color": env.fog_light_color,
		"fog_density": env.fog_density,
		"sun_color": sun.light_color,
		"sun_energy": sun.light_energy,
	}
	moon = DirectionalLight3D.new()
	moon.name = "Moon"
	moon.light_color = Color("9fb6ff")
	moon.shadow_enabled = false  # a second shadow map for faint light isn't worth it
	moon.light_energy = 0.0
	add_child(moon)
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	_clock = Label.new()
	_clock.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_clock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_clock.offset_right = -20
	_clock.offset_top = 108
	_clock.add_theme_font_size_override("font_size", 15)
	_clock.add_theme_color_override("font_color", Color("fff3e0"))
	_clock.add_theme_color_override("font_outline_color", Color(0.2, 0.1, 0.05, 0.9))
	_clock.add_theme_constant_override("outline_size", 6)
	_clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_clock)
	_apply(true)
	var flies := Fireflies.new()
	flies.name = "Fireflies"
	flies.day_night = self
	add_child(flies)


## The hour after `seconds` of real time have passed away from the canyon.
static func advanced_hour(from_hour: float, seconds: float, day_minutes: float) -> float:
	if day_minutes <= 0.0 or seconds <= 0.0:
		return from_hour
	return fposmod(from_hour + seconds * 24.0 / (day_minutes * 60.0), 24.0)


func _exit_tree() -> void:
	_stamp_msec = Time.get_ticks_msec()
	ClimbWatch.clock_hours = -1.0  # no cycle in the next scene: hide the slot


func _process(delta: float) -> void:
	_stamp_msec = Time.get_ticks_msec()
	if tuning.day_cycle_enabled and tuning.day_length_minutes > 0.0:
		hour = fposmod(hour + delta * 24.0 / (tuning.day_length_minutes * 60.0), 24.0)
	if Input.is_action_just_pressed(&"time_skip"):
		hour = fposmod(hour + 3.0, 24.0)
	_apply(false)
	ClimbWatch.clock_hours = hour  # the climbing watch shows the sun or moon and the time
	_flicker(delta)
	_clock.visible = tuning.show_clock
	_clock.text = "%s  %s" % [clock_text(), _period.capitalize()]


## How high the sun is: 1 at noon, 0 at sunrise and sunset, -1 at midnight.
static func sun_height(h: float) -> float:
	return -cos(h / 24.0 * TAU)


## 0 by day, 1 by night, for an hour of the day.
static func night_amount(h: float) -> float:
	return 1.0 - smoothstep(-0.3, 0.1, sun_height(h))


## For the HUD (the climbing watch): "07:30".
static func clock_text() -> String:
	var h := maxf(hour, 0.0)
	return "%02d:%02d" % [int(h), int(fposmod(h, 1.0) * 60.0)]


## For the HUD: "day", "dusk", "night" or "dawn".
static func period_name() -> String:
	var n := night_amount(maxf(hour, 0.0))
	if n < 0.2:
		return "day"
	if n < 0.8:
		return "dusk" if hour > 12.0 else "dawn"
	return "night"


static func is_night() -> bool:
	return hour >= 0.0 and night_amount(hour) > 0.5


func _apply(force: bool) -> void:
	var e := sun_height(hour)
	night = night_amount(hour)
	var day := 1.0 - night
	twilight = clampf(1.0 - absf(e) / 0.3, 0.0, 1.0)
	var period := "night"
	if night < 0.2:
		period = "day"
	elif night < 0.8:
		period = "dusk" if hour > 12.0 else "dawn"
	if period != _period:
		_period = period
		if not force:
			period_changed.emit(period)

	# Sun: arcs east to west, low at the ends, dark once it's down.
	var elev := lerpf(6.0, 55.0, clampf(e, 0.0, 1.0))
	sun.rotation_degrees = Vector3(-elev, 55.0 + (hour - 12.0) * 9.0, 0.0)
	var warm := Color("ff9a55")
	sun.light_color = (_base.sun_color as Color).lerp(warm, twilight * 0.7)
	sun.light_energy = _base.sun_energy * smoothstep(-0.05, 0.25, e)
	sun.visible = sun.light_energy > 0.01
	# Moon: opposite the sun.
	moon.rotation_degrees = Vector3(-lerpf(8.0, 50.0, clampf(-e, 0.0, 1.0)), 55.0 + (hour - 12.0) * 9.0 + 180.0, 0.0)
	moon.light_energy = tuning.moonlight * smoothstep(-0.05, 0.3, -e)
	moon.visible = moon.light_energy > 0.005

	# Ambient: the sky's own light by day, a cool blue wash by night.
	env.ambient_light_color = Color("5d73b8")
	env.ambient_light_sky_contribution = lerpf(1.0, 0.25, night)
	var amb: float = lerpf(_base.ambient, tuning.night_ambient, night)
	# Caves: Underground tells us how far down we are and we dim everything.
	var k := _underground_k()
	env.ambient_light_energy = amb * k
	env.background_energy_multiplier = k
	sun.light_energy *= k
	moon.light_energy *= k
	# Fog takes the sky's colour: orange at the ends of the day, deep blue at night.
	var fog_day: Color = (_base.fog_color as Color).lerp(Color("ff9d68"), twilight * 0.5)
	env.fog_light_color = fog_day.lerp(Color("0d1530"), night)
	env.fog_light_energy = k * lerpf(1.0, 0.7, night)
	env.fog_density = _base.fog_density * lerpf(1.0, tuning.night_fog_boost, night) * (1.0 + storm * 2.5)
	env.fog_light_color = env.fog_light_color.lerp(Color("5b5249"), storm * 0.7)

	_sky_t -= get_process_delta_time()
	if force or _sky_t <= 0.0:
		_sky_t = 0.1
		_update_sky(e)


func _update_sky(e: float) -> void:
	if sky_material == null:
		return
	sky_material.set_shader_parameter(&"day_amount", 1.0 - night)
	sky_material.set_shader_parameter(&"twilight", twilight)
	sky_material.set_shader_parameter(&"stars", clampf(night * 1.3 - 0.15, 0.0, 1.0) * tuning.star_brightness)
	sky_material.set_shader_parameter(&"moon_dir", moon.global_basis.z)
	sky_material.set_shader_parameter(&"moon_amount", smoothstep(-0.05, 0.3, -e))


func _underground_k() -> float:
	var u := get_tree().get_first_node_in_group(&"underground_fx") as Underground
	if u == null:
		return 1.0
	return lerpf(1.0, tuning.underground_light, u.dark)


## Night lights fade in after dusk and flicker a little.
func _flicker(delta: float) -> void:
	_flicker_t -= delta
	if _flicker_t > 0.0:
		return
	_flicker_t = 0.07
	var amount := smoothstep(0.25, 0.6, night)
	for bulb in get_tree().get_nodes_in_group(&"night_bulbs"):
		(bulb as Node3D).visible = amount > 0.01
	for node in get_tree().get_nodes_in_group(NightLight.GROUP):
		var light := node as Light3D
		if light == null:
			continue
		var base: float = light.get_meta(&"night_energy", 1.0)
		var f: float = light.get_meta(&"night_flicker", 0.0)
		light.visible = amount > 0.01
		light.light_energy = base * amount * (1.0 - f * randf())
