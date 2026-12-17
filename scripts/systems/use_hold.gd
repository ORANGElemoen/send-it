class_name UseHold
extends Control
## Hold-to-use: hold a hotbar key on a consumable and a bar fills in the middle of the
## screen; at full the item is used. Letting go early cancels and keeps the item.
## Why it exists: a stray tap on key 5 should never burn your only medkit.

signal finished(item_id: StringName)
signal cancelled(item_id: StringName)

## The input action being held (so only letting go of that key cancels).
var action := StringName()
var item_id := StringName()
var container := -1
var slot := -1
var duration := 0.0
var elapsed := 0.0
var active := false
## For begin_custom: what to show and do instead of using an inventory slot.
var custom_title := ""
var _on_done := Callable()
## The bar only appears after this many seconds, so a quick tap shows no flicker.
var show_after := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	set_process(false)


## Starts using the item in a slot. False (and says why) if it can't be used right now.
func begin(c: int, i: int, held_action: StringName = StringName()) -> bool:
	if active:
		return false
	var list = Autoloads.inventory().slots(c)
	if i < 0 or i >= list.size() or (list[i] as Dictionary).is_empty():
		return false
	if c == InvIds.STASH and not Autoloads.inventory().stash_reachable():
		return false
	var id: StringName = list[i].id
	var use := str(ItemDB.info(id).get("use", ""))
	if use == "":
		return false
	var why: String = Autoloads.vitals().why_not(use)
	if why != "":
		Autoloads.inventory().use_feedback.emit(why, false)
		return false
	item_id = id
	container = c
	slot = i
	action = held_action
	duration = maxf(Autoloads.inventory().use_seconds(id), 0.05)
	elapsed = 0.0
	active = true
	set_process(true)
	queue_redraw()
	return true


## A hold that isn't "use an item": a title, a time and what to do when it fills
## (taking everything from a backpack, say). Letting go of `held_action` cancels.
func begin_custom(title: String, seconds: float, held_action: StringName, on_done: Callable, bar_delay := 0.0) -> bool:
	if active:
		return false
	custom_title = title
	item_id = StringName()
	container = -1
	slot = -1
	action = held_action
	duration = maxf(seconds, 0.05)
	elapsed = 0.0
	show_after = bar_delay
	_on_done = on_done
	active = true
	set_process(true)
	queue_redraw()
	return true


func cancel() -> void:
	if not active:
		return
	var id := item_id
	_stop()
	cancelled.emit(id)


## Advances the bar. _process calls this; tests call it directly.
func tick(delta: float) -> void:
	if not active:
		return
	if custom_title != "":
		elapsed += delta
		if elapsed >= duration:
			var done := _on_done
			_stop()
			if done.is_valid():
				done.call()
			finished.emit(&"")
			return
		queue_redraw()
		return
	# The item must still be where it was.
	var list = Autoloads.inventory().slots(container)
	if slot >= list.size() or (list[slot] as Dictionary).is_empty() or list[slot].id != item_id:
		cancel()
		return
	elapsed += delta
	if elapsed >= duration:
		var id := item_id
		var c := container
		var i := slot
		_stop()
		if Autoloads.inventory().use_slot(c, i):
			finished.emit(id)
		else:
			cancelled.emit(id)
		return
	queue_redraw()


func progress() -> float:
	return clampf(elapsed / duration, 0.0, 1.0) if active else 0.0


func _process(delta: float) -> void:
	# Let go of the key (even if a menu ate the release) or pause: cancel.
	if action != StringName() and (not Input.is_action_pressed(action) or get_tree().paused):
		cancel()
		return
	tick(delta)


func _stop() -> void:
	active = false
	custom_title = ""
	show_after = 0.0
	_on_done = Callable()
	action = StringName()
	elapsed = 0.0
	set_process(false)
	queue_redraw()


func _draw() -> void:
	if not active or elapsed < show_after:
		return
	var vp := get_viewport_rect().size
	var w := 280.0
	var h := 14.0
	var at := Vector2(vp.x * 0.5 - w * 0.5, vp.y * 0.62)
	var font := ThemeDB.fallback_font
	var title := custom_title if custom_title != "" else "Using %s" % ItemDB.display_name(item_id)
	draw_string(font, at + Vector2(0, -12), title, HORIZONTAL_ALIGNMENT_CENTER, w, 18, UiStyle.CREAM)
	draw_rect(Rect2(at - Vector2(3, 3), Vector2(w + 6, h + 6)), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(at, Vector2(w * progress(), h)), UiStyle.ORANGE)
	draw_string(font, at + Vector2(0, h + 22), "Keep holding", HORIZONTAL_ALIGNMENT_CENTER, w, 13, UiStyle.MUTED)
