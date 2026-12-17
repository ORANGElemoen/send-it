class_name LoadingScreen
extends CanvasLayer
## Autoload `Loading`: the screen shown between scenes (menu -> game, van to the
## canyon and back, tutorial -> Base Camp, tent, replay tutorial).
## Call Loading.go("res://scenes/x.tscn"). The scene loads on a background thread
## (ResourceLoader.load_threaded_request) behind a random piece of artwork, the
## VERTEX logo, a progress bar and a rotating tip.
##
## Backgrounds: every .png/.jpg/.webp in res://Vertex loading screens/ is a
## candidate, so new artwork is just dropped into that folder. Artwork only,
## no text or bars in the image; the UI is drawn here.

const ART_DIR := "res://Vertex loading screens"
const IMAGE_EXT: PackedStringArray = ["png", "jpg", "jpeg", "webp"]
const TUNING_PATH := "res://tuning/tuning.tres"
## Pictures made for one moment. They are never picked at random.
const ART_WORLD := ART_DIR + "/Loading Screen_Basecamp_to_World.png"
const ART_EXTRACTION := ART_DIR + "/Loading Screen_Extraction.png"
const ART_BASE_CAMP := ART_DIR + "/Loading Screen_Basecamp.png"
const ART_TENT := ART_DIR + "/Loading Screen_Basecamp_to_Tent.png"
const ART_TUTORIAL := ART_DIR + "/Loading Screen_Tutorial.png"
## Where each destination gets its own picture (unless a caller names one).
const ART_FOR_SCENE := {
	"res://scenes/base_camp.tscn": ART_BASE_CAMP,
	"res://scenes/tent_interior.tscn": ART_TENT,
	"res://scenes/getting_started.tscn": ART_TUTORIAL,
	"res://scenes/main.tscn": ART_WORLD,
}
const SPECIAL: PackedStringArray = [ART_WORLD, ART_EXTRACTION, ART_BASE_CAMP, ART_TENT, ART_TUTORIAL]
const FADE_IN := 0.2
const FADE_OUT := 0.35
const QUICK_HOLD := 0.4

const TIPS: PackedStringArray = [
	"Rest on ledges. Your grip only comes back when your feet are planted.",
	"Yellow holds are loose. Test them, or skip them.",
	"Press X to drive a piton in. It is your checkpoint on the way up.",
	"Pistol and rifle only work from solid ground. On the wall you have your axe.",
	"Stash what you can't afford to lose. A fallen backpack can be looted.",
	"Your two-slot climbing pouch is always safe.",
	"Rivals are racing you to the top. Don't stop to admire the view.",
	"Slabs cost less grip than walls. Overhangs cost the most.",
	"Press M for the world map, and plant a marker where you want to go.",
	"Finish the route and reach the extraction point to bring your loot home.",
]

signal finished(path: String)


## What scenes call: LoadingScreen.go_to(get_tree(), path). Goes through the
## autoload by path so class_name scripts compile in headless tests.
static func go_to(tree: SceneTree, path: String, quick: bool = false, art: String = "") -> void:
	var node := tree.root.get_node_or_null(^"Loading")
	if node != null:
		node.call(&"go", path, quick, art)
	else:
		tree.change_scene_to_file(path)

var active: bool = false
var tips: PackedStringArray = TIPS
## Share of the bar for reading the scene file; the world build fills the rest.
const LOAD_SHARE := 0.25
var min_seconds: float = 1.6
var tip_seconds: float = 5.0

var _root: Control
var _art: TextureRect
var _bar: ProgressBar
var _tip: Label
var _path := ""
var _hold := 0.0
var _elapsed := 0.0
var _tip_time := 0.0
var _tip_index := 0
var _fading_out := false
var _building := false
var _build_target := 0.0
var _fade: Tween
var _serial := 0  # a new go() during the fade-out takes over
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	var tuning := load(TUNING_PATH) as Tuning
	if tuning != null:
		min_seconds = tuning.loading_min_seconds
		tip_seconds = tuning.loading_tip_seconds
	_build()
	_root.visible = false
	set_process(false)


