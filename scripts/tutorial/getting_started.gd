class_name GettingStarted
extends Node3D
## Getting Started: where new players begin. A short gully teaches moving,
## sprinting, jumping, climbing and grip, then the belt, the ice axe, rocks and
## the flare pistol on a training dummy, then the inventory. Dusty's van at the
## end rides to Base Camp. One step at a time on the tutorial card; walking
## ahead past a station ticks off its steps, and holding Enter skips it all.
## Finishing or skipping is saved, so next time the game opens in Base Camp.

const BASE_CAMP_SCENE := "res://scenes/base_camp.tscn"
## How close to the van you need to be to get in (metres).
const VAN_RADIUS := 4.8
const SKIP_HOLD_SEC := 1.0
const MOVE_GOAL_M := 4.0
const SPRINT_GOAL_SEC := 0.8

## Step ids, in order.
enum Step { MOVE, SPRINT, JUMP, CLIMB, TOP_OUT, BELT, AXE, ROCK, FLARE, PACK, VAN }

@onready var climber: Climber = $Climber
@onready var player: Player = $Player
@onready var hud: TutorialHud = $HUD
@onready var combat_world: TutorialCombat = $CombatWorld
@onready var dummy: TargetDummy = $Dummy

## The step on the card now.
var step := 0
var leaving := false

var _settings: Node
var _fade: ColorRect
var _sprint_t := 0.0
var _jumped := false
var _belt_used := false
var _rock_thrown := false
var _last_rocks := 0
var _opened_pack := false
var _skip_t := 0.0


func _ready() -> void:
	_settings = get_node_or_null(^"/root/Settings")
	player.teleport(TrailheadBuilder.SPAWN)
	hud.setup(climber, player)
	# Health, stamina, hotbar and inventory, without starting an expedition:
	# nothing here can cost you your pack.
	Expedition.attach(self, player, climber, false)
	player.jumped.connect(func() -> void: _jumped = true)
	# Slot keys: a consumable is used on the spot, anything holdable is taken in hand.
	var inventory := get_node(^"/root/Inventory")
	inventory.connect(&"equipped_changed", func(_id: StringName) -> void: _belt_used = true)
	inventory.connect(&"item_used", func(_id: StringName) -> void: _belt_used = true)
	_fade = ColorRect.new()
	_fade.color = Color(0.08, 0.06, 0.1, 1.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.add_child(_fade)
	add_child(layer)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.8)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.flash("Welcome to the canyon", UiStyle.CREAM)
	_show_step()


func _process(delta: float) -> void:
	hud.update_view()
	if leaving:
		return
	_track(delta)
	var reached := maxi(step, _zone_step())
	if _done(step):
		reached = maxi(reached, step + 1)
	if reached > step:
		_advance_to(reached)
	var near_van := _near_van()
	hud.set_prompt("%s  Ride to Base Camp" % _key(&"interact") if near_van and not player.climbing else "")
	# Hold to skip.
	# The action, or the Enter keys themselves in case it was rebound away.
	var holding := (InputMap.has_action(&"skip_tutorial") and Input.is_action_pressed(&"skip_tutorial")) \
		or Input.is_physical_key_pressed(KEY_ENTER) or Input.is_physical_key_pressed(KEY_KP_ENTER)
	_skip_t = _skip_t + delta if holding else 0.0
	hud.set_skip(clampf(_skip_t / SKIP_HOLD_SEC, 0.0, 1.0), _key(&"skip_tutorial"), _key(&"tutorial_next"))
	if _skip_t >= SKIP_HOLD_SEC:
		skip()


func _unhandled_input(event: InputEvent) -> void:
	if leaving:
		return
	# Any belt key or wheel turn counts: chalk and bandages can refuse to be used
	# when you don't need them (grip and health full), but you tried the belt.
	for action: StringName in [&"hotbar_1", &"hotbar_2", &"hotbar_3", &"hotbar_4", &"hotbar_5", &"hotbar_next", &"hotbar_prev"]:
		if event.is_action_pressed(action):
			_belt_used = true
	if event.is_action_pressed(&"tutorial_next"):
		skip_step()
	elif event.is_action_pressed(&"interact") and _near_van() and not player.climbing:
		ride_to_base_camp()
	elif event.is_action_pressed(&"restart"):
		LoadingScreen.go_to(get_tree(), get_tree().current_scene.scene_file_path, true)
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED \
			and not InventoryScreen.any_open:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Leaves for Base Camp and remembers the tutorial is done.
