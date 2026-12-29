extends SceneTree

## Post-processes genuine PixelLab PNG sheets using Godot 4.8's native Image API:
## 1. Slices beach_props_sheet.png & forest_props_sheet.png into individual transparent PNGs.
## 2. Cleans detached background horizon fragments from forest_tree.png -> forest_tree_clean.png.
## 3. Removes isolated tiny (<6px) stray alpha specks on the 24 vehicle 8-direction PNGs.
## 4. Renders docs/evidence/m5_pixel_vehicles_sheet.png and docs/evidence/m5_pixel_camila_sheet.png.

const PA: String = "res://assets/pixelart"
const EV: String = "res://docs/evidence"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(EV))

	_slice_horizontal(PA + "/props/beach_props_sheet.png", ["beach_umbrella.png", "beach_sandcastle.png", "beach_crab.png"])
	_slice_horizontal(PA + "/props/forest_props_sheet.png", ["forest_lantern.png", "forest_mushroom.png", "forest_rock.png"])
	_clean_forest_tree()
	_clean_vehicle_specks()
	_build_vehicle_showcase_sheet()
	_build_camila_showcase_sheet()
	print("=== PIXEL ART ASSET POST-PROCESSING COMPLETE ===")
	quit(0)


func _load_img(res_path: String) -> Image:
	var abs_p: String = ProjectSettings.globalize_path(res_path)
	var img: Image = Image.new()
	if img.load(abs_p) != OK:
		return null
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img


func _save_img(img: Image, res_path: String) -> void:
	var abs_p: String = ProjectSettings.globalize_path(res_path)
	img.save_png(abs_p)


func _slice_horizontal(sheet_res: String, out_names: Array[String]) -> void:
	var img: Image = _load_img(sheet_res)
	if img == null:
		printerr("Missing sheet: ", sheet_res)
		return
	var w: int = img.get_width()
	var h: int = img.get_height()
	var spans: Array[Vector2i] = []
	var in_s: bool = false
	var s0: int = 0
	for x: int in range(w):
		var has_px: bool = false
		for y: int in range(h):
			if img.get_pixel(x, y).a > 0.08:
				has_px = true
				break
		if has_px and not in_s:
			in_s = true
			s0 = x
		elif not has_px and in_s:
			in_s = false
			if x - s0 >= 6:
				spans.append(Vector2i(s0, x))
	if in_s and w - s0 >= 6:
		spans.append(Vector2i(s0, w))

	while spans.size() > out_names.size():
		var best_i: int = 0
		var best_gap: int = 99999
		for i: int in range(spans.size() - 1):
			var gap: int = spans[i + 1].x - spans[i].y
			if gap < best_gap:
				best_gap = gap
				best_i = i
		spans[best_i] = Vector2i(spans[best_i].x, spans[best_i + 1].y)
		spans.remove_at(best_i + 1)

	var base_dir: String = sheet_res.get_base_dir()
	for i: int in range(mini(spans.size(), out_names.size())):
		var sp: Vector2i = spans[i]
		var min_y: int = h
		var max_y: int = 0
		for y: int in range(h):
			for x: int in range(sp.x, sp.y):
				if img.get_pixel(x, y).a > 0.08:
					min_y = mini(min_y, y)
					max_y = maxi(max_y, y)
		var cw: int = sp.y - sp.x
		var ch: int = maxi(1, max_y - min_y + 1)
		var sub: Image = Image.create(cw + 4, ch + 4, false, Image.FORMAT_RGBA8)
		sub.fill(Color(0, 0, 0, 0))
		sub.blit_rect(img, Rect2i(sp.x, min_y, cw, ch), Vector2i(2, 2))
		_save_img(sub, base_dir + "/" + out_names[i])
		print("Sliced %s (%dx%d)" % [out_names[i], sub.get_width(), sub.get_height()])


