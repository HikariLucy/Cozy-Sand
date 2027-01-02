class_name SoundFX
extends RefCounted

## Cozy Sand — Tactile SFX, ASMR Granular Sand Audio & Procedural Destination Ambience (M6 Advances).
## Features:
## - 100% original PCM WAV synthesized in memory (zero external unlicensed audio files, 100% offline).
## - Smooth layered ASMR granular sand flow: 3 distinct soft filtered grain textures alternating across
##   2 cross-faded voices, dynamically scaling amplitude & cadence with real extraction flow rate so
##   multiple collecting vehicles NEVER clip or sound robotic, with soft entry/exit envelopes.
## - Hard-guarded AudioState lifecycle: mathematically guarantees ZERO infinite granular or ambient audio
##   after victory, defeat, pause, restart, exit, or scene transitions.
## - Procedural cozy destination ambient soundscapes (Beach surf, Forest twilight, Sakura breeze,
##   Candy café warmth, Snowy Alps calm wind/hearth) controllable via music_volume / Settings mute!
## - Tactile combo chime & last-grain victory shimmer + optional Android haptic feedback.

enum AudioState {
	MENU = 0,
	PLAYING = 1,
	PAUSED = 2,
	VICTORY = 3,
	DEFEAT = 4,
	TRANSITION = 5,
}

const SAMPLE_RATE: int = 22050
const AMBIENT_SAMPLE_RATE: int = 8000
const LOOP_GUARD_TAIL_SAMPLES: int = 128
const MAX_CACHED_AMBIENTS: int = 3

var _streams: Dictionary = {}
var _ambient_streams: Dictionary = {}
var _ambient_lru: Array[String] = []
var _players: Array[AudioStreamPlayer] = []
var _sand_players: Array[AudioStreamPlayer] = []
var _sand_voice_idx: int = 0
var _ambient_player: AudioStreamPlayer = null
var _active_ambient_biome: String = ""
var _next_player: int = 0

var sfx_volume: float = 0.85
var music_volume: float = 0.70
var vibration_enabled: bool = true
var audio_state: AudioState = AudioState.MENU

var _last_sand_ms: int = 0
var _last_sand_haptic_ms: int = 0
var _last_garage_roll_ms: int = 0
var _last_garage_bump_ms: int = 0
var _last_haptic_any_ms: int = 0
var _sand_flow_smooth: float = 0.0
var _ambient_duck: float = 0.0
var _sand_variant_idx: int = 0
var sand_play_count: int = 0
var sand_blocked_by_state_count: int = 0


func attach_to(parent: Node) -> void:
	if not _players.is_empty():
		return
	_build_streams()
	for _i: int in range(8):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		parent.add_child(p)
		_players.append(p)
	for _j: int in range(2):
		var sp: AudioStreamPlayer = AudioStreamPlayer.new()
		parent.add_child(sp)
		_sand_players.append(sp)
	_ambient_player = AudioStreamPlayer.new()
	parent.add_child(_ambient_player)


func apply_settings(save_mgr: SaveManager) -> void:
	if save_mgr == null:
		return
	sfx_volume = save_mgr.sfx_volume
	music_volume = save_mgr.music_volume
	vibration_enabled = save_mgr.vibration_enabled
	if sfx_volume <= 0.001:
		stop_all_sfx()
	_sync_ambient_playback()


func set_audio_state(new_state: AudioState) -> void:
	audio_state = new_state
	if new_state != AudioState.PLAYING:
		stop_sand_audio()
	if new_state == AudioState.TRANSITION:
		stop_all_sfx()
		stop_ambient()
	else:
		_sync_ambient_playback()


func set_destination_ambient(prop_style: String) -> void:
	## Selects, caches, and smoothly plays the cozy procedural soundscape for the active destination.
	var bk: String = PixelBiomeAtlas.normalize_biome_key(prop_style)
	_get_or_build_ambient(bk)
	if _active_ambient_biome != bk:
		_active_ambient_biome = bk
		if _ambient_player != null and is_instance_valid(_ambient_player):
			_ambient_player.stop()
	_sync_ambient_playback()


func get_ambient_cache_stats() -> Dictionary:
	return {
		"cached_ambients": _ambient_streams.size(),
		"max_cached_ambients": MAX_CACHED_AMBIENTS,
		"active_biome": _active_ambient_biome,
	}


