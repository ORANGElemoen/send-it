extends Node3D
## Combat test: the normal test wall plus an AI rival climber, thrown rocks and
## an ice axe. Adds everything at runtime so the wall scene stays the single
## place routes are edited. Open scenes/combat_test.tscn and press F6.

const CLIMBER_SCENE := preload("res://scenes/climber.tscn")
const HINT := "COMBAT TEST   Left mouse throw rock   Right mouse ice axe   F flare pistol\n" \
	+ "On the wall, throwing or swinging costs grip.  Pistol: only from the ground or a ledge.\n" \
	+ "Hits drain grip (at 0 you slip). Rocks and flares refill on the ground."
## Players' capsules go on this physics layer so climbing rays and rocks,
## which look at layer 1, don't treat another climber as a wall.
const PLAYER_LAYER := 2

@onready var world: Node3D = $World

var combat: Combat
var climber: Climber
var player: Player
var rival: Player
var rival_climber: Climber
var bot: RivalBot
var player_combat: PlayerCombat
var hud: Hud

var _effects: Node3D
var _info: Label


func _ready() -> void:
	climber = world.get_node("Climber")
	player = world.get_node("Player")
	hud = world.get_node("HUD")
	_effects = world.get_node("Effects")
	player.collision_layer = PLAYER_LAYER

	combat = Combat.new()
	combat.name = "Combat"
	combat.tuning = climber.tuning
	add_child(combat)
	combat.register(player, climber)

	# The rival is a second Player + Climber pair, steered by the bot.
	rival_climber = CLIMBER_SCENE.instantiate()
	rival_climber.name = "RivalClimber"
	rival_climber.tuning = climber.tuning.duplicate()  # own copy: the F1 panel edits yours
	world.add_child(rival_climber)
	rival = Player.new()
	rival.name = "Rival"
	rival.tuning = rival_climber.tuning
	rival.climber_path = rival_climber.get_path()
	rival.input_enabled = false
	rival.debug_move = Vector2.ZERO
	rival.collision_layer = PLAYER_LAYER
	rival.position = Vector3(combat.tuning.rival_start_x, 0.05, 4.0)
	world.add_child(rival)
	combat.register(rival, rival_climber)
	_tint_later(rival, Color(0.85, 0.1, 0.25, 0.55))

	bot = RivalBot.new()
	bot.name = "RivalBot"
	add_child(bot)
	bot.setup(rival, rival_climber, player, combat, world.get("summit_height"))
	bot.route_x = _route_x
	bot.summited.connect(func() -> void: hud.flash("The rival sent the route first!", Color("ff6b3d")))
	rival_climber.loot_picked.connect(func(item: String, _w: float, _v: int) -> void:
		hud.flash("The rival grabbed the %s" % item, Color("ff6b3d")))
	rival_climber.slipped.connect(func() -> void: hud.flash("The rival slipped!", Color("f2c14e")))

	player_combat = PlayerCombat.new()
	player_combat.name = "PlayerCombat"
	add_child(player_combat)
	player_combat.setup(combat, player, climber, hud.flash)

	player_combat.fired.connect(_on_fired)
	combat.hit_landed.connect(_on_hit)
	combat.hit_blocked.connect(_on_blocked)
	_build_info()


func _process(_delta: float) -> void:
	_info.text = "Rocks %d / %d    Flares %d / %d\n%s" % [player_combat.rocks, combat.tuning.rocks_max,
		player_combat.ammo, combat.tuning.gun_ammo, HINT]


## Middle of the hand holds about 2 m above p (the route up the test wall),
## aiming for the ledge on the way so the rival can rest there.
func _route_x(p: Player) -> float:
	var y := p.global_position.y
	if y > 4.5 and y < 6.5:
		return -0.6
	var sum := 0.0
	var n := 0
	for node in get_tree().get_nodes_in_group("holds"):
		var pos := (node as Hold).global_position
		if (node as Hold).for_hands() and absf(pos.x) < 0.95 and absf(pos.y - y - 2.0) < 0.6:
			sum += pos.x
			n += 1
	return sum / n if n > 0 else p.global_position.x


func _on_hit(target: Player, kind: StringName) -> void:
	_puff(Combat.body_pos(target) + Vector3(0, 0.3, 0.1), Color("ff6b3d") if kind == Combat.AXE else Color("c9a27e"))
	var who := "Rival" if target == rival else "You"
	var what := "a rock"
	if kind == Combat.AXE:
		what = "the ice axe"
	elif kind == Combat.GUN:
		what = "a flare"
	hud.flash("%s got hit by %s" % [who, what], Color("f2c14e"))


## A short-lived orange tracer from the pistol to where the shot went.
func _on_fired(from: Vector3, to: Vector3, hit: bool) -> void:
	var tracer := MeshInstance3D.new()
	var box := BoxMesh.new()
	var length := from.distance_to(to)
	box.size = Vector3(0.03, 0.03, length)
	tracer.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("ff8c42")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tracer.material_override = mat
	_effects.add_child(tracer)
	tracer.global_position = (from + to) * 0.5
	if length > 0.01:
		tracer.look_at(to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.FORWARD)
	get_tree().create_timer(0.12).timeout.connect(tracer.queue_free)
	if not hit:
		hud.flash("Missed", Color("fff3e0"))


func _on_blocked(target: Player, reason: String) -> void:
	if reason == "grace" and target == rival:
		hud.flash("Rival just landed: can't be hit yet", Color("fff3e0"))


func _build_info() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 16)
	_info.add_theme_color_override("font_color", Color("fff3e0"))
	_info.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_info.add_theme_constant_override("outline_size", 6)
	_info.position = Vector2(16, 16)
	layer.add_child(_info)


## Gives every mesh under the rival a red overlay so it reads as an enemy.
## Waits a couple of frames because the climber builds its body after _ready.
func _tint_later(node: Node, col: Color) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_tint(node, col)


func _tint(node: Node, col: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for child in node.find_children("*", "GeometryInstance3D", true, false):
		if not child is Label3D:
			(child as GeometryInstance3D).material_overlay = mat


func _puff(pos: Vector3, col: Color) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.one_shot = true
	p.amount = 14
	p.lifetime = 0.6
	p.explosiveness = 0.95
	p.direction = Vector3(0, 0.4, 1)
	p.spread = 80.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.4
	p.gravity = Vector3(0, -3, 0)
	var s := SphereMesh.new()
	s.radius = 0.035
	s.height = 0.07
	p.mesh = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p.material_override = mat
	p.finished.connect(p.queue_free)
	_effects.add_child(p)
	p.emitting = true
