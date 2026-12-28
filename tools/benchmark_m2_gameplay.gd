extends Control

## Real Active-Gameplay Benchmark for Cozy Sand M2 (Section 19).
## Runs the LIVE GameLevel scene (2D GPU sand + 3D SubViewport with shadows + animations + full UI + active extraction)
## across Level 1 (10 vehicles), Level 3 (18 vehicles), and Level 5 (30 vehicles), executing real solution moves
## so sand is actively falling and multiple 3D vehicles are driving & collecting simultaneously.
## NEVER reports idle 60 FPS!

const LEVELS_TO_BENCH: Array[int] = [1, 3, 5]
const WARMUP_FRAMES: int = 20
const MEASURE_FRAMES: int = 240

var _game: GameLevel = null
var _bench_idx: int = 0
var _phase_frames: int = 0
var _sol_step: int = 0
var _solution: Array = []

var _frame_ms: Array[float] = []
var _sim_ms: Array[float] = []
var _sync_ms: Array[float] = []
var _active_grains_samples: Array[int] = []
var _peak_mem_mb: float = 0.0
var _last_usec: int = 0


func _ready() -> void:
	var packed: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	_game = packed.instantiate() as GameLevel
	add_child(_game)

	print("=== Cozy Sand — M2 Active-Gameplay Benchmark (Desktop Windows / OpenGL Compatibility) ===")
	print("Engine: Godot %s | GPU: %s" % [str(Engine.get_version_info().get("string", "")), RenderingServer.get_video_adapter_name()])
	print("Note: Measured under REAL ACTIVE GAMEPLAY (falling sand + 3D vehicles driving + shadows + UI + streams).")
	_start_level_bench(0)


func _start_level_bench(idx: int) -> void:
	_bench_idx = idx
	if _bench_idx >= LEVELS_TO_BENCH.size():
		print("=== M2 Active-Gameplay Benchmark Complete ===")
		get_tree().quit(0)
		return

	var lvl: int = LEVELS_TO_BENCH[_bench_idx]
	_game.load_level(lvl)
	var data: Dictionary = LevelCatalog.build_level(lvl)
	_solution = data["solution_sequence"]
	_sol_step = 0
	_phase_frames = 0
	_frame_ms.clear()
	_sim_ms.clear()
	_sync_ms.clear()
	_active_grains_samples.clear()
	_peak_mem_mb = 0.0
	_last_usec = Time.get_ticks_usec()


func _process(_delta: float) -> void:
	if _game == null or _bench_idx >= LEVELS_TO_BENCH.size():
		return

	var now_u: int = Time.get_ticks_usec()
	var dt_ms: float = float(now_u - _last_usec) / 1000.0
	_last_usec = now_u

	var s: PuzzleSession = _game.get_session()
	if s != null and s.state == PuzzleSession.SessionState.PLAYING:
		# Continuously feed real solution moves so 3D vehicles drive & sand actively extracts throughout measurement!
		if _sol_step < _solution.size() and s.get_reserved_slot_count() < 5:
			var r: Dictionary = s.tap_vehicle(str(_solution[_sol_step]))
			if bool(r["ok"]):
				_sol_step += 1

	_phase_frames += 1
	if _phase_frames > WARMUP_FRAMES:
		_frame_ms.append(dt_ms)
		_sim_ms.append(_game.get_last_sim_ms())
		_sync_ms.append(_game.get_last_render_sync_ms())
		if s != null and s.sim != null:
			_active_grains_samples.append(s.sim.active_particles)
		var mem_mb: float = float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
		if mem_mb > _peak_mem_mb:
			_peak_mem_mb = mem_mb

	if _phase_frames >= WARMUP_FRAMES + MEASURE_FRAMES or (s != null and s.state != PuzzleSession.SessionState.PLAYING):
		_report_current_level()
		_start_level_bench(_bench_idx + 1)


func _report_current_level() -> void:
	if _frame_ms.is_empty():
		return
	var lvl: int = LEVELS_TO_BENCH[_bench_idx]
	var s: PuzzleSession = _game.get_session()

	var f_sorted: Array[float] = _frame_ms.duplicate()
	f_sorted.sort()
	var f_avg: float = _avg_f(_frame_ms)
	var f_p95: float = f_sorted[mini(f_sorted.size() - 1, int(float(f_sorted.size()) * 0.95))]
	var f_max: float = f_sorted[f_sorted.size() - 1]
	var real_fps: float = 1000.0 / maxf(0.1, f_avg)

	var sim_avg: float = _avg_f(_sim_ms)
	var sync_avg: float = _avg_f(_sync_ms)
	var active_avg: float = 0.0
	for a: int in _active_grains_samples:
		active_avg += float(a)
	active_avg /= float(maxi(1, _active_grains_samples.size()))

	print("LEVEL %d (%s, %d vehicles) | frames=%d | avg_frame=%.2f ms | p95=%.2f ms | max=%.2f ms | real_FPS=%.1f | avg_sim=%.2f ms | avg_gpu_sync=%.2f ms | avg_active_grains=%.0f | collected=%d/%d | peak_mem=%.1f MB" % [
		lvl,
		s.level_name,
		s.vehicles.size(),
		_frame_ms.size(),
		f_avg,
		f_p95,
		f_max,
		real_fps,
		sim_avg,
		sync_avg,
		active_avg,
		s.sim.total_collected_particles,
		s.initial_total_particles,
		_peak_mem_mb,
	])


func _avg_f(arr: Array[float]) -> float:
	var sum: float = 0.0
	for x: float in arr:
		sum += x
	return sum / float(maxi(1, arr.size()))
