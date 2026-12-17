extends Node
## Autoload "Audio": every sound and soundtrack in the game lives here, so no
## other script has to change to get sound. It watches the scene tree, hooks the
## player, climber, rivals, Vitals and Inventory by itself, and plays files from
## Vertex_audio_library (listed in audio_catalog.gd).
##
## Buses (made in code): Master > Music, SFX, Ambience. Volumes are saved in
## user://audio.cfg and shown in Settings > Audio.
##
## Soundtrack, picked by what is happening (never flips faster than MIN_HOLD):
##   menu         main menu, Base Camp, tent, anything without a player on the wall world
##   explore      on foot in the world or the tutorial
##   climb        on the wall
##   rival        a rival is racing you or throwing rocks
##   extraction   near the Extraction Tower
##   elimination  you went down (stays until the scene changes)
##
## Hooks for other scripts:
##   Audio.play_sfx(&"loot_pickup_common")        a sound id from audio_catalog.gd
##   Audio.play_sfx_at(&"combat_player_hit", pos) positional
##   Audio.gun_shot(&"pistol", muzzle)            recorded shot (&"pistol" or &"rifle")
##   Audio.bullet_impact(where, on_player)        a bullet landing
##   Audio.gun_dry(where)                         empty gun click
##   Audio.set_music_override(&"menu")            force a track (clear_music_override() to release)
##   Audio.set_volume(&"Music", 0.5)              0..1, saved

signal volume_changed(bus: StringName, value: float)

const CONFIG_PATH := "user://audio.cfg"
const SavePaths := preload("res://scripts/save_paths.gd")
var config_path := SavePaths.resolve(CONFIG_PATH)
const BUSES: Array[StringName] = [&"Music", &"SFX", &"Ambience"]
const DEFAULT_VOLUME := {&"Master": 1.0, &"Music": 0.7, &"SFX": 1.0, &"Ambience": 0.6}
## Shortest time a soundtrack plays before another may replace it (seconds).
const MIN_HOLD := 8.0
const FADE := 1.6
## Fade used when nothing was playing yet, so the first track is heard at once.
const FIRST_FADE := 0.4
## Seconds skipped at the start of a track (and on each loop): the menu theme opens near silent.
const MUSIC_START := {&"menu": 1.2}
const POOL := 10
const STEP_WALK_M := 2.0
const STEP_RUN_M := 2.7
## Distances to the Extraction Tower and to a rival that change the music (m).
const EXTRACTION_RANGE := 30.0
const RIVAL_RANGE := 45.0
const CAMP_RANGE := 40.0
const RARE_VALUE := 150
## Past this distance from the camera a shot uses its distant version (m).
const FAR_SHOT_M := 35.0

## Per-sound loudness trims (dB). Anything not listed plays at 0.
const TRIM := {
	&"footsteps_sand": -8.0, &"footsteps_rock": -8.0, &"sprint_sand": -8.0,
	&"jump_land_sand": -4.0, &"climbing_hand_grip_rock": -6.0, &"climbing_chalk_apply": -3.0,
	&"climbing_pull_up": -3.0, &"climbing_rope_tension": -6.0, &"combat_player_hit": -2.0,
	&"environment_desert_birds": -8.0, &"player_cloth": -10.0, &"player_pad_land": -2.0,
	&"headlamp_switch": -4.0, &"page_turn": -5.0, &"inventory_close": -4.0, &"camp_fire": -6.0,
}

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_front: AudioStreamPlayer
var _music_id := &""
var _music_since := 0.0
var _override := &""
var _eliminated := false

var _wind: AudioStreamPlayer
var _camp: AudioStreamPlayer
var _birds_left := 12.0
var _camp_nodes: Array[Node3D] = []

var _pool: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _gulp_wav: AudioStreamWAV
var _last_played: Dictionary = {}
var _last_variant: Dictionary = {}