func _clean_components(img: Image, min_pixels: int, keep_largest_only: bool) -> Image:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var vis: PackedByteArray = PackedByteArray()
	vis.resize(w * h)
	vis.fill(0)
	var comps: Array = []

	for y: int in range(h):
		for x: int in range(w):
			var idx: int = y * w + x
			if vis[idx] == 0 and img.get_pixel(x, y).a > 0.08:
				var q: Array[Vector2i] = [Vector2i(x, y)]
				var head: int = 0
				vis[idx] = 1
				var pts: Array[Vector2i] = []
				while head < q.size():
					var p: Vector2i = q[head]
					head += 1
					pts.append(p)
					for dy: int in range(-1, 2):
						for dx: int in range(-1, 2):
							if dx == 0 and dy == 0:
								continue
							var nx: int = p.x + dx
							var ny: int = p.y + dy
							if nx >= 0 and nx < w and ny >= 0 and ny < h:
								var ni: int = ny * w + nx
								if vis[ni] == 0 and img.get_pixel(nx, ny).a > 0.08:
									vis[ni] = 1
									q.append(Vector2i(nx, ny))
				comps.append(pts)

	if comps.is_empty():
		return img
	comps.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())

	for ci: int in range(comps.size()):
		var pts: Array = comps[ci]
		var should_clear: bool = false
		if keep_largest_only:
			if ci > 0:
				var avg_y: float = 0.0
				for pt: Vector2i in pts:
					avg_y += float(pt.y)
				avg_y /= float(pts.size())
				if not (pts.size() <= 20 and avg_y < float(h) * 0.70):
					should_clear = true
		else:
			if pts.size() < min_pixels:
				should_clear = true
		if should_clear:
			for pt: Vector2i in pts:
				img.set_pixel(pt.x, pt.y, Color(0, 0, 0, 0))
	return img


func _clean_forest_tree() -> void:
	var img: Image = _load_img(PA + "/props/forest_tree.png")
	if img == null:
		return
	# Trim lower corner ground-horizon bands while keeping full canopy, trunk, roots & fireflies
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y: int in range(int(h * 0.56), h):
		for x: int in range(w):
			var c: Color = img.get_pixel(x, y)
			if c.a < 0.05:
				continue
			var nx: float = absf((float(x) - float(w) * 0.5) / (float(w) * 0.5))
			var ny: float = (float(y) - float(h) * 0.56) / (float(h) * 0.44)
			# Erase outer detached horizon foliage corners & bottom grass ring outside root oval
			if (nx > 0.68 and ny > 0.08) or ny > 0.86 or (nx * nx * 1.35 + (ny - 0.38) * (ny - 0.38) * 1.9 > 0.85 and c.r < 0.25 and c.b > 0.22):
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	img = _clean_components(img, 12, true)
	var min_x: int = img.get_width()
	var min_y: int = img.get_height()
	var max_x: int = 0
	var max_y: int = 0
	for y: int in range(img.get_height()):
		for x: int in range(img.get_width()):
			if img.get_pixel(x, y).a > 0.08:
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	var cw: int = maxi(1, max_x - min_x + 1)
	var ch: int = maxi(1, max_y - min_y + 1)
	var out: Image = Image.create(cw + 4, ch + 4, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	out.blit_rect(img, Rect2i(min_x, min_y, cw, ch), Vector2i(2, 2))
	_save_img(out, PA + "/props/forest_tree_clean.png")
	print("Cleaned forest_tree_clean.png (%dx%d)" % [out.get_width(), out.get_height()])


func _clean_vehicle_specks() -> void:
	var dirs: Array[String] = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]
	for vk: String in ["small_car", "minibus", "long_bus"]:
		for d: String in dirs:
			var p: String = "%s/vehicles/%s/rotations/%s.png" % [PA, vk, d]
			var img: Image = _load_img(p)
			if img != null:
				img = _clean_components(img, 7, false)
				_save_img(img, p)
	print("Cleaned tiny alpha specks on all 24 vehicle rotation PNGs.")


func _recolor_vehicle_cpu(src: Image, target: Color) -> Image:
	var dst: Image = src.duplicate() as Image
	var th: float = target.h
	var ts: float = target.s
	var tv: float = target.v
	for y: int in range(dst.get_height()):
		for x: int in range(dst.get_width()):
			var c: Color = dst.get_pixel(x, y)
			if c.a < 0.02:
				continue
			var h: float = c.h
			var s: float = c.s
			var v: float = c.v
			var dist_red: float = minf(h, 1.0 - h)
			if dist_red < 0.088 and s > 0.28 and v > 0.15:
				var hm: float = clampf(1.0 - (dist_red - 0.048) / 0.040, 0.0, 1.0)
				var sm: float = clampf((s - 0.28) / 0.16, 0.0, 1.0)
				var vm: float = clampf((v - 0.15) / 0.09, 0.0, 1.0)
				var pm: float = hm * sm * vm
				var rel_v: float = clampf(v / 0.78, 0.22, 1.26)
				var nv: float = clampf(tv * rel_v, 0.14, 1.0)
				var hi: float = clampf((v - 0.84) / 0.16, 0.0, 1.0) * 0.28
				var ns: float = clampf(ts * lerpf(0.88, 1.08, s) * (1.0 - hi), 0.08, 1.0)
				var nc: Color = Color.from_hsv(th, ns, nv, c.a)
				dst.set_pixel(x, y, c.lerp(nc, pm))
	return dst


