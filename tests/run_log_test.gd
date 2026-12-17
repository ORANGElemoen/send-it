extends SceneTree
## The run log appends one CSV line per trip. Run: godot --headless --path . --script res://tests/run_log_test.gd

var _failures: PackedStringArray = []
var _checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.remove_absolute(RunLog.path)
	RunLog.record("extracted", 1234.6, 560, 9.5, "", true)
	RunLog.record("died", 300.0, 0, 3.0, "fall, hard", false)
	var f := FileAccess.open(RunLog.path, FileAccess.READ)
	_check(f != null, "file is written")
	var lines: PackedStringArray = f.get_as_text().strip_edges().split("\n") if f != null else PackedStringArray()
	_check(lines.size() == 3, "header plus two lines (%d)" % lines.size())
	if lines.size() == 3:
		_check(lines[0] == RunLog.HEADER, "header first")
		var a := lines[1].split(",")
		_check(a.size() == 7 and a[1] == "extracted" and a[2] == "1234" and a[3] == "560" and a[4] == "9.5" and a[6] == "1", "extracted line: %s" % lines[1])
		var b := lines[2].split(",")
		_check(b.size() == 7 and b[1] == "died" and b[5] == "fall  hard" and b[6] == "0", "died line (commas in cause removed): %s" % lines[2])
	DirAccess.remove_absolute(RunLog.path)
	if _checks < 5:
		_failures.append("only %d checks ran" % _checks)
	if _failures.is_empty():
		print("RUN LOG TEST PASSED")
		quit(0)
	else:
		for m in _failures:
			printerr("FAIL: ", m)
		quit(1)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(what)
