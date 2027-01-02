extends SceneTree

## Headless test runner for Cozy Sand (M0.6).
## Run with: godot --headless --path . --script res://tests/run_tests.gd


func _init() -> void:
	print("=== Cozy Sand — Headless Test Suite (M0.6) ===")
	var info: Dictionary = Engine.get_version_info()
	print("Engine: Godot %s" % str(info.get("string", "unknown")))

	var suites: Array[Dictionary] = [
		{"name": "TestProjectBoot", "instance": TestProjectBoot.new()},
		{"name": "TestSandSimulation", "instance": TestSandSimulation.new()},
		{"name": "TestSandM1Engine", "instance": TestSandM1Engine.new()},
		{"name": "TestSandCollectors", "instance": TestSandCollectors.new()},
		{"name": "TestVehicleBlocker", "instance": TestVehicleBlocker.new()},
		{"name": "TestM2Puzzle", "instance": TestM2Puzzle.new()},
		{"name": "TestM3Refinement", "instance": TestM3Refinement.new()},
		{"name": "TestM4Intelligence", "instance": TestM4Intelligence.new()},
		{"name": "TestM5VisualExperience", "instance": TestM5VisualExperience.new()},
		{"name": "TestM5GameFeelDensity", "instance": TestM5GameFeelDensity.new()},
		{"name": "TestM5MobileUICraft", "instance": TestM5MobileUICraft.new()},
		{"name": "TestM5LivingWorlds", "instance": TestM5LivingWorlds.new()},
		{"name": "TestM5PremiumPixelAndUX", "instance": TestM5PremiumPixelAndUX.new()},
		{"name": "TestM5WorldExpansion", "instance": TestM5WorldExpansion.new()},
		{"name": "TestM7CompleteCampaign", "instance": TestM7CompleteCampaign.new()},
		{"name": "TestM71PolishAndStability", "instance": TestM71PolishAndStability.new()},
		{"name": "TestM8RewardsProgression", "instance": TestM8RewardsProgression.new()},
		{"name": "TestM9GarageChallenge", "instance": TestM9GarageChallenge.new()},
		{"name": "TestM10Core", "instance": TestM10Core.new()},
		{"name": "TestM10Intelligence", "instance": TestM10Intelligence.new()},
		{"name": "TestM10PilotLevels", "instance": TestM10PilotLevels.new()},
	]

	var total_passed: int = 0
	var total_failed: int = 0

	for entry: Dictionary in suites:
		var suite_name: String = str(entry["name"])
		var suite_obj: RefCounted = entry["instance"]
		var res: Dictionary = suite_obj.call("run_all")
		var p: int = int(res["passed"])
		var fails: Array[String] = res["failures"]
		total_passed += p
		total_failed += fails.size()
		if fails.is_empty():
			print("[PASS] %s (%d assertions)" % [suite_name, p])
		else:
			print("[FAIL] %s (%d passed, %d failed)" % [suite_name, p, fails.size()])
			for f: String in fails:
				printerr("  - %s" % f)

	print("----------------------------------------------")
	print("TOTAL: %d passed, %d failed" % [total_passed, total_failed])
	quit(0 if total_failed == 0 else 1)
