extends Node

## M1 Visual Evidence Capture Tool.
## Captures real gl_compatibility screenshots for docs/reports/evidence/m1/:
## 01 - Cupcake Pastel (initial intact)
## 02 - Flor con Hojas (initial intact)
## 03 - Gatito Dormido (initial intact)
## 04 - Intermediate granular flow (Cupcake draining smoothly)
## 05 - Selective color extraction & partially filled collectors (with visible grain streams)
## 06 - Completed collector extraction (collector FULL + HUD diagnostics visible)

const OUT_DIR: String = "res://docs/reports/evidence/m1"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	await _run_captures()
	get_tree().quit(0)


func _run_captures() -> void:
	var gp_scene: PackedScene = load("res://scenes/playground/granular_playground.tscn")
	var gp: GranularPlayground = gp_scene.instantiate()
	add_child(gp)
	gp.set_hud_visible(false)

	# 1. Cupcake Pastel initial (100% intact before extraction)
	gp.load_artwork(SandArtworkGenerator.ARTWORK_CUPCAKE)
	await _wait_frames(10)
	await _save_viewport("01_artwork_cupcake_initial.png")

	# 2. Flor con Hojas initial (100% intact before extraction)
	gp.load_artwork(SandArtworkGenerator.ARTWORK_FLOWER)
	await _wait_frames(10)
	await _save_viewport("02_artwork_flower_initial.png")

	# 3. Gatito Dormido initial (100% intact before extraction)
	gp.load_artwork(SandArtworkGenerator.ARTWORK_KITTY)
	await _wait_frames(10)
	await _save_viewport("03_artwork_kitty_initial.png")

	# 4. Intermediate granular flow on Cupcake Pastel (Mint + Peach active)
	gp.load_artwork(SandArtworkGenerator.ARTWORK_CUPCAKE)
	gp.set_collector_active(0, true) # Mint
	gp.set_collector_active(1, true) # Peach
	for _i: int in range(95):
		gp.sim.step()
	gp.renderer.apply_to_texture_rect(gp._sand_view, gp.sim, true)
	gp._refresh_collector_cards()
	await _wait_frames(12)
	await _save_viewport("04_granular_flow_intermediate.png")

	# 5. Selective color extraction: Mint + Peach + Lemon collecting while Strawberry waits!
	gp.set_collector_active(2, true) # Lemon
	gp.set_collector_active(3, true) # Strawberry (initially waiting / starting to reach bottom)
	await get_tree().create_timer(1.8).timeout
	await _save_viewport("05_selective_extraction_partial.png")

	# 6. Complete extraction of Peach & Mint collectors (FULL state) + show HUD diagnostics
	gp.set_hud_visible(true)
	gp.apply_speed_preset(2) # Fast preset to finish filling smoothly
	for _j: int in range(280):
		gp.sim.step()
	gp.renderer.apply_to_texture_rect(gp._sand_view, gp.sim, true)
	gp._refresh_collector_cards()
	gp._perf_overlay.update_metrics(gp.sim, gp.renderer)
	await get_tree().create_timer(0.8).timeout
	await _save_viewport("06_extraction_completed_hud.png")

	gp.queue_free()
	print("All M1 visual evidence screenshots saved to %s" % OUT_DIR)


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await get_tree().process_frame


func _save_viewport(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var full_path: String = ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, file_name])
	var err: Error = img.save_png(full_path)
	print("Saved %s (%dx%d) err=%d" % [file_name, img.get_width(), img.get_height(), err])
