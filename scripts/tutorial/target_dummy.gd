class_name TargetDummy
extends Node3D
## A straw training dummy on a post. Combat only knows how to hit climbers, so
## the dummy carries a hidden Climber and Player (like an AI rival's) that
## stand still where its chest is. Register `climber` with Combat and every
## weapon works on it as on a rival; the dummy wobbles and flashes when hit.

signal was_hit(kind: StringName)

const CLIMBER_SCENE := preload("res://scenes/climber.tscn")
const MODEL := "res://assets/props/fantasy_props_megakit/Dummy.gltf"

var climber: Climber
var body: Player
## How many times each weapon has hit it: {&"axe": 2, ...}.
var hits: Dictionary[StringName, int] = {}

var _model: Node3D
var _wobble: Tween


func _ready() -> void:
	var packed := load(MODEL) as PackedScene
	_model = packed.instantiate() as Node3D
	_model.scale = Vector3.ONE * 1.05
	add_child(_model)
	# The hidden stand-in the weapons aim at.
	climber = CLIMBER_SCENE.instantiate()
	climber.name = "Climber"
	add_child(climber)
	body = Player.new()
	body.name = "Body"
	body.is_bot = true
	body.climber_path = NodePath("../Climber")
	body.debug_move = Vector2.ZERO
	add_child(body)
	var mannequin := AxeWielder.model_of(body)
	if mannequin != null:
		mannequin.visible = false
	body.collision_layer = 0  # you walk through the stand-in, not the straw


## Lets the stand-in settle on the ground once (combat won't hit anyone who
## isn't standing on something), then roots it there: no stagger slide.
func _physics_process(_delta: float) -> void:
	if body.is_on_floor():
		body.set_physics_process(false)
		body.global_position = global_position
		set_physics_process(false)


func register(combat: Combat) -> void:
	combat.register(climber)
	combat.hit_landed.connect(_on_hit)


## The straw model (for hit flashes).
func model() -> Node3D:
	return _model


func _on_hit(target: Climber, kind: StringName, _slipped: bool) -> void:
	if target != climber:
		return
	hits[kind] = int(hits.get(kind, 0)) + 1
	_wobble_from(kind)
	was_hit.emit(kind)


func _wobble_from(kind: StringName) -> void:
	# Lean away from the player and spring back on the post.
	var cam := get_viewport().get_camera_3d()
	var away := Vector3.FORWARD
	if cam != null:
		away = global_position - cam.global_position
		away.y = 0.0
		away = away.normalized()
	var axis := Vector3.UP.cross(away).normalized()
	var lean := 0.45 if kind == Combat.AXE else 0.3
	if _wobble:
		_wobble.kill()
	_wobble = create_tween()
	var tilt := func(a: float) -> void:
		_model.transform.basis = Basis(axis, a).scaled(Vector3.ONE * 1.05)
	_wobble.tween_method(tilt, 0.0, lean, 0.07)
	_wobble.tween_method(tilt, lean, -lean * 0.45, 0.22).set_trans(Tween.TRANS_SINE)
	_wobble.tween_method(tilt, -lean * 0.45, lean * 0.18, 0.2).set_trans(Tween.TRANS_SINE)
	_wobble.tween_method(tilt, lean * 0.18, 0.0, 0.18).set_trans(Tween.TRANS_SINE)
