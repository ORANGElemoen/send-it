class_name CombatWorld
extends Node3D
## Combat in the main world: the rules, your weapons, an AI rival waiting at the
## foot of each wall, and the messages and effects for hits. Adds everything at
## runtime, so routes and stages are still edited in their own scenes.

const CLIMBER_SCENE := preload("res://scenes/climber.tscn")
const ORANGE := Color("ff6b3d")
const YELLOW := Color("f2c14e")
const CREAM := Color("fff3e0")
const RED := Color("e8483b")

@export var climber_path: NodePath
@export var player_path: NodePath
@export var hud_path: NodePath

var combat: Combat
var player_combat: PlayerCombat
## Rocks and flare pistols lying around (WeaponPickup).
var pickups: Array[WeaponPickup] = []
var feel: CombatFeel
var bots: Array[RivalBot] = []
## Rivals that wander the map, loot and fight (not tied to a wall; see RivalBrain).
var roamers: Array[RivalBot] = []
## Chests, crates and backpacks scattered over the map.
var containers: Array[LootContainer] = []
## The duel in progress, if any.
var duel: RaceChallenge
var duel_bot: RivalBot
## The rival that races you up the Extraction Tower (also in `bots`).
var race_bot: RivalBot
## The weapons text line; the systems HUD turns it off and shows weapons in its hotbar.
var show_info := true

var _climber: Climber
var _hud: Hud
var _info: Label


func _ready() -> void:
	_climber = get_node(climber_path)
	_hud = get_node(hud_path)
	var player: Player = get_node(player_path)
	combat = Combat.new()
	combat.name = "Combat"
	combat.tuning = _climber.tuning
	add_child(combat)
	feel = CombatFeel.new(_climber.tuning)
	feel.name = "CombatFeel"
	add_child(feel)
	player_combat = PlayerCombat.new()
	player_combat.name = "PlayerCombat"
	player_combat.feel = feel
	add_child(player_combat)
	player_combat.fired.connect(_on_fired)
	combat.hit_landed.connect(_on_hit)
	combat.hit_blocked.connect(_on_blocked)
	_build_info()
	_start.call_deferred(player)


## The world is built a slice at a time behind the loading screen: rivals and loot
## need its walls and ground, so wait until it is all there.
func _wait_for_world() -> void:
	while true:
		var busy := false
		var terrain := get_parent().get_node_or_null(^"Terrain") as WorldTerrain
		if terrain != null and terrain.building:
			busy = true
		var canyon := get_parent().get_node_or_null(^"Canyon")
		if canyon != null and bool(canyon.get("building")):
			busy = true
		for st in get_tree().get_nodes_in_group("map_stages"):
			if bool(st.get("building")):
				busy = true
		if not busy:
			return
		await get_tree().process_frame


func _start(player: Player) -> void:
	await _wait_for_world()
	combat.register(_climber)
	player_combat.setup(combat, _climber, player, _hud.flash)
	# The start wall, then every route. The one on the way out is a race: it only
	# starts when you come near or climb it, and topping out first earns a bonus.
	_add_rival("the start wall", Vector3(0, 0, 0), Vector3.BACK, 14.0)
	for node in get_tree().get_nodes_in_group("climb_faces"):
		var face := node as ClimbFace
		var bot := _add_rival(face.route_name, face.global_position, face.global_basis.z.normalized(), face.height)
		if face.is_extraction:
			race_bot = bot
			bot.climber.tuning.climb_speed = _climber.tuning.race_rival_speed
	for b in bots:
		if b != race_bot:
			b.needs_challenge = true
			var post := DuelPost.new()
			post.name = "Duel%s" % b.get_parent().name
			post.bot = b
			post.world = self
			add_child(post)
	_scatter_pickups(player)
	_scatter_containers()
	_add_roamers()