## Start loading `path` behind the loading screen, then switch to it.
## art = a specific picture (e.g. ART_EXTRACTION). Empty uses the destination's own
## picture (ART_FOR_SCENE), or a random one for quick same-scene reloads.
## quick = a short hop (a tent door): it holds the screen only briefly.
func go(path: String, quick: bool = false, art: String = "") -> void:
	if active and not _fading_out:
		return  # already loading something
	_serial += 1
	# An older go() may have died mid-build: don't stay stuck in the build state.
	_building = false
	active = true
	_path = path
	_hold = QUICK_HOLD if quick else min_seconds
	_elapsed = 0.0
	_tip_time = 0.0
	_fading_out = false
	if art == "" and not quick:
		art = ART_FOR_SCENE.get(path, "")
	_art.texture = (load(art) as Texture2D) if art != "" and ResourceLoader.exists(art) else pick_art()
	_tip_index = _rng.randi() % maxi(tips.size(), 1)
	_show_tip()
	_bar.value = 0.0
	_root.modulate.a = 0.0
	_root.visible = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _fade != null:
		_fade.kill()
	_fade = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade.tween_property(_root, "modulate:a", 1.0, FADE_IN)
	ResourceLoader.load_threaded_request(path)
	set_process(true)


## The pictures that can be picked at random: everything in ART_DIR except the
## logo file and the pictures made for one moment. (Falls back to all pictures
## if that leaves nothing.)
func art_paths() -> PackedStringArray:
	var all := _all_images()
	var out := PackedStringArray()
	for p in all:
		if not p in SPECIAL:
			out.append(p)
	return out if not out.is_empty() else all


func _all_images() -> PackedStringArray:
	var out := PackedStringArray()
	var dir := DirAccess.open(ART_DIR)
	if dir == null:
		return out
	for f in dir.get_files():
		# Exported builds list "x.png.import"/"x.png.remap"; strip to the real path.
		var name := f.trim_suffix(".import").trim_suffix(".remap")
		var full := ART_DIR + "/" + name
		if name.get_extension().to_lower() in IMAGE_EXT and not "logo" in name.to_lower() and not full in out:
			out.append(full)
	out.sort()
	return out


func pick_art() -> Texture2D:
	var paths := art_paths()
	while not paths.is_empty():
		var i := _rng.randi() % paths.size()
		var tex := load(paths[i]) as Texture2D
		if tex != null:
			return tex
		paths.remove_at(i)
	return null


func current_tip() -> String:
	return _tip.text


func _process(delta: float) -> void:
	if _building:
		_bar.value = lerpf(_bar.value, _build_target * 100.0, minf(delta * 8.0, 1.0))
		return
	if not active or _fading_out:
		return
	_elapsed += delta
	_tip_time += delta
	if _tip_time >= tip_seconds:
		_tip_time = 0.0
		_tip_index = (_tip_index + 1) % maxi(tips.size(), 1)
		_show_tip()
	var progress: Array = []
	var status := ResourceLoader.load_threaded_get_status(_path, progress)
	var shown := float(progress[0]) if not progress.is_empty() else 0.0
	# The bar also fills with time, so it never sits dead while we hold for min_seconds.
	var timed := clampf(_elapsed / maxf(_hold, 0.01), 0.0, 1.0)
	# Reading the scene file is the first quarter of the bar; building the world is the rest.
	_bar.value = lerpf(_bar.value, minf(shown, timed) * LOAD_SHARE * 100.0, 0.25)
	if status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		push_warning("Loading: threaded load of %s failed, loading it directly" % _path)
		_switch(null)
	elif status == ResourceLoader.THREAD_LOAD_LOADED and _elapsed >= _hold:
		_switch(ResourceLoader.load_threaded_get(_path) as PackedScene)


func _switch(packed: PackedScene) -> void:
	_fading_out = true
	get_tree().paused = false
	if packed != null:
		get_tree().change_scene_to_packed(packed)
	else:
		get_tree().change_scene_to_file(_path)
	var done_path := _path
	var mine := _serial
	# Give the new scene a couple of frames to build before the screen lifts.
	await get_tree().process_frame
	await get_tree().process_frame
	if mine != _serial:
		return
	# A world that builds itself in slices: show its real progress and wait for it.
	var scene := get_tree().current_scene
	var terrain: Node = null
	if scene != null:
		var found := scene.find_children("*", "WorldTerrain", true, false)
		terrain = found[0] if not found.is_empty() else null
	if terrain != null and bool(terrain.get("building")):
		_building = true
		_build_target = LOAD_SHARE
		set_process(true)
		terrain.connect(&"progress", func(f: float, _t: String) -> void:
			_build_target = lerpf(LOAD_SHARE, 1.0, f))
		await terrain.built
		# Then the scene's own wiring (main.gd sets _wired when it is done).
		var guard := 0
		while scene != null and is_instance_valid(scene) and scene.get("_wired") == false and guard < 900:
			guard += 1
			await get_tree().process_frame
		_build_target = 1.0
		await get_tree().process_frame
		await get_tree().process_frame
		_bar.value = 100.0
		_building = false
		if mine != _serial:
			return
	else:
		_bar.value = 100.0
	_fade = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade.tween_property(_root, "modulate:a", 0.0, FADE_OUT)
	await _fade.finished
	if mine != _serial:
		return  # a newer go() owns the screen now
	_root.visible = false
	active = false
	set_process(false)
	finished.emit(done_path)


func _show_tip() -> void:
	_tip.text = "TIP  " + (tips[_tip_index] if not tips.is_empty() else "")


func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP  # eats clicks while loading
	_root.theme = MenuStyle.theme()
	add_child(_root)

	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(black)

	_art = TextureRect.new()
	_art.name = "Art"
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_art)

	# Shade along the foot so the bar and tip read on any picture.
	var grad := Gradient.new()
	grad.set_color(0, Color(0.08, 0.04, 0.06, 0.0))
	grad.set_color(1, Color(0.08, 0.04, 0.06, 0.85))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0.5, 0.55)
	gt.fill_to = Vector2(0.5, 1.0)
	var shade := TextureRect.new()
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)

	var logo := TextureRect.new()
	logo.name = "Logo"
	logo.texture = VertexLogo.TEXTURE
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(110, 110)
	logo.set_anchors_preset(Control.PRESET_TOP_LEFT)
	logo.position = Vector2(60, 40)
	logo.size = Vector2(110, 110)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(logo)
	var title := MenuStyle.label("VERTEX", 64, Color("fff3e0"))
	title.add_theme_color_override(&"font_outline_color", Color(0.35, 0.12, 0.05, 0.9))
	title.add_theme_constant_override(&"outline_size", 8)
	title.position = Vector2(184, 62)
	_root.add_child(title)

	var loading := MenuStyle.label("Loading...", 22, Color("fff3e0"))
	loading.name = "LoadingLabel"
	loading.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	loading.position = Vector2(90, -150)
	_root.add_child(loading)

	_tip = MenuStyle.label("", 20, MenuStyle.ACCENT_SOFT)
	_tip.name = "Tip"
	_tip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_tip.offset_left = 90
	_tip.offset_right = -90
	_tip.offset_top = -115
	_tip.offset_bottom = -85
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_root.add_child(_tip)

	_bar = ProgressBar.new()
	_bar.name = "Bar"
	_bar.show_percentage = false
	_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bar.offset_left = 90
	_bar.offset_right = -90
	_bar.offset_top = -70
	_bar.offset_bottom = -60
	_root.add_child(_bar)
