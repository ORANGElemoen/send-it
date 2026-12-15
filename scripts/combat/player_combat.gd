class_name PlayerCombat
extends Node
## Your weapons. What's in your hand comes from the belt (hotbar keys 1-5):
## - Ice axe (always belt slot 1): left click (or V) swings it.
## - Flare pistol (found out there): hold right click to aim with a crosshair,
##   left click fires. Both feet must be planted. Each pistol you pick up
##   brings a few flares; picking up another when you have one only adds flares.
## - Rocks: F throws one. On a wall you can always break one off the rock; on
##   the ground you need rocks you've picked up (walk over them), which sit in
##   your pack. On the wall, throwing or swinging costs a bit of grip.
## Rocks and flares are real inventory items, so they go home with you.
##
## Hotbar hook: the hotbar calls equip(item_id) with &"climbing_axe",
## &"flare_pistol" or anything else (empty hands). Without a hotbar (no
## "hotbar_1" action), keys 1 and 2 pick the axe and the pistol here.

signal rocks_changed(count: int)
## The axe swing reached its strike point (hit = it connected with someone).
signal swung(hit: bool)
signal fired(from: Vector3, to: Vector3, hit: bool)
signal equipped_changed(item_id: StringName)
signal picked_up(item_id: StringName, count: int)
## One of your hits landed: the crosshair shows a hit marker and it ticks.
signal hit_marked(heavy: bool)

## Item ids, as the inventory uses them.
const ICE_AXE := &"climbing_axe"
const ROCK := &"rocks"
const FLARE_PISTOL := &"flare_pistol"
const FLARES := &"flares"
## Other names for the same things (the "Old ice axe" loot is &"ice_axe").
const ALIASES: Dictionary[StringName, StringName] = {&"ice_axe": ICE_AXE, &"rock": ROCK,
	&"steel_axe": ICE_AXE, &"titanium_axe": ICE_AXE}
## Fallback slot keys until the hotbar exists.
const SLOT_KEYS: Array[Key] = [KEY_1, KEY_2]
const SLOT_ITEMS: Array[StringName] = [ICE_AXE, FLARE_PISTOL]
## Inventory containers you carry (Inventory.PACK, POUCH, BELT).
const ON_BODY: Array[int] = [0, 1, 3]

var combat: Combat
var climber: Climber
var player: Player
## What's in your hand.
var equipped: StringName = &""
## Which axe is in your hand (ice axe, steel or titanium from the learning bench).
var axe_item: StringName = ICE_AXE
var wielder: AxeWielder
var feel: CombatFeel
## True while you hold right click with the pistol out and your feet planted.
var aiming := false

## Rocks you carry (the hotbar shows this).
var rocks: int:
	get:
		return _carried(ROCK)
## Flares you carry (the hotbar shows this as the pistol's ammo).
var ammo: int:
	get:
		return _carried(FLARES)
## Pistol and rifle rounds you carry (the hotbar shows these).
var pistol_rounds: int:
	get:
		return _carried(&"pistol_ammo")
var rifle_rounds: int:
	get:
		return _carried(&"rifle_ammo")

var _throw_ready_at := 0.0
var _axe_ready_at := 0.0
var _gun_ready_at := 0.0
var _hint_at := 0.0
var _flash: Callable
var _strike_at := -1.0
var _crosshair: Control
var _base_fov := -1.0
var _forced_aim := false
var _base_max_pitch := -1.0
var _marker_sound: AudioStreamPlayer


func setup(rules: Combat, player_climber: Climber, ground_player: Player, flash: Callable) -> void:
	combat = rules
	climber = player_climber
	player = ground_player
	_flash = flash
	wielder = AxeWielder.new()
	wielder.name = "AxeWielder"
	add_child(wielder)
	var model := AxeWielder.model_of(player)
	if model != null:
		wielder.setup(model)
	_apply_equipped()
	_build_crosshair()


func _inv() -> Node:
	return get_node_or_null(^"/root/Inventory")


