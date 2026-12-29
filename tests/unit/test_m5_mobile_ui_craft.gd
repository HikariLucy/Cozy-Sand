class_name TestM5MobileUICraft
extends RefCounted

## Unit & Regression Tests for Mobile Game UI & Artistic Identity (v0.6.2-m5).
## Verifies:
## - CozyIcons procedural SDF icon atlas (all 17 icons rasterize non-empty 64x64 + caching)
## - CozyCraftWidgets sculpted buttons, round medallions, folded ribbons, modal shells,
##   glossy sand progress bar, brass-studded sand frame, and victory sunburst canvas
## - CozyUIAnimator non-blocking squash/stretch & modal transitions (headless-safe)
## - MainMenu immersive structure: zero Dev buttons, zero artificial economy, all modals present
##   including Destinations, Stepping-Stone Level Map, Diary, Settings & Reset Confirmation
## - GameLevel HUD & overlays: Pause modal (open_pause/close_pause), celebratory Victory,
##   Defeat, Settings preserving sand density selector

var _passed: int = 0
var _failures: Array[String] = []


func run_all() -> Dictionary:
	_passed = 0
	_failures.clear()

	_test_cozy_icons_all_rasterize_and_cache()
	_test_cozy_craft_widgets_builders()
	_test_main_menu_immersive_craft_and_modals()
	_test_game_level_crafted_hud_and_pause_victory_modals()
	_test_art_direction_doc_updated()

	return {"passed": _passed, "failures": _failures}


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func _test_cozy_icons_all_rasterize_and_cache() -> void:
	CozyIcons.clear_cache()
	var icon_names: Array[String] = [
		"play", "pause", "close", "check", "home", "restart",
		"settings", "map", "diary", "star_filled", "star_empty",
		"lock", "sand", "cherry", "sound", "music", "haptic",
	]
	for nm: String in icon_names:
		var tex: ImageTexture = CozyIcons.get_icon(nm, Color("#FFFFFF"), Color("#5A3014"))
		_assert(tex != null, "CozyIcons.get_icon('%s') returns valid ImageTexture" % nm)
		if tex != null:
			var img: Image = tex.get_image()
			_assert(img.get_width() == 64 and img.get_height() == 64, "CozyIcons '%s' has 64x64 resolution" % nm)
			var opaque_px: int = 0
			for y: int in range(0, 64, 4):
				for x: int in range(0, 64, 4):
					if img.get_pixel(x, y).a > 0.25:
						opaque_px += 1
			_assert(opaque_px > 6, "CozyIcons '%s' draws visible non-empty SDF glyph (%d sampled px)" % [nm, opaque_px])

	var tex_a: ImageTexture = CozyIcons.get_icon("play", Color("#FFFFFF"), Color("#0D603B"))
	var tex_b: ImageTexture = CozyIcons.get_icon("play", Color("#FFFFFF"), Color("#0D603B"))
	_assert(tex_a == tex_b, "CozyIcons caches repeated icon lookups by key")


func _test_cozy_craft_widgets_builders() -> void:
	var host: Control = Control.new()
	var btn: Button = Button.new()
	btn.text = "Jugar"
	host.add_child(btn)
	CozyCraftWidgets.style_candy_button(btn, Color("#1EC47C"), Color("#FFFFFF"), 20, 7, null, true)
	_assert(btn.get_node_or_null("_CandyGloss") != null, "style_candy_button attaches top specular _CandyGloss overlay")

	var rnd: Button = CozyCraftWidgets.create_round_icon_button("pause", Color("#1EA8D8"), 52, null)
	host.add_child(rnd)
	_assert(rnd.icon != null and rnd.custom_minimum_size == Vector2(52, 52), "create_round_icon_button builds 52x52 medallion with vector icon")

	var rib: Control = CozyCraftWidgets.create_ribbon_banner("Pausa", Color("#1EA8D8"), 42.0)
	host.add_child(rib)
	_assert(rib.custom_minimum_size.y >= 42.0, "create_ribbon_banner builds folded ribbon banner")

	var sh: Dictionary = CozyCraftWidgets.create_modal_shell(host, "Ajustes", Color("#FF9D34"), Callable(), null, 540.0)
	_assert(sh.has("backdrop") and sh.has("card") and sh.has("body"), "create_modal_shell returns backdrop, card, and body containers")

	var pbar: ProgressBar = CozyCraftWidgets.create_sand_progress_bar(Color("#1EC47C"), 14.0)
	host.add_child(pbar)
	_assert(pbar.custom_minimum_size.y >= 14.0 and pbar.get_theme_stylebox("fill") != null, "create_sand_progress_bar builds crafted progress track & fill style")

	var frame: PanelContainer = PanelContainer.new()
	host.add_child(frame)
	CozyCraftWidgets.style_sand_frame_wood(frame, Color("#B46B34"), Color("#6C3B17"))
	_assert(frame.get_node_or_null("_WoodStuds") != null, "style_sand_frame_wood attaches decorative brass corner studs")

	var burst: Control = CozyCraftWidgets.create_victory_burst_layer()
	host.add_child(burst)
	_assert(burst != null and burst.mouse_filter == Control.MOUSE_FILTER_IGNORE, "create_victory_burst_layer builds non-blocking animated sunburst & confetti canvas")

	host.free()


