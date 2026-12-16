class_name QuestTracker
extends Control
## The on-screen quest list (top left in Base Camp and the canyon), drawn in the same
## dark panel, cream text and orange accents as the backpack and menus. Each quest
## has a gold "?" badge (the same mark the map and compass use); a quest you can hand
## in shows a teal tick and who to hand it in to.

const WIDTH := 300.0
const PAD := 14.0
const TEXT_W := WIDTH - PAD * 2.0 - 34.0

var _quests: Node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quests = get_node_or_null(^"/root/Quests")


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var h := QuestTracker.draw_list(self, Vector2.ZERO, _quests)
	custom_minimum_size = Vector2(WIDTH, h)


## Draws the tracker with its top-left corner at `at`. Returns its height.
static func draw_list(ci: CanvasItem, at: Vector2, quests: Node) -> float:
	var ids: Array = quests.call(&"tracked") if quests != null else []
	var y := at.y + PAD
	# First pass measures, second paints (the panel goes down first).
	var heights: Array[float] = []
	for id: StringName in ids:
		heights.append(_row_height(quests, id))
	var total := PAD * 2.0 + 24.0
	if ids.is_empty():
		total += 40.0
	for rh in heights:
		total += rh
	ci.draw_style_box(UiStyle.panel(UiStyle.INK_SOFT, 12), Rect2(at, Vector2(WIDTH, total)))
	# Header: ? badge, QUESTS, how many.
	WorldMapScreen.draw_quest_mark(ci, Vector2(at.x + PAD + 9, y + 10), 0.8)
	UiStyle.text(ci, Vector2(at.x + PAD + 26, y + 15), "QUESTS", 14, UiStyle.ORANGE)
	if not ids.is_empty():
		UiStyle.text(ci, Vector2(at.x, y + 15), str(ids.size()), 13, UiStyle.MUTED,
			HORIZONTAL_ALIGNMENT_RIGHT, WIDTH - PAD)
	y += 30.0
	if ids.is_empty():
		var hint := "No quests yet.\nOld Mags at the route board has work."
		ci.draw_multiline_string(UiStyle.font(), Vector2(at.x + PAD, y + 12), hint, HORIZONTAL_ALIGNMENT_LEFT,
			WIDTH - PAD * 2.0, 13, -1, UiStyle.MUTED)
		return total
	for i in ids.size():
		var id: StringName = ids[i]
		var q: Dictionary = quests.call(&"info", id)
		var ready := int(quests.call(&"state", id)) == 3  # Quests.State.READY
		var badge := Vector2(at.x + PAD + 10, y + 14)
		if ready:
			ci.draw_circle(badge, 11.0, Color(UiStyle.INK, 1.0))
			ci.draw_circle(badge, 9.5, UiStyle.TEAL)
			ci.draw_polyline(PackedVector2Array([badge + Vector2(-4.5, 0.5), badge + Vector2(-1.5, 3.5), badge + Vector2(4.5, -3.5)]),
				UiStyle.INK, 2.4, true)
		else:
			WorldMapScreen.draw_quest_mark(ci, badge, 0.85)
		var title: String = q["title"]
		UiStyle.text(ci, Vector2(at.x + PAD + 34, y + 19), title, 16, UiStyle.CREAM)
		if not ready and q["type"] == "event" and int(q["count"]) > 1:
			UiStyle.text(ci, Vector2(at.x, y + 19), "%d / %d" % [int(quests.call(&"progress", id)), int(q["count"])],
				13, QuestMarkers.GOLD, HORIZONTAL_ALIGNMENT_RIGHT, WIDTH - PAD)
		var sub := _sub(quests, id, q, ready)
		ci.draw_multiline_string(UiStyle.font(), Vector2(at.x + PAD + 34, y + 38), sub, HORIZONTAL_ALIGNMENT_LEFT,
			TEXT_W, 12, 3, UiStyle.TEAL.lightened(0.2) if ready else UiStyle.MUTED)
		if i < ids.size() - 1:
			ci.draw_line(Vector2(at.x + PAD, y + heights[i] - 4), Vector2(at.x + WIDTH - PAD, y + heights[i] - 4), UiStyle.LINE, 1.0)
		y += heights[i]
	return total


static func _sub(quests: Node, id: StringName, q: Dictionary, ready: bool) -> String:
	if ready:
		var givers: Dictionary = quests.get(&"GIVERS")
		return "Done! Hand in to %s" % givers.get(q["giver"], "the giver")
	return str(q["text"])


static func _row_height(quests: Node, id: StringName) -> float:
	var q: Dictionary = quests.call(&"info", id)
	var ready := int(quests.call(&"state", id)) == 3
	var lines := UiStyle.font().get_multiline_string_size(_sub(quests, id, q, ready), HORIZONTAL_ALIGNMENT_LEFT,
		TEXT_W, 12, 3).y
	return 30.0 + maxf(lines, 14.0) + 8.0