func ride_to_base_camp() -> void:
	if leaving:
		return
	leaving = true
	TutorialProgress.set_done()
	player.input_enabled = false
	hud.finish()
	hud.set_prompt("")
	hud.flash("Riding to Base Camp...", Color("ffb35c"))
	var tw := create_tween()
	tw.tween_interval(0.4)
	tw.tween_property(_fade, "color:a", 1.0, 0.8)
	tw.tween_callback(func() -> void: LoadingScreen.go_to(get_tree(), BASE_CAMP_SCENE))


func skip() -> void:
	hud.flash("Tutorial skipped", UiStyle.CREAM)
	ride_to_base_camp()


## N: give up on this step and show the next one (the van is the last).
func skip_step() -> void:
	if leaving or step >= Step.VAN:
		return
	hud.flash("Skipped", UiStyle.CREAM)
	_advance_to(step + 1)


func step_count() -> int:
	return Step.size()


# --- Steps -------------------------------------------------------------------------

func _track(delta: float) -> void:
	var flat := Vector2(player.velocity.x, player.velocity.z).length()
	if Input.is_action_pressed(&"sprint") and flat > player.tuning.ground_jog_speed * 1.05 or flat > player.tuning.ground_sprint_speed * 0.95:
		_sprint_t += delta
	if InventoryScreen.any_open:
		_opened_pack = true
	# A rock leaving your hand counts as throwing it, hit or miss.
	var rocks := combat_world.player_combat.rocks
	if rocks < _last_rocks:
		_rock_thrown = true
	_last_rocks = rocks


func _done(s: int) -> bool:
	var pos := player.global_position
	match s:
		Step.MOVE:
			return Vector2(pos.x - TrailheadBuilder.SPAWN.x, pos.z - TrailheadBuilder.SPAWN.z).length() > MOVE_GOAL_M
		Step.SPRINT:
			return _sprint_t > SPRINT_GOAL_SEC
		Step.JUMP:
			return _jumped and pos.z < TrailheadBuilder.LOG_Z - 0.5
		Step.CLIMB:
			return player.climbing
		Step.TOP_OUT:
			return not player.climbing and player.is_on_floor() and pos.y > TrailheadBuilder.WALL_HEIGHT - 0.3
		Step.BELT:
			return _belt_used
		Step.AXE:
			return dummy.hits.get(Combat.AXE, 0) > 0
		Step.ROCK:
			return _rock_thrown or dummy.hits.get(Combat.ROCK, 0) > 0
		Step.FLARE:
			return dummy.hits.get(Combat.GUN, 0) > 0
		Step.PACK:
			return _opened_pack
	return false


## Walking past a station ticks off its steps: the step you are at least on.
func _zone_step() -> int:
	var pos := player.global_position
	if pos.z < TrailheadBuilder.RAMP_END_Z or (pos.z < TrailheadBuilder.WALL_Z - 0.5 and pos.y > TrailheadBuilder.WALL_HEIGHT - 0.3):
		return Step.BELT
	if player.climbing:
		return Step.TOP_OUT
	if pos.z < TrailheadBuilder.LOG_Z - 0.5:
		return Step.CLIMB
	return 0


func _advance_to(s: int) -> void:
	hud.step_done()
	step = mini(s, Step.VAN)
	# Each step counts its own presses from now on.
	_jumped = false
	_belt_used = false
	_opened_pack = false
	_sprint_t = 0.0
	get_tree().create_timer(0.45).timeout.connect(_show_step)


func _show_step() -> void:
	if leaving:
		return
	var info := _step_info(step)
	hud.show_step(step, Step.size(), info[0], info[1], info[2])