## Rocks at the foot of every wall, flare pistols at the start and the first
## walls, and real guns (a pistol, then a rifle) with ammo at the next ones, so
## there is something to find and fight with.
func _scatter_pickups(player: Player) -> void:
	var feet: Array[Array] = []
	for node in get_tree().get_nodes_in_group("climb_faces"):
		var face := node as ClimbFace
		feet.append([face.global_position, face.global_basis.z.normalized(), face.get_parent() is Cave])
	# The finds go to the outdoor walls nearest the start first (dark caves last),
	# so guns are easy to reach.
	feet.sort_custom(func(a: Array, b: Array) -> bool:
		if a[2] != b[2]:
			return not a[2]
		return (a[0] as Vector3).length() < (b[0] as Vector3).length())
	feet.push_front([Vector3.ZERO, Vector3.BACK])
	var finds: Array[Array] = [
		[GunDB.FLARE_PISTOL], [GunDB.PISTOL, &"pistol_ammo"], [GunDB.FLARE_PISTOL],
		[GunDB.RIFLE, &"rifle_ammo"], [GunDB.PISTOL, &"pistol_ammo"], [GunDB.RIFLE, &"rifle_ammo"],
	]
	for n in feet.size():
		var foot: Vector3 = feet[n][0]
		var out: Vector3 = Vector3(feet[n][1].x, 0, feet[n][1].z).normalized()
		var side := out.cross(Vector3.UP)
		for i in 3:
			_add_pickup(player, PlayerCombat.ROCK, foot + out * (2.6 + i * 0.4) + side * (i - 1) * 1.4, combat.tuning.rock_respawn_sec)
		if n < finds.size():
			var find: Array = finds[n]
			var respawn := combat.tuning.flare_respawn_sec if find[0] == GunDB.FLARE_PISTOL else combat.tuning.gun_respawn_sec
			_add_pickup(player, find[0], foot + out * 5.0 - side * 2.5, respawn)
			if find.size() > 1:
				_add_pickup(player, find[1], foot + out * 5.6 - side * 1.7, combat.tuning.gun_respawn_sec)


func _add_pickup(player: Player, item_id: StringName, at: Vector3, respawn: float) -> void:
	var p := WeaponPickup.new()
	p.item_id = item_id
	p.respawn_sec = respawn
	p.player = player
	p.combat = player_combat
	p.name = "%s%d" % [String(item_id).capitalize().replace(" ", ""), pickups.size() + 1]
	add_child(p)
	# Sit on whatever ground is there.
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 6.0, at + Vector3.DOWN * 8.0, 1))
	p.global_position = hit["position"] if not hit.is_empty() else at
	pickups.append(p)


func _add_rival(route: String, foot: Vector3, out: Vector3, height: float, is_roamer := false) -> RivalBot:
	var holder := Node3D.new()
	holder.name = "Rival%d" % (bots.size() + roamers.size() + 1)
	var climber: Climber = CLIMBER_SCENE.instantiate()
	climber.name = "Climber"
	var tuning: Tuning = _climber.tuning.duplicate()
	tuning.climb_speed = tuning.rival_climb_speed
	tuning.climb_drain_per_sec = tuning.rival_drain_per_sec
	tuning.infinite_grip = false
	climber.tuning = tuning
	holder.add_child(climber)
	var body := Player.new()
	body.name = "Body"
	body.is_bot = true
	body.look = ClimberDresser.load_look(1 + (bots.size() + roamers.size()) % 2)
	body.climber_path = NodePath("../Climber")
	body.debug_move = Vector2.ZERO
	holder.add_child(body)
	add_child(holder)
	NightLight.headlamp(body)  # lit after dark
	combat.register(climber)
	var bot := RivalBot.new()
	bot.name = "Bot"
	holder.add_child(bot)
	bot.route_name = route
	bot.setup(climber, _climber, combat, foot, out, height)
	bot.summited.connect(func() -> void: _hud.flash("The rival topped out %s!" % route, ORANGE))
	climber.loot_picked.connect(func(item: String, _w: float, _v: int) -> void:
		_hud.flash("A rival grabbed the %s" % item, ORANGE))
	bot.died.connect(func(where: Vector3, items: Array) -> void:
		RivalBag.drop(self, items, where)
		_hud.flash("Rival down! Loot their pack (E)", ORANGE))
	bot.warned.connect(func() -> void: _hud.flash("ROCK! Move sideways", ORANGE))
	bot.shot.connect(_on_rival_shot)
	bot.aiming.connect(func() -> void: _hud.flash("A rival is aiming at you!", RED))
	bot.looted.connect(_on_rival_looted)
	(roamers if is_roamer else bots).append(bot)
	return bot


# --- Roaming rivals ----------------------------------------------------------------------

func _terrain() -> WorldTerrain:
	return get_parent().get_node_or_null(^"Terrain") as WorldTerrain


