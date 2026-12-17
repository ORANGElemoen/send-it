extends SceneTree
## Run summary rows and grid (extracted and went-down). Run:
##   godot --headless --path . --script res://tests/run_summary_test.gd
var _fails := 0


func _init() -> void:
	var win := {"outcome": "extracted", "seconds": 754.0, "run_s": 31.0, "best_s": 28.0, "new_best": false,
		"height": 62.4, "sent": ["Red Spire", "Extraction Tower"], "storm_sec": 0.0, "value": 430, "weight": 6.5, "bolts": 90}
	var rows := RunSummary.rows(win)
	var text := str(rows)
	_check(text.contains("12:34"), "time out is 12:34 (%s)" % text)
	_check(text.contains("62 m") and text.contains("Red Spire") and text.contains("430"), "height, routes and loot show")
	_check(text.contains("Bolts banked"), "an extraction shows Bolts banked")
	_check(not text.contains("Lost in the bag"), "an extraction has no loss line")
	var died := {"outcome": "died", "seconds": 300.0, "height": 10.0, "sent": [], "storm_sec": 65.0, "lost_value": 250, "cause": "fall"}
	text = str(RunSummary.rows(died))
	_check(text.contains("Lost in the bag") and text.contains("250") and text.contains("fall"), "a death shows the loss and cause")
	_check(text.contains("1:05"), "storm time shows when you were in it")
	_check(not text.contains("Bolts banked") and not text.contains("Climb time"), "a death has no banked line")
	var g := RunSummary.grid(win)
	_check(g.get_child_count() == RunSummary.rows(win).size() * 2, "the grid has a label and value per row")
	g.free()
	print("RUN SUMMARY TEST PASSED" if _fails == 0 else "RUN SUMMARY TEST FAILED (%d)" % _fails)
	quit(_fails)


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok: ", what)
	else:
		_fails += 1
		print("  FAIL: ", what)
