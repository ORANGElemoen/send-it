class_name CombatSfx
extends RefCounted
## Combat sounds synthesized in code (no sound files, so nothing to license):
## a whoosh for swings, a heavy thunk when the axe connects, a metal clink when
## it bites rock, a crunch for rocks and a pop for the flare pistol.
## Each sound is built once and cached.

const RATE := 22050

static var _cache: Dictionary[StringName, AudioStreamWAV] = {}


## Plays a sound at a point in the world.
static func play(at: Node, sound: StringName, where: Vector3, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not at.is_inside_tree():
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = stream(sound)
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(0.94, 1.06)
	p.unit_size = 6.0
	p.max_distance = 60.0
	at.get_tree().root.add_child(p)
	p.global_position = where
	p.finished.connect(p.queue_free)
	p.play()


static func stream(sound: StringName) -> AudioStreamWAV:
	if not _cache.has(sound):
		_cache[sound] = _build(sound)
	return _cache[sound]


static func _build(sound: StringName) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	match sound:
		&"whoosh":
			samples = _whoosh(0.28)
		&"thunk":
			samples = _thunk()
		&"clink":
			samples = _clink()
		&"crunch":
			samples = _crunch()
		&"pop":
			samples = _pop()
		&"shot":
			samples = _shot(0.32, 1.0)
		&"rifle":
			samples = _shot(0.2, 1.6)
		&"marker":
			samples = _marker()
		_:
			samples = _whoosh(0.1)
	return _to_wav(samples)


## Filtered noise that swells and fades, the filter opening as it peaks.
static func _whoosh(length: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / n
		var env := sin(PI * pow(t, 0.7))
		var cutoff := 0.04 + 0.25 * env
		lp += cutoff * (randf_range(-1.0, 1.0) - lp)
		out[i] = lp * env * 2.2
	return out


## A low body hit: a falling sine plus a short burst of noise.
static func _thunk() -> PackedFloat32Array:
	var n := int(0.22 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var freq := lerpf(150.0, 55.0, minf(t / 0.12, 1.0))
		phase += TAU * freq / RATE
		lp += 0.3 * (randf_range(-1.0, 1.0) - lp)
		var body := sin(phase) * exp(-t * 18.0)
		var smack := lp * exp(-t * 60.0) * 1.4
		out[i] = clampf((body + smack) * 0.9, -1.0, 1.0)
	return out


## Steel on rock: a few bright partials that ring and die fast.
static func _clink() -> PackedFloat32Array:
	var n := int(0.35 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var partials: Array[Vector2] = [Vector2(1870, 1.0), Vector2(2950, 0.6), Vector2(4210, 0.4), Vector2(5600, 0.25)]
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for p in partials:
			v += sin(TAU * p.x * t) * p.y * exp(-t * (14.0 + p.x / 400.0))
		v += randf_range(-1.0, 1.0) * exp(-t * 120.0) * 0.5
		out[i] = v * 0.35
	return out


## Rock hitting a body or rock: gritty noise over a short low thump.
static func _crunch() -> PackedFloat32Array:
	var n := int(0.2 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var hold := 0.0
	for i in n:
		var t := float(i) / RATE
		if i % 7 == 0:
			hold = randf_range(-1.0, 1.0)  # grainy, sample-and-hold noise
		out[i] = (hold * exp(-t * 30.0) * 0.7 + sin(TAU * 90.0 * t) * exp(-t * 25.0) * 0.6)
	return out


## The flare pistol: a sharp crack and a falling tone.
static func _pop() -> PackedFloat32Array:
	var n := int(0.3 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * lerpf(520.0, 140.0, minf(t / 0.2, 1.0)) / RATE
		out[i] = randf_range(-1.0, 1.0) * exp(-t * 45.0) + sin(phase) * exp(-t * 12.0) * 0.5
	return out


## A gunshot: a sharp noise crack over a low thump, falling away.
static func _shot(length: float, pitch: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * lerpf(180.0 * pitch, 55.0, minf(t / 0.12, 1.0)) / RATE
		lp += (randf_range(-1.0, 1.0) - lp) * lerpf(0.9, 0.12, minf(t / 0.15, 1.0))
		out[i] = (lp * exp(-t * 28.0 * pitch) * 0.9 + sin(phase) * exp(-t * 20.0) * 0.7) * 0.9
	return out


## A short bright tick for hit markers.
static func _marker() -> PackedFloat32Array:
	var n := int(0.07 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		out[i] = (sin(TAU * 2400.0 * t) * 0.6 + sin(TAU * 3600.0 * t) * 0.3) * exp(-t * 70.0)
	return out


static func _to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav
