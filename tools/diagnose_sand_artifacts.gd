extends SceneTree

## Scientific Root-Cause Diagnostic for Phase A (Bug #1):
## Reproduces horizontal striping & vertical column artifacts on Levels 13 (Búho) & 20 (Luna entre Árboles)
## across Standard (1x), High (2x2), and Ultra (3x3) with simultaneous multi-vehicle extraction,
## and tests 4 hypotheses quantitatively + saves before-fix PNG dumps of the exact sim grid!

const OUT_DIR: String = "res://docs/reports/evidence/m5_phase_a_diag"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	print("=== PHASE A DIAGNOSTIC: Sand Avalanche Artifact Reproducer ===")

	for lvl_num: int in [13, 20]:
		for prof: String in [GameFeelConfig.DENSITY_STANDARD, GameFeelConfig.DENSITY_HIGH, GameFeelConfig.DENSITY_ULTRA]:
			_run_case(lvl_num, prof, true, true, "BASELINE_chunked_micro")
			if lvl_num == 13 and prof == GameFeelConfig.DENSITY_HIGH:
				_run_case(lvl_num, prof, false, true, "FULLSCAN_micro")
				_run_case(lvl_num, prof, true, false, "CHUNKED_nomicro")
				_run_case(lvl_num, prof, false, false, "FULLSCAN_nomicro")

	quit(0)


func _run_case(lvl_num: int, prof: String, use_chunks: bool, use_micro: bool, tag: String) -> void:
	var lvl_data: Dictionary = LevelCatalog.build_level(lvl_num)
	var sess: PuzzleSession = PuzzleSession.new()
	sess.setup_level(lvl_data, prof)
	sess.sim.use_dirty_chunks = use_chunks
	sess.sim.enable_micro_avalanches = use_micro

	var sol: Array = lvl_data.get("solution_sequence", [])
	# Dispatch first 5 vehicles rapidly so multiple vehicles extract simultaneously!
	var dispatched: int = 0
	var max_horiz_stripes: int = 0
	var max_vert_seams: int = 0
	var peak_tick: int = 0
	var peak_cells: PackedByteArray = PackedByteArray()
	var peak_shades: PackedByteArray = PackedByteArray()

	var target_snap_tick: int = 100 if lvl_num == 13 else 90
	for t: int in range(360):
		if dispatched < mini(5, sol.size()) and (t % 8 == 0):
			var res: Dictionary = sess.tap_vehicle(str(sol[dispatched]))
			if bool(res.get("ok", false)):
				dispatched += 1
		sess.step_fixed(1.0 / 60.0)
		if t == target_snap_tick and peak_cells.is_empty():
			peak_cells = sess.sim.cells.duplicate()
			peak_shades = sess.sim.shades.duplicate()
		if t >= 35 and (t % 10 == 0) and sess.sim.total_particles > 100:
			var m: Dictionary = _measure_grid_artifacts(sess.sim)
			var hs: int = int(m["horiz_stripes"])
			var vs: int = int(m["vert_seams"])
			if hs + vs > max_horiz_stripes + max_vert_seams:
				max_horiz_stripes = hs
				max_vert_seams = vs
				peak_tick = t
				peak_cells = sess.sim.cells.duplicate()
				peak_shades = sess.sim.shades.duplicate()

	print("  L%02d | %-8s | %-22s | grid=%dx%d | peak_t=%3d | horiz_stripes=%4d | vert_seams=%4d | active_rem=%d" % [
		lvl_num, prof, tag, sess.sim.width, sess.sim.height, peak_tick,
		max_horiz_stripes, max_vert_seams, sess.sim.total_particles,
	])

	if not peak_cells.is_empty():
		var snap: SandSimulation = SandSimulation.new(sess.sim.width, sess.sim.height, 1)
		snap.cells = peak_cells
		snap.shades = peak_shades
		var r: SandRenderer = SandRenderer.new(SandRenderer.RenderMode.CPU_RGBA8)
		r.show_outlet_gate = false
		r.sync_from_simulation(snap, true)
		var fname: String = "%s/diag_L%02d_%s_%s.png" % [OUT_DIR, lvl_num, prof, tag]
		r.image.save_png(ProjectSettings.globalize_path(fname))


func _measure_grid_artifacts(sim: SandSimulation) -> Dictionary:
	## Quantifies unnatural 1-row horizontal zebra striping (empty row sandwiched between filled rows
	## across >=4 contiguous columns) and 1-col vertical seam fissures at chunk/interior boundaries.
	var w: int = sim.width
	var h: int = sim.height
	var c: PackedByteArray = sim.cells
	var horiz_stripes: int = 0
	var vert_seams: int = 0

	for y: int in range(2, h - 3):
		var run: int = 0
		for x: int in range(2, w - 2):
			var cur: int = c[y * w + x]
			var above: int = c[(y - 1) * w + x]
			var below: int = c[(y + 1) * w + x]
			var is_sandwich: bool = (cur == 0 and above > 0 and above < 255 and below > 0 and below < 255)
			if is_sandwich:
				run += 1
			else:
				if run >= 4:
					horiz_stripes += run
				run = 0
		if run >= 4:
			horiz_stripes += run

	for x: int in range(2, w - 2):
		var vrun: int = 0
		for y: int in range(2, h - 3):
			var cur: int = c[y * w + x]
			var left: int = c[y * w + x - 1]
			var right: int = c[y * w + x + 1]
			var is_vgap: bool = (cur == 0 and left > 0 and left < 255 and right > 0 and right < 255)
			if is_vgap:
				vrun += 1
			else:
				if vrun >= 5:
					vert_seams += vrun
				vrun = 0
		if vrun >= 5:
			vert_seams += vrun

	return {"horiz_stripes": horiz_stripes, "vert_seams": vert_seams}