func _blit_alpha(dst: Image, src: Image, pos: Vector2i) -> void:
	dst.blend_rect(src, Rect2i(0, 0, src.get_width(), src.get_height()), pos)


func _fill_rect_img(img: Image, r: Rect2i, col: Color) -> void:
	img.fill_rect(r, col)


func _build_vehicle_showcase_sheet() -> void:
	var dirs: Array[String] = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]
	var vkeys: Array[String] = ["small_car", "minibus", "long_bus"]
	var cell: int = 104
	var w: int = 24 + 8 * cell + 24
	var h: int = 36 + 3 * cell + 132
	var sheet: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("#F7EFE0"))

	for vi: int in range(vkeys.size()):
		var ry: int = 24 + vi * cell
		_fill_rect_img(sheet, Rect2i(14, ry + 4, w - 28, cell - 8), Color("#FFFBF2"))
		for di: int in range(dirs.size()):
			var img: Image = _load_img("%s/vehicles/%s/rotations/%s.png" % [PA, vkeys[vi], dirs[di]])
			if img != null:
				var ox: int = 24 + di * cell + (cell - img.get_width()) / 2
				var oy: int = ry + (cell - img.get_height()) / 2
				_blit_alpha(sheet, img, Vector2i(ox, oy))

	# 6-color GPU-shader equivalent row along bottom
	var colors: Array[int] = [
		AppConfig.COLOR_STRAWBERRY, AppConfig.COLOR_SKY, AppConfig.COLOR_LEMON,
		AppConfig.COLOR_MINT, AppConfig.COLOR_LAVENDER, AppConfig.COLOR_PEACH,
	]
	var base_mb: Image = _load_img(PA + "/vehicles/minibus/rotations/south-east.png")
	var py0: int = 32 + 3 * cell
	_fill_rect_img(sheet, Rect2i(14, py0, w - 28, 114), Color("#FFF6E6"))
	if base_mb != null:
		var step_x: int = (w - 48) / 6
		for ci: int in range(colors.size()):
			var c_col: Color = SandColorPalette.get_sand_color(colors[ci])
			var rec: Image = _recolor_vehicle_cpu(base_mb, c_col)
			var bx: int = 24 + ci * step_x
			_fill_rect_img(sheet, Rect2i(bx + 6, py0 + 8, step_x - 12, 12), c_col)
			_blit_alpha(sheet, rec, Vector2i(bx + (step_x - rec.get_width()) / 2, py0 + 26))

	_save_img(sheet, EV + "/m5_pixel_vehicles_sheet.png")
	print("Saved docs/evidence/m5_pixel_vehicles_sheet.png (%dx%d)" % [w, h])


func _build_camila_showcase_sheet() -> void:
	var dirs: Array[String] = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]
	var cell: int = 100
	var w: int = 24 + 8 * cell + 24
	var h: int = 24 + 4 * cell + 24
	var sheet: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("#F7EFE0"))

	var cam_root: String = PA + "/camila_full/Idle"
	var rows: Array = [
		[],
		[],
		[],
		[],
	]
	for d: String in dirs:
		rows[0].append(cam_root + "/rotations/" + d + ".png")
	for fi: int in range(4):
		rows[1].append("%s/animations/idle/south/frame_%03d.png" % [cam_root, fi])
		rows[2].append("%s/animations/walk/south/frame_%03d.png" % [cam_root, fi])
		rows[3].append("%s/animations/celebrate/south/frame_%03d.png" % [cam_root, fi])

	for ri: int in range(rows.size()):
		var ry: int = 24 + ri * cell
		_fill_rect_img(sheet, Rect2i(14, ry + 4, w - 28, cell - 8), Color("#FFFBF2"))
		var list_p: Array = rows[ri]
		for fi: int in range(list_p.size()):
			var img: Image = _load_img(str(list_p[fi]))
			if img != null:
				var ox: int = 24 + fi * cell + (cell - img.get_width()) / 2
				var oy: int = ry + (cell - img.get_height()) / 2
				_blit_alpha(sheet, img, Vector2i(ox, oy))

	_save_img(sheet, EV + "/m5_pixel_camila_sheet.png")
	print("Saved docs/evidence/m5_pixel_camila_sheet.png (%dx%d)" % [w, h])