func _carried(item_id: StringName) -> int:
	var inv := _inv()
	if inv == null:
		return 0
	var n := 0
	for c in ON_BODY:
		n += int(inv.count_in(c, item_id))
	return n


## Uses up one of something you carry (belt first, then pouch, then pack).
func _use_one(item_id: StringName) -> void:
	var inv := _inv()
	for c: int in [3, 1, 0]:
		if int(inv.remove_from(c, item_id, 1)) > 0:
			return


## Hotbar hook: put this item in your hand. Returns false (and leaves your
## hands empty) for things you can't hold as a weapon.
func equip(item_id: StringName) -> bool:
	if ALIASES.get(item_id, item_id) == ICE_AXE:
		axe_item = item_id if item_id != &"ice_axe" else ICE_AXE
		if wielder != null and wielder.axe != null:
			wielder.axe.set_look(axe_item)  # steel and titanium axes have their own colours
	item_id = ALIASES.get(item_id, item_id)
	var known := item_id == &"" or item_id == ICE_AXE or GunDB.is_gun(item_id)
	if not known:
		item_id = &""
	if item_id != equipped:
		equipped = item_id
		_apply_equipped()
		equipped_changed.emit(item_id)
	return known


func _apply_equipped() -> void:
	if wielder == null:
		return  # the hotbar may call equip() before setup()
	wielder.hold_item(equipped)


## Left click: use what's in your hand.
func use_equipped() -> void:
	if equipped == ICE_AXE:
		swing_axe()
	elif GunDB.is_gun(equipped):
		if aiming:
			fire_gun()
		elif combat.time >= _hint_at:
			_hint_at = combat.time + 2.0
			_flash.call("Hold right click to aim, then left click to fire", Color("fff3e0"))


func _unhandled_input(event: InputEvent) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or not player.input_enabled:
		return
	if event.is_action_pressed(&"attack"):
		use_equipped()
	elif event.is_action_pressed(&"throw_rock"):
		throw_rock()
	elif event.is_action_pressed(&"axe_swing"):
		swing_axe()
	elif event is InputEventKey and event.pressed and not event.echo and not InputMap.has_action(&"hotbar_1"):
		var slot := SLOT_KEYS.find((event as InputEventKey).physical_keycode)
		if slot >= 0:
			equip(&"" if equipped == SLOT_ITEMS[slot] else SLOT_ITEMS[slot])


func _physics_process(_delta: float) -> void:
	# Hold left click to keep firing an automatic gun.
	if aiming and GunDB.is_gun(equipped) and GunDB.SPECS[equipped].auto and not _forced_aim \
			and Input.is_action_pressed(&"attack") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		fire_gun()
	if _strike_at >= 0.0 and combat.time >= _strike_at:
		_strike_at = -1.0
		_strike()


func _process(delta: float) -> void:
	if player == null:
		return
	var want := GunDB.is_gun(equipped) and is_planted() and player.input_enabled \
		and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_action_pressed(&"aim")
	set_aiming(want or (aiming and _forced_aim))
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		if _base_fov < 0.0:
			_base_fov = cam.fov
		cam.fov = lerpf(cam.fov, _base_fov * (combat.tuning.aim_zoom if aiming else 1.0), 1.0 - exp(-12.0 * delta))
		if feel != null:
			feel.offset = Vector2(combat.tuning.aim_shoulder if aiming else 0.0, 0.0)
		var rig := cam.get_parent() as CameraRig
		if rig != null:
			# Aiming lets you look further up, at climbers above you.
			if _base_max_pitch < 0.0:
				_base_max_pitch = rig.max_pitch
			rig.max_pitch = maxf(_base_max_pitch, combat.tuning.aim_max_pitch) if aiming else _base_max_pitch
			if not aiming:
				rig.pitch = minf(rig.pitch, rig.max_pitch)
		if aiming:
			wielder.face(-cam.global_basis.z)
	_crosshair.aim = aiming



