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


func _start(player: Player) -> void:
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
	_scatter_pickups(player)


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


func _add_rival(route: String, foot: Vector3, out: Vector3, height: float) -> RivalBot:
	var holder := Node3D.new()
	holder.name = "Rival%d" % (bots.size() + 1)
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
	body.look = ClimberDresser.load_look(1 + bots.size() % 2)
	body.climber_path = NodePath("../Climber")
	body.debug_move = Vector2.ZERO
	holder.add_child(body)
	add_child(holder)
	NightLight.headlamp(body)  # lit after dark
	combat.register(climber)
	var bot := RivalBot.new()
	bot.name = "Bot"
	holder.add_child(bot)
	bot.setup(climber, _climber, combat, foot, out, height)
	bot.summited.connect(func() -> void: _hud.flash("The rival topped out %s!" % route, ORANGE))
	climber.loot_picked.connect(func(item: String, _w: float, _v: int) -> void:
		_hud.flash("A rival grabbed the %s" % item, ORANGE))
	bot.died.connect(func(where: Vector3, items: Array) -> void:
		RivalBag.drop(self, items, where)
		_hud.flash("Rival down! Loot their pack (E)", ORANGE))
	bot.warned.connect(func() -> void: _hud.flash("ROCK! Move sideways", ORANGE))
	bots.append(bot)
	return bot


func _process(_delta: float) -> void:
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

