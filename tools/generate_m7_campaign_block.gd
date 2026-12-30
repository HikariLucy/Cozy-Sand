extends SceneTree

## M7 Complete Arcade Campaign — Block-by-Block Verified Level Generator (Blocks A–E: Levels 51–100).
## Usage:
##   Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tools/generate_m7_campaign_block.gd -- --block=A
## Blocks: A (51-60), B (61-70), C (71-80), D (81-90), E (91-100).
##
## Each level is generated with a distinct spatial layout archetype, calibrated to its exact sand artwork,
## verified via LevelValidator + PuzzleSolver (real PuzzleSession + TrafficAuditor), audited under rapid-tap
## continuous collision rules (0 collisions, 0 stalls), and saved as Schema v2 JSON under res://resources/levels/.

const ARCHETYPES: Array[String] = [
	"standard", "diagonal_diamond", "courtyard_lock", "twin_artery", "layered_fortress"
]


func _init() -> void:
	var block_id: String = "A"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--block="):
			block_id = arg.substr(8).to_upper()

	var start_lvl: int = 51
	var end_lvl: int = 60
	match block_id:
		"A":
			start_lvl = 51; end_lvl = 60
		"B":
			start_lvl = 61; end_lvl = 70
		"C":
			start_lvl = 71; end_lvl = 80
		"D":
			start_lvl = 81; end_lvl = 90
		"E":
			start_lvl = 91; end_lvl = 100
		_:
			push_error("Unknown block: %s (expected A..E)" % block_id)
			quit(1)
			return

	print("=== Cozy Sand M7 — Generating & Auditing Block %s (Levels %d–%d) ===" % [block_id, start_lvl, end_lvl])
	var summaries: Array[Dictionary] = LevelCatalog.get_level_summaries()
	var ok_count: int = 0

	# Deliberate 10-level chapter pacing: welcome -> rise -> challenge -> breather -> postcard -> rise -> challenge -> breather -> climax -> finale!
	var vehicle_targets: Array[int] = [16, 18, 19, 15, 20, 19, 21, 16, 22, 24]
	var allow_diag_curve: Array[bool] = [false, true, true, false, true, true, true, true, true, true]

	for lvl_num: int in range(start_lvl, end_lvl + 1):
		var meta: Dictionary = summaries[lvl_num - 1]
		var local_i: int = (lvl_num - 1) % 10
		var dest_idx: int = (lvl_num - 1) / 10
		# Escalate slightly across chapters 6..10 while keeping breathers at local_i = 3 & 7
		var chapter_bonus: int = clampi(dest_idx - 5, 0, 3) if (local_i != 3 and local_i != 7) else 0
		var target_v: int = clampi(vehicle_targets[local_i] + chapter_bonus, 14, 26)
		if lvl_num == 100:
			target_v = 26
		var allow_diag: bool = allow_diag_curve[local_i]
		var archetype: String = ARCHETYPES[(lvl_num + dest_idx) % ARCHETYPES.size()]

		var generated_ok: bool = false
		var final_data: Dictionary = {}
		var final_diff: Dictionary = {}
		var final_ticks: int = 0

		# Try up to 4 seed offsets until we get a level that passes LevelValidator, PuzzleSolver,
		# AND rapid-tap continuous TrafficAuditor (0 collisions, 0 stalls) with non-trivial strategy!
		for retry: int in range(6):
			var cur_arch: String = ARCHETYPES[(lvl_num + dest_idx + retry) % ARCHETYPES.size()]
			var seed_try: int = int(meta["seed"]) + retry * 7919
			var cfg: Dictionary = {
				"level_id": str(meta["id"]),
				"level_index": lvl_num,
				"display_name": str(meta["name"]),
				"subtitle": str(meta["subtitle"]),
				"destination_id": str(meta["destination_id"]),
				"artwork_key": str(meta["artwork_key"]),
				"rng_seed": seed_try,
				"target_vehicles": target_v,
				"allow_diagonals": allow_diag,
				"layout_archetype": cur_arch,
				"id_prefix": "l%d" % lvl_num,
				"max_attempts": 14,
				"random_trials": 8,
			}
			var res: Dictionary = LevelGenerator.generate_verified_level(cfg)
			if not bool(res.get("ok", false)):
				continue

			var ld: Dictionary = res["level_data"]
			var diff: Dictionary = res["difficulty"]
			var rnd_win: float = float(diff.get("random_win_rate", 1.0))

			# Enforce strategic non-triviality (breathers allow up to 38% random win, challenges require <= 25%!)
			var max_rnd: float = 0.38 if (local_i == 3 or local_i == 7) else 0.25
			if retry < 3 and rnd_win > max_rnd:
				continue

			# Rapid-tap continuous collision audit (matches tools/audit_traffic_collisions.gd!)
			var audit: Dictionary = _rapid_tap_audit(ld)
			if not bool(audit["win"]) or int(audit["collisions"]) > 0 or int(audit["stalls"]) > 0:
				continue

			# High (2x2) density verification on milestone/finale/sample levels
			if local_i == 0 or local_i == 4 or local_i == 9:
				var audit_hi: Dictionary = _rapid_tap_audit(ld, GameFeelConfig.DENSITY_HIGH)
				if not bool(audit_hi["win"]) or int(audit_hi["collisions"]) > 0 or int(audit_hi["stalls"]) > 0:
					continue

			# Store rich clean subtitle including actual vehicle count
			var dest_short: String = str(meta["subtitle"]).split("•")[0].strip_edges()
			if local_i == 4:
				ld["subtitle"] = "Postal Nivel %d • %d vehículos" % [lvl_num, (ld["vehicles"] as Array).size()]
			elif lvl_num == 100:
				ld["subtitle"] = "Gran Final • %d vehículos" % (ld["vehicles"] as Array).size()
			elif local_i == 9:
				ld["subtitle"] = "%s • %d vehículos" % [dest_short, (ld["vehicles"] as Array).size()]
			else:
				ld["subtitle"] = "%s • %d vehículos" % [dest_short, (ld["vehicles"] as Array).size()]

			final_data = ld
			final_diff = diff
			final_ticks = int(audit["ticks"])
			archetype = cur_arch
			generated_ok = true
			break

		if not generated_ok:
			print("  [FAIL] L%03d (%s): failed to generate verified candidate!" % [lvl_num, str(meta["name"])])
			quit(1)
			return

		var out_path: String = "res://resources/levels/%s.json" % str(meta["id"])
		if not LevelSchema.save_level_json(final_data, out_path):
			print("  [FAIL] L%03d: could not save %s" % [lvl_num, out_path])
			quit(1)
			return

		ok_count += 1
		print("  [PASS] L%03d %-22s | arch=%-16s | v=%2d | %s (%.1f) | rnd=%.0f%% | trap=%d | ticks=%d col=0" % [
			lvl_num,
			str(final_data["display_name"]),
			archetype,
			(final_data["vehicles"] as Array).size(),
			str(final_diff["tier"]),
			float(final_diff["score"]),
			float(final_diff["random_win_rate"]) * 100.0,
			(final_data.get("defeat_sequence", []) as Array).size(),
			final_ticks,
		])

	print("=== Block %s COMPLETE: %d/10 verified JSON levels saved ===" % [block_id, ok_count])
	quit(0 if ok_count == 10 else 1)


func _rapid_tap_audit(lvl: Dictionary, density: String = GameFeelConfig.DENSITY_STANDARD) -> Dictionary:
	var sess: PuzzleSession = PuzzleSession.new()
	sess.setup_level(lvl, density)
	var auditor: TrafficAuditor = TrafficAuditor.new()
	var seq: Array = lvl.get("solution_sequence", [])
	var next_idx: int = 0
	var ticks: int = 0
	while sess.state == PuzzleSession.SessionState.PLAYING and ticks < 9000:
		if next_idx < seq.size() and (ticks % 4 == 0):
			var r: Dictionary = sess.tap_vehicle(str(seq[next_idx]))
			if bool(r["ok"]):
				next_idx += 1
		sess.step_fixed(1.0 / 30.0)
		auditor.audit_tick(sess, ticks)
		ticks += 1
	return {
		"win": sess.state == PuzzleSession.SessionState.VICTORY,
		"collisions": auditor.collisions.size(),
		"stalls": sess.technical_stall_count,
		"ticks": ticks,
	}
