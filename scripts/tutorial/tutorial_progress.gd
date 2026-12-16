class_name TutorialProgress
extends RefCounted
## Remembers whether this player has finished (or skipped) Getting Started,
## in user://progress.cfg. New players start in the tutorial; everyone else
## goes straight to Base Camp.

const DEFAULT_PATH := "user://progress.cfg"
## Tests point this somewhere else so they never touch the real save.
const SavePaths := preload("res://scripts/save_paths.gd")
static var path := SavePaths.resolve(DEFAULT_PATH)


static func is_done() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	return bool(cfg.get_value("tutorial", "done", false))


static func set_done(done: bool = true) -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("tutorial", "done", done)
	cfg.save(path)
