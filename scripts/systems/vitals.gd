extends Node
## Autoload "Vitals": health and stamina, and how they work with grip and pack weight.
##
## Grip (on the Climber) is your forearms: seconds. Stamina is your legs and lungs:
## about a minute. Health is your body: the whole expedition.
## - Pack weight drains stamina faster and, over heavy_pack_kg, stops sprinting.
## - Grip and stamina are separate (tuning.stamina_caps_grip turns the old link back on).
## - Low health (injured) halves stamina regen and lowers the grip cap further.
## - Hard landings hurt. Combat on the ground calls damage(); on a wall, hits drain grip.
##
## Call bind(player, climber) once in any scene with a player. Vitals doesn't change
## the climbing code: it writes Climber.carried_weight from the pack, caps Climber.grip,
## and sets Player.can_sprint / can_jump.

signal health_changed(health: float, max_health: float)
signal stamina_changed(stamina: float, max_stamina: float)
signal damaged(amount: float, source: String)
signal downed
signal exhausted_changed(exhausted: bool)

var tuning: Tuning = preload("res://tuning/tuning.tres")
var health := 100.0
var stamina := 100.0
## Bonus stamina from good food: on top of max, spent first, never regrows.
var stamina_bonus := 0.0
## Seconds of "second wind" (passive stamina regen) left.
var second_wind_left := 0.0
var exhausted := false
var is_downed := false

var player: Player
var climber: Climber
## What the last apply_item() did, or why it did nothing (shown by the HUD).
var use_message := ""
var _since_effort := 99.0


func _ready() -> void:
	# Run after the player and climber each physics frame, so the grip cap wins.
	process_physics_priority = 100
	reset()


func bind(p: Player, c: Climber) -> void:
	player = p
	climber = c
	if c.tuning != null:
		tuning = c.tuning
	is_downed = false
	if health <= 0.0:
		reset()
	p.landed.connect(_on_landed)
	if p.has_signal(&"jumped"):
		p.jumped.connect(_on_jumped)
	c.loot_picked.connect(_on_loot_picked)
	_sync_climber()


## Full health and stamina, e.g. after waking up at Base Camp.
func reset() -> void:
	health = tuning.max_health
	stamina = max_stamina()
	stamina_bonus = 0.0
	second_wind_left = 0.0
	if is_instance_valid(climber):
		climber.grip_reserve = 0.0
	exhausted = false
	is_downed = false
	health_changed.emit(health, tuning.max_health)
	stamina_changed.emit(stamina, max_stamina())


func health_ratio() -> float:
	return clampf(health / tuning.max_health, 0.0, 1.0)


func stamina_ratio() -> float:
	return clampf(stamina / max_stamina(), 0.0, 1.0)


func is_injured() -> bool:
	return health_ratio() < tuning.injured_below


func is_heavy() -> bool:
	return Inventory.carried_weight() >= heavy_limit_kg()


## Carried kilos at which sprinting stops: more with a better backpack, Pack Mule and carry shoes.
func heavy_limit_kg() -> float:
	return tuning.heavy_pack_kg * _learning(&"heavy_pack_scale") * (1.0 + Inventory.shoe_stat(&"carry"))


## The weight your body feels: what you carry, eased by a better backpack. Drives how fast
## grip and stamina drain.
func felt_weight() -> float:
	return Inventory.carried_weight() * _learning(&"pack_load_scale")


## The most grip you can have right now, as a share of max grip.
func grip_cap() -> float:
	var cap := 1.0
	if tuning.stamina_caps_grip:
		cap = lerpf(tuning.grip_cap_at_zero_stamina, 1.0, stamina_ratio())
	if is_injured():
		cap *= tuning.injured_grip_cap
	return cap


func damage(amount: float, source: String = "") -> void:
	if is_downed or amount <= 0.0 or tuning.god_mode:
		return
	health = maxf(health - amount, 0.0)
	damaged.emit(amount, source)
	health_changed.emit(health, tuning.max_health)
	if health <= 0.0:
		is_downed = true
		downed.emit()


func heal(amount: float) -> void:
	if is_downed:
		return
	health = minf(health + amount, tuning.max_health)
	health_changed.emit(health, tuning.max_health)