func set_ambient_duck(target_duck: float) -> void:
	## Gently lowers destination ambience during heavy sand avalanches so ASMR sand stays crisp (M10.3).
	_ambient_duck = lerpf(_ambient_duck, clampf(target_duck, 0.0, 0.55), 0.25)
	if _ambient_player != null and is_instance_valid(_ambient_player) and _ambient_player.playing:
		var eff_lin: float = clampf(music_volume * 0.22 * (1.0 - _ambient_duck), 0.001, 1.0)
		_ambient_player.volume_db = linear_to_db(eff_lin)


func _sync_ambient_playback() -> void:
	if _ambient_player == null or not is_instance_valid(_ambient_player):
		return
	var should_play: bool = (
		audio_state == AudioState.PLAYING
		and music_volume > 0.01
		and _active_ambient_biome != ""
		and _ambient_player.is_inside_tree()
	)
	if not should_play:
		if _ambient_player.playing:
			_ambient_player.stop()
		return
	var amb: AudioStreamWAV = _get_or_build_ambient(_active_ambient_biome)
	if amb == null:
		return
	if _ambient_player.stream != amb:
		if _ambient_player.playing:
			_ambient_player.stop()
		_ambient_player.stream = amb
	# Gentle, cozy background level (-16 dB scaled by music_volume & avalanche ducking)
	var eff_lin: float = clampf(music_volume * 0.22 * (1.0 - _ambient_duck), 0.001, 1.0)
	_ambient_player.volume_db = linear_to_db(eff_lin)
	if not _ambient_player.playing and _ambient_player.is_inside_tree():
		_ambient_player.play()


func stop_ambient() -> void:
	if _ambient_player != null and is_instance_valid(_ambient_player):
		_ambient_player.stop()


func is_ambient_playing() -> bool:
	return _ambient_player != null and is_instance_valid(_ambient_player) and _ambient_player.playing


func stop_sand_audio() -> void:
	for sp: AudioStreamPlayer in _sand_players:
		if sp != null and is_instance_valid(sp):
			sp.stop()
	_last_sand_ms = 0
	_last_sand_haptic_ms = 0
	_sand_flow_smooth = 0.0
	_ambient_duck = 0.0


func stop_all_sfx() -> void:
	stop_sand_audio()
	for p: AudioStreamPlayer in _players:
		if p != null and is_instance_valid(p):
			p.stop()


func is_sand_audio_playing() -> bool:
	for sp: AudioStreamPlayer in _sand_players:
		if sp != null and is_instance_valid(sp) and sp.playing:
			return true
	return false


func play(sfx_name: String, pitch_jitter: float = 0.04, base_pitch: float = 1.0) -> void:
	if _players.is_empty() or sfx_volume <= 0.001:
		return
	if not _streams.has(sfx_name):
		return
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	if p == null or not is_instance_valid(p) or not p.is_inside_tree():
		return
	var next_stream: AudioStream = _streams[sfx_name]
	if p.stream != next_stream:
		if p.playing:
			p.stop()
		p.stream = next_stream
	p.volume_db = linear_to_db(clampf(sfx_volume, 0.001, 1.0))
	p.pitch_scale = clampf(base_pitch + randf_range(-pitch_jitter, pitch_jitter), 0.60, 1.85)
	p.play()


func play_vehicle_launch(vehicle_type: int) -> void:
	## Distinct cozy tactile launch voice by vehicle class (nimble Car -> warm Minibus -> deep Bus).
	var pitch_base: float = 1.12
	match vehicle_type:
		VehicleSpec.VehicleType.MINIBUS:
			pitch_base = 0.98
		VehicleSpec.VehicleType.LONG_BUS:
			pitch_base = 0.84
		_:
			pitch_base = 1.12
	play("tap_ok", 0.03, pitch_base)
	play("dash_whoosh", 0.05, pitch_base * 0.96)


