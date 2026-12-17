class_name RunLog
extends RefCounted
## One line per trip into the canyon in `user://runs.csv`, so a play session can be
## read as numbers: how long runs take, how they end, what they pay. Shared by all
## save slots. Orange can send the file after a session.
## Columns: when, outcome (extracted, shuttle, died, abandoned), seconds, loot value,
## carried kg, cause (what hurt you last, for deaths), storm (1 if the storm had started).

const SavePaths := preload("res://scripts/save_paths.gd")
const HEADER := "when,outcome,seconds,value,kg,cause,storm"

static var path := SavePaths.resolve("user://runs.csv")


static func record(outcome: String, seconds: float, value: int, kg: float, cause := "", storm_started := false) -> void:
	var fresh := not FileAccess.file_exists(path)
	var f := FileAccess.open(path, FileAccess.READ_WRITE if not fresh else FileAccess.WRITE)
	if f == null:
		return
	if fresh:
		f.store_line(HEADER)
	f.seek_end()
	f.store_line("%s,%s,%d,%d,%.1f,%s,%d" % [Time.get_datetime_string_from_system(), outcome, int(seconds), value, kg,
		cause.replace(",", " "), 1 if storm_started else 0])
	f.close()
