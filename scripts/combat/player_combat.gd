class_name PlayerCombat
extends Node
## Your weapons: left click uses what's in your hand (rocks when it's empty),
## right click (or V) swings the ice axe, F (or T) fires the flare pistol.
## G always throws a rock. On the wall, throwing or swinging takes a hand off the
## rock for a moment, so it costs some grip. The pistol only works standing up,
## on the ground or a ledge.
## Rocks and shots lock on to a rival in front of you; on the wall, to the
## nearest one in sight.
##
## Hotbar hook: the hotbar calls equip(item_id) with &"climbing_axe", &"rocks",
## &"flare_pistol" or &"" (empty hands); anything else leaves your hands empty.
## Without a hotbar (no "hotbar_1" action), keys 1, 2 and 3 pick them here.

signal rocks_changed(count: int)
## The axe swing reached its strike point (hit = it connected with someone).
signal swung(hit: bool)
signal fired(from: Vector3, to: Vector3, hit: bool)
signal equipped_changed(item_id: StringName)

## Item ids, as the inventory's hotbar uses them.
const ICE_AXE := &"climbing_axe"
const ROCK := &"rocks"
const FLARE_PISTOL := &"flare_pistol"
## Other names for the same things (the "Old ice axe" loot is &"ice_axe").
const ALIASES: Dictionary[StringName, StringName] = {&"ice_axe": ICE_AXE, &"rock": ROCK,
	&"steel_axe": ICE_AXE, &"titanium_axe": ICE_AXE}
## Fallback slot keys until the hotbar exists.
const SLOT_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3]
const SLOT_ITEMS: Array[StringName] = [ICE_AXE, ROCK, FLARE_PISTOL]

var combat: Combat
var climber: Climber
var player: Player
var rocks := 0
var ammo := 0
## What's in your hand.
var equipped: StringName = &""
## Which axe is in your hand (ice axe, steel or titanium from the learning bench).
var axe_item: StringName = ICE_AXE
var wielder: AxeWielder
var feel: CombatFeel

var _throw_ready_at := 0.0
var _axe_ready_at := 0.0
var _gun_ready_at := 0.0
var _refill_t := 0.0
var _flash: Callable
var _strike_at := -1.0


func setup(rules: Combat, player_climber: Climber, ground_player: Player, flash: Callable) -> void:
	combat = rules
	climber = player_climber
	player = ground_player
	_flash = flash
	rocks = int(combat.tuning.rocks_max)
	ammo = int(combat.tuning.gun_ammo)
	wielder = AxeWielder.new()
	wielder.name = "AxeWielder"
	add_child(wielder)
	var model := AxeWielder.model_of(player)
	if model != null:
		wielder.setup(model)
	wielder.set_equipped(equipped == ICE_AXE)


## Hotbar hook: put this item in your hand. Returns false (and leaves your
## hands empty) for items that aren't weapons.
func equip(item_id: StringName) -> bool:
	if ALIASES.get(item_id, item_id) == ICE_AXE:
		axe_item = item_id if item_id != &"ice_axe" else ICE_AXE
		if wielder != null and wielder.axe != null:
			wielder.axe.set_look(axe_item)  # steel and titanium axes have their own colours
	item_id = ALIASES.get(item_id, item_id)
	var known := item_id in [&"", ICE_AXE, ROCK, FLARE_PISTOL]
	if not known:
		item_id = &""
	if item_id != equipped:
		equipped = item_id
		if wielder != null:  # the hotbar may call this before setup()
			wielder.set_equipped(item_id == ICE_AXE)
		equipped_changed.emit(item_id)
	return known


## Left click: use what's in your hand.
func use_equipped() -> void:
	match equipped:
		ICE_AXE:
			swing_axe()
		FLARE_PISTOL:
			fire_gun()
		_:
			throw_rock()


func _unhandled_input(event: InputEvent) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or not player.input_enabled:
		return
	if event.is_action_pressed(&"throw_rock"):
		if event is InputEventMouseButton:
			use_equipped()
		else:
			throw_rock()
	elif event.is_action_pressed(&"axe_swing"):
		swing_axe()
	elif event.is_action_pressed(&"fire_gun"):
		fire_gun()
	elif event is InputEventKey and event.pressed and not event.echo and not InputMap.has_action(&"hotbar_1"):
		var slot := SLOT_KEYS.find((event as InputEventKey).physical_keycode)
		if slot >= 0:
			# Same key again puts it away.
			equip(&"" if equipped == SLOT_ITEMS[slot] else SLOT_ITEMS[slot])


func _physics_process(delta: float) -> void:
	if _strike_at >= 0.0 and combat.time >= _strike_at:
		_strike_at = -1.0
		_strike()
	# Pick up rocks (and, for the prototype, flares) one by one on the ground.
	if player == null or player.climbing or player.global_position.y > 0.5:
		return
	_refill_t += delta
	if _refill_t < combat.tuning.refill_sec:
		return
	_refill_t = 0.0
	ammo = mini(ammo + 1, int(combat.tuning.gun_ammo))
	if rocks < int(combat.tuning.rocks_max):
		rocks += 1
		rocks_changed.emit(rocks)


## Standing on the ground or a ledge: you can aim a gun.
func is_planted() -> bool:
	return not player.climbing and player.is_on_floor()


## Hitscan flare pistol. Returns true if it hit a rival.
func fire_gun() -> bool:
	if combat.time < _gun_ready_at:
		return false
	if not is_planted():
		_flash.call("You need both feet down to aim: stand on a ledge or the ground", Color("f2c14e"))
		return false
	if ammo <= 0:
		_flash.call("Out of flares", Color("f2c14e"))
		return false
	ammo -= 1
	_gun_ready_at = combat.time + combat.tuning.gun_cooldown_sec
	var from := _hand_pos()
	var dir := _aim_dir()
	var target := _lock_on(from, dir, combat.tuning.gun_range)
	var hit := target != null and combat.hit(target, Combat.GUN, from)
	var to := from + dir * combat.tuning.gun_range
	if target != null:
		to = Combat.body_pos(target)
	else:
		var wall := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
		if not wall.is_empty():
			to = wall["position"]
	CombatSfx.play(self, &"pop", from, -3.0)
	fired.emit(from, to, hit)
	return hit


func throw_rock() -> ThrownRock:
	if combat.time < _throw_ready_at or climber.mantling:
		return null
	if rocks <= 0:
		_flash.call("Out of rocks: walk on the ground to pick some up", Color("f2c14e"))
		return null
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
	rocks -= 1
	rocks_changed.emit(rocks)
	_throw_ready_at = combat.time + combat.tuning.throw_cooldown_sec
	return rock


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
	var hit := target != null and combat.hit(target, Combat.AXE, from, axe_damage_scale())
	if not hit and player.climbing:
		# Missed on the wall: the pick bites the rock.
		var tip := wielder.pick_position()
		CombatSfx.play(self, &"clink", tip, -4.0)
		if feel != null:
			feel.burst(tip, CombatFeel.SPARK, 8)
			feel.shake(combat.tuning.hit_shake * 0.25)
	elif target == null:
		_flash.call("Swing! (nobody in reach)", Color("fff3e0"))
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