## Rivals that walk the map, looting and fighting. They start well away from where you
## spawn, some already armed.
func _add_roamers() -> void:
	var want := int(_climber.tuning.rival_roamers)
	if want <= 0:
		return
	var terrain := _terrain()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var spots: Array[Vector3] = []
	var spawn := _climber.player.global_position
	for c in containers:
		spots.append(c.global_position)
	spots.shuffle()
	var made := 0
	for spot in spots:
		if made >= want:
			break
		if Vector2(spot.x - spawn.x, spot.z - spawn.z).length() < 60.0:
			continue
		var bot := _add_rival("roamer", spot, Vector3.BACK, 0.0, true)
		bot.roamer = true
		bot.body.global_position = spot + Vector3(2.0, 0.3, 2.0)
		var brain := RivalBrain.new()
		brain.name = "Brain"
		bot.add_child(brain)
		brain.setup(bot, terrain)
		bot.brain = brain
		if rng.randf() < _climber.tuning.rival_armed_chance:
			bot.equip(GunDB.PISTOL if rng.randf() < 0.7 else GunDB.FLARE_PISTOL, 0)
			bot.rounds = rng.randi_range(8, 20)
		made += 1


func _on_rival_shot(from: Vector3, to: Vector3, hit: bool, gun: StringName) -> void:
	_on_fired(from, to, hit)
	var snd: StringName = &"rifle" if gun == GunDB.RIFLE else (&"pop" if gun == GunDB.FLARE_PISTOL else &"shot")
	CombatSfx.play(self, snd, from, -2.0)


func _on_rival_looted(where: Vector3) -> void:
	if where.distance_to(_climber.player.global_position) < 45.0:
		_hud.flash("A rival is looting nearby", ORANGE)


# --- Chests, crates and backpacks ---------------------------------------------------------

## Scatters containers over the map (a seeded layout, so the same chests are in the
## same places every run) and puts a couple near the start so you find one at once.
func _scatter_containers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var respawn: float = _climber.tuning.loot_respawn_sec
	var terrain := _terrain()
	var want := int(_climber.tuning.loot_containers)
	# Near the start wall: a chest and a backpack on the way.
	_add_container(LootContainer.Kind.CHEST, 1, Vector3(-4.5, 0, 9.0), rng, respawn)
	_add_container(LootContainer.Kind.PACK, 1, Vector3(5.5, 0, 12.0), rng, respawn)
	# Beside the foot of every route, tougher routes pay more.
	for node in get_tree().get_nodes_in_group("climb_faces"):
		var face := node as ClimbFace
		var out := Vector3(face.global_basis.z.x, 0, face.global_basis.z.z).normalized()
		var side := out.cross(Vector3.UP)
		var k := LootContainer.Kind.CRATE if rng.randf() < 0.45 else LootContainer.Kind.CHEST
		_add_container(k, mini(1 + int(face.grade) / 3, 3), face.global_position + out * 3.5 + side * 3.2, rng, respawn)
	# Up in the raised caves and on the ledge camps (stages place the markers): a chest or crate
	# only a climber can reach.
	for n in get_tree().get_nodes_in_group("container_spots"):
		var marker := n as Marker3D
		var c := _add_container(int(marker.get_meta("container_kind", 0)) as LootContainer.Kind, int(marker.get_meta("tier", 2)), marker.global_position, rng, respawn, false)
		c.set_meta("climb_only", true)
	if terrain == null or terrain.forest == null:
		return
	var forest := terrain.forest
	var half := WorldTerrain.SIZE * 0.5 - 30.0
	var tries := 0
	var made := containers.size()
	while made < want and tries < 6000:
		tries += 1
		var x := WorldTerrain.CENTER.x + rng.randf_range(-half, half)
		var z := WorldTerrain.CENTER.y + rng.randf_range(-half, half)
		if not forest._free(x, z, 3.0) or not forest._flat_enough(x, z, 0.9):
			continue
		var near := false
		for c in containers:
			if Vector2(c.global_position.x - x, c.global_position.z - z).length() < 22.0:
				near = true
				break
		if near:
			continue
		var band := terrain.level_at(x, z) + 1  # 0 valley .. 4 summit
		var tier := clampi(1 + band, 1, 3)
		var roll := rng.randf()
		var k := LootContainer.Kind.PACK if roll < 0.4 else (LootContainer.Kind.CHEST if roll < 0.75 else LootContainer.Kind.CRATE)
		_add_container(k, tier, Vector3(x, terrain.height_at(x, z) + 1.0, z), rng, respawn)
		made += 1


