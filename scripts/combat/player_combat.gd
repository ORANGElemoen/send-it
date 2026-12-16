class_name PlayerCombat
extends Node
## Your weapons. What's in your hand comes from the belt (hotbar keys 1-5):
## - Ice axe (always belt slot 1): left click (or V) swings it.
## - Flare pistol (found out there): hold right click to aim with a crosshair,
##   left click fires. Both feet must be planted. Each pistol you pick up
##   brings a few flares; picking up another when you have one only adds flares.
## - Rocks: F throws one. On a wall you can always break one off the rock; on
##   the ground you need rocks you've picked up (press E on them), which sit in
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
signal reloaded(gun: StringName)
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
## A body as shots see it: a capsule from here below its centre to here above it.
const BODY_BELOW := 0.75
const BODY_ABOVE := 0.6
## Above this height over the body centre a hit counts as a headshot.
const HEAD_ABOVE := 0.3
const RIFLE_ID := &"rifle"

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
## How far the last shots tipped the camera up, still settling back.
var _kick_pitch := 0.0
## Rounds loaded in each gun's magazine (a gun not listed here has a full one).
var _mags: Dictionary = {}
## True while a reload is under way (you can't fire).
var reloading := false
var _reload_start := 0.0
var _reload_end := 0.0
var _auto_reload_at := -1.0
var _mag_in_played := false
## Headshots that landed (the tests read this).
var headshots := 0
## Whether the latest shot landed on a head.
var last_shot_head := false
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


func _use_many(item_id: StringName, n: int) -> void:
	for i in n:
		_use_one(item_id)


# --- Magazines ---------------------------------------------------------------
# Each gun has a magazine (the left number on the hotbar) that you shoot from;
# the rest of your ammo is the reserve (the right number). R moves rounds from
# the reserve into the mag, which takes a moment.

func mag_size(gun: StringName) -> int:
	return int(combat.tuning.get(str(GunDB.SPECS[gun].mag)))


func mag_of(gun: StringName) -> int:
	return clampi(int(_mags.get(gun, mag_size(gun))), 0, mag_size(gun))


func reserve_of(gun: StringName) -> int:
	return _carried(GunDB.ammo_of(gun))


## Starts a reload of the gun in your hand. Returns false if there is nothing
## to do (full mag, no reserve, already reloading, no gun).
func reload() -> bool:
	if reloading or not GunDB.is_gun(equipped) or player.climbing:
		return false
	if mag_of(equipped) >= mag_size(equipped) or reserve_of(equipped) <= 0:
		return false
	var secs := float(combat.tuning.get(str(GunDB.SPECS[equipped].reload)))
	reloading = true
	_reload_start = combat.time
	_reload_end = combat.time + secs
	_mag_in_played = false
	_auto_reload_at = -1.0
	wielder.reload(secs)
	CombatSfx.play(self, &"mag_out", _hand_pos(), -6.0)
	return true


func _finish_reload() -> void:
	reloading = false
	var gun := equipped
	if GunDB.is_gun(gun):
		var n := mini(mag_size(gun) - mag_of(gun), reserve_of(gun))
		_use_many(GunDB.ammo_of(gun), n)
		_mags[gun] = mag_of(gun) + n
		reloaded.emit(gun)


func _cancel_reload() -> void:
	if reloading:
		reloading = false
		wielder.stop_reload()


## 0..1 through the reload, or -1 when not reloading.
func reload_progress() -> float:
	if not reloading:
		return -1.0
	return clampf((combat.time - _reload_start) / maxf(_reload_end - _reload_start, 0.01), 0.0, 1.0)


## What the hotbar shows for a count ("rocks", "ammo", "pistol_rounds",
## "rifle_rounds"): rocks as have/max, guns as rounds in the mag / reserve.
func hud_label(what: String) -> String:
	var gun := _gun_for_hud(what)
	if gun == &"":
		return "%d/%d" % [rocks, int(combat.tuning.rocks_max)]
	return "%d/%d" % [mag_of(gun), reserve_of(gun)]


func hud_empty(what: String) -> bool:
	var gun := _gun_for_hud(what)
	if gun == &"":
		return rocks <= 0
	return mag_of(gun) + reserve_of(gun) <= 0


func _gun_for_hud(what: String) -> StringName:
	match what:
		"ammo":
			return FLARE_PISTOL
		"pistol_rounds":
			return GunDB.PISTOL
		"rifle_rounds":
			return GunDB.RIFLE
	return &""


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
		_cancel_reload()
		equipped = item_id
		_apply_equipped()
		equipped_changed.emit(item_id)
	return known


