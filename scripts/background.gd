extends Node2D
## Builds the sky gradient and parallax mountain layers in code.
## Far peaks sink below you as you climb, which sells the height.

const LAYERS := [
	# scroll scale, colour, base y, peak height, seed
	[0.08, Color("3a3f6b"), 300.0, 900.0, 3],
	[0.18, Color("4f4a7a"), 420.0, 700.0, 5],
	[0.32, Color("6b5a8a"), 520.0, 520.0, 9],
]


func _ready() -> void:
	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -10
	add_child(sky_layer)
	var grad := Gradient.new()
	grad.set_color(0, Color("1d2140"))
	grad.set_color(1, Color("f0a07a"))
	grad.add_point(0.55, Color("b5658a"))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 256
	var rect := TextureRect.new()
	rect.texture = tex
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky_layer.add_child(rect)

	for spec in LAYERS:
		var p := Parallax2D.new()
		p.scroll_scale = Vector2(spec[0], spec[0])
		var m := MountainRange.new()
		m.color = spec[1]
		m.base_y = spec[2]
		m.peak_height = spec[3]
		m.seed_value = spec[4]
		p.add_child(m)
		add_child(p)


class MountainRange extends Node2D:
	var color := Color.WHITE
	var base_y := 300.0
	var peak_height := 600.0
	var seed_value := 1

	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var pts := PackedVector2Array()
		pts.append(Vector2(-4000, base_y + 4000))
		var x := -4000.0
		while x < 4000.0:
			pts.append(Vector2(x, base_y - rng.randf_range(0.2, 1.0) * peak_height))
			x += rng.randf_range(160, 420)
			pts.append(Vector2(x, base_y - rng.randf_range(0.0, 0.25) * peak_height))
			x += rng.randf_range(100, 260)
		pts.append(Vector2(4000, base_y + 4000))
		draw_colored_polygon(pts, color)