func play_combo_chime(combo_step: int) -> void:
	## 5-tier ascending cozy bell/sparkle chime for vehicle completion chains (M10.3).
	if _players.is_empty() or sfx_volume <= 0.001:
		return
	var tier: int = clampi(combo_step, 1, GameFeelConfig.COMBO_MAX_TIER)
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	if p == null or not is_instance_valid(p) or not p.is_inside_tree():
		return
	var stream_key: String = "last_grain_sparkle" if tier >= 4 else "combo_chime"
	var next_stream: AudioStream = _streams.get(stream_key, _streams["arrived"])
	if p.stream != next_stream:
		if p.playing:
			p.stop()
		p.stream = next_stream
	var vol_mult: float = clampf(0.68 + float(tier - 1) * 0.06, 0.65, 0.92)
	p.volume_db = linear_to_db(clampf(sfx_volume * vol_mult, 0.001, 1.0))
	p.pitch_scale = clampf(1.0 + float(tier - 1) * 0.085, 1.0, 1.44)
	p.play()


func play_sand_shimmer(intensity: float = 1.0, active_collectors: int = 1) -> void:
	## Smooth ASMR Granular Stream (Fase F.1 + M10.3 adaptive ducking):
	## - Hard-guarded by explicit AudioState.PLAYING (zero infinite post-victory audio!).
	## - Smoothly adapts gain & cadence to real flow rate without clipping when multiple vehicles pour.
	## - Ducks ambience softly during large avalanches so grain rustle remains crystal clear.
	if audio_state != AudioState.PLAYING:
		sand_blocked_by_state_count += 1
		stop_sand_audio()
		return
	if _sand_players.is_empty() or sfx_volume <= 0.001:
		return
	var now: int = Time.get_ticks_msec()
	var norm_flow: float = clampf(intensity * 0.35 + float(maxi(1, active_collectors) - 1) * 0.14, 0.25, 1.0)
	_sand_flow_smooth = lerpf(_sand_flow_smooth, norm_flow, 0.35)
	set_ambient_duck(clampf((_sand_flow_smooth - 0.35) * 0.65, 0.0, 0.45))

	# Overlap cleanly (~85ms to 58ms cadence against 110ms smooth Hann-windowed grain bursts -> silky continuous flow!)
	var cadence_ms: int = int(lerpf(86.0, 58.0, _sand_flow_smooth))
	if now - _last_sand_ms < cadence_ms:
		return
	_last_sand_ms = now

	var sp: AudioStreamPlayer = _sand_players[_sand_voice_idx]
	_sand_voice_idx = (_sand_voice_idx + 1) % _sand_players.size()
	if sp == null or not is_instance_valid(sp):
		return

	var variants: Array[String] = ["sand_grain_soft", "sand_grain_mid", "sand_grain_lush"]
	var v_key: String = variants[_sand_variant_idx % variants.size()]
	_sand_variant_idx += 1

	# Soft-knee logarithmic compression prevents saturation even when all 5 bays collect simultaneously!
	var collector_headroom: float = 1.0 / (1.0 + 0.08 * float(maxi(0, active_collectors - 1)))
	var compressed_gain: float = clampf(sfx_volume * (0.54 + 0.34 * sqrt(_sand_flow_smooth)) * collector_headroom, 0.001, 0.88)
	var next_sand_stream: AudioStream = _streams.get(v_key, _streams["sand_grain"])
	if sp.stream != next_sand_stream:
		if sp.playing:
			sp.stop()
		sp.stream = next_sand_stream
	sp.volume_db = linear_to_db(compressed_gain)
	sp.pitch_scale = lerpf(0.92, 1.12, _sand_flow_smooth) + randf_range(-0.07, 0.07)
	if sp.is_inside_tree():
		sp.play()
	sand_play_count += 1


func vibrate_sand_flow() -> void:
	if not vibration_enabled or audio_state != AudioState.PLAYING:
		return
	var now: int = Time.get_ticks_msec()
	if now - _last_sand_haptic_ms < GameFeelConfig.SAND_HAPTIC_INTERVAL_MS:
		return
	_last_sand_haptic_ms = now
	vibrate(GameFeelConfig.SAND_HAPTIC_DURATION_MS)


func vibrate_select() -> void:
	vibrate(GameFeelConfig.HAPTIC_SELECT_MS)


func vibrate_blocked() -> void:
	vibrate(GameFeelConfig.HAPTIC_BLOCKED_MS)


