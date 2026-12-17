class_name ActionLayer
extends SkeletonModifier3D
## Plays a one-shot animation (an axe swing, a flinch) on part of the body, on
## top of whatever the character is already doing: you can swing while you run
## or hang on a wall. Samples the clip's bone rotations itself and blends them in
## and out, so the Player's own AnimationPlayer and climbing IK are untouched.
## Add one per character with ActionLayer.for_model(model).

## Right arm, plus the spine so the whole upper body twists into a swing.
const SWING_BONES: PackedStringArray = ["DEF-spine.002", "DEF-spine.003", "DEF-shoulder.R",
	"DEF-upper_arm.R", "DEF-forearm.R", "DEF-hand.R"]
## Aiming the flare pistol: spine, head and both arms.
const AIM_BONES: PackedStringArray = ["DEF-spine.002", "DEF-spine.003", "DEF-neck", "DEF-head",
	"DEF-shoulder.R", "DEF-upper_arm.R", "DEF-forearm.R", "DEF-hand.R",
	"DEF-shoulder.L", "DEF-upper_arm.L", "DEF-forearm.L", "DEF-hand.L"]
const UPPER_BODY: PackedStringArray = ["DEF-spine.001", "DEF-spine.002", "DEF-spine.003",
	"DEF-neck", "DEF-head", "DEF-shoulder.L", "DEF-upper_arm.L", "DEF-forearm.L",
	"DEF-shoulder.R", "DEF-upper_arm.R", "DEF-forearm.R"]

var _anim_player: AnimationPlayer
var _anim: Animation
var _tracks: Dictionary[int, int] = {}  # bone -> rotation track
var _t := 0.0
var _from := 0.0
var _to := 0.0
var _speed := 1.0
var _blend := 0.1
var _playing := false
## Held pose (aiming): one frame of a clip, on until release_hold().
var _hold_anim: Animation
var _hold_tracks: Dictionary[int, int] = {}
var _hold_t := 0.0
var _hold_w := 0.0
var _holding := false


## The action layer on this character model, made on first use.
static func for_model(model: Node) -> ActionLayer:
	var skel := model.find_children("*", "Skeleton3D", true, false)
	if skel.is_empty():
		return null
	var sk := skel[0] as Skeleton3D
	for child in sk.get_children():
		if child is ActionLayer:
			return child
	var layer := ActionLayer.new()
	layer.name = "ActionLayer"
	layer._anim_player = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	sk.add_child(layer)  # last child: runs after animation and climbing IK
	return layer


## Seconds the clip runs (0 if the rig doesn't have it).
func clip_length(clip_name: StringName) -> float:
	var a := _clip(clip_name)
	return a.length if a != null else 0.0


## Cuts a playing one-shot short.
func stop() -> void:
	_playing = false


func is_playing() -> bool:
	return _playing


## Holds one frame of a clip (at `at` seconds) on these bones until
## release_hold(), fading in and out. A one-shot play() still goes on top.
func hold(clip_name: StringName, bones: PackedStringArray, at: float = 0.0) -> void:
	if _holding and _hold_anim == _clip(clip_name):
		return
	_hold_anim = _clip(clip_name)
	if _hold_anim == null:
		return
	_hold_tracks = _tracks_for(_hold_anim, bones)
	_hold_t = at
	_holding = true


func release_hold() -> void:
	_holding = false


func is_holding() -> bool:
	return _holding


func _clip(clip_name: StringName) -> Animation:
	if _anim_player == null or not _anim_player.has_animation(clip_name):
		return null
	return _anim_player.get_animation(clip_name)


func _tracks_for(anim: Animation, bones: PackedStringArray) -> Dictionary[int, int]:
	var out: Dictionary[int, int] = {}
	var sk := get_skeleton()
	for b in bones:
		var bone := sk.find_bone(b)
		if bone < 0:
			continue
		for i in anim.get_track_count():
			if anim.track_get_type(i) == Animation.TYPE_ROTATION_3D and String(anim.track_get_path(i)).ends_with(":" + b):
				out[bone] = i
				break
	return out


## Plays clip_name from `from` to `to` seconds (to <= 0: the end) at `speed`
## on `bones`, blending in and out over `blend` seconds.
func play(clip_name: StringName, bones: PackedStringArray, speed: float = 1.0, from: float = 0.0, to: float = -1.0, blend: float = 0.1) -> void:
	var sk := get_skeleton()
	if sk == null or _anim_player == null or not _anim_player.has_animation(clip_name):
		return
	_anim = _anim_player.get_animation(clip_name)
	_tracks = _tracks_for(_anim, bones)
	_from = from
	_to = to if to > 0.0 else _anim.length
	_t = from
	_speed = speed
	_blend = blend
	_playing = true


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	_hold_w = move_toward(_hold_w, 1.0 if _holding else 0.0, delta / 0.12)
	if _hold_w > 0.0 and _hold_anim != null:
		for bone in _hold_tracks:
			var hq := _hold_anim.rotation_track_interpolate(_hold_tracks[bone], _hold_t)
			sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone).slerp(hq, _hold_w))
	if not _playing:
		return
	_t += delta * _speed
	if _t >= _to:
		_playing = false
		return
	# Weight: ramps in at the start and out at the end of the window.
	var real_in := (_t - _from) / _speed
	var real_out := (_to - _t) / _speed
	var w := clampf(minf(real_in, real_out) / maxf(_blend, 0.001), 0.0, 1.0)
	for bone in _tracks:
		var q := _anim.rotation_track_interpolate(_tracks[bone], _t)
		sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone).slerp(q, w))
