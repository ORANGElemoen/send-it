extends Node
## Autoload "Saves": named save slots for your runs.
##
## The live files (profile, quests, learning, map, tutorial progress) stay where the
## rest of the game already reads and writes them. A slot is a named copy of those
## files in user://saves/<id>/ plus a small meta.cfg (name, date and time, summary).
## Loading a slot copies it over the live files and reloads the systems; New Run
## starts from a clean profile in a fresh slot. Settings, audio and best-time
## records are shared by every run and are not part of a slot.
##
## The game autosaves into the current slot on exit, on a timer and when leaving to
## the main menu. The first time this version runs, your existing save is moved into
## a slot called "Previous run", so nothing is lost.

signal changed

const TutorialProgressScript := preload("res://scripts/tutorial/tutorial_progress.gd")

## Slot file name inside a slot folder.
const FILE_PROFILE := "profile.cfg"
const FILE_QUESTS := "quests.cfg"
const FILE_LEARNING := "learning.cfg"
const FILE_MAP := "map.cfg"
const FILE_PROGRESS := "progress.cfg"
const FILE_META := "meta.cfg"
const RUN_FILES: Array[String] = [FILE_PROFILE, FILE_QUESTS, FILE_LEARNING, FILE_MAP, FILE_PROGRESS]
const AUTOSAVE_SECONDS := 180.0
const MAX_NAME := 32

## Folder holding the slots. Headless runs (tests) get their own.
var dir := "user://test_saves" if DisplayServer.get_name() == "headless" else "user://saves"
var current_id := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().set_auto_accept_quit(false)
	_load_current()
	migrate_existing_save()
	if DisplayServer.get_name() != "headless":
		var t := Timer.new()
		t.wait_time = AUTOSAVE_SECONDS
		t.autostart = true
		t.timeout.connect(autosave)
		add_child(t)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()


## Autosaves, then closes the game.
func quit_game() -> void:
	autosave()
	get_tree().quit()


# --- Reading ----------------------------------------------------------------------

func has_slots() -> bool:
	return not list_slots().is_empty()


## Every slot, newest save first: {id, name, saved_at (unix), saved_text, summary}.
func list_slots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for id in d.get_directories():
		var meta := read_meta(id)
		if not meta.is_empty():
			out.append(meta)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.saved_at) > int(b.saved_at))
	return out


func read_meta(id: String) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load("%s/%s/%s" % [dir, id, FILE_META]) != OK:
		return {}
	return {
		"id": id,
		"name": str(cfg.get_value("slot", "name", "Run")),
		"saved_at": int(cfg.get_value("slot", "saved_at", 0)),
		"saved_text": str(cfg.get_value("slot", "saved_text", "")),
		"summary": str(cfg.get_value("slot", "summary", "")),
	}


func current_meta() -> Dictionary:
	return read_meta(current_id) if current_id != "" else {}


# --- Writing ----------------------------------------------------------------------

## "Run 16 Dec 23:05" style default name for a slot nobody named.
static func default_name() -> String:
	var t := Time.get_datetime_dict_from_system()
	return "Run %02d-%02d %02d:%02d" % [t.month, t.day, t.hour, t.minute]


static func clean_name(raw: String) -> String:
	var n := raw.strip_edges().replace("\n", " ")
	if n.length() > MAX_NAME:
		n = n.substr(0, MAX_NAME)
	return n


## Saves the live game into the current slot, or into a new slot when there is none
## or `as_new` is set. A non-empty `slot_name` names (or renames) it. Returns the id.
func save_run(slot_name: String = "", as_new: bool = false) -> String:
	_deleted_current = false
	flush_live()
	var id := current_id
	var existing := read_meta(id) if id != "" else {}
	if as_new or existing.is_empty():
		id = _new_id()
		existing = {}
	var final_name := clean_name(slot_name)
	if final_name == "":
		final_name = str(existing.get("name", default_name()))
	_write_slot(id, final_name)
	current_id = id
	_store_current()
	changed.emit()
	return id


## Quiet save into the current slot (exit, timer, leaving to the menu). With no
## current slot it makes one called "Autosave", but only if there is a real save.
func autosave() -> void:
	# You just deleted the run you were on: don't quietly bring it back as "Autosave".
	if _deleted_current and current_id == "":
		return
	if current_id == "" and not FileAccess.file_exists(Inventory.profile_path):
		return
	save_run("" if current_id != "" else "Autosave")


