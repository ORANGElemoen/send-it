extends SceneTree
## Loot spots hold a fresh draw each time the world is built, from their tier's pool.
## Run: godot --headless --path . --script res://tests/loot_shuffle_test.gd

var _failures: PackedStringArray = []
var _checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var parent := Node3D.new()
	root.add_child(parent)
	var seen := {}
	for tier in [1, 2, 3]:
		var pool: Array = MapKit.LOOT[tier]
		seen[tier] = {}
		for i in 60:
			var spot := MapKit.loot_spot(parent, Vector3(3, 0, 4), tier)
			var cache: LootCache = spot.get_child(0)
			await process_frame
			var id: StringName = cache._loot.id
			_check(pool.any(func(e: Array) -> bool: return e[0] == id), "tier %d draw %s is in its pool" % [tier, id])
			_check(cache.value > 0 or id == &"bolts", "tier %d %s has a value" % [tier, id])
			seen[tier][id] = true
			spot.queue_free()
		_check(seen[tier].size() >= 3, "tier %d: same spot gives different finds (%d kinds)" % [tier, seen[tier].size()])
	# A fixed seed repeats the draw.
	MapKit.seed_loot(7)
	var a: Array = []
	for i in 8:
		var s := MapKit.loot_spot(parent, Vector3.ZERO, 1)
		a.append((s.get_child(0) as LootCache).item_name)
	MapKit.seed_loot(7)
	var b: Array = []
	for i in 8:
		var s := MapKit.loot_spot(parent, Vector3.ZERO, 1)
		b.append((s.get_child(0) as LootCache).item_name)
	_check(a == b, "seed_loot repeats the draw")
	if _checks < 20:
		_failures.append("only %d checks ran" % _checks)
	if _failures.is_empty():
		print("LOOT SHUFFLE TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(what)