func restore_stamina(amount: float) -> void:
	_set_stamina(stamina + amount)


func spend_stamina(amount: float) -> void:
	_since_effort = 0.0
	if stamina_bonus > 0.0:
		var from_bonus := minf(stamina_bonus, amount)
		stamina_bonus -= from_bonus
		amount -= from_bonus
		stamina_changed.emit(stamina, max_stamina())
	_set_stamina(stamina - amount)


func add_bonus_stamina(amount: float) -> void:
	stamina_bonus = minf(stamina_bonus + amount, tuning.bonus_stamina_max)
	stamina_changed.emit(stamina, max_stamina())


## Max stamina, with the Deep Lungs skill from the learning bench.
func max_stamina() -> float:
	return tuning.max_stamina * _learning(&"stamina_scale") * (1.0 + Inventory.shoe_stat(&"stamina"))


## A skill multiplier from the Learning autoload (1.0 if it isn't loaded).
func _learning(method: StringName) -> float:
	var l := get_node_or_null(^"/root/Learning")
	return float(l.call(method)) if l != null else 1.0


## Effect of using an item (ItemDB "use"). Returns false if it would do nothing;
## use_message then says why, and after a use it says what happened.
func apply_item(use: String) -> bool:
	var why := why_not(use)
	if why != "":
		use_message = why
		return false
	match use:
		"grip":
			var before := climber.grip
			climber.grip = minf(climber.grip + tuning.chalk_grip, climber.tuning.max_grip * grip_cap())
			use_message = "Chalked up: +%d grip" % roundi(climber.grip - before)
		"grip_big", "grip_full":
			var before_g := climber.grip
			var add := tuning.liquid_chalk_grip if use == "grip_big" else climber.tuning.max_grip
			climber.grip = minf(climber.grip + add, climber.tuning.max_grip * grip_cap())
			var bars := tuning.liquid_chalk_extra_bars if use == "grip_big" else tuning.chalk_bucket_extra_bars
			climber.grip_reserve = maxf(climber.grip_reserve, bars * climber.tuning.max_grip)
			use_message = "Chalked up: +%d grip, %d bars" % [roundi(climber.grip - before_g), bars + 1]
		"stamina", "stamina_small", "stamina_big", "stamina_ration":
			var before_s := stamina
			match use:
				"stamina": restore_stamina(tuning.energy_bar_stamina)
				"stamina_big":
					restore_stamina(tuning.trail_mix_stamina)
					add_bonus_stamina(tuning.trail_mix_bonus_stamina)
				"stamina_ration":
					restore_stamina(max_stamina())
					add_bonus_stamina(tuning.summit_ration_bonus_stamina)
					second_wind_left = tuning.second_wind_seconds
				_: restore_stamina(tuning.water_stamina)
			use_message = "+%d stamina" % roundi(stamina - before_s)
			if use == "stamina_big":
				use_message += ", +%d bonus" % roundi(tuning.trail_mix_bonus_stamina)
			elif use == "stamina_ration":
				use_message += ", +%d bonus, second wind %ds" % [roundi(tuning.summit_ration_bonus_stamina), roundi(tuning.second_wind_seconds)]
		"heal_small", "heal_big":
			var before_h := health
			heal(tuning.bandage_heal if use == "heal_small" else tuning.first_aid_heal)
			use_message = "Patched up: +%d health" % roundi(health - before_h)
	return true


