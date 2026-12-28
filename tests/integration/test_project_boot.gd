class_name TestProjectBoot
extends RefCounted

## Integration tests verifying project configuration and scene instantiation in headless mode (M0.6).

var failures: Array[String] = []
var passed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failures.append(msg)


func run_all() -> Dictionary:
	test_project_settings()
	test_scenes_load_and_instantiate()
	test_level_definition_resource()
	return {"passed": passed, "failures": failures}


func test_project_settings() -> void:
	var vw: int = int(ProjectSettings.get_setting("display/window/size/viewport_width", 0))
	var vh: int = int(ProjectSettings.get_setting("display/window/size/viewport_height", 0))
	var renderer: String = str(ProjectSettings.get_setting("rendering/renderer/rendering_method", ""))
	var orientation: String = str(ProjectSettings.get_setting("display/window/handheld/orientation", ""))

	_assert(vw == 720 and vh == 1280, "Project boot: logical resolution must be 720x1280 (got %dx%d)" % [vw, vh])
	_assert(renderer == "gl_compatibility", "Project boot: renderer must be gl_compatibility (got %s)" % renderer)
	_assert(orientation == "portrait", "Project boot: handheld orientation must be portrait (got %s)" % orientation)


func test_scenes_load_and_instantiate() -> void:
	var scene_paths: Array[String] = [
		"res://scenes/main/main.tscn",
		"res://scenes/playground/granular_playground.tscn",
		"res://scenes/playground/vehicle_playground.tscn",
		"res://scenes/playground/combined_playground.tscn",
		"res://scenes/vehicles/stylized_vehicle_3d.tscn",
		"res://scenes/ui/perf_overlay.tscn",
	]
	for path: String in scene_paths:
		var packed: Resource = load(path)
		_assert(packed is PackedScene, "Scene load: failed to load PackedScene at %s" % path)
		if packed is PackedScene:
			var inst: Node = (packed as PackedScene).instantiate()
			_assert(inst != null, "Scene instantiate: null instance for %s" % path)
			if inst != null:
				inst.free()


func test_level_definition_resource() -> void:
	var lvl: LevelDefinition = LevelDefinition.new()
	_assert(lvl.station_slots == 5, "LevelDefinition: default station_slots must be 5")
	_assert(lvl is Resource, "LevelDefinition: must inherit Resource for engine decoupling")