## Aim in or out (tests call this; players hold right click).
func set_aiming(on: bool, forced: bool = false) -> void:
	if forced:
		_forced_aim = on
	on = on and GunDB.is_gun(equipped) and is_planted()
	if on == aiming:
		return
	aiming = on
	wielder.set_aiming(on)


## Standing on the ground or a ledge: you can aim a gun.
func is_planted() -> bool:
	return not player.climbing and player.is_on_floor()


## Picked something up off the ground (rocks, a gun, ammo). Returns true if
## it went into your inventory.
func pick_up(item_id: StringName, count: int) -> bool:
	var inv := _inv()
	if inv == null:
		return false
	if GunDB.is_gun(item_id):
		return _pick_up_gun(inv, item_id, maxi(count, 1))
	var gun := GunDB.gun_for_ammo(item_id)
	if gun != &"":
		return _add_ammo(inv, gun, count * _per_pickup(gun)) > 0
	if item_id == ROCK:
		if rocks >= int(combat.tuning.rocks_max):
			return false
		var n := mini(count, int(combat.tuning.rocks_max) - rocks)
		if int(inv.add_to(0, ROCK, n)) <= 0:
			return false
		rocks_changed.emit(rocks)
		picked_up.emit(ROCK, n)
		_flash.call("+%d rock%s (F to throw)" % [n, "" if n == 1 else "s"], Color("fff3e0"))
		return true
	return int(inv.add_item(item_id, count)) > 0


func _spec_name(gun: StringName) -> String:
	return str(ItemDB.info(gun).get("name", gun))


## Rounds one gun pickup (or ammo box) brings.
func _per_pickup(gun: StringName) -> int:
	match gun:
		GunDB.PISTOL:
			return int(combat.tuning.pistol_ammo_per_pickup)
		GunDB.RIFLE:
			return int(combat.tuning.rifle_ammo_per_pickup)
	return int(combat.tuning.flares_per_pistol)


func _ammo_cap(gun: StringName) -> int:
	match gun:
		GunDB.PISTOL:
			return int(combat.tuning.pistol_ammo_max)
		GunDB.RIFLE:
			return int(combat.tuning.rifle_ammo_max)
	return int(combat.tuning.gun_ammo)


## Max for a hotbar count ("rocks", "ammo", "pistol_rounds", "rifle_rounds").
func hud_max(what: String) -> int:
	match what:
		"rocks":
			return int(combat.tuning.rocks_max)
		"pistol_rounds":
			return _ammo_cap(GunDB.PISTOL)
		"rifle_rounds":
			return _ammo_cap(GunDB.RIFLE)
	return _ammo_cap(FLARE_PISTOL)


## Adds rounds for a gun up to the carry limit. Returns how many were added.
func _add_ammo(inv: Node, gun: StringName, rounds: int) -> int:
	var ammo_id := GunDB.ammo_of(gun)
	var room := _ammo_cap(gun) - _carried(ammo_id)
	var n := mini(rounds, room)
	if n <= 0 or int(inv.add_to(0, ammo_id, n)) <= 0:
		return 0
	picked_up.emit(ammo_id, n)
	_flash.call("+%d %s" % [n, str(ItemDB.info(ammo_id).get("name", ammo_id)).to_lower()], Color("f2c14e"))
	return n


func _pick_up_gun(inv: Node, gun: StringName, count: int) -> bool:
	var rounds := count * _per_pickup(gun)
	if _carried(gun) > 0:
		return _add_ammo(inv, gun, rounds) > 0  # full: leave it lying there
	if int(inv.add_to(0, gun, 1)) <= 0:
		_flash.call("No room for the %s" % _spec_name(gun).to_lower(), Color("f2c14e"))
		return false
	var belted := _belt_it(inv, gun)
	var ammo_id := GunDB.ammo_of(gun)
	inv.add_to(0, ammo_id, mini(rounds, _ammo_cap(gun)))
	picked_up.emit(gun, 1)
	_flash.call("%s + %d rounds: %s" % [_spec_name(gun), mini(rounds, _ammo_cap(gun)),
		"pick it on the hotbar, right click to aim" if belted else "belt is full, drag it to a belt slot in your pack (I)"], Color("f2c14e"))
	return true


