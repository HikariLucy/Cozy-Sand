extends Node

## Automated visual evidence capture tool for M0 audit.
## Run with GUI window (not --headless):
##   godot --path . res://tools/capture_evidence.tscn

const OUT_DIR: String = "res://docs/reports/evidence"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	await _run_captures()
	get_tree().quit(0)


func _run_captures() -> void:
	# 1. Main menu
	await _capture_scene("res://scenes/main/main.tscn", "01_main_menu.png", 6)

	# 2. Granular playground (initial artwork) + (gate open progressive cascade)
	var gp_scene: PackedScene = load("res://scenes/playground/granular_playground.tscn")
	var gp: GranularPlayground = gp_scene.instantiate()
	add_child(gp)
	# Let real-time FPS counter stabilize cleanly over ~1.1s before screenshot
	await get_tree().create_timer(1.1).timeout
	await _save_viewport("02_granular_initial.png")

	# Open bottom outlet gate and let it flow smoothly in real time (~2.5s)
	gp.sim.set_outlet_open(true)
	gp._update_gate_button()
	await get_tree().create_timer(2.6).timeout
	await _save_viewport("03_granular_draining.png")
	gp.queue_free()
	await _wait_frames(3)

	# 3. Vehicle 3D playground (initial blocked scenario + after freeing bus)
	var vp_scene: PackedScene = load("res://scenes/playground/vehicle_playground.tscn")
	var vp: VehiclePlayground = vp_scene.instantiate()
	add_child(vp)
	await _wait_frames(12)
	# Trigger blocked feedback on Minibus so status clearly shows BLOCKED
	vp.try_activate_vehicle("minibus_rose")
	await _wait_frames(4)
	await _save_viewport("04_vehicle_3d_blocked.png")

	# Now let Bus Cielo exit and show Minibus moving freely
	vp.try_activate_vehicle("bus_sky")
	await get_tree().create_timer(1.3).timeout
	vp.try_activate_vehicle("minibus_rose")
	await get_tree().create_timer(0.35).timeout
	await _save_viewport("05_vehicle_3d_unblocked_moving.png")
	vp.queue_free()
	await _wait_frames(3)

	# 4. Combined 2D + 3D vertical layout
	var cp_scene: PackedScene = load("res://scenes/playground/combined_playground.tscn")
	var cp: CombinedPlayground = cp_scene.instantiate()
	add_child(cp)
	cp.sim.set_outlet_open(true)
	cp._update_gate_button()
	await get_tree().create_timer(2.0).timeout
	await _save_viewport("06_combined_vertical_2d_3d.png")
	cp.queue_free()

	print("All visual evidence screenshots saved to %s" % OUT_DIR)


func _capture_scene(scene_path: String, file_name: String, wait_count: int) -> void:
	var packed: PackedScene = load(scene_path)
	var inst: Node = packed.instantiate()
	add_child(inst)
	await _wait_frames(wait_count)
	await _save_viewport(file_name)
	inst.queue_free()
	await _wait_frames(3)


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await get_tree().process_frame


func _save_viewport(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var full_path: String = ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, file_name])
	var err: Error = img.save_png(full_path)
	print("Saved %s (%dx%d) err=%d" % [file_name, img.get_width(), img.get_height(), err])