var _player: Player
var _climber: Climber
var _bots: Array[RivalBot] = []
var _step_dist := 0.0
var _was_inventory := false
var _was_map := false
var _was_leaping := false
var _was_crouching := false
var _beacon_done := false
var _pending_pickup := -1
var _tick := 0.0
var _wallet_ready := false
var _voice_at := -9.0
var _quest_seen: Dictionary = {}
var _dice_gen := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_buses()
	_load_volumes()
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_pool.append(p)
	_music_a = _make_player(&"Music")
	_music_b = _make_player(&"Music")
	_wind = _make_player(&"Ambience")
	_camp = _make_player(&"Ambience")
	_wind.stream = _loop(_load_one(&"environment_canyon_wind"))
	_camp.stream = _loop(_load_one(&"environment_abandoned_camp"))
	_wind.volume_db = -80.0
	_camp.volume_db = -80.0
	get_tree().node_added.connect(_on_node_added)
	# Autoloads that exist before any scene.
	_connect_globals()


func _make_player(bus: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


# --- Buses and volume --------------------------------------------------------

func _make_buses() -> void:
	for b in BUSES:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, b)
			AudioServer.set_bus_send(idx, &"Master")


## 0..1, saved. Bus is Master, Music, SFX or Ambience.
func set_volume(bus: StringName, value: float) -> void:
	value = clampf(value, 0.0, 1.0)
	var idx := AudioServer.get_bus_index(bus)
	if idx == -1:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(value) if value > 0.001 else -80.0)
	AudioServer.set_bus_mute(idx, value <= 0.001)
	volume_changed.emit(bus, value)
	_save_volumes()


func get_volume(bus: StringName) -> float:
	var idx := AudioServer.get_bus_index(bus)
	if idx == -1 or AudioServer.is_bus_mute(idx):
		return 0.0
	return db_to_linear(AudioServer.get_bus_volume_db(idx))


func _load_volumes() -> void:
	var cfg := ConfigFile.new()
	cfg.load(config_path)
	for bus: StringName in DEFAULT_VOLUME:
		var v := float(cfg.get_value("volume", String(bus), DEFAULT_VOLUME[bus]))
		set_volume(bus, v)


func _save_volumes() -> void:
	var cfg := ConfigFile.new()
	for bus: StringName in DEFAULT_VOLUME:
		cfg.set_value("volume", String(bus), get_volume(bus))
	cfg.save(config_path)


# --- Loading -----------------------------------------------------------------

## A random variation of a sound id (never the same one twice in a row), or null.
func _load_one(id: StringName) -> AudioStream:
	var files: Array = AudioCatalog.SFX.get(id, [])
	if files.is_empty():
		return null
	var pick := randi() % files.size()
	if files.size() > 1 and pick == int(_last_variant.get(id, -1)):
		pick = (pick + 1) % files.size()
	_last_variant[id] = pick
	return _stream(String(files[pick]))


func _stream(path: String) -> AudioStream:
	if not _cache.has(path):
		_cache[path] = ResourceLoader.load(path) as AudioStream if ResourceLoader.exists(path) else null
	return _cache[path]


## Makes a clip repeat. Works on the cached resource, so ask once.
func _loop(s: AudioStream) -> AudioStream:
	if s is AudioStreamWAV:
		var w := s as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
	elif s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = true
	return s


# --- Sound effects -----------------------------------------------------------

## Plays a sound id on the SFX bus. min_gap stops the same sound stacking up.
func play_sfx(id: StringName, volume_db := 0.0, min_gap := 0.05, pitch_jitter := 0.05) -> void:
	var now := Time.get_ticks_msec() * 0.001
	if now - float(_last_played.get(id, -9.0)) < min_gap:
		return
	var s := _load_one(id)
	if s == null:
		return
	_last_played[id] = now
	var p := _free_player()
	p.stream = s
	p.volume_db = volume_db + float(TRIM.get(id, 0.0))
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()


## A ready-made stream on the SFX bus, for the sounds that have no file.
func _play_stream(stream: AudioStream, volume_db := 0.0, pitch := 1.0) -> void:
	var p := _free_player()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


## Three swallows, synthesized: each a short tone that bends upwards.
func _gulp() -> AudioStreamWAV:
	if _gulp_wav != null:
		return _gulp_wav
	var rate := 22050
	var data := PackedByteArray()
	data.resize(int(rate * 0.75) * 2)
	for n in 3:
		var phase := 0.0
		var length := int(rate * 0.11)
		for i in length:
			var t := float(i) / length
			phase += TAU * lerpf(180.0, 520.0, t * t) / rate
			var v := sin(phase) * sin(PI * t) * 0.6
			data.encode_s16((int(rate * 0.24) * n + i) * 2, int(v * 32767.0))
	_gulp_wav = AudioStreamWAV.new()
	_gulp_wav.format = AudioStreamWAV.FORMAT_16_BITS
	_gulp_wav.mix_rate = rate
	_gulp_wav.data = data
	return _gulp_wav