## Moves a just-added item from the pack onto a free belt slot, if there is one.
func _belt_it(inv: Node, item_id: StringName) -> bool:
	var has_room := false
	for slot: Dictionary in inv.slots(3):
		has_room = has_room or slot.is_empty()
	if not has_room:
		return false
	var pack: Array = inv.slots(0)
	for i in pack.size():
		if (pack[i] as Dictionary).get("id", &"") == item_id:
			return inv.move(0, i, 3)
	return false


## Hitscan flare pistol, along the crosshair. Returns true if it hit a rival.
func fire_gun() -> bool:
	if not GunDB.is_gun(equipped) or combat.time < _gun_ready_at:
		return false
	var spec: Dictionary = GunDB.SPECS[equipped]
	var ammo_id: StringName = spec.ammo
	if not is_planted():
		_flash.call("You need both feet down to aim: stand on a ledge or the ground", Color("f2c14e"))
		return false
	if _carried(ammo_id) <= 0:
		_gun_ready_at = combat.time + 0.4
		if combat.time >= _hint_at:
			_hint_at = combat.time + 1.5
			_flash.call("Out of %s" % str(ItemDB.info(ammo_id).get("name", ammo_id)).to_lower(), Color("f2c14e"))
		CombatSfx.play(self, &"clink", _hand_pos(), -14.0, 1.8)
		return false
	_use_one(ammo_id)
	var tune: Tuning = combat.tuning
	_gun_ready_at = combat.time + float(tune.get(str(spec.cooldown)))
	var shot_range := float(tune.get(str(spec.range)))
	var muzzle := wielder.muzzle_position() if wielder.guns.has(equipped) else _hand_pos()
	var ray := _crosshair_ray()
	var from: Vector3 = ray[0]
	var dir: Vector3 = ray[1]
	var spread := deg_to_rad(float(spec.spread) * tune.rifle_spread_deg)
	if spread > 0.0:
		var side := dir.cross(Vector3.UP).normalized()
		dir = dir.rotated(side, randf_range(-spread, spread)).rotated(Vector3.UP, randf_range(-spread, spread)).normalized()
	var to := from + dir * shot_range
	var wall := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	if not wall.is_empty():
		to = wall["position"]
	# The rival whose body is nearest the shot line, within reach of it.
	var target: Climber = null
	var best := tune.gun_hit_radius
	for c in combat.climbers():
		if c == climber:
			continue
		var p := Combat.body_pos(c)
		var along := (p - from).dot(dir)
		if along <= 0.0 or along > from.distance_to(to) + 0.3:
			continue
		var off := p.distance_to(from + dir * along)
		if off <= best:
			best = off
			target = c
	var hit := false
	if target != null:
		to = Combat.body_pos(target)
		hit = combat.hit(target, spec.kind, muzzle, climber)
	CombatSfx.play(self, spec.sound, muzzle, -3.0)
	if feel != null:
		feel.shake(tune.hit_shake * 0.3 * float(spec.kick))
		feel.burst(muzzle, Color("ffb347"), 6)
	_kick_camera(tune.gun_kick * float(spec.kick))
	fired.emit(muzzle, to, hit)
	return hit