func _add_container(kind: LootContainer.Kind, tier: int, at: Vector3, rng: RandomNumberGenerator, respawn: float, snap := true) -> LootContainer:
	var c := LootContainer.new()
	c.kind = kind
	c.tier = tier
	c.respawn_sec = respawn
	c._rng.seed = rng.randi()
	c.name = "Loot%d" % (containers.size() + 1)
	add_child(c)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 8.0, at + Vector3.DOWN * 12.0, 1)) if snap else {}
	c.global_position = hit["position"] if not hit.is_empty() else at
	c.rotation.y = rng.randf() * TAU
	containers.append(c)
	return c


# --- Challenging a rival to a race ----------------------------------------------------------

## Rivals waiting at a route can be challenged until they set off.
func can_challenge(bot: RivalBot) -> bool:
	if bot.roamer or bot == race_bot or bot.dead or bot.started or bot.finished or bot.duel:
		return false
	if duel != null or _climber.active or not _climber.player.is_on_floor():
		return false
	return Vector2(_climber.player.global_position.x - bot.foot.x, _climber.player.global_position.z - bot.foot.z).length() < 14.0


func start_duel(bot: RivalBot) -> RaceChallenge:
	if not can_challenge(bot):
		return null
	var ante: int = _climber.tuning.duel_bonus_bolts
	duel_bot = bot
	bot.duel = true
	bot.hold_start = true
	var racers: Array[Climber] = [_climber, bot.climber]
	duel = RaceChallenge.start(self, racers, bot.foot, bot.height, _climber.tuning.duel_countdown_sec, _climber.tuning.duel_timeout_sec)
	_hud.flash("Race to the top of %s! Stand at the foot and wait for GO" % bot.route_name, YELLOW)
	duel.tick.connect(func(n: int) -> void: _hud.flash("%d" % n if n > 0 else "GO!", YELLOW))
	duel.false_start.connect(func(_c: Climber) -> void: _hud.flash("False start! Get off the wall and wait for GO", RED))
	duel.started.connect(func() -> void:
		_hud.flash("GO!", YELLOW)
		bot.hold_start = false
		bot.started = true)
	duel.finished.connect(func(winner: Climber, _loser: Climber) -> void:
		bot.duel = false
		duel_bot = null
		duel = null
		if winner == _climber:
			if ante > 0:
				var inv := get_node_or_null(^"/root/Inventory")
				if inv != null:
					inv.call(&"add_money", ante)
			_hud.flash("You won the race! +%d Bolts" % ante, YELLOW)
			var quests := get_node_or_null(^"/root/Quests")
			if quests != null:
				quests.call(&"report_event", &"duel_won")
		else:
			_hud.flash("The rival beat you to the top. Challenge again?", ORANGE))
	duel.cancelled.connect(func(reason: String) -> void:
		bot.duel = false
		bot.hold_start = false
		duel_bot = null
		duel = null
		_hud.flash(reason, ORANGE))
	return duel


func _physics_process(_delta: float) -> void:
	# Walk away from the route (or the rival dies) and the race is off.
	if duel != null and duel_bot != null:
		var away := Vector2(_climber.player.global_position.x - duel_bot.foot.x, _climber.player.global_position.z - duel_bot.foot.z).length()
		if duel_bot.dead or not duel_bot.duel:
			duel.cancel("The rival is out of the race")
		elif away > 45.0 and not _climber.active:
			duel.cancel("You left the route. The race is off")


var _guards_done := false


## Once the storm warning has shown, a few armed roamers gather at the open exit. Called
## every frame until it happens; tests call assign_exit_guards() directly.
func _check_guards() -> void:
	if _guards_done or roamers.is_empty() or _climber == null:
		return
	var storm := get_tree().get_first_node_in_group(&"storm") as Storm
	if storm == null or storm.elapsed < storm.tuning.storm_start_sec - 60.0:
		return
	_guards_done = true
	if assign_exit_guards() > 0 and _hud != null:
		_hud.flash("Armed climbers are gathering at the exit", Color("ff6b3d"))


## The ground in front of the open exit tower, or Vector3.INF if there is none.
func exit_foot() -> Vector3:
	for node in get_tree().get_nodes_in_group("climb_faces"):
		var face := node as ClimbFace
		if face != null and face.is_extraction:
			var p := face.global_position + face.global_basis.z * 9.0
			var terrain := _terrain()
			if terrain != null:
				p.y = terrain.height_at(p.x, p.z)
			return p
	return Vector3.INF