func play_sfx_at(id: StringName, where: Vector3, volume_db := 0.0) -> void:
	var s := _load_one(id)
	if s == null or not is_inside_tree():
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = &"SFX"
	p.volume_db = volume_db + float(TRIM.get(id, 0.0))
	p.unit_size = 8.0
	p.max_distance = 80.0
	get_tree().root.add_child(p)
	p.global_position = where
	p.finished.connect(p.queue_free)
	p.play()


## A short clatter of falling rocks, as heard from somewhere across the canyon.
## strength 0..1 sets how many rocks and how loud. Used by the ambient rockfall.
func rockfall_burst(strength := 0.5) -> void:
	var n := 3 + int(strength * 6.0)
	var t := 0.0
	if not is_inside_tree():
		return
	for i in n:
		get_tree().create_timer(t).timeout.connect(play_sfx.bind(&"rock_fall", -18.0 + strength * 8.0 - i * 0.4, 0.0, 0.15))
		t += randf_range(0.08, 0.35)
	get_tree().create_timer(t).timeout.connect(play_sfx.bind(&"boulder_drop", -14.0 + strength * 6.0, 0.0, 0.1))


## A hold giving way: one crack of breaking rock, positioned at the hold.
## Hook for the crumbling-hold work (call it when a loose hold lets go).
func rock_break_at(where: Vector3) -> void:
	play_sfx_at(&"rock_break", where, -3.0)
	get_tree().create_timer(0.25).timeout.connect(play_sfx_at.bind(&"rock_fall", where, -9.0))


func _free_player() -> AudioStreamPlayer:
	for p in _pool:
		if not p.playing:
			return p
	return _pool[0]  # all busy: steal the oldest slot


# --- Guns --------------------------------------------------------------------

## A recorded shot at the muzzle: close, or the distant version far from the camera.
func gun_shot(gun: StringName, muzzle: Vector3) -> void:
	var cam := get_viewport().get_camera_3d()
	var far := cam != null and cam.global_position.distance_to(muzzle) > FAR_SHOT_M
	var id := StringName("%s_shot%s" % [gun, "_far" if far else ""])
	play_sfx_at(id, muzzle, 6.0 if far else 0.0)


func bullet_impact(where: Vector3, on_player: bool) -> void:
	play_sfx_at(&"bullet_hit_body" if on_player else &"bullet_hit_rock", where, -2.0)


func gun_dry(where: Vector3) -> void:
	play_sfx_at(&"gun_dry_click", where, -4.0)


## PlayerCombat.fired covers every gun; the flare pistol keeps its own pop.
func _on_gun_fired(from: Vector3, to: Vector3, hit: bool, combat_node: PlayerCombat) -> void:
	var gun := combat_node.equipped
	if gun != GunDB.PISTOL and gun != GunDB.RIFLE:
		return
	gun_shot(gun, from)
	var reach := float(combat_node.combat.tuning.get(str(GunDB.SPECS[gun].range)))
	# A miss that stopped short of the gun's range stopped on rock.
	if hit or from.distance_to(to) < reach - 2.0:
		bullet_impact(to, hit)


# --- Soundtrack --------------------------------------------------------------

func play_music(id: StringName) -> void:
	if id == _music_id:
		return
	var path: String = AudioCatalog.MUSIC.get(id, "")
	var s := _stream(path) if path != "" else null
	if s == null:
		return
	_loop(s)
	var from := float(MUSIC_START.get(id, 0.0))
	if s is AudioStreamMP3:
		(s as AudioStreamMP3).loop_offset = from
	if id == &"elimination" and s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = false
	var incoming := _music_b if _music_front == _music_a else _music_a
	var outgoing := _music_front
	incoming.stream = s
	incoming.volume_db = -60.0
	incoming.play(from)
	var fade := FADE if outgoing != null and outgoing.playing else FIRST_FADE
	var tw := create_tween().set_parallel(true)
	tw.tween_property(incoming, "volume_db", 0.0, fade)
	if outgoing != null and outgoing.playing:
		tw.tween_property(outgoing, "volume_db", -60.0, FADE)
		tw.chain().tween_callback(outgoing.stop)
	_music_front = incoming
	_music_id = id
	_music_since = Time.get_ticks_msec() * 0.001


