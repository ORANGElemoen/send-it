class_name QuestTracker
extends Control
## The on-screen quest list (top left in Base Camp and the canyon), drawn in the same
## dark panel, cream text and orange accents as the backpack and menus. Each quest
## has a gold "?" badge (the same mark the map and compass use); a quest you can hand
## in shows a teal tick and who to hand it in to.
##
## Caps Lock minimises it to a small pill and expands it again. Expanded, K picks a
## quest and holding Backspace abandons it (the fail sound plays); its NPC offers it
## again. All three are rebindable actions (quest_toggle, quest_next, quest_abandon).

const WIDTH := 300.0
const PAD := 14.0
const TEXT_W := WIDTH - PAD * 2.0 - 34.0
## Seconds to hold the abandon key.
const HOLD_TIME := 1.0

## Shared by every tracker so it stays as you left it between scenes.
## (A static that starts false, so it is minimised only when set.)
static var minimised := false
static var selected := 0
static var hold := 0.0

var _quests: Node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quests = get_node_or_null(^"/root/Quests")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"quest_toggle") and not event.is_echo():
		toggle()
	elif event.is_action_pressed(&"quest_next") and not event.is_echo():
		next_quest()


func toggle() -> void:
	minimised = not minimised
	hold = 0.0


## Moves the selection to the next tracked quest (opens the list if minimised).
func next_quest() -> void:
	if minimised:
		minimised = false
		return
	var n := _count()
	selected = (selected + 1) % maxi(n, 1)
	hold = 0.0


func _count() -> int:
	return (_quests.call(&"tracked") as Array).size() if _quests != null else 0


func _process(delta: float) -> void:
	var ids: Array = _quests.call(&"tracked") if _quests != null else []
	selected = clampi(selected, 0, maxi(ids.size() - 1, 0))
	if not minimised and not ids.is_empty() and Input.is_action_pressed(&"quest_abandon") and not WorldMapScreen.any_open:
		hold += delta
		if hold >= HOLD_TIME:
			hold = 0.0
			_quests.call(&"abandon", ids[selected])
	else:
		hold = 0.0
	queue_redraw()


func _draw() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var h := QuestTracker.draw_list(self, Vector2.ZERO, _quests)
	custom_minimum_size = Vector2(WIDTH, h)


## First key bound to an action, as text ("Caps Lock").
static func key_text(action: StringName) -> String:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var k := ev as InputEventKey
			var code := k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
			return OS.get_keycode_string(code)
	return "-"


## Draws the tracker with its top-left corner at `at`. Returns its height.
static func draw_list(ci: CanvasItem, at: Vector2, quests: Node) -> float:
	var ids: Array = quests.call(&"tracked") if quests != null else []
	if minimised:
		return _draw_pill(ci, at, quests, ids)
	var y := at.y + PAD
	# First pass measures, second paints (the panel goes down first).
	var heights: Array[float] = []
	for id: StringName in ids:
		heights.append(_row_height(quests, id))
	var total := PAD * 2.0 + 24.0
	if ids.is_empty():
		total += 40.0
	else:
		total += 22.0  # footer: the keys
	for rh in heights:
		total += rh
	ci.draw_style_box(UiStyle.panel(UiStyle.INK_SOFT, 12), Rect2(at, Vector2(WIDTH, total)))
	# Header: ? badge, QUESTS, how many.
	WorldMapScreen.draw_quest_mark(ci, Vector2(at.x + PAD + 9, y + 10), 0.8)
	UiStyle.text(ci, Vector2(at.x + PAD + 26, y + 15), "QUESTS", 14, UiStyle.ORANGE)
	UiStyle.text(ci, Vector2(at.x, y + 15), "%s  hide" % key_text(&"quest_toggle"), 12, UiStyle.MUTED,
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
		var is_sel := i == selected and (ids.size() > 1 or hold > 0.0)
		if is_sel:
			ci.draw_style_box(UiStyle.panel(Color(UiStyle.ORANGE, 0.10), 8, Color(UiStyle.ORANGE, 0.45)),
				Rect2(Vector2(at.x + 6, y - 2), Vector2(WIDTH - 12, heights[i] - 4)))
		if hold > 0.0 and i == selected:
			# Hold-to-abandon bar along the bottom of the row.
			var bw := WIDTH - PAD * 2.0
			ci.draw_rect(Rect2(Vector2(at.x + PAD, y + heights[i] - 12), Vector2(bw * hold / HOLD_TIME, 4)), UiStyle.HEALTH)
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
	var keys := "%s next  ·  hold %s to abandon" % [key_text(&"quest_next"), key_text(&"quest_abandon")]
	if hold > 0.0:
		keys = "Abandoning..."
	UiStyle.text(ci, Vector2(at.x + PAD, y + 12), keys, 12, UiStyle.HEALTH.lightened(0.3) if hold > 0.0 else UiStyle.MUTED)
	return total


## The minimised tracker: a small pill with the "?" and how many quests.
static func _draw_pill(ci: CanvasItem, at: Vector2, quests: Node, ids: Array) -> float:
	var ready := 0
	for id: StringName in ids:
		if int(quests.call(&"state", id)) == 3:
			ready += 1
	var label := "%d quest%s" % [ids.size(), "" if ids.size() == 1 else "s"] if not ids.is_empty() else "Quests"
	var key := key_text(&"quest_toggle")
	var w := 44.0 + UiStyle.text_width(label, 14) + UiStyle.text_width(key, 12) + 40.0
	ci.draw_style_box(UiStyle.panel(UiStyle.INK_SOFT, 17), Rect2(at, Vector2(w, 34)))
	WorldMapScreen.draw_quest_mark(ci, at + Vector2(22, 17), 0.85)
	UiStyle.text(ci, at + Vector2(40, 22), label, 14, UiStyle.CREAM)
	var x := 40.0 + UiStyle.text_width(label, 14) + 12.0
	if ready > 0:
		ci.draw_circle(at + Vector2(x + 6, 17), 6.0, UiStyle.TEAL)
		x += 18.0
	UiStyle.text(ci, at + Vector2(x, 22), key, 12, UiStyle.MUTED)
	return 34.0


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
