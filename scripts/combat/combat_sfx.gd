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
		&"mag_out":
			samples = _click(0.18, 1400.0, 0.9)
		&"mag_in":
			samples = _click(0.22, 700.0, 1.0)
		&"ricochet":
			samples = _ricochet()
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


## A gunshot: a sharp crack, a body-shaking thump, and an echo off the canyon.
static func _shot(length: float, pitch: float) -> PackedFloat32Array:
	var n := int((length + 0.25) * RATE)
	var dry := PackedFloat32Array()
	dry.resize(n)
	var phase := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * lerpf(220.0 * pitch, 45.0, minf(t / 0.1, 1.0)) / RATE
		var hiss := randf_range(-1.0, 1.0)
		lp += (hiss - lp) * lerpf(0.95, 0.1, minf(t / 0.12, 1.0))
		var crack := (hiss - lp) * exp(-t * 160.0) * 1.1
		var body := lp * exp(-t * 26.0 * pitch) * 0.9
		var thump := sin(phase) * exp(-t * 18.0) * 0.9
		dry[i] = clampf(crack + body + thump, -1.0, 1.0)
	var out := dry.duplicate()
	for i in n:
		for echo: Vector2 in [Vector2(0.11, 0.28), Vector2(0.2, 0.14)]:
			var j := i - int(echo.x * RATE)
			if j >= 0:
				out[i] += dry[j] * echo.y
	return out


## A mechanical click: a tick, then a duller knock after it.
static func _click(length: float, tone: float, grit: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var tick := randf_range(-1.0, 1.0) * exp(-t * 400.0) * grit
		var knock := sin(TAU * tone * t) * exp(-t * 45.0) * 0.6
		var second := 0.0
		if t > 0.06:
			second = (randf_range(-1.0, 1.0) * 0.5 + sin(TAU * tone * 0.6 * t) * 0.5) * exp(-(t - 0.06) * 70.0) * 0.7
		out[i] = clampf(tick + knock + second, -1.0, 1.0)
	return out


## A bullet whining off rock: a short falling zing with a tick of grit.
static func _ricochet() -> PackedFloat32Array:
	var n := int(0.28 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * lerpf(3200.0, 900.0, minf(t / 0.25, 1.0)) / RATE
		out[i] = sin(phase) * exp(-t * 14.0) * 0.45 + randf_range(-1.0, 1.0) * exp(-t * 90.0) * 0.6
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