func set_music_override(id: StringName) -> void:
	_override = id
	play_music(id)


func clear_music_override() -> void:
	_override = &""


func current_music() -> StringName:
	return _music_id


func _wanted_music() -> StringName:
	if _override != &"":
		return _override
	if _eliminated:
		return &"elimination"
	if _player == null or not is_instance_valid(_player):
		return &"menu"
	var path := ""
	if get_tree().current_scene != null:
		path = get_tree().current_scene.scene_file_path
	if "base_camp" in path or "tent" in path or "menu" in path:
		return &"menu"
	if _near_extraction(EXTRACTION_RANGE):
		return &"extraction"
	if _rival_close():
		return &"rival"
	if _player.climbing:
		return &"climb"
	return &"explore"


func _near_extraction(range_m: float) -> bool:
	for node in get_tree().get_nodes_in_group("climb_faces"):
		var face := node as ClimbFace
		if face != null and face.is_extraction:
			var d := face.global_position - _player.global_position
			if Vector2(d.x, d.z).length() < range_m:
				return true
	return false


## A rival that is awake, racing up its route and not yet at the top.
func _rival_close() -> bool:
	for bot in _bots:
		if not is_instance_valid(bot) or bot.body == null or bot.finished or not bot.started or bot.is_asleep():
			continue
		if bot.body.global_position.distance_to(_player.global_position) < RIVAL_RANGE:
			return true
	return false


# --- Hooks -------------------------------------------------------------------

func _connect_globals() -> void:
	# Autoloads are ready before us only if listed earlier; defer to be safe.
	_connect_services.call_deferred()


func _connect_services() -> void:
	# By path, not by autoload name: this script must compile even before the
	# editor has registered the autoload names (e.g. right after a pull).
	var vitals := get_node(^"/root/Vitals")
	var inventory := get_node(^"/root/Inventory")
	var wallet := get_node(^"/root/Wallet")
	var quests := get_node(^"/root/Quests")
	vitals.damaged.connect(func(_a: float, _s: String) -> void:
		if _player != null:
			play_sfx(&"combat_player_hit", 0.0, 0.2))
	vitals.downed.connect(_on_downed)
	vitals.exhausted_changed.connect(func(on: bool) -> void:
		if on and _player != null:
			play_sfx(&"climbing_rope_tension", 0.0, 1.0))
	inventory.equipped_changed.connect(func(_id: StringName) -> void:
		if _player != null:
			play_sfx(&"inventory_equip_gear", -4.0, 0.15))
	inventory.item_added.connect(func(_id: StringName, _n: int) -> void:
		_queue_pickup(false))
	inventory.item_dropped.connect(func(_id: StringName, _n: int) -> void:
		play_sfx(&"inventory_close", 0.0, 0.2))
	inventory.pack_dropped.connect(func(_items: Array, where: Vector3) -> void:
		play_sfx_at(&"jump_land_sand", where, 0.0)
		play_sfx_at(&"inventory_backpack_open", where, -2.0))
	inventory.item_used.connect(func(id: StringName) -> void:
		if id == &"chalk":
			play_sfx(&"climbing_chalk_apply", 0.0, 0.3)
		elif id == &"bandage" or id == &"first_aid":
			play_sfx(&"item_velcro", 0.0, 0.3)
		elif id == &"water":
			_play_stream(_gulp(), -6.0)
		elif id == &"energy_bar":
			_play_stream(CombatSfx.stream(&"crunch"), -12.0, 1.5)
		elif id == &"liquid_chalk":
			play_sfx(&"climbing_chalk_apply", 0.0, 0.3, 0.02)
			get_tree().create_timer(0.35).timeout.connect(_play_stream.bind(_gulp(), -14.0, 1.6))
		elif id == &"chalk_bucket":
			# A big scoop: two handfuls.
			play_sfx(&"climbing_chalk_apply", 2.0, 0.3)
			get_tree().create_timer(0.3).timeout.connect(play_sfx.bind(&"climbing_chalk_apply", 0.0, 0.0, 0.1))
		elif id == &"trail_mix":
			_play_stream(CombatSfx.stream(&"crunch"), -13.0, 1.9)
			get_tree().create_timer(0.18).timeout.connect(_play_stream.bind(CombatSfx.stream(&"crunch"), -14.0, 1.6))
		elif id == &"summit_ration":
			_play_stream(CombatSfx.stream(&"crunch"), -10.0, 1.1)
			get_tree().create_timer(0.3).timeout.connect(_play_stream.bind(_gulp(), -8.0, 0.9)))
	inventory.use_feedback.connect(func(_text: String, ok: bool) -> void:
		if not ok:
			play_sfx(&"ui_deny", -8.0, 0.3))
	quests.quest_changed.connect(func(id: StringName) -> void:
		var s: int = quests.state(id)
		if s == quests.State.DONE:
			play_sfx(&"extraction_route_complete", -4.0, 0.5)
		else:
			# quest_changed also fires for progress ticks: chime only on a new state.
			var before: int = int(_quest_seen.get(id, -1))
			_quest_seen[id] = s
			if s == before:
				return
			if s == quests.State.ACTIVE and before != quests.State.READY:
				_play_stream(UiSfx.stream(&"quest_accept"), -6.0)
			elif s == quests.State.READY:
				_play_stream(UiSfx.stream(&"quest_ready"), -5.0))
	quests.quest_abandoned.connect(func(_id: StringName) -> void:
		play_sfx(&"ui_deny", -2.0, 0.2))
	get_node(^"/root/Learning").learned.connect(func(_id: StringName) -> void:
		play_sfx(&"page_turn", 0.0, 0.3))
	inventory.expedition_ended.connect(_on_expedition_ended)
	wallet.money_changed.connect(func(_t: int) -> void:
		if _wallet_ready:
			play_sfx(&"ui_ting_coins", -4.0, 0.2))
	_wallet_ready = true
	quests.route_sent.connect(func(_r: String, _d: int) -> void:
		play_sfx(&"extraction_route_complete", -2.0, 0.5))


func _on_node_added(node: Node) -> void:
	if node is Player:
		_hook_player.call_deferred(node)
	elif node is RivalBot:
		_bots.append(node)
		node.warned.connect(func() -> void: play_sfx(&"combat_enemy_proximity", -2.0, 1.0))
		node.threw_rock.connect(func() -> void:
			play_sfx(&"combat_projectile_incoming", -3.0, 0.4))
	elif node is PlayerCombat:
		node.fired.connect(_on_gun_fired.bind(node))
		node.swung.connect(func(hit: bool) -> void:
			if hit and _player != null:
				play_sfx(&"axe_swing_metal_hit", -8.0, 0.15))
	elif node is Headlamp:
		node.toggled.connect(func(_on: bool) -> void: play_sfx(&"headlamp_switch", 0.0, 0.1))
	elif node is Node3D and node.get_script() != null \
			and String(node.get_script().resource_path).ends_with("camp_builder.gd"):
		_add_campfire.call_deferred(node)
	elif node is DialogueBox:
		node.visibility_changed.connect(func() -> void:
			if node.visible:
				play_sfx(&"ui_accept", -12.0, 0.3))
		node.spoke.connect(func(npc_id: StringName) -> void:
			npc_voice(npc_id))
		node.acted.connect(_on_dialogue_acted)
	elif node is BaseButton:
		# Every menu, shop and pause button clicks, so new screens need no hook.
		node.pressed.connect(func() -> void: play_sfx(&"ui_click", -6.0, 0.05))
	elif node is Climber:
		_hook_climber.call_deferred(node)
	elif node.get_script() != null and String(node.get_script().resource_path).ends_with("stage_abandoned_camp.gd"):
		_camp_nodes.append(node)


func _hook_player(p: Player) -> void:
	if not is_instance_valid(p) or p.is_bot:
		return
	_player = p
	_step_dist = 0.0
	_eliminated = false
	_beacon_done = false
	var live: Array[RivalBot] = []
	for b in _bots:
		if is_instance_valid(b):
			live.append(b)
	_bots = live
	p.landed.connect(_on_landed)
	p.jumped.connect(func() -> void: play_sfx(&"player_cloth", 0.0, 0.2))
	p.landed_on_pad.connect(func(_m: float) -> void: play_sfx(&"player_pad_land", 0.0, 0.3))
	p.climbing_changed.connect(_on_climbing_changed)