func vibrate_vehicle_full(combo_tier: int = 1) -> void:
	if combo_tier >= 3:
		vibrate(GameFeelConfig.HAPTIC_CHAIN_PULSE_MS)
		if not _players.is_empty() and _players[0] != null and _players[0].is_inside_tree():
			var tree: SceneTree = _players[0].get_tree()
			if tree != null:
				tree.create_timer(0.065).timeout.connect(func() -> void:
					vibrate(GameFeelConfig.HAPTIC_CHAIN_PULSE_MS)
				)
	else:
		vibrate(GameFeelConfig.HAPTIC_VEHICLE_FULL_MS)


func vibrate(ms: int = 28) -> void:
	if not vibration_enabled:
		return
	var now: int = Time.get_ticks_msec()
	if now - _last_haptic_any_ms < 45:
		return
	_last_haptic_any_ms = now
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		Input.vibrate_handheld(ms)


func _build_streams() -> void:
	_streams["tap_ok"] = _synth_tone_chord([523.25, 659.25], 0.10, 0.42, true)
	_streams["dash_whoosh"] = _synth_dash_whoosh(0.16, 0.22)
	_streams["tap_blocked"] = _synth_tone_chord([185.0, 148.0], 0.14, 0.48, false)
	_streams["arrived"] = _synth_tone_chord([440.0, 554.37], 0.10, 0.30, true)
	_streams["combo_chime"] = _synth_tone_chord([659.25, 987.77], 0.14, 0.34, true)
	_streams["last_grain_sparkle"] = _synth_arpeggio([783.99, 1046.5, 1318.5, 1567.98], 0.062, 0.38)
	_streams["vehicle_full"] = _synth_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.068, 0.45)
	_streams["victory"] = _synth_arpeggio([523.25, 659.25, 783.99, 987.77, 1046.5, 1318.5], 0.095, 0.52)
	_streams["postcard_reveal"] = _synth_arpeggio([587.33, 739.99, 880.0, 1174.66, 1479.98], 0.11, 0.48)
	_streams["defeat"] = _synth_arpeggio([392.0, 349.23, 311.13, 261.63], 0.13, 0.44)
	# Smooth ASMR Hann-windowed granular sand textures (115 ms, soft band-shaped rustle!)
	_streams["sand_grain"] = _synth_sand_shimmer(0.115, 0.13, 918273, 0.55)
	_streams["sand_grain_soft"] = _synth_sand_shimmer(0.120, 0.12, 314159, 0.48)
	_streams["sand_grain_mid"] = _synth_sand_shimmer(0.115, 0.135, 628318, 0.58)
	_streams["sand_grain_lush"] = _synth_sand_shimmer(0.125, 0.145, 942477, 0.66)
	# M9 Garage Challenge original tactile SFX (Phase C.3 — zero external dependencies)
	_streams["garage_select"] = _synth_tone_chord([466.16, 698.46], 0.065, 0.30, true)
	_streams["garage_roll"] = _synth_sand_shimmer(0.075, 0.11, 551199, 0.34)
	_streams["garage_snap"] = _synth_tone_chord([392.0, 587.33], 0.072, 0.34, true)
	_streams["garage_bump"] = _synth_tone_chord([145.0, 112.0], 0.085, 0.38, false)
	_streams["garage_path_clear"] = _synth_arpeggio([587.33, 739.99, 880.0, 1174.66], 0.065, 0.40)
	_streams["garage_exit"] = _synth_arpeggio([523.25, 659.25, 783.99, 1046.5, 1318.5, 1567.98], 0.085, 0.48)
	_streams["garage_medal"] = _synth_arpeggio([659.25, 880.0, 1174.66, 1318.5], 0.09, 0.46)


func play_garage_roll() -> void:
	## Soft wheel-roll feedback throttled to prevent saturation during rapid finger dragging.
	if audio_state != AudioState.PLAYING or sfx_volume <= 0.001:
		return
	var now: int = Time.get_ticks_msec()
	if now - _last_garage_roll_ms < 85:
		return
	_last_garage_roll_ms = now
	play("garage_roll", 0.08)


func play_garage_bump() -> void:
	## Soft muffled bumper contact throttled so holding against an obstacle never spams audio.
	if audio_state != AudioState.PLAYING or sfx_volume <= 0.001:
		return
	var now: int = Time.get_ticks_msec()
	if now - _last_garage_bump_ms < 140:
		return
	_last_garage_bump_ms = now
	play("garage_bump", 0.05)
	vibrate(14)