## Z: put everything away. The belt shows no slot picked.
func holster() -> void:
	var inv := get_node_or_null(^"/root/Inventory")
	if inv != null and inv.has_method(&"holster"):
		inv.call(&"holster")
	equip(&"")


## What's in your hands changes how fast the wall drains your grip: empty hands are
## normal, the ice axe helps a little, a gun in hand makes climbing harder.
func _set_hand_drain() -> void:
	if climber == null:
		return
	if combat == null:
		return
	var t: Tuning = combat.tuning
	var mult := 1.0
	if equipped == ICE_AXE:
		mult = t.axe_hand_drain_mult
	elif GunDB.is_gun(equipped):
		mult = t.gun_hand_drain_mult
	climber.hand_drain_mult = mult


func _apply_equipped() -> void:
	if wielder == null:
		return  # the hotbar may call equip() before setup()
	wielder.hold_item(equipped)
	_set_hand_drain()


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
	elif event.is_action_pressed(&"reload"):
		reload()
	elif event.is_action_pressed(&"holster"):
		holster()
	elif event is InputEventKey and event.pressed and not event.echo and not InputMap.has_action(&"hotbar_1"):
		var slot := SLOT_KEYS.find((event as InputEventKey).physical_keycode)
		if slot >= 0:
			equip(&"" if equipped == SLOT_ITEMS[slot] else SLOT_ITEMS[slot])


func _physics_process(_delta: float) -> void:
	# Hold left click to keep firing an automatic gun.
	if aiming and GunDB.is_gun(equipped) and GunDB.SPECS[equipped].auto and not _forced_aim \
			and Input.is_action_pressed(&"attack") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		fire_gun()
	if reloading:
		if player.climbing:
			_cancel_reload()
		else:
			if not _mag_in_played and combat.time >= _reload_start + (_reload_end - _reload_start) * 0.75:
				_mag_in_played = true
				CombatSfx.play(self, &"mag_in", _hand_pos(), -5.0)
			if combat.time >= _reload_end:
				_finish_reload()
	elif _auto_reload_at >= 0.0 and combat.time >= _auto_reload_at:
		_auto_reload_at = -1.0
		reload()
	if _strike_at >= 0.0 and combat.time >= _strike_at:
		_strike_at = -1.0
		_strike()


func _process(delta: float) -> void:
	if player == null:
		return
	_settle_kick(delta)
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
	if GunDB.is_gun(equipped):
		_crosshair.set_ammo(mag_of(equipped), reserve_of(equipped))
	else:
		_crosshair.set_ammo(-1, 0)
	_crosshair.reload = reload_progress()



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
	_mags.erase(gun)  # a fresh gun comes with a full magazine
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
	if not GunDB.is_gun(equipped) or combat.time < _gun_ready_at or reloading:
		return false
	var spec: Dictionary = GunDB.SPECS[equipped]
	var ammo_id: StringName = spec.ammo
	if not is_planted():
		_flash.call("You need both feet down to aim: stand on a ledge or the ground", Color("f2c14e"))
		return false
	if mag_of(equipped) <= 0:
		_gun_ready_at = combat.time + 0.4
		if reserve_of(equipped) > 0:
			reload()  # empty mag: reload by itself
		else:
			if combat.time >= _hint_at:
				_hint_at = combat.time + 1.5
				_flash.call("Out of %s" % str(ItemDB.info(ammo_id).get("name", ammo_id)).to_lower(), Color("f2c14e"))
			var audio := get_node_or_null(^"/root/Audio")
			if audio != null and audio.has_method(&"gun_dry"):
				audio.call(&"gun_dry", _hand_pos())
			else:
				CombatSfx.play(self, &"clink", _hand_pos(), -14.0, 1.8)
		return false
	_mags[equipped] = mag_of(equipped) - 1
	if mag_of(equipped) <= 0 and reserve_of(equipped) > 0:
		_auto_reload_at = combat.time + combat.tuning.auto_reload_delay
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
	# The rival nearest the shot line. A body is a capsule from the knees to the
	# top of the head, so head, chest and leg shots all count.
	var target: Climber = null
	var best := tune.gun_hit_radius
	var head_shot := false
	var reach := from.distance_to(to) + 0.6
	for c in combat.climbers():
		if c == climber:
			continue
		var centre := Combat.body_pos(c)
		var pts := Geometry3D.get_closest_points_between_segments(from, from + dir * reach, centre + Vector3.DOWN * BODY_BELOW, centre + Vector3.UP * BODY_ABOVE)
		var off := pts[0].distance_to(pts[1])
		if off <= best:
			best = off
			target = c
			to = pts[1]
			head_shot = pts[1].y > centre.y + HEAD_ABOVE
	var hit := false
	last_shot_head = head_shot
	if target != null:
		hit = combat.hit(target, spec.kind, muzzle, climber, tune.headshot_mult if head_shot else 1.0)
		if hit and head_shot:
			headshots += 1
	# Pistol and rifle shots are recorded by the Audio autoload (it hooks `fired`);
	# only the flare pistol still uses the synthesized sound.
	if equipped == GunDB.FLARE_PISTOL or get_node_or_null(^"/root/Audio") == null:
		CombatSfx.play(self, spec.sound, muzzle, -3.0)
	if feel != null:
		feel.shake(tune.hit_shake * 0.3 * float(spec.kick))
		feel.muzzle_flash(muzzle, dir, equipped == RIFLE_ID)
		if target == null and not wall.is_empty():
			feel.impact(to, wall["normal"])
	wielder.recoil()
	_kick_camera(tune.gun_kick * float(spec.kick))
	fired.emit(muzzle, to, hit)
	return hit