func _hook_climber(c: Climber) -> void:
	if not is_instance_valid(c) or c.player == null or c.player.is_bot:
		return
	_climber = c
	c.grabbed.connect(func(_limb: int, _h: Hold) -> void:
		play_sfx(&"climbing_hand_grip_rock", 0.0, 0.12))
	c.slipped.connect(func() -> void: play_sfx(&"climbing_slip_rock", 0.0, 0.3))
	# Climber plays its own piton place/recover/catch sounds; only failures were silent.
	c.piton_failed.connect(func(_reason: String) -> void: play_sfx(&"ui_deny", -6.0, 0.3))
	c.loot_picked.connect(func(_n: String, _w: float, value: int) -> void:
		_queue_pickup(value >= RARE_VALUE))


## A murmur for someone who just spoke (also used by world traders and campers).
func npc_voice(npc_id: StringName) -> void:
	if _voice_ready():
		_play_stream(UiSfx.voice(npc_id), -12.0)


## Rate limit for NPC murmurs, so fast clicking through a menu stays calm.
func _voice_ready() -> bool:
	var now := Time.get_ticks_msec() * 0.001
	if now - _voice_at < 0.25:
		return false
	_voice_at = now
	return true


## Ray's dice, and the "no" sound when a trade or hand-in fails.
func _on_dialogue_acted(action: String, result: String) -> void:
	if action.begins_with("bet:") and not result.begins_with("You can't"):
		_play_stream(UiSfx.stream(&"dice"), -4.0)
		var outcome := &"win" if " win " in result else (&"" if "tie" in result else &"lose")
		_dice_gen += 1
		var gen := _dice_gen
		if outcome != &"":
			get_tree().create_timer(0.7).timeout.connect(func() -> void:
				if gen == _dice_gen:
					_play_stream(UiSfx.stream(outcome), -6.0))
	elif CampDialogue.is_failure(result):
		play_sfx(&"ui_deny", -4.0, 0.2)


func _on_landed(fall_m: float, hard: bool) -> void:
	if fall_m < 0.4:
		return
	play_sfx(&"jump_land_sand", 0.0, 0.1)
	if hard:
		play_sfx(&"combat_player_fall", 0.0, 0.5)


## Letting go of the wall onto the floor after a climb is a top-out: a pull-up.
func _on_climbing_changed(climbing: bool) -> void:
	if climbing:
		return
	await get_tree().create_timer(0.2).timeout
	if _player != null and is_instance_valid(_player) and _player.is_on_floor() and _player.global_position.y > 2.0:
		play_sfx(&"climbing_pull_up", 0.0, 0.5)


func _on_downed() -> void:
	if _eliminated:
		return
	_eliminated = true
	play_sfx(&"combat_elimination", 0.0, 1.0)


func _on_expedition_ended(extracted: bool, _summary: Dictionary) -> void:
	if extracted:
		await get_tree().create_timer(0.5).timeout
		play_sfx(&"extraction_success", 0.0, 1.0)


## Waits a moment so a loot pickup and its inventory event make one sound,
## and a rare find wins.
func _queue_pickup(rare: bool) -> void:
	if _player == null:
		return
	var first := _pending_pickup == -1
	_pending_pickup = maxi(_pending_pickup, 1 if rare else 0)
	if first:
		await get_tree().create_timer(0.06).timeout
		play_sfx(&"loot_pickup_rare" if _pending_pickup == 1 else &"loot_pickup_common", -2.0, 0.1)
		_pending_pickup = -1


# --- Per frame ---------------------------------------------------------------

func _process(delta: float) -> void:
	if _player != null and not is_instance_valid(_player):
		_player = null
		_climber = null
	_footsteps(delta)
	# Inventory just opened.
	var open := InventoryScreen.any_open
	if open and not _was_inventory:
		play_sfx(&"inventory_backpack_open", -2.0, 0.2)
	elif _was_inventory and not open and _player != null:
		play_sfx(&"inventory_close", 0.0, 0.2)
	_was_inventory = open
	if WorldMapScreen.any_open != _was_map:
		_was_map = WorldMapScreen.any_open
		if _player != null:
			play_sfx(&"page_turn", 0.0, 0.2)
	_body_moves()
	_tick += delta
	if _tick >= 0.25:
		_update_mix(_tick)
		_tick = 0.0


## Cloth rustle for leaping on the wall and ducking into a crouch: neither has a signal.
func _body_moves() -> void:
	if _player == null:
		return
	var leaping := _climber != null and is_instance_valid(_climber) and _climber.is_leaping()
	if leaping and not _was_leaping:
		play_sfx(&"player_cloth", 2.0, 0.2)
	_was_leaping = leaping
	if _player.crouching != _was_crouching:
		_was_crouching = _player.crouching
		play_sfx(&"player_cloth", -3.0, 0.3)


## The campfire sits at the middle of Base Camp; you hear it get louder as you near it.
func _add_campfire(camp: Node3D) -> void:
	if not is_instance_valid(camp):
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = _loop(_load_one(&"camp_fire"))
	p.bus = &"Ambience"
	p.volume_db = float(TRIM.get(&"camp_fire", 0.0))
	p.unit_size = 4.0
	p.max_distance = 30.0
	p.autoplay = true
	camp.add_child(p)


func _footsteps(delta: float) -> void:
	if _player == null or _player.climbing or not _player.is_on_floor() or not _player.input_enabled:
		return
	var speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	if speed < 0.8:
		return
	_step_dist += speed * delta
	var sprinting := Input.is_action_pressed(&"sprint") and speed > 4.0
	if _step_dist < (STEP_RUN_M if sprinting else STEP_WALK_M):
		return
	_step_dist = 0.0
	var rock := _player.global_position.y > 2.5
	if sprinting and not rock:
		play_sfx(&"sprint_sand")
	else:
		play_sfx(&"footsteps_rock" if rock else &"footsteps_sand", -3.0 if _player.crouching else 0.0)


## Music choice, wind, birds, camp bed and the extraction beacon (4 times a second).
func _update_mix(dt: float) -> void:
	var want := _wanted_music()
	var now := Time.get_ticks_msec() * 0.001
	if want != _music_id and (now - _music_since >= MIN_HOLD or want == &"elimination" or _override != &""):
		play_music(want)
	var scene := get_tree().current_scene
	var outdoors := _player != null and scene != null and "tent" not in scene.scene_file_path
	var wind_db := -16.0
	if outdoors:
		wind_db += clampf(_player.global_position.y / 30.0, 0.0, 1.0) * 10.0
		var storm := get_tree().get_first_node_in_group(&"storm")
		if storm != null:
			wind_db += float(storm.call(&"depth")) * 9.0
	_set_bed(_wind, outdoors, wind_db, dt)
	var camp_gain := -80.0
	if _player != null and _player.is_inside_tree():
		for c in _camp_nodes:
			if is_instance_valid(c) and c.is_inside_tree():
				var d := c.global_position.distance_to(_player.global_position)
				if d < CAMP_RANGE:
					camp_gain = maxf(camp_gain, lerpf(-4.0, -30.0, d / CAMP_RANGE))
	_set_bed(_camp, camp_gain > -80.0, camp_gain, dt)
	if outdoors:
		_birds_left -= dt
		if _birds_left <= 0.0 and _player.global_position.y < 40.0:
			play_sfx(&"environment_desert_birds", 0.0, 4.0, 0.03)
			_birds_left = randf_range(14.0, 30.0)
		if not _beacon_done and _near_extraction(EXTRACTION_RANGE * 1.5):
			_beacon_done = true
			play_sfx(&"extraction_beacon_activate", -2.0, 1.0)


## Eases a looping bed up or down and stops it when silent.
func _set_bed(p: AudioStreamPlayer, on: bool, target_db: float, dt: float) -> void:
	if p.stream == null:
		return
	if on and not p.playing:
		p.volume_db = -80.0
		p.play()
	var goal := target_db if on else -80.0
	p.volume_db = move_toward(p.volume_db, goal, 40.0 * dt)
	if not on and p.playing and p.volume_db <= -79.0:
		p.stop()
