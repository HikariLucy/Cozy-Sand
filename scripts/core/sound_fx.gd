class_name SoundFX
extends RefCounted

## Original procedurally synthesized cozy tactile SFX (100% original PCM WAV in memory, zero external assets).
## Explicit AudioState lifecycle management ensures granular sand audio and active loops NEVER leak
## across victory, defeat, pause, restart, exit, or scene transitions.
## Respects player SFX volume and provides optional Android handheld haptic feedback.
## Note: Background music tracks are planned for M6 (no unauthorized music included).

enum AudioState {
	MENU = 0,
	PLAYING = 1,
	PAUSED = 2,
	VICTORY = 3,
	DEFEAT = 4,
	TRANSITION = 5,
}

const SAMPLE_RATE: int = 22050

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _sand_player: AudioStreamPlayer = null
var _next_player: int = 0
var sfx_volume: float = 0.85
var vibration_enabled: bool = true
var audio_state: AudioState = AudioState.MENU
var _last_sand_ms: int = 0
var _last_sand_haptic_ms: int = 0
var sand_play_count: int = 0
var sand_blocked_by_state_count: int = 0


func attach_to(parent: Node) -> void:
	if not _players.is_empty():
		return
	_build_streams()
	for _i: int in range(6):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		parent.add_child(p)
		_players.append(p)
	_sand_player = AudioStreamPlayer.new()
	parent.add_child(_sand_player)


func apply_settings(save_mgr: SaveManager) -> void:
	if save_mgr == null:
		return
	sfx_volume = save_mgr.sfx_volume
	vibration_enabled = save_mgr.vibration_enabled
	if sfx_volume <= 0.001:
		stop_all_sfx()


func set_audio_state(new_state: AudioState) -> void:
	audio_state = new_state
	if new_state != AudioState.PLAYING:
		stop_sand_audio()
	if new_state == AudioState.TRANSITION:
		stop_all_sfx()


func stop_sand_audio() -> void:
	if _sand_player != null and is_instance_valid(_sand_player):
		_sand_player.stop()
	_last_sand_ms = 0
	_last_sand_haptic_ms = 0


func stop_all_sfx() -> void:
	stop_sand_audio()
	for p: AudioStreamPlayer in _players:
		if p != null and is_instance_valid(p):
			p.stop()


func is_sand_audio_playing() -> bool:
	return _sand_player != null and is_instance_valid(_sand_player) and _sand_player.playing


func play(sfx_name: String, pitch_jitter: float = 0.04) -> void:
	if _players.is_empty() or sfx_volume <= 0.001:
		return
	if not _streams.has(sfx_name):
		return
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	if p == null or not is_instance_valid(p):
		return
	p.stream = _streams[sfx_name]
	p.volume_db = linear_to_db(clampf(sfx_volume, 0.001, 1.0))
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()


func play_sand_shimmer(intensity: float = 1.0) -> void:
	## Hard-guarded by explicit AudioState.PLAYING: mathematically prevents infinite granular audio
	## after victory, defeat, pause, restart, or scene exit!
	if audio_state != AudioState.PLAYING:
		sand_blocked_by_state_count += 1
		stop_sand_audio()
		return
	if _sand_player == null or not is_instance_valid(_sand_player) or sfx_volume <= 0.001:
		return
	var now: int = Time.get_ticks_msec()
	var cadence_ms: int = int(lerpf(95.0, 62.0, clampf((intensity - 1.0) * 0.35, 0.0, 1.0)))
	if now - _last_sand_ms < cadence_ms:
		return
	_last_sand_ms = now
	_sand_player.stream = _streams["sand_grain"]
	_sand_player.volume_db = linear_to_db(clampf(sfx_volume, 0.001, 1.0))
	_sand_player.pitch_scale = 1.0 + randf_range(-0.16, 0.16)
	if _sand_player.is_inside_tree():
		_sand_player.play()
	sand_play_count += 1


func vibrate_sand_flow() -> void:
	if not vibration_enabled or audio_state != AudioState.PLAYING:
		return
	var now: int = Time.get_ticks_msec()
	if now - _last_sand_haptic_ms < GameFeelConfig.SAND_HAPTIC_INTERVAL_MS:
		return
	_last_sand_haptic_ms = now
	vibrate(GameFeelConfig.SAND_HAPTIC_DURATION_MS)


func vibrate(ms: int = 28) -> void:
	if not vibration_enabled:
		return
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		Input.vibrate_handheld(ms)


