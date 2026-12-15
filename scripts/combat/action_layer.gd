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


func is_playing() -> bool:
	return _playing


## Plays clip_name from `from` to `to` seconds (to <= 0: the end) at `speed`
## on `bones`, blending in and out over `blend` seconds.
func play(clip_name: StringName, bones: PackedStringArray, speed: float = 1.0, from: float = 0.0, to: float = -1.0, blend: float = 0.1) -> void:
	var sk := get_skeleton()
	if sk == null or _anim_player == null or not _anim_player.has_animation(clip_name):
		return
	_anim = _anim_player.get_animation(clip_name)
	_tracks.clear()
	for b in bones:
		var bone := sk.find_bone(b)
		if bone < 0:
			continue
		for i in _anim.get_track_count():
			if _anim.track_get_type(i) == Animation.TYPE_ROTATION_3D and String(_anim.track_get_path(i)).ends_with(":" + b):
				_tracks[bone] = i
				break
	_from = from
	_to = to if to > 0.0 else _anim.length
	_t = from
	_speed = speed
	_blend = blend
	_playing = true


func _process_modification_with_delta(delta: float) -> void:
	if not _playing:
		return
	var sk := get_skeleton()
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
