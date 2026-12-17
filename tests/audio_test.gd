extends SceneTree
## Headless test for the Audio autoload. Run from the project folder:
##   godot --headless --path . --script res://tests/audio_test.gd
## Must print AUDIO TEST PASSED.

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var audio: Node = root.get_node("Audio")
	for bus in [&"Master", &"Music", &"SFX", &"Ambience"]:
		_check(AudioServer.get_bus_index(bus) != -1, "bus %s exists" % bus)
	# Every catalogued file loads.
	var missing := 0
	for id: StringName in AudioCatalog.SFX:
		for path: String in AudioCatalog.SFX[id]:
			if not ResourceLoader.exists(path):
				missing += 1
				print("missing: ", path)
	for id: StringName in AudioCatalog.MUSIC:
		if not ResourceLoader.exists(AudioCatalog.MUSIC[id]):
			missing += 1
			print("missing: ", AudioCatalog.MUSIC[id])
	_check(missing == 0, "all catalogued files are imported (%d missing)" % missing)
	audio.set_volume(&"Music", 0.4)
	_check(absf(audio.get_volume(&"Music") - 0.4) < 0.01, "music volume sets")
	audio.set_volume(&"Music", 0.7)
	audio.play_sfx(&"loot_pickup_common")
	var inv: Node = root.get_node("Inventory")
	for item: StringName in [&"water", &"energy_bar", &"bandage", &"liquid_chalk", &"chalk_bucket", &"trail_mix", &"summit_ration"]:
		inv.item_used.emit(item)
	inv.use_feedback.emit("no", false)
	audio.gun_shot(&"pistol", Vector3.ZERO)
	audio.gun_shot(&"rifle", Vector3(0, 0, 200))
	audio.bullet_impact(Vector3.ZERO, true)
	audio.gun_dry(Vector3.ZERO)
	# Synthesized sounds exist and have length.
	for snd: StringName in [&"dice", &"win", &"lose", &"quest_accept", &"quest_ready"]:
		_check(UiSfx.stream(snd).data.size() > 1000, "%s sound is built" % snd)
	for who: StringName in [&"mags", &"juniper", &"ray", &"dusty", &"someone_else"]:
		_check(UiSfx.voice(who).data.size() > 1000, "%s has a voice" % who)
	_check(UiSfx.voice_pitch(&"dusty") < UiSfx.voice_pitch(&"juniper"), "voices differ in pitch")
	_check(CampDialogue.is_failure("Not enough money for that."), "failure lines are detected")
	_check(not CampDialogue.is_failure("Bought chalk for 40 Bolts."), "success lines are not failures")
	# The NPC dialogue reports lines and actions to Audio.
	var box := DialogueBox.new()
	root.add_child(box)
	var spoken: Array = []
	var acted: Array = []
	box.spoke.connect(func(id: StringName) -> void: spoken.append(id))
	box.acted.connect(func(a: String, r: String) -> void: acted.append([a, r]))
	var npc := CampNpc.new()
	npc.npc_id = &"ray"
	box.open(npc)
	_check(spoken == [&"ray"], "opening a talk makes the NPC speak")
	box.choose(0)
	_check(acted.size() == 1 and String(acted[0][0]).begins_with("bet:"), "a bet reports its action")
	audio.call(&"_on_dialogue_acted", "bet:20", "You rolled 9, Ray rolled 4. You win 20 Bolts!")
	audio.call(&"_on_dialogue_acted", "buy:chalk:40", "Not enough money for that.")
	box.queue_free()
	npc.free()
	audio.play_music(&"menu")
	_check(audio.current_music() == &"menu", "menu music starts")
	audio.set_music_override(&"climb")
	_check(audio.current_music() == &"climb", "override switches track")
	audio.clear_music_override()
	# The wall world: hooks connect without errors and music picks a track.
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	for i in 10:
		await process_frame
	audio.call(&"_update_mix", 0.25)
	print("music on the wall world: ", audio.current_music())
	_check(audio.current_music() != &"", "a track plays in the world")
	print("AUDIO TEST PASSED" if _failures.is_empty() else "AUDIO TEST FAILED: %s" % ", ".join(_failures))
	quit(0 if _failures.is_empty() else 1)


func _check(ok: bool, what: String) -> void:
	if ok:
		print("ok   ", what)
	else:
		_failures.append(what)
		print("FAIL ", what)