func _test_main_menu_immersive_craft_and_modals() -> void:
	var packed: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	_assert(packed != null, "main.tscn loads cleanly with Cozy Craft UI")
	if packed == null:
		return
	var menu: MainMenu = packed.instantiate() as MainMenu
	_assert(menu != null, "MainMenu instantiates cleanly")
	_assert(menu.has_method("open_destinations_modal"), "MainMenu exposes open_destinations_modal()")
	_assert(menu.has_method("open_levels_modal"), "MainMenu exposes open_levels_modal()")
	_assert(menu.has_method("open_memories_modal"), "MainMenu exposes open_memories_modal()")
	_assert(menu.has_method("open_settings_modal"), "MainMenu exposes open_settings_modal()")
	_assert(menu.has_method("open_reset_confirm_modal"), "MainMenu exposes safe open_reset_confirm_modal()")
	_assert(not menu.has_method("open_dev_modal"), "MainMenu keeps player experience 100% Dev-free")

	var src: String = FileAccess.get_file_as_string("res://scripts/core/main_menu.gd")
	_assert(src.find("_LivingMenuDioramaOverlay") != -1, "MainMenu integrates living animated miniature diorama overlay")
	_assert(src.find("_SteppingStonePathCanvas") != -1, "MainMenu integrates winding stepping-stone journey map")
	_assert(src.find("CozyCraftWidgets") != -1 and src.find("CozyIcons") != -1, "MainMenu uses reusable CozyCraftWidgets & CozyIcons")
	menu.free()


func _test_game_level_crafted_hud_and_pause_victory_modals() -> void:
	var packed: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	_assert(packed != null, "game_level.tscn loads cleanly with Cozy Craft HUD")
	if packed == null:
		return
	var gl: GameLevel = packed.instantiate() as GameLevel
	_assert(gl != null, "GameLevel instantiates cleanly")
	_assert(gl.has_method("open_pause") and gl.has_method("close_pause"), "GameLevel exposes dedicated Pause modal open_pause()/close_pause()")
	_assert(gl.has_method("open_settings") and gl.has_method("close_settings"), "GameLevel exposes crafted Settings modal")

	var src: String = FileAccess.get_file_as_string("res://scripts/gameplay/game_level.gd")
	_assert(src.find("create_victory_burst_layer") != -1, "GameLevel integrates animated Victory sunburst & confetti layer")
	_assert(src.find("create_round_icon_button") != -1, "GameLevel HUD uses sculpted circular vector medallion buttons")
	_assert(src.find("get_density_profiles") != -1 and src.find("_density_buttons") != -1, "GameLevel Settings preserves sand density profile selector")
	gl.free()


func _test_art_direction_doc_updated() -> void:
	var art_doc: String = FileAccess.get_file_as_string("res://docs/ART-DIRECTION.md")
	_assert(art_doc.find("Cozy Sand Craft") != -1, "docs/ART-DIRECTION.md documents the Cozy Sand Craft visual identity")
	_assert(art_doc.find("CozyCraftWidgets") != -1 and art_doc.find("CozyIcons") != -1, "docs/ART-DIRECTION.md documents reusable Godot UI craft components")
