class_name UiSfx
extends RefCounted
## Small sounds synthesized in code (nothing to license): NPC voice blips, the dice
## rattle and win/lose stingers at Ray's stall, and quest chimes. Each is built
## once and cached, the same way CombatSfx does it.

const RATE := 22050
const VOICE_VARIANTS := 3

## Voice pitch (Hz) per talker. Unknown talkers get a pitch from their id.
const VOICE_PITCH := {
	&"mags": 130.0,
	&"juniper": 250.0,
	&"ray": 175.0,
	&"dusty": 110.0,
}

static var _cache: Dictionary = {}


## A cached sound by name: dice, win, lose, quest_accept, quest_ready.
static func stream(sound: StringName) -> AudioStreamWAV:
	if not _cache.has(sound):
		_cache[sound] = _to_wav(_build(sound))
	return _cache[sound]


## A short murmur for someone talking: a few soft blips, a different one each
## time. Pitch depends on who is talking.
static func voice(npc_id: StringName) -> AudioStreamWAV:
	var key := StringName("voice_%s_%d" % [npc_id, randi() % VOICE_VARIANTS])
	if not _cache.has(key):
		_cache[key] = _to_wav(_murmur(voice_pitch(npc_id)))
	return _cache[key]


static func voice_pitch(npc_id: StringName) -> float:
	if VOICE_PITCH.has(npc_id):
		return VOICE_PITCH[npc_id]
	return 105.0 + float(String(npc_id).hash() % 150)


static func _build(sound: StringName) -> PackedFloat32Array:
	match sound:
		&"dice":
			return _dice()
		&"win":
			return _notes([[523.25, 0.0], [659.25, 0.09], [783.99, 0.18], [1046.5, 0.27]], 0.7, 8.0)
		&"lose":
			return _notes([[392.0, 0.0], [293.66, 0.16]], 0.6, 6.0, 0.55)
		&"quest_accept":
			return _notes([[440.0, 0.0], [659.25, 0.1]], 0.5, 9.0)
		&"quest_ready":
			return _notes([[659.25, 0.0], [830.6, 0.1], [987.77, 0.2]], 0.6, 7.0)
	return PackedFloat32Array([0.0])


## Notes as [[freq, start seconds], ...], each a bell-ish tone that rings out.
static func _notes(notes: Array, amp: float, decay: float, length := 0.5) -> PackedFloat32Array:
	var total := 0.0
	for n: Array in notes:
		total = maxf(total, float(n[1]) + length)
	var out := PackedFloat32Array()
	out.resize(int(total * RATE))
	for n: Array in notes:
		var f: float = n[0]
		var start := int(float(n[1]) * RATE)
		var count := int(length * RATE)
		for i in count:
			if start + i >= out.size():
				break
			var t := float(i) / RATE
			var env := minf(t / 0.004, 1.0) * exp(-t * decay)
			var v := sin(TAU * f * t) + 0.35 * sin(TAU * f * 2.0 * t) * exp(-t * 12.0)
			out[start + i] += v * env * amp * 0.5
	return out


## Two dice shaken in a hand and thrown: a rattle of clicks that slow and settle.
static func _dice() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(0.7 * RATE))
	var t := 0.04
	var gap := 0.03
	var amp := 0.6
	while t < 0.62:
		var start := int(t * RATE)
		var freq := randf_range(900.0, 2400.0)
		for i in int(0.03 * RATE):
			if start + i >= out.size():
				break
			var s := float(i) / RATE
			out[start + i] += (randf_range(-1.0, 1.0) * 0.5 + sin(TAU * freq * s)) * exp(-s * 140.0) * amp
		t += gap
		gap *= 1.16
		amp *= 0.93
	return out


## 3 to 5 soft blips with a lilt, like a voice heard from across a fire.
static func _murmur(base: float) -> PackedFloat32Array:
	var count := randi_range(3, 5)
	var out := PackedFloat32Array()
	out.resize(int(0.5 * RATE))
	var t := 0.0
	for k in count:
		var len := randf_range(0.05, 0.09)
		var pitch := base * randf_range(0.85, 1.3)
		var start := int(t * RATE)
		var phase := 0.0
		for i in int(len * RATE):
			if start + i >= out.size():
				break
			var s := float(i) / int(len * RATE)
			phase += TAU * pitch * (1.0 + 0.1 * (s - 0.5)) / RATE
			# Fundamental plus two upper partials, a rough vowel.
			var v := sin(phase) + 0.5 * sin(phase * 2.0) + 0.3 * sin(phase * 3.0)
			out[start + i] += v * sin(PI * s) * 0.22
		t += len + randf_range(0.015, 0.05)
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
