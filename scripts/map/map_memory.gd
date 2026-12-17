class_name MapMemory
extends Node
## Autoload "MapData": what the player knows about the world, saved between runs.
##   visited   places (stages, routes, caves, trails) you have been to at least
##             once. The world map only draws those.
##   markers   pins you place on the map (M). They show on the map, on the
##             compass and floating in the world, each with its distance.
## Saved in user://map.cfg. Tests point `path` somewhere else first.

signal changed

## Most pins at once: placing one more removes the oldest.
const MAX_MARKERS := 6
## Pin colours, used in turn.
const MARKER_COLORS: Array[Color] = [Color("2ec4b6"), Color("f2c14e"), Color("ff6fae"), Color("7aa7ff"), Color("b6f25c"), Color("ffffff")]
## How close (metres, past a place's own radius) counts as having visited it.
const VISIT_MARGIN := 12.0

const SavePaths := preload("res://scripts/save_paths.gd")
var path := SavePaths.resolve("user://map.cfg")
var visited: Dictionary[String, bool] = {}
## Each marker: {"pos": Vector3, "color": int (index into MARKER_COLORS)}.
var markers: Array[Dictionary] = []

var _next_color := 0


func _ready() -> void:
	load_map()


func is_visited(place: String) -> bool:
	return visited.has(place)


## Marks a place as found. Returns true the first time.
func visit(place: String) -> bool:
	if place == "" or visited.has(place):
		return false
	visited[place] = true
	save_map()
	changed.emit()
	return true


func add_marker(pos: Vector3) -> int:
	if markers.size() >= MAX_MARKERS:
		markers.remove_at(0)
	markers.append({"pos": pos, "color": _next_color})
	_next_color = (_next_color + 1) % MARKER_COLORS.size()
	save_map()
	changed.emit()
	return markers.size() - 1


func remove_marker(index: int) -> void:
	if index < 0 or index >= markers.size():
		return
	markers.remove_at(index)
	save_map()
	changed.emit()


func clear_markers() -> void:
	markers.clear()
	save_map()
	changed.emit()


## Index of the marker nearest (x, z) within reach metres, or -1.
func marker_near(x: float, z: float, reach: float) -> int:
	var best := -1
	var best_d := reach
	for i in markers.size():
		var p: Vector3 = markers[i].pos
		var d := Vector2(p.x - x, p.z - z).length()
		if d <= best_d:
			best_d = d
			best = i
	return best


func marker_color(index: int) -> Color:
	return MARKER_COLORS[int(markers[index].color) % MARKER_COLORS.size()]


## Forget everything (new profile, tests).
func reset() -> void:
	visited.clear()
	markers.clear()
	_next_color = 0
	save_map()
	changed.emit()


func save_map() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("map", "visited", visited.keys())
	var list: Array = []
	for m in markers:
		list.append([m.pos, m.color])
	cfg.set_value("map", "markers", list)
	cfg.set_value("map", "next_color", _next_color)
	cfg.save(path)


func load_map() -> void:
	visited.clear()
	markers.clear()
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	for p: Variant in cfg.get_value("map", "visited", []):
		visited[str(p)] = true
	for m: Variant in cfg.get_value("map", "markers", []):
		if m is Array and (m as Array).size() == 2 and m[0] is Vector3:
			markers.append({"pos": m[0], "color": int(m[1])})
	_next_color = int(cfg.get_value("map", "next_color", 0))