## Why using an item of this kind would do nothing right now ("" if it would work).
func why_not(use: String) -> String:
	match use:
		"grip", "grip_big", "grip_full":
			if not is_instance_valid(climber):
				return "Chalk only helps on the wall"
			var full := climber.grip >= climber.tuning.max_grip * grip_cap() - 0.5
			var bars := 0
			if use == "grip_big":
				bars = tuning.liquid_chalk_extra_bars
			elif use == "grip_full":
				bars = tuning.chalk_bucket_extra_bars
			if full and climber.grip_reserve >= bars * climber.tuning.max_grip - 0.5:
				return "Grip is already full" if bars == 0 else "Already coated in chalk"
		"stamina", "stamina_small", "stamina_big", "stamina_ration":
			var bonus_room := (use == "stamina_big" or use == "stamina_ration") and stamina_bonus < tuning.bonus_stamina_max - 0.5
			bonus_room = bonus_room or (use == "stamina_ration" and second_wind_left <= 0.0)
			if stamina >= max_stamina() - 0.5 and not bonus_room:
				return "Stamina is already full"
		"heal_small", "heal_big":
			if is_downed:
				return "Too late for that"
			if health >= tuning.max_health - 0.5:
				return "Already at full health"
		"":
			return "Can't use that"
		_:
			return "Can't use that"
	return ""


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(climber):
		return
	_sync_climber()
	# Exhausted at zero, until stamina is back above the threshold.
	var was := exhausted
	if stamina <= 0.0:
		exhausted = true
	elif stamina >= max_stamina() * tuning.exhausted_until:
		exhausted = false
	if was != exhausted:
		exhausted_changed.emit(exhausted)
	_since_effort += delta
	if second_wind_left > 0.0:
		second_wind_left = maxf(second_wind_left - delta, 0.0)
		_set_stamina(stamina + tuning.second_wind_regen_per_sec * delta)
	var load := 1.0 + felt_weight() * tuning.stamina_per_kg
	var on_floor := player.is_on_floor() and not player.climbing
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var sprinting := on_floor and speed > (tuning.ground_jog_speed + tuning.ground_sprint_speed) * 0.5
	if sprinting:
		spend_stamina(tuning.sprint_stamina_per_sec * load * delta)
	elif player.climbing and not climber.mantling:
		var moving := climber.velocity.length() > 0.15 or climber.is_leaping()
		var drain := tuning.climb_stamina_per_sec * load * (1.0 if moving else tuning.hang_drain_share)
		spend_stamina(drain * delta)
	elif on_floor and _since_effort > tuning.stamina_regen_delay:
		var regen := tuning.stamina_regen_per_sec * (tuning.injured_regen_share if is_injured() else 1.0)
		_set_stamina(stamina + regen * delta)
	player.can_sprint = not exhausted and not is_heavy()
	player.speed_scale = 1.0 + Inventory.shoe_stat(&"speed") * tuning.shoe_speed_strength
	# Grip shoes: standing on the ground tops up their extra rings (chalk can add more on top).
	var rings := Inventory.shoe_stat(&"grip")
	if rings > 0.0 and on_floor:
		climber.grip_reserve = maxf(climber.grip_reserve, rings * climber.tuning.max_grip)
	player.can_jump = not exhausted
	# Low stamina and injuries cap grip.
	if not climber.tuning.infinite_grip:
		climber.grip = minf(climber.grip, climber.tuning.max_grip * grip_cap())


## Combat.hit_landed: on the ground a hit costs health; on a wall Combat already drained grip.
func on_hit(target: Climber, kind: StringName, _slipped: bool) -> void:
	if target != climber or target.active:
		return
	match kind:
		&"axe":
			damage(tuning.axe_health_damage, "axe")
		&"gun":
			damage(tuning.gun_health_damage, "gun")
		&"pistol":
			damage(tuning.pistol_health_damage, "pistol")
		&"rifle":
			damage(tuning.rifle_health_damage, "rifle")
		_:
			damage(tuning.rock_health_damage, str(kind))


func _sync_climber() -> void:
	climber.carried_weight = felt_weight()
	climber.carried_value = Inventory.carried_value()


func _set_stamina(v: float) -> void:
	var nv := clampf(v, 0.0, max_stamina())
	if not is_equal_approx(nv, stamina):
		stamina = nv
		stamina_changed.emit(stamina, max_stamina())


func _on_landed(fall_m: float, _hard: bool) -> void:
	var over := fall_m - tuning.fall_damage_from_m
	if over > 0.0:
		damage(over * tuning.fall_damage_per_m, "fall")


func _on_jumped() -> void:
	spend_stamina(tuning.jump_stamina)


func _on_loot_picked(item_name: String, weight_kg: float, loot_value: int) -> void:
	Inventory.add_loot(item_name, weight_kg, loot_value)
	_sync_climber()
