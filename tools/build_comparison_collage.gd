extends SceneTree

## Builds side-by-side comparison sheets:
## 1. docs/evidence/m5_pixel_comparison_collage.png (Old Procedural vs New PixelLab Premium vs Miniatura 3D)

func _init() -> void:
	var ev: String = ProjectSettings.globalize_path("res://docs/evidence")
	var old_px: Image = _load(ev + "/m5_pixel_beach_l01.png")
	var new_px: Image = _load(ev + "/m5_premium_pixel_beach_l01.png")
	var m3d: Image = _load(ev + "/m5_miniature3d_beach_l01.png")
	var new_f: Image = _load(ev + "/m5_premium_pixel_forest_l20.png")
	var m3d_f: Image = _load(ev + "/m5_miniature3d_forest_l20.png")

	var tw: int = 360
	var th: int = 640
	var cols: Array[Image] = []
	for im: Image in [old_px, new_px, m3d]:
		if im != null:
			var cp: Image = im.duplicate() as Image
			cp.resize(tw, th, Image.INTERPOLATE_LANCZOS)
			cols.append(cp)

	if not cols.is_empty():
		var gap: int = 16
		var w: int = cols.size() * tw + (cols.size() + 1) * gap
		var h: int = th + gap * 2
		var out: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
		out.fill(Color("#2D1D14"))
		for i: int in range(cols.size()):
			out.blit_rect(cols[i], Rect2i(0, 0, tw, th), Vector2i(gap + i * (tw + gap), gap))
		out.save_png(ev + "/m5_pixel_comparison_collage.png")
		print("Saved m5_pixel_comparison_collage.png (%dx%d)" % [w, h])

	if new_f != null and m3d_f != null:
		var a: Image = new_f.duplicate() as Image
		var b: Image = m3d_f.duplicate() as Image
		a.resize(tw, th, Image.INTERPOLATE_LANCZOS)
		b.resize(tw, th, Image.INTERPOLATE_LANCZOS)
		var out2: Image = Image.create(tw * 2 + 48, th + 32, false, Image.FORMAT_RGBA8)
		out2.fill(Color("#122B24"))
		out2.blit_rect(a, Rect2i(0, 0, tw, th), Vector2i(16, 16))
		out2.blit_rect(b, Rect2i(0, 0, tw, th), Vector2i(32 + tw, 16))
		out2.save_png(ev + "/m5_pixel_forest_comparison.png")
		print("Saved m5_pixel_forest_comparison.png")
	quit(0)


func _load(abs_p: String) -> Image:
	if not FileAccess.file_exists(abs_p):
		return null
	var img: Image = Image.new()
	if img.load(abs_p) != OK:
		return null
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img