## The camera jumps up (and a hair sideways) with each shot, then settles back.
func _kick_camera(amount: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var rig := cam.get_parent() as CameraRig if cam != null else null
	if rig == null:
		return
	var up := minf(amount, rig.max_pitch - rig.pitch)
	rig.pitch += up
	_kick_pitch += up
	rig.yaw += randf_range(-0.25, 0.25) * amount


func _settle_kick(delta: float) -> void:
	if _kick_pitch <= 0.0001:
		_kick_pitch = 0.0
		return
	var cam := get_viewport().get_camera_3d()
	var rig := cam.get_parent() as CameraRig if cam != null else null
	if rig == null:
		return
	var back := _kick_pitch * (1.0 - exp(-combat.tuning.gun_recoil_recovery * delta))
	rig.pitch -= back
	_kick_pitch -= back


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
	## Rounds in the mag and in reserve for the gun in your hand (-1 = no gun).
	var mag := -1
	var reserve := 0
	## 0..1 while reloading, -1 otherwise.
	var reload := -1.0:
		set(v):
			if not is_equal_approx(v, reload):
				reload = v
				queue_redraw()

	func set_ammo(m: int, r: int) -> void:
		if m != mag or r != reserve:
			mag = m
			reserve = r
			queue_redraw()

	func show_marker(heavy: bool) -> void:
		_marker = 0.22
		_heavy = heavy
		queue_redraw()

	func _process(delta: float) -> void:
		if _marker > 0.0:
			_marker -= delta
			queue_redraw()

	## Rounds in the mag (left) and in reserve (right) under the crosshair, and a
	## bar that fills while you reload.
	func _draw_ammo(c: Vector2) -> void:
		if mag < 0:
			return
		var font := ThemeDB.fallback_font
		var low := mag <= 0
		var col := Color("ff6b3d") if low else Color("fff3e0")
		var y := c.y + 62.0
		var left := str(mag)
		var wl := font.get_string_size(left, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		draw_string_outline(font, Vector2(c.x - 14.0 - wl, y), left, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 6, Color(0, 0, 0, 0.6))
		draw_string(font, Vector2(c.x - 14.0 - wl, y), left, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, col)
		var right := str(reserve)
		draw_string_outline(font, Vector2(c.x + 14.0, y), right, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color(0, 0, 0, 0.6))
		draw_string(font, Vector2(c.x + 14.0, y), right, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("fff3e0", 0.75))
		draw_line(c + Vector2(0, y - c.y - 20.0), c + Vector2(0, y - c.y + 2.0), Color(1, 1, 1, 0.35), 2.0)
		if reload >= 0.0:
			var w := 110.0
			var top := c + Vector2(-w * 0.5, 78.0)
			draw_rect(Rect2(top - Vector2(2, 2), Vector2(w + 4, 10)), Color(0, 0, 0, 0.55))
			draw_rect(Rect2(top, Vector2(w * reload, 6)), Color("f2c14e"))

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
		_draw_ammo(c)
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
