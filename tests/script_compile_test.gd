extends SceneTree
## Compiles every script under scripts/ the way a headless test meets it: as a preload in
## the main --script, before autoloads exist as globals. A script that names an autoload
## (Inventory, Vitals, Wallet, ...) directly fails here with "Identifier not found" and
## would break any test that touches its class. Fix: reach autoloads with
## get_node(^"/root/Name") or the Autoloads helper. One child Godot per script (~1 s each).
## Run: godot --headless --path . --script res://tests/script_compile_test.gd
## Only compiles; it never runs game code.

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _gd_files(dir: String, out: PackedStringArray) -> void:
	for d in DirAccess.get_directories_at(dir):
		_gd_files(dir + "/" + d, out)
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)


const AUTOLOADS := ["Game", "Quests", "Wallet", "Vitals", "Inventory", "Learning", "Settings",
	"PauseMenu", "MapData", "Audio", "Loading", "Saves"]


## Scripts with a class_name must not name an autoload directly (comments and strings are fine).
func _lint(files: PackedStringArray) -> void:
	var name_re := RegEx.create_from_string("(?<![\\w.\"/^&])(%s)\\b" % "|".join(AUTOLOADS))
	var quoted := RegEx.create_from_string("\"[^\"]*\"|'[^']*'")
	var n := 0
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		if not text.contains("\nclass_name ") and not text.begins_with("class_name "):
			continue
		n += 1
		var lineno := 0
		for line in text.split("\n"):
			lineno += 1
			var code := line.split("#")[0]
			code = quoted.sub(code, "\"\"", true)
			var m := name_re.search(code)
			if m != null:
				_failures.append(path)
				print("  FAIL: %s:%d names the autoload %s directly; use Autoloads / get_node(^\"/root/%s\")" % [path, lineno, m.get_string(), m.get_string()])
	print("  linted %d class_name scripts" % n)


func _run() -> void:
	var files: PackedStringArray = []
	_gd_files("res://scripts", files)
	files.sort()
	var project := ProjectSettings.globalize_path("res://")
	var tmp := OS.get_user_data_dir().path_join("compile_probe")
	DirAccess.make_dir_recursive_absolute(tmp)
	var probe := tmp.path_join("probe.gd")
	var only := OS.get_cmdline_user_args()
	_lint(files)
	var checked := 0
	for path in files:
		if not only.is_empty() and not path.contains(only[0]):
			continue
		var is_class := FileAccess.get_file_as_string(path).contains("\nclass_name ") or FileAccess.get_file_as_string(path).begins_with("class_name ")
		var f := FileAccess.open(probe, FileAccess.WRITE)
		# Class scripts are preloaded, which reproduces the early compile a test sees; plain
		# scripts (scene scripts, the autoloads themselves) are only ever loaded once the
		# autoloads exist, so they are just reloaded. The reload forces a full compile (a
		# preload alone can pass with errors inside).
		var pre := "const T := preload(\"%s\")\n" % path if is_class else ""
		f.store_string("extends SceneTree\n%sfunc _initialize() -> void:\n\tvar s := ResourceLoader.load(\"%s\", \"\", ResourceLoader.CACHE_MODE_REPLACE) as GDScript\n\tif s != null and s.can_instantiate():\n\t\tprint(\"COMPILED_OK\")\n\tquit()\n" % [pre, path])
		f.close()
		var out: Array = []
		OS.execute(OS.get_executable_path(), ["--headless", "--path", project, "--script", probe], out, true)
		checked += 1
		var text := "".join(out)
		if not text.contains("COMPILED_OK"):
			var why := ""
			for line in text.split("\n"):
				if line.contains("SCRIPT ERROR") or line.contains("Parse Error") or line.contains("Compile Error"):
					why = line.strip_edges()
					break
			_failures.append(path)
			print("  FAIL: ", path, "  ", why)
	print("  compiled %d scripts" % checked)
	if only.is_empty() and checked < 100:
		_failures.append("only %d scripts found" % checked)
	if _failures.is_empty():
		print("SCRIPT COMPILE TEST PASSED")
		quit(0)
	else:
		print("SCRIPT COMPILE TEST FAILED: %d" % _failures.size())
		quit(1)
