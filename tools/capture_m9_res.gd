extends SceneTree

## Captures pixel-exact Android target resolution proofs via offscreen SubViewport (Phase O):
## - 360x800 (compact Android)
## - 1080x2400 (modern 20:9 FHD+)
## - 1220x2712 (Xiaomi 24115RA8EG reference device!)

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	await process_frame
	var targets: Array[Array] = [
		[360, 800, 70, "m9_res_360x800.png"],
		[1080, 2400, 80, "m9_res_1080x2400.png"],
		[1220, 2712, 100, "m9_res_1220x2712_xiaomi.png"],
	]
	for t: Array in targets:
		var w: int = int(t[0])
		var h: int = int(t[1])
		var lvl_num: int = int(t[2])
		var fname: String = str(t[3])

		var sv: SubViewport = SubViewport.new()
		sv.size = Vector2i(w, h)
		sv.size_2d_override = Vector2i(720, int(round(720.0 * float(h) / float(w))))
		sv.size_2d_override_stretch = true
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(sv)

		GarageLevel.pending_level_number = lvl_num
		var gl: GarageLevel = (load("res://scenes/garage/garage_level.tscn") as PackedScene).instantiate() as GarageLevel
		sv.add_child(gl)
		await process_frame
		gl.save_manager.save_path = "user://_tmp_m9_res_save.json"
		gl.save_manager.visual_style = "pixel_art_prototype"
		gl.load_garage_level(lvl_num, false)
		gl._tutorial.visible = false
		for _i: int in range(6):
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = sv.get_texture().get_image()
		if img != null:
			img.save_png(ProjectSettings.globalize_path("res://docs/evidence/m9/" + fname))
			print("  CAPTURED EXACT ANDROID RES: %s (%dx%d)" % [fname, img.get_width(), img.get_height()])
		sv.queue_free()
		await process_frame

	for suf: String in ["", ".tmp", ".bak"]:
		var tp: String = "user://_tmp_m9_res_save.json" + suf
		if FileAccess.file_exists(tp):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tp))
	quit(0)