## The camera jumps up a little with each shot.
func _kick_camera(amount: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var rig := cam.get_parent() as CameraRig if cam != null else null
	if rig != null:
		rig.pitch = minf(rig.pitch + amount, rig.max_pitch)


## From the camera through the middle of the screen (the crosshair). Uses the
## camera's projection so the over-the-shoulder offset is included.
func _crosshair_ray() -> Array:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return [_hand_pos(), _aim_dir()]
	var mid := get_viewport().get_visible_rect().size * 0.5
	var dir := cam.project_ray_normal(mid)
	var origin := cam.project_ray_origin(mid)
	# Start level with the player so rock behind you can't block the shot.
	var start := origin + dir * maxf((_hand_pos() - origin).dot(dir) - 0.3, 0.0)
	return [start, dir]


## F: throw a rock. On a wall you break one off the rock; on the ground you
## need one you've picked up.
func throw_rock() -> ThrownRock:
	if combat.time < _throw_ready_at or climber.mantling:
		return null
	var from_wall := player.climbing
	if not from_wall and rocks <= 0:
		_flash.call("No rocks: pick some up off the ground (or climb and break one off)", Color("f2c14e"))
		return null
	if not from_wall:
		_use_one(ROCK)
		rocks_changed.emit(rocks)
	_pay_grip()
	var from := _hand_pos()
	var dir := _aim_dir()
	var rock := ThrownRock.new()
	rock.combat = combat
	rock.thrower = climber
	var target := _lock_on(from, dir, combat.tuning.rock_range)
	if target != null:
		rock.velocity = Combat.aim_velocity(from, Combat.body_pos(target), combat.tuning.rock_speed, combat.tuning.rock_gravity)
	else:
		rock.velocity = dir * combat.tuning.rock_speed + Vector3.UP * 2.0
	add_child(rock)
	rock.global_position = from
	CombatSfx.play(self, &"whoosh", from, -10.0, 1.6)
	_throw_ready_at = combat.time + combat.tuning.throw_cooldown_sec
	return rock


func _build_crosshair() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 7
	add_child(layer)
	_crosshair = Crosshair.new()
	_crosshair.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker_sound = AudioStreamPlayer.new()
	_marker_sound.stream = CombatSfx.stream(&"marker")
	_marker_sound.volume_db = -6.0
	add_child(_marker_sound)
	layer.add_child(_crosshair)


## Your hit landed: a hit marker on the crosshair and a tick sound (no text).
func hit_marker(heavy: bool) -> void:
	if _crosshair != null:
		_crosshair.show_marker(heavy)
	if _marker_sound != null and _marker_sound.is_inside_tree():
		_marker_sound.pitch_scale = 0.8 if heavy else 1.0
		_marker_sound.play()
	hit_marked.emit(heavy)


## The middle of the screen: a ring and dot while aiming, and a hit marker
## (four short slanted lines) for a moment when one of your hits lands.
class Crosshair:
	extends Control

	var aim := false:
		set(v):
			if v != aim:
				aim = v
				queue_redraw()
	var _marker := 0.0
	var _heavy := false

	func show_marker(heavy: bool) -> void:
		_marker = 0.22
		_heavy = heavy
		queue_redraw()

	func _process(delta: float) -> void:
		if _marker > 0.0:
			_marker -= delta
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		if _marker > 0.0:
			var col := Color("ff6b3d") if _heavy else Color.WHITE
			col.a = clampf(_marker / 0.12, 0.0, 1.0)
			var grow := (1.0 - _marker / 0.22) * 4.0
			for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				var n := d.normalized()
				draw_line(c + n * (9.0 + grow), c + n * (19.0 + grow), Color(0, 0, 0, col.a * 0.5), 5.0, true)
				draw_line(c + n * (9.0 + grow), c + n * (19.0 + grow), col, 3.0, true)
		if not aim:
			return
		var col := Color("fff3e0")
		var shadow := Color(0, 0, 0, 0.45)
		draw_arc(c, 14.0, 0.0, TAU, 40, shadow, 4.0, true)
		draw_arc(c, 14.0, 0.0, TAU, 40, col, 2.0, true)
		draw_circle(c, 2.5, Color("ff6b3d"))
		for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(c + d * 18.0, c + d * 26.0, col, 2.0, true)


## Starts an ice axe swing (drawing the axe if it's on your back). The blade
## connects a moment later; `swung` reports whether it hit. Returns true if a
## swing started.
func swing_axe() -> bool:
	if combat.time < _axe_ready_at or climber.mantling or _strike_at >= 0.0:
		return false
	if equipped != ICE_AXE:
		equip(ICE_AXE)
	_axe_ready_at = combat.time + combat.tuning.axe_cooldown_sec
	_pay_grip()
	var target := _axe_target(axe_reach() + 0.8)
	if not player.climbing:
		# Turn into the swing and step forward.
		var dir := _aim_dir()
		if target != null:
			dir = Combat.body_pos(target) - Combat.body_pos(climber)
		wielder.face(dir)
		var flat := Vector3(dir.x, 0, dir.z).normalized()
		player.velocity += flat * combat.tuning.axe_lunge
	var delay := wielder.swing(combat.tuning.axe_swing_speed)
	_strike_at = combat.time + delay
	CombatSfx.play(self, &"whoosh", Combat.body_pos(climber), -6.0, 1.15)
	return true


## The moment the blade comes down: hit whoever is in reach in front of you.
func _strike() -> void:
	var from := Combat.body_pos(climber)
	var target := _axe_target(axe_reach())
	var hit := target != null and combat.hit(target, Combat.AXE, from, climber, axe_damage_scale())
	if not hit and player.climbing:
		# Missed on the wall: the pick bites the rock.
		var tip := wielder.pick_position()
		CombatSfx.play(self, &"clink", tip, -4.0)
		if feel != null:
			feel.burst(tip, CombatFeel.SPARK, 8)
			feel.shake(combat.tuning.hit_shake * 0.25)
	swung.emit(hit)


## Reach of the axe in your hand: the titanium axe reaches further.
func axe_reach() -> float:
	return combat.tuning.axe_reach + (combat.tuning.titanium_axe_reach if axe_item == &"titanium_axe" else 0.0)


## Grip damage multiplier of the axe in your hand (steel and titanium hit harder).
func axe_damage_scale() -> float:
	match axe_item:
		&"steel_axe":
			return combat.tuning.steel_axe_damage
		&"titanium_axe":
			return combat.tuning.titanium_axe_damage
	return 1.0


## The nearest rival in reach. On foot they must be roughly in front of you
## (where you're looking); on the wall anyone in reach.
func _axe_target(reach: float) -> Climber:
	var from := Combat.body_pos(climber)
	var look := _aim_dir()
	var best: Climber = null
	var best_d := reach
	for c in combat.climbers():
		if c == climber:
			continue
		var to := Combat.body_pos(c) - from
		if to.length() > best_d:
			continue
		if not player.climbing and Vector3(to.x, 0, to.z).length() > 0.4 \
				and Vector3(look.x, 0, look.z).angle_to(Vector3(to.x, 0, to.z)) > deg_to_rad(combat.tuning.axe_arc_deg):
			continue
		best = c
		best_d = to.length()
	return best


## Never knocks yourself off: the last bit of grip is yours to keep.
func _pay_grip() -> void:
	if player.climbing and not combat.tuning.infinite_grip:
		climber.grip = maxf(climber.grip - combat.tuning.wall_attack_cost, minf(climber.grip, 1.0))


func _hand_pos() -> Vector3:
	var out := climber.normal * 0.15 if player.climbing else Vector3.ZERO
	return Combat.body_pos(climber) + Vector3.UP * 0.45 + out


func _aim_dir() -> Vector3:
	var cam := player.get_viewport().get_camera_3d()
	if player.climbing or cam == null:
		return Vector3.UP if player.climbing else Vector3.FORWARD
	return -cam.global_basis.z


## On foot: the visible rival nearest to the aim line, inside the aim-assist
## cone. On the wall: the nearest visible rival.
func _lock_on(from: Vector3, dir: Vector3, max_range: float) -> Climber:
	var best: Climber = null
	var best_score := INF if player.climbing else deg_to_rad(combat.tuning.aim_assist_deg)
	for c in combat.climbers():
		if c == climber:
			continue
		var to := Combat.body_pos(c) - from
		var score := to.length() if player.climbing else dir.angle_to(to)
		if to.length() <= max_range and score <= best_score and Combat.can_see(player, from, Combat.body_pos(c)):
			best = c
			best_score = score
	return best