## Replaces the live game with a slot. False if it can't be read.
func load_run(id: String) -> bool:
	if read_meta(id).is_empty():
		return false
	if current_id != "" and current_id != id:
		autosave()
	for f in RUN_FILES:
		var live := _live_path(f)
		var src := "%s/%s/%s" % [dir, id, f]
		if FileAccess.file_exists(src):
			DirAccess.copy_absolute(src, live)
		else:
			_remove(live)
	_remove(Inventory.profile_path + ".bak")
	current_id = id
	_deleted_current = false
	_store_current()
	_reload_systems()
	changed.emit()
	return true


## Starts a clean run in a fresh slot. The run you were on is autosaved first.
func new_run(slot_name: String = "") -> String:
	if current_id != "" or FileAccess.file_exists(Inventory.profile_path):
		autosave()
	for f in RUN_FILES:
		_remove(_live_path(f))
	_remove(Inventory.profile_path + ".bak")
	Inventory.reset_profile()
	Quests.reset()
	Learning.reset()
	MapData.reset()
	_reset_session_state()
	Inventory.save_profile()
	Quests.save_progress()
	Learning.save_state()
	MapData.save_map()
	current_id = ""
	return save_run(slot_name if slot_name != "" else default_name(), true)


func delete_slot(id: String) -> void:
	if id == "" or read_meta(id).is_empty():
		return
	var base := "%s/%s" % [dir, id]
	var d := DirAccess.open(base)
	if d != null:
		for f in d.get_files():
			DirAccess.remove_absolute("%s/%s" % [base, f])
	DirAccess.remove_absolute(base)
	if current_id == id:
		current_id = ""
		_deleted_current = true
		_store_current()
	changed.emit()


## First launch of the save-slot version: keep the existing save as a slot.
func migrate_existing_save() -> void:
	if has_slots() or not FileAccess.file_exists(Inventory.profile_path):
		return
	current_id = ""
	save_run("Previous run", true)


## Writes every system's state to the live files.
func flush_live() -> void:
	Inventory.save_profile()
	Quests.save_progress()
	Learning.save_state()
	MapData.save_map()


# --- Internals --------------------------------------------------------------------

func _live_path(file: String) -> String:
	match file:
		FILE_PROFILE: return Inventory.profile_path
		FILE_QUESTS: return Quests.path
		FILE_LEARNING: return Learning.save_path
		FILE_MAP: return MapData.path
		_: return TutorialProgressScript.path


func _write_slot(id: String, slot_name: String) -> void:
	var base := "%s/%s" % [dir, id]
	DirAccess.make_dir_recursive_absolute(base)
	for f in RUN_FILES:
		var live := _live_path(f)
		var dst := "%s/%s" % [base, f]
		if FileAccess.file_exists(live):
			DirAccess.copy_absolute(live, dst)
		else:
			_remove(dst)
	var now := Time.get_datetime_dict_from_system()
	var cfg := ConfigFile.new()
	cfg.set_value("slot", "name", slot_name)
	cfg.set_value("slot", "saved_at", int(Time.get_unix_time_from_system()))
	cfg.set_value("slot", "saved_text", "%d-%02d-%02d %02d:%02d" % [now.year, now.month, now.day, now.hour, now.minute])
	cfg.set_value("slot", "summary", _summary())
	cfg.save("%s/%s" % [base, FILE_META])


func _summary() -> String:
	var done := 0
	for id: StringName in Quests.QUESTS:
		if Quests.state(id) == Quests.State.DONE:
			done += 1
	var place := "Base Camp" if TutorialProgressScript.is_done() else "Getting Started"
	return "%s · %d Bolts · %d quests done" % [place, Wallet.money, done]


## Things that live only in memory and shouldn't follow you into another run.
func _reset_session_state() -> void:
	DayNight.hour = -1.0
	Headlamp.charge = 0.0


func _reload_systems() -> void:
	_reset_session_state()
	Inventory.load_profile()
	Quests.reset()
	Quests.load_progress()
	Learning.load_state()
	MapData.load_map()


var _deleted_current := false


func _new_id() -> String:
	var base := "slot_%d" % int(Time.get_unix_time_from_system())
	var id := base
	var n := 2
	while DirAccess.dir_exists_absolute("%s/%s" % [dir, id]):
		id = "%s_%d" % [base, n]
		n += 1
	return id


func _store_current() -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var cfg := ConfigFile.new()
	cfg.set_value("saves", "current", current_id)
	cfg.save(dir + "/current.cfg")


func _load_current() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(dir + "/current.cfg") == OK:
		current_id = str(cfg.get_value("saves", "current", ""))
	if current_id != "" and read_meta(current_id).is_empty():
		current_id = ""


func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