## Sends up to `rival_exit_guards` living roamers to the exit. Ones far from you are moved
## there (so nobody pops in under your nose); the rest are left alone. Returns how many.
func assign_exit_guards() -> int:
	var want := int(_climber.tuning.rival_exit_guards)
	var foot := exit_foot()
	if want <= 0 or foot == Vector3.INF:
		return 0
	var you := _climber.player.global_position
	var made := 0
	for bot in roamers:
		if made >= want:
			break
		if bot.dead or bot.brain == null or bot.brain.guard_home != Vector3.INF:
			continue
		if Vector2(bot.body.global_position.x - you.x, bot.body.global_position.z - you.z).length() < 120.0:
			continue
		var ang := TAU * float(made) / float(maxi(want, 1)) + 0.7
		var at := foot + Vector3(sin(ang), 0, cos(ang)) * 12.0
		var terrain := _terrain()
		if terrain != null:
			at.y = terrain.height_at(at.x, at.z)
		bot.body.global_position = at + Vector3.UP * 0.4
		bot.body.velocity = Vector3.ZERO
		bot.brain.guard_home = foot
		bot.brain.reset()
		if bot.weapon == &"" or not bot.has_ammo():
			bot.equip(GunDB.PISTOL, 0)
			bot.rounds = 14
		made += 1
	return made


func _process(_delta: float) -> void:
	_check_guards()
	_info.visible = show_info
	var held := {PlayerCombat.ICE_AXE: "Ice axe", GunDB.FLARE_PISTOL: "Flare pistol", GunDB.PISTOL: "Pistol", GunDB.RIFLE: "Rifle"}
	var gun_ammo := ""
	if GunDB.is_gun(player_combat.equipped):
		gun_ammo = "%d / %d" % [player_combat.mag_of(player_combat.equipped), player_combat.reserve_of(player_combat.equipped)]
	_info.text = "In hand: %s     Rocks %d     Ammo %s\n1 ice axe: left click swings   Guns: hold right click to aim, left click fires, R reloads   F: throw rock" % [
		held.get(player_combat.equipped, "Empty"), player_combat.rocks, gun_ammo]


func _on_hit(target: Climber, kind: StringName, slipped: bool) -> void:
	var where := Combat.body_pos(target) + Vector3(0, 0.3, 0)
	var you := target == _climber
	var by_you := combat.last_attacker == _climber and not you
	var heavy := kind == Combat.AXE or slipped
	# A damage number (grip lost) on climbers; on the ground a hit just staggers.
	var text := ""
	var head := Combat.is_bullet(kind) and by_you and player_combat.last_shot_head
	if target.active or slipped:
		text = "%d" % roundi(combat.last_damage)
	var col := RED if you else (ORANGE if slipped or head else YELLOW)
	feel.hit(AxeWielder.model_of(target.player), where, heavy, text, col)
	CombatSfx.play(self, &"thunk" if kind == Combat.AXE else &"crunch", where, 0.0 if heavy else -4.0)
	if by_you:
		player_combat.hit_marker(slipped or head)
	if slipped and you:
		_hud.flash("You got knocked off!", ORANGE)


func _on_blocked(target: Climber, reason: String) -> void:
	# No text: a dull clink says the hit didn't count (they just landed).
	if reason == "grace" and target != _climber:
		CombatSfx.play(self, &"clink", Combat.body_pos(target), -10.0, 0.7)


## A short-lived orange tracer from the pistol to where the shot went.
func _on_fired(from: Vector3, to: Vector3, _hit: bool) -> void:
	var length := from.distance_to(to)
	if length > 0.01:
		var tracer := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.025, 0.025, length)
		tracer.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("ffc266")
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		tracer.material_override = mat
		tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tracer)
		var up := Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.FORWARD
		tracer.look_at_from_position((from + to) * 0.5, to, up)
		var tw := tracer.create_tween()
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.09)
		tw.tween_callback(tracer.queue_free)


func _build_info() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 16)
	_info.add_theme_color_override("font_color", CREAM)
	_info.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_info.add_theme_constant_override("outline_size", 6)
	_info.position = Vector2(24, 168)
	layer.add_child(_info)