func _build_streams() -> void:
	_streams["tap_ok"] = _synth_tone_chord([523.25, 659.25], 0.10, 0.44, true)
	_streams["dash_whoosh"] = _synth_dash_whoosh(0.16, 0.24)
	_streams["tap_blocked"] = _synth_tone_chord([185.0, 148.0], 0.14, 0.50, false)
	_streams["arrived"] = _synth_tone_chord([440.0, 554.37], 0.10, 0.32, true)
	_streams["vehicle_full"] = _synth_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.075, 0.45)
	_streams["victory"] = _synth_arpeggio([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.10, 0.55)
	_streams["postcard_reveal"] = _synth_arpeggio([587.33, 739.99, 880.0, 1174.66, 1479.98], 0.11, 0.50)
	_streams["defeat"] = _synth_arpeggio([392.0, 349.23, 311.13, 261.63], 0.13, 0.45)
	_streams["sand_grain"] = _synth_sand_shimmer(0.065, 0.16)


func _synth_tone_chord(freqs: Array[float], dur: float, amp: float, rising: bool) -> AudioStreamWAV:
	var n: int = int(float(SAMPLE_RATE) * dur)
	var data: PackedByteArray = PackedByteArray()
	data.resize(n * 2)
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = sin(minf(1.0, t / 0.012) * PI * 0.5) * pow(1.0 - (float(i) / float(n)), 1.6)
		var slide: float = (1.0 + 0.14 * (float(i) / float(n))) if rising else (1.0 - 0.18 * (float(i) / float(n)))
		var val: float = 0.0
		for f: float in freqs:
			val += sin(TAU * f * slide * t)
		val = clampf((val / float(maxi(1, freqs.size()))) * amp * env, -1.0, 1.0)
		var s16: int = int(round(val * 32767.0))
		data[i * 2] = s16 & 255
		data[i * 2 + 1] = (s16 >> 8) & 255
	return _wrap_wav(data)


func _synth_arpeggio(notes: Array[float], note_dur: float, amp: float) -> AudioStreamWAV:
	var note_samples: int = int(float(SAMPLE_RATE) * note_dur)
	var total: int = note_samples * notes.size()
	var data: PackedByteArray = PackedByteArray()
	data.resize(total * 2)
	for ni: int in range(notes.size()):
		var freq: float = notes[ni]
		var base_idx: int = ni * note_samples
		for i: int in range(note_samples):
			var t: float = float(i) / float(SAMPLE_RATE)
			var env: float = sin(minf(1.0, t / 0.008) * PI * 0.5) * pow(1.0 - (float(i) / float(note_samples)), 1.3)
			var val: float = clampf((sin(TAU * freq * t) + 0.25 * sin(TAU * freq * 2.0 * t)) * amp * 0.8 * env, -1.0, 1.0)
			var s16: int = int(round(val * 32767.0))
			var o: int = (base_idx + i) * 2
			data[o] = s16 & 255
			data[o + 1] = (s16 >> 8) & 255
	return _wrap_wav(data)


func _synth_sand_shimmer(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(float(SAMPLE_RATE) * dur)
	var data: PackedByteArray = PackedByteArray()
	data.resize(n * 2)
	var rng: int = 918273
	var prev: float = 0.0
	for i: int in range(n):
		rng = (rng * 1664525 + 1013904223) & 0x7FFFFFFF
		var white: float = (float(rng & 65535) / 32768.0) - 1.0
		# Soft high-passed cozy grain rustle
		var hp: float = white - prev * 0.65
		prev = white
		var env: float = sin((float(i) / float(n)) * PI)
		var val: float = clampf(hp * amp * env, -1.0, 1.0)
		var s16: int = int(round(val * 32767.0))
		data[i * 2] = s16 & 255
		data[i * 2 + 1] = (s16 >> 8) & 255
	return _wrap_wav(data)


func _synth_dash_whoosh(dur: float, amp: float) -> AudioStreamWAV:
	## Soft cozy wind-zip + gentle warm harmonic sweep for snappy dash vehicle launches.
	var n: int = int(float(SAMPLE_RATE) * dur)
	var data: PackedByteArray = PackedByteArray()
	data.resize(n * 2)
	var rng: int = 445566
	var lp: float = 0.0
	for i: int in range(n):
		var u: float = float(i) / float(maxi(1, n))
		var t: float = float(i) / float(SAMPLE_RATE)
		rng = (rng * 1664525 + 1013904223) & 0x7FFFFFFF
		var white: float = (float(rng & 65535) / 32768.0) - 1.0
		var cutoff: float = lerpf(0.08, 0.36, sin(u * PI))
		lp = lp + (white - lp) * cutoff
		var tone: float = sin(TAU * lerpf(240.0, 560.0, u * u) * t) * 0.22
		var env: float = sin(minf(1.0, u / 0.18) * PI * 0.5) * pow(1.0 - u, 1.45)
		var val: float = clampf((lp * 0.9 + tone) * amp * env, -1.0, 1.0)
		var s16: int = int(round(val * 32767.0))
		data[i * 2] = s16 & 255
		data[i * 2 + 1] = (s16 >> 8) & 255
	return _wrap_wav(data)


func _wrap_wav(pcm16: PackedByteArray) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm16
	return wav