func _get_or_build_ambient(biome_key: String) -> AudioStreamWAV:
	if _ambient_streams.has(biome_key):
		_ambient_lru.erase(biome_key)
		_ambient_lru.append(biome_key)
		return _ambient_streams[biome_key] as AudioStreamWAV
	var dur: float = 1.65
	var loop_len: int = int(float(AMBIENT_SAMPLE_RATE) * dur)
	# Allocate extra zero-padded trailing guard samples AFTER loop_end so Godot 4's C++ WAV resampler
	# can NEVER read past the PCM buffer on Android Scudo/AAudio/OpenSLES (fixes v0.7.0-m5 loop_end==n crash!).
	var total_samples: int = loop_len + LOOP_GUARD_TAIL_SAMPLES + 64
	var data: PackedByteArray = PackedByteArray()
	data.resize(total_samples * 2)
	data.fill(0)
	var rng: int = (135791 + (biome_key.hash() & 0x7FFFFFFF)) & 0x7FFFFFFF
	var lp1: float = 0.0
	var lp2: float = 0.0
	var inv_loop: float = 1.0 / float(maxi(1, loop_len))
	var inv_sr: float = 1.0 / float(AMBIENT_SAMPLE_RATE)
	for i: int in range(loop_len):
		var u: float = float(i) * inv_loop
		var t: float = float(i) * inv_sr
		rng = (rng * 1664525 + 1013904223) & 0x7FFFFFFF
		var white: float = (float(rng & 65535) / 32768.0) - 1.0
		var val: float = 0.0
		match biome_key:
			"beach":
				# Slow rhythmic ocean wave swell + soft sea breeze
				var sw0: float = 0.5 + 0.5 * sin(TAU * u)
				var swell: float = 0.42 + 0.58 * (sw0 * sw0)
				lp1 += (white - lp1) * (0.07 + 0.14 * swell)
				val = lp1 * 0.42 * swell
			"forest":
				# Soft nocturnal canopy breeze + delicate warm harmonic glow
				lp1 += (white - lp1) * 0.065
				var sh0: float = 0.5 + 0.5 * sin(TAU * u * 2.0)
				var sh2: float = sh0 * sh0
				var shimmer: float = sin(TAU * 528.0 * t) * 0.025 * (sh2 * sh2)
				val = lp1 * 0.28 + shimmer
			"sakura":
				# Gentle spring breeze + subtle pentatonic garden wind-chime overtone
				lp1 += (white - lp1) * 0.09
				var ch0: float = 0.5 + 0.5 * sin(TAU * u)
				var ch2: float = ch0 * ch0
				var chime_env: float = ch2 * ch2 * ch2
				var chime: float = (sin(TAU * 587.33 * t) + 0.4 * sin(TAU * 880.0 * t)) * 0.035 * chime_env
				val = lp1 * 0.26 + chime
			"candy":
				# Cozy warm bakery room hum + delicate sweet music-box air
				lp1 += (white - lp1) * 0.055
				var hum: float = (sin(TAU * 261.63 * t) + 0.35 * sin(TAU * 392.0 * t)) * 0.028 * (0.6 + 0.4 * sin(TAU * u))
				val = lp1 * 0.20 + hum
			"alps":
				# Calm mountain breeze + subtle warm wooden hearth crackle
				var gust: float = 0.55 + 0.45 * sin(TAU * u)
				lp1 += (white - lp1) * 0.08
				lp2 += (white - lp2) * 0.45
				var crackle: float = (lp2 * 0.30) if ((rng & 1023) < 4) else 0.0
				val = lp1 * 0.30 * gust + crackle
			"sunflower":
				# Warm summer meadow breeze rustling tall grass + sunny harmonic warmth
				var breeze: float = 0.50 + 0.50 * sin(TAU * u)
				lp1 += (white - lp1) * (0.06 + 0.06 * breeze)
				var bz0: float = 0.5 + 0.5 * sin(TAU * u * 2.0)
				var buzz: float = sin(TAU * 329.63 * t) * 0.022 * (bz0 * bz0 * bz0)
				val = lp1 * 0.30 * breeze + buzz
			"oasis":
				# Silky warm desert wind over dunes + gentle bubbling oasis spring water
				lp1 += (white - lp1) * 0.05
				lp2 += (white - lp2) * 0.22
				var spring_lfo: float = 0.45 + 0.55 * sin(TAU * u * 3.0)
				var co0: float = 0.5 + 0.5 * sin(TAU * u)
				var co2: float = co0 * co0
				var chime_o: float = sin(TAU * 440.0 * t) * 0.020 * (co2 * co2)
				val = lp1 * 0.24 + lp2 * 0.12 * spring_lfo + chime_o
			"lanterns":
				# Gentle cozy evening rain patter + warm twilight pentatonic glow
				lp1 += (white - lp1) * 0.14
				var pad_l: float = (sin(TAU * 293.66 * t) + 0.45 * sin(TAU * 440.0 * t)) * 0.028 * (0.55 + 0.45 * sin(TAU * u))
				val = lp1 * 0.26 + pad_l
			"clouds":
				# Airy high-altitude breeze + dreamy ethereal harp overtones
				var drift: float = 0.52 + 0.48 * sin(TAU * u)
				lp1 += (white - lp1) * 0.075
				var hp0: float = 0.5 + 0.5 * sin(TAU * u * 2.0)
				var hp2: float = hp0 * hp0
				var harp: float = (sin(TAU * 523.25 * t) + 0.4 * sin(TAU * 783.99 * t)) * 0.030 * (hp2 * hp2)
				val = lp1 * 0.25 * drift + harp
			"home":
				# Warm golden afternoon home garden breeze + comforting hearth & cozy chord
				lp1 += (white - lp1) * 0.055
				var home_ch: float = (sin(TAU * 261.63 * t) + 0.5 * sin(TAU * 329.63 * t) + 0.35 * sin(TAU * 392.0 * t)) * 0.024 * (0.65 + 0.35 * sin(TAU * u))
				val = lp1 * 0.20 + home_ch
			_:
				lp1 += (white - lp1) * 0.08
				val = lp1 * 0.28
		# Seamless loop cross-fade edges so loop restart has zero click!
		var loop_env: float = 1.0
		if u < 0.04:
			loop_env = u / 0.04
		elif u > 0.96:
			loop_env = (1.0 - u) / 0.04
		var s16: int = int(round(clampf(val * loop_env, -1.0, 1.0) * 32767.0))
		data[i * 2] = s16 & 255
		data[i * 2 + 1] = (s16 >> 8) & 255
	var wav: AudioStreamWAV = _wrap_wav(data, AMBIENT_SAMPLE_RATE)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = loop_len - 1
	_ambient_streams[biome_key] = wav
	_ambient_lru.erase(biome_key)
	_ambient_lru.append(biome_key)
	# Keep memory bounded across all 10 destinations (evict oldest unused ambient stream!)
	while _ambient_lru.size() > MAX_CACHED_AMBIENTS:
		var evict_b: String = _ambient_lru[0]
		if evict_b == _active_ambient_biome and _ambient_lru.size() > 1:
			evict_b = _ambient_lru[1]
			_ambient_lru.remove_at(1)
		else:
			_ambient_lru.remove_at(0)
		_ambient_streams.erase(evict_b)
	return wav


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


