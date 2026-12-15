class_name CombatWorld
extends Node3D
## Combat in the main world: the rules, your weapons, an AI rival waiting at the
## foot of each wall, and the messages and effects for hits. Adds everything at
## runtime, so routes and stages are still edited in their own scenes.

const CLIMBER_SCENE := preload("res://scenes/climber.tscn")
const ORANGE := Color("ff6b3d")
const YELLOW := Color("f2c14e")
const CREAM := Color("fff3e0")

@export var climber_path: NodePath
@export var player_path: NodePath
@export var hud_path: NodePath

var combat: Combat
var player_combat: PlayerCombat
var feel: CombatFeel
var bots: Array[RivalBot] = []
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
	# The start wall, then every other route except the way out: nobody camps
	# the extraction.
	_add_rival("the start wall", Vector3(0, 0, 0), Vector3.BACK, 14.0)
	for node in get_tree().get_nodes_in_group("climb_faces"):
		var face := node as ClimbFace
		if not face.is_extraction:
			var foot := face.global_position
			_add_rival(face.route_name, Vector3(foot.x, 0, foot.z), face.global_basis.z.normalized(), face.height)


func _add_rival(route: String, foot: Vector3, out: Vector3, height: float) -> void:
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
	combat.register(climber)
	var bot := RivalBot.new()
	bot.name = "Bot"
	holder.add_child(bot)
	bot.setup(climber, _climber, combat, foot, out, height)
	bot.summited.connect(func() -> void: _hud.flash("The rival topped out %s!" % route, ORANGE))
	climber.loot_picked.connect(func(item: String, _w: float, _v: int) -> void:
		_hud.flash("A rival grabbed the %s" % item, ORANGE))
	bot.warned.connect(func() -> void: _hud.flash("ROCK! Move sideways", ORANGE))
	bots.append(bot)


func _process(_delta: float) -> void:
	_info.visible = show_info
	var held := {PlayerCombat.ICE_AXE: "Ice axe", PlayerCombat.ROCK: "Rocks", PlayerCombat.FLARE_PISTOL: "Flare pistol"}
	_info.text = "In hand: %s     Rocks %d / %d     Flares %d / %d\nLeft click: use   Right click: ice axe   F: flare pistol   G: throw rock" % [
		held.get(player_combat.equipped, "Empty"), player_combat.rocks, int(combat.tuning.rocks_max),
		player_combat.ammo, int(combat.tuning.gun_ammo)]


func _on_hit(target: Climber, kind: StringName, slipped: bool) -> void:
	var where := Combat.body_pos(target) + Vector3(0, 0.3, 0)
	var you := target == _climber
	var heavy := kind == Combat.AXE or slipped
	var text := "STAGGERED"
	if target.active:
		var damage := combat.tuning.rock_grip_damage
		if kind == Combat.AXE:
			damage = combat.tuning.axe_grip_damage
		elif kind == Combat.GUN:
			damage = combat.tuning.gun_grip_damage
		text = "-%d grip" % roundi(damage)
	if slipped:
		text = "KNOCKED OFF!"
	feel.hit(AxeWielder.model_of(target.player), where, heavy, text, ORANGE if you or heavy else YELLOW)
	CombatSfx.play(self, &"thunk" if kind == Combat.AXE else &"crunch", where, 0.0 if heavy else -4.0)
	if slipped:
		_hud.flash("You got knocked off!" if you else "Rival knocked off the wall!", ORANGE)
		return
	var what := "a rock"
	if kind == Combat.AXE:
		what = "the ice axe"
	elif kind == Combat.GUN:
		what = "a flare"
	_hud.flash("%s got hit by %s" % ["You" if you else "Rival", what], YELLOW)


func _on_blocked(target: Climber, reason: String) -> void:
	if reason == "grace" and target != _climber:
		_hud.flash("Rival just landed: can't be hit yet", CREAM)


## A short-lived orange tracer from the pistol to where the shot went.
func _on_fired(from: Vector3, to: Vector3, hit: bool) -> void:
	var length := from.distance_to(to)
	if length > 0.01:
		var tracer := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.04, 0.04, length)
		tracer.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("ff8c42")
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tracer.material_override = mat
		add_child(tracer)
		var up := Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.FORWARD
		tracer.look_at_from_position((from + to) * 0.5, to, up)
		get_tree().create_timer(0.15).timeout.connect(tracer.queue_free)
	if not hit:
		_hud.flash("Missed", CREAM)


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

