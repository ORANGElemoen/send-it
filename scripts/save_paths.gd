extends RefCounted
## Where saves live. Headless runs (tests) get their own "user://test_*" copies, so a
## test can never read or overwrite the real profile, settings, audio, map or records.
## Use: const SavePaths := preload("res://scripts/save_paths.gd"); SavePaths.resolve("user://x.cfg")


static func resolve(real_path: String) -> String:
	if DisplayServer.get_name() == "headless":
		return "user://test_" + real_path.get_file()
	return real_path