func _synth_sand_shimmer(dur: float, amp: float, seed_val: int = 918273, warmth: float = 0.55) -> AudioStreamWAV:
	## Band-shaped silky ASMR quartz-sand rustle with smooth raised-cosine (Hann) window (zero clicks!).
	var n: int = int(float(SAMPLE_RATE) * dur)
	var data: PackedByteArray = PackedByteArray()
	data.resize(n * 2)
	var rng: int = seed_val
	var prev_hp: float = 0.0
	var lp: float = 0.0
	for i: int in range(n):
		rng = (rng * 1664525 + 1013904223) & 0x7FFFFFFF
		var white: float = (float(rng & 65535) / 32768.0) - 1.0
		# High-pass to remove muddy rumble + soft low-pass to remove harsh digital hiss -> cozy dry sand!
		var hp: float = white - prev_hp * 0.72
		prev_hp = white
		lp += (hp - lp) * clampf(warmth, 0.25, 0.78)
		var u: float = float(i) / float(maxi(1, n - 1))
		var hann: float = 0.5 * (1.0 - cos(TAU * u))
		var val: float = clampf(lp * amp * hann, -1.0, 1.0)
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


func _wrap_wav(pcm16: PackedByteArray, rate: int = SAMPLE_RATE) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = pcm16
	return wav
