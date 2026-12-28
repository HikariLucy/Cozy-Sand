extends Control

## Real Active-Gameplay Benchmark for Cozy Sand M3 vs M2 (Section 14).
## Measures Level 1 (10 vehicles), Level 5 (30 vehicles), and Level 10 (26 vehicles) under REAL ACTIVE GAMEPLAY
## including the new M3 continuous OBB traffic engine (`last_traffic_time_ms`), cached materials,
## contact shadows, tropical props, falling sand, and full UI.

const LEVELS_TO_BENCH: Array[int] = [1, 5, 10]
const WARMUP_FRAMES: int = 20
const MEASURE_FRAMES: int = 240

var _game: GameLevel = null
var _bench_idx: int = 0
var _phase_frames: int = 0
var _sol_step: int = 0
var _solution: Array = []

var _frame_ms: Array[float] = []
var _sim_ms: Array[float] = []
var _traffic_ms: Array[float] = []
var _sync_ms: Array[float] = []
var _peak_mem_mb: float = 0.0
var _last_usec: int = 0


func _ready() -> void:
	var packed: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	_game = packed.instantiate() as GameLevel
	add_child(_game)

	print("=== Cozy Sand — M3 Active-Gameplay Benchmark (Desktop Windows / OpenGL Compatibility) ===")
	print("Engine: Godot %s | GPU: %s" % [str(Engine.get_version_info().get("string", "")), RenderingServer.get_video_adapter_name()])
	_start_level_bench(0)


func _start_level_bench(idx: int) -> void:
	_bench_idx = idx
	if _bench_idx >= LEVELS_TO_BENCH.size():
		print("=== M3 Active-Gameplay Benchmark Complete ===")
		get_tree().quit(0)
		return

	var lvl: int = LEVELS_TO_BENCH[_bench_idx]
	_game.load_level(lvl)
	_solution = LevelCatalog.build_level(lvl)["solution_sequence"]
	_sol_step = 0
	_phase_frames = 0
	_frame_ms.clear()
	_sim_ms.clear()
	_traffic_ms.clear()
	_sync_ms.clear()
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
		if _sol_step < _solution.size() and s.get_reserved_slot_count() < 5:
			if bool(s.tap_vehicle(str(_solution[_sol_step]))["ok"]):
				_sol_step += 1

	_phase_frames += 1
	if _phase_frames > WARMUP_FRAMES:
		_frame_ms.append(dt_ms)
		_sim_ms.append(_game.get_last_sim_ms())
		_traffic_ms.append(s.last_traffic_time_ms if s != null else 0.0)
		_sync_ms.append(_game.get_last_render_sync_ms())
		var mem_mb: float = float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
		if mem_mb > _peak_mem_mb:
			_peak_mem_mb = mem_mb

	if _phase_frames >= WARMUP_FRAMES + MEASURE_FRAMES or (s != null and s.state != PuzzleSession.SessionState.PLAYING):
		_report_level()
		_start_level_bench(_bench_idx + 1)


func _report_level() -> void:
	if _frame_ms.is_empty():
		return
	var lvl: int = LEVELS_TO_BENCH[_bench_idx]
	var s: PuzzleSession = _game.get_session()
	var sorted: Array[float] = _frame_ms.duplicate()
	sorted.sort()
	var avg_f: float = _avg(_frame_ms)
	var p95_f: float = sorted[mini(sorted.size() - 1, int(float(sorted.size()) * 0.95))]
	print("M3 LEVEL %d (%s, %d veh) | avg_frame=%.2f ms | p95=%.2f ms | real_FPS=%.1f | avg_sim+traffic=%.2f ms | avg_traffic=%.3f ms | avg_gpu_sync=%.2f ms | peak_mem=%.1f MB" % [
		lvl, s.level_name, s.vehicles.size(), avg_f, p95_f, 1000.0 / maxf(0.1, avg_f),
		_avg(_sim_ms), _avg(_traffic_ms), _avg(_sync_ms), _peak_mem_mb
	])


func _avg(arr: Array[float]) -> float:
	var sum: float = 0.0
	for x: float in arr:
		sum += x
	return sum / float(maxi(1, arr.size()))