## [title, text, keys] for a step, with your current key bindings.
func _step_info(s: int) -> Array:
	match s:
		Step.MOVE:
			return ["Look around", "Move the mouse to look. Walk up the gully towards the fallen log.",
				PackedStringArray([_key(&"move_forward"), _key(&"walk_left"), _key(&"move_back"), _key(&"walk_right"), "Mouse"])]
		Step.SPRINT:
			return ["Sprint", "Hold %s while you move to run. Sprinting uses stamina, the yellow bar at the bottom right." % _key(&"sprint"),
				PackedStringArray([_key(&"sprint")])]
		Step.JUMP:
			return ["Jump the log", "Press %s to jump. Run at the log and hop over it." % _key(&"jump"),
				PackedStringArray([_key(&"jump")])]
		Step.CLIMB:
			return ["Grab the rock", "Walk into the wall and keep pushing to grab on. Running and jumping at it works too.",
				PackedStringArray([_key(&"move_forward")])]
		Step.TOP_OUT:
			return ["Climb to the top", ("%s climbs. The ring on the right is your grip: bare rock drains it, "
				+ "the coloured holds let it recover. %s + a direction leaps, %s lets go.") % [_wasd(), _key(&"jump"), _key(&"crouch")],
				PackedStringArray([_key(&"move_forward"), _key(&"jump"), _key(&"crouch")])]
		Step.BELT:
			return ["Your belt", ("Walk down the ramp to the range. The belt at the bottom holds your tools. Slot %s is always your ice axe. "
				+ "%s uses the chalk and %s the bandage on the spot. The mouse wheel switches between tools you can hold.") % [
					_key(&"hotbar_1"), _key(&"hotbar_2"), _key(&"hotbar_3")],
				PackedStringArray([_key(&"hotbar_1"), _key(&"hotbar_2"), _key(&"hotbar_3"), "Wheel"])]
		Step.AXE:
			return ["Ice axe", "Walk up to the training dummy and click to swing your ice axe (%s works too). On a wall, a hit drains the other climber's grip." % _key(&"axe_swing"),
				_caps([&"attack", &"axe_swing"] as Array[StringName])]
		Step.ROCK:
			return ["Throw a rock", ("Rocks aren't in your kit, you find them. Walk up to the glowing rocks on the floor and press %s to pick them up, "
				+ "then press %s to throw one at the dummy. You can throw while climbing too.") % [_key(&"interact"), _key(&"throw_rock")],
				PackedStringArray(_keys(&"throw_rock"))]
		Step.FLARE:
			return ["Flare pistol", ("Walk up to the glowing flare pistol and press %s to pick it up, then press its belt number. "
				+ "Hold %s to aim and click to fire. You need both feet planted to aim.") % [_key(&"interact"), _key(&"aim")],
				_caps([&"aim", &"attack"] as Array[StringName])]
		Step.PACK:
			return ["Your pack", ("Press %s to open your inventory: pack, chalk pouch and belt. "
				+ "%s chalks your hands, %s patches you up.") % [_key(&"inventory"), _key(&"quick_chalk"), _key(&"quick_heal")],
				PackedStringArray([_key(&"inventory"), _key(&"quick_chalk"), _key(&"quick_heal")])]
	return ["Ride to Base Camp", "Dusty's van is waiting at the end of the gully. Walk up to it and press %s to ride to Base Camp." % _key(&"interact"),
		PackedStringArray([_key(&"interact")])]


func _near_van() -> bool:
	var to := player.global_position - TrailheadBuilder.VAN_POS
	return Vector2(to.x, to.z).length() < VAN_RADIUS


## The first key or button bound to an action, as shown to the player.
func _key(action: StringName) -> String:
	var all := _keys(action)
	return all[0] if not all.is_empty() else "?"


func _keys(action: StringName) -> Array[String]:
	var out: Array[String] = []
	if not InputMap.has_action(action):
		return out
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey or ev is InputEventMouseButton:
			var text: String = _settings.call(&"event_text", ev) if _settings != null else ev.as_text()
			out.append(text)
	return out


## Keycaps for the first binding of each action.
func _caps(actions: Array[StringName]) -> PackedStringArray:
	var out := PackedStringArray()
	for a in actions:
		out.append(_key(a))
	return out


func _wasd() -> String:
	return "%s%s%s%s" % [_key(&"move_forward"), _key(&"walk_left"), _key(&"move_back"), _key(&"walk_right")]
