class_name CozyTouchScroll
extends Node

## Bulletproof Android Touch-Drag + Velocity-Inertia Vertical Scroll Controller (Mobile UX).
## Fixes Godot 4 ScrollContainer touch scrolling failures caused by:
## - Interior PanelContainer / Control / TextureRect children swallowing touch events (MOUSE_FILTER_STOP).
## - Button taps conflicting with vertical swipe/drag gestures.
## - Lack of natural mobile flick momentum / inertia.
##
## Works seamlessly with:
## - Real Android InputEventScreenTouch & InputEventScreenDrag events
## - Desktop mouse-drag (with or without emulate_touch_from_mouse) & mouse wheel
## - Automated gesture tests via simulate_touch_drag()

const DRAG_DEADZONE_PX: float = 12.0
const INERTIA_FRICTION: float = 5.6
const MIN_INERTIA_SPEED: float = 28.0
const MAX_INERTIA_SPEED: float = 3400.0

var target_scroll: ScrollContainer = null
var enabled: bool = true

var _pointer_down: bool = false
var _pointer_id: int = -1
var _pointer_is_touch: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _last_pos: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _scroll_f: float = 0.0
var _velocity_y: float = 0.0
var _last_drag_msec: int = 0
var _suppress_click_until_msec: int = 0


static func attach(scroll: ScrollContainer) -> CozyTouchScroll:
	if scroll == null:
		return null
	var existing: CozyTouchScroll = scroll.get_node_or_null("_CozyTouchScroll") as CozyTouchScroll
	if existing != null:
		existing.fix_child_mouse_filters()
		return existing
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = false
	scroll.scroll_deadzone = int(DRAG_DEADZONE_PX)
	var ctrl: CozyTouchScroll = CozyTouchScroll.new()
	ctrl.name = "_CozyTouchScroll"
	ctrl.target_scroll = scroll
	scroll.add_child(ctrl)
	ctrl.fix_child_mouse_filters()
	return ctrl


static func get_controller(scroll: ScrollContainer) -> CozyTouchScroll:
	if scroll == null:
		return null
	return scroll.get_node_or_null("_CozyTouchScroll") as CozyTouchScroll


func is_dragging() -> bool:
	return _dragging


func is_click_suppressed() -> bool:
	return _dragging or Time.get_ticks_msec() < _suppress_click_until_msec


func fix_child_mouse_filters() -> void:
	## Ensures decorative containers & cards inside ScrollContainer NEVER swallow touch/drag events,
	## while keeping interactive Buttons, HSliders, and CheckButtons clickable.
	if target_scroll == null:
		return
	for ch: Node in target_scroll.get_children():
		if ch == self:
			continue
		_propagate_pass_filter(ch)


func _propagate_pass_filter(node: Node) -> void:
	if node is BaseButton or node is Slider or node is LineEdit or node is TextEdit:
		var c_btn: Control = node as Control
		c_btn.mouse_filter = Control.MOUSE_FILTER_PASS
		return
	if node is Control:
		var c: Control = node as Control
		if c.mouse_filter == Control.MOUSE_FILTER_STOP:
			c.mouse_filter = Control.MOUSE_FILTER_PASS
	for ch: Node in node.get_children():
		_propagate_pass_filter(ch)


func get_max_scroll_y() -> int:
	if target_scroll == null:
		return 0
	var content_h: float = 0.0
	for ch: Node in target_scroll.get_children():
		if ch is Control and ch != self and not (ch is ScrollBar):
			var cc: Control = ch as Control
			content_h = maxf(content_h, maxf(cc.size.y, cc.get_combined_minimum_size().y))
	var view_h: float = maxf(1.0, target_scroll.size.y if target_scroll.size.y > 10.0 else target_scroll.custom_minimum_size.y)
	var by_content: int = maxi(0, int(ceil(content_h - view_h)))
	var vbar: VScrollBar = target_scroll.get_v_scroll_bar()
	var by_vbar: int = 0
	if vbar != null and vbar.page > 0.0 and vbar.max_value > vbar.page:
		by_vbar = maxi(0, int(ceil(vbar.max_value - vbar.page)))
	return maxi(by_content, by_vbar)


func scroll_to_y(y_px: float, instant: bool = true) -> void:
	if target_scroll == null:
		return
	var max_y: float = float(get_max_scroll_y())
	var clamped: float = clampf(y_px, 0.0, max_y)
	_velocity_y = 0.0
	_scroll_f = clamped
	if instant:
		target_scroll.scroll_vertical = int(round(clamped))
	else:
		var tw: Tween = target_scroll.create_tween()
		tw.set_trans(Tween.TRANS_CUBIC)
		tw.set_ease(Tween.EASE_OUT)
		tw.tween_property(target_scroll, "scroll_vertical", int(round(clamped)), 0.28)


func _process(delta: float) -> void:
	if not enabled or target_scroll == null or not target_scroll.is_visible_in_tree():
		_velocity_y = 0.0
		return
	if _dragging:
		return
	if absf(_velocity_y) > MIN_INERTIA_SPEED:
		var max_y: float = float(get_max_scroll_y())
		_scroll_f = float(target_scroll.scroll_vertical) + _velocity_y * delta
		if _scroll_f <= 0.0:
			_scroll_f = 0.0
			_velocity_y = 0.0
		elif _scroll_f >= max_y:
			_scroll_f = max_y
			_velocity_y = 0.0
		else:
			_velocity_y *= exp(-INERTIA_FRICTION * delta)
		target_scroll.scroll_vertical = int(round(_scroll_f))
	elif _velocity_y != 0.0:
		_velocity_y = 0.0


func _input(event: InputEvent) -> void:
	if not enabled or target_scroll == null or not target_scroll.is_visible_in_tree():
		return

	# Handle real Android touch events first
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			if not _pointer_down and _is_point_in_scroll(st.position):
				_begin_pointer(st.position, st.index, true)
		else:
			if _pointer_down and _pointer_is_touch and st.index == _pointer_id:
				var was_drag: bool = _end_pointer()
				if was_drag:
					get_viewport().set_input_as_handled()
		return

	if event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if _pointer_down and _pointer_is_touch and sd.index == _pointer_id:
			if _update_pointer(sd.position):
				get_viewport().set_input_as_handled()
		return

	# Desktop mouse drag fallback (ignore synthetic mouse events generated from touch)
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if _pointer_is_touch and _pointer_down:
				return
			if mb.pressed:
				if not _pointer_down and _is_point_in_scroll(mb.position):
					_begin_pointer(mb.position, -1, false)
			else:
				if _pointer_down and not _pointer_is_touch:
					var was_drag_m: bool = _end_pointer()
					if was_drag_m:
						get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if _pointer_down and not _pointer_is_touch:
			if _update_pointer(mm.position):
				get_viewport().set_input_as_handled()


func _is_point_in_scroll(global_pt: Vector2) -> bool:
	if target_scroll == null or not target_scroll.is_visible_in_tree():
		return false
	var rect: Rect2 = target_scroll.get_global_rect()
	if not rect.has_point(global_pt):
		return false
	# Walk ancestors up to the scene root and check if any later-drawn visible sibling overlay
	# (such as a modal backdrop or full-size postcard zoom viewer) covers this touch point.
	# IMPORTANT: Never rely on gui_get_hovered_control() here because Android touch screens
	# do not maintain mouse hover state and can leave stale controls hovered outside the scroll!
	var cur: Node = target_scroll
	while cur != null:
		var parent: Node = cur.get_parent()
		if parent == null or parent is Window:
			break
		var my_idx: int = cur.get_index()
		var my_z: int = (cur as CanvasItem).z_index if cur is CanvasItem else 0
		for sib: Node in parent.get_children():
			if sib == cur or not (sib is Control):
				continue
			var sc: Control = sib as Control
			if not sc.visible:
				continue
			var is_above: bool = (sc.z_index > my_z) or (sc.z_index == my_z and sc.get_index() > my_idx)
			if is_above and sc.get_global_rect().has_point(global_pt):
				if _subtree_blocks_point(sc, global_pt):
					return false
		cur = parent
	# Also check if any higher CanvasLayer in the current scene owns a visible blocking modal/overlay!
	var my_layer_order: int = _get_canvas_layer_order(target_scroll)
	var tree_root: Node = target_scroll.get_tree().current_scene if target_scroll.is_inside_tree() else null
	if tree_root != null and _has_higher_canvas_layer_blocker(tree_root, my_layer_order, global_pt):
		return false
	return true


func _get_canvas_layer_order(node: Node) -> int:
	var cur: Node = node
	while cur != null:
		if cur is CanvasLayer:
			return (cur as CanvasLayer).layer
		cur = cur.get_parent()
	return 0


func _has_higher_canvas_layer_blocker(node: Node, my_layer: int, global_pt: Vector2) -> bool:
	if node is CanvasLayer:
		var cl: CanvasLayer = node as CanvasLayer
		if cl.visible and cl.layer > my_layer:
			for ch: Node in cl.get_children():
				if ch is Control and _subtree_blocks_point(ch as Control, global_pt):
					return true
		return false
	for ch: Node in node.get_children():
		if _has_higher_canvas_layer_blocker(ch, my_layer, global_pt):
			return true
	return false


func _subtree_blocks_point(node: Control, global_pt: Vector2) -> bool:
	if not node.visible or not node.get_global_rect().has_point(global_pt):
		return false
	if node.mouse_filter == Control.MOUSE_FILTER_STOP:
		return true
	for ch: Node in node.get_children():
		if ch is Control and _subtree_blocks_point(ch as Control, global_pt):
			return true
	return false


func _begin_pointer(pos: Vector2, ptr_id: int, is_touch: bool) -> void:
	_pointer_down = true
	_pointer_id = ptr_id
	_pointer_is_touch = is_touch
	_press_pos = pos
	_last_pos = pos
	_dragging = false
	_velocity_y = 0.0
	_scroll_f = float(target_scroll.scroll_vertical)
	_last_drag_msec = Time.get_ticks_msec()


func _update_pointer(pos: Vector2) -> bool:
	var dy_total: float = pos.y - _press_pos.y
	if not _dragging:
		if absf(dy_total) >= DRAG_DEADZONE_PX:
			_dragging = true
			_last_pos = pos
			_last_drag_msec = Time.get_ticks_msec()
			_cancel_pressed_buttons()
			return true
		return false

	var dy: float = pos.y - _last_pos.y
	var now_ms: int = Time.get_ticks_msec()
	var dt: float = maxf(0.008, float(now_ms - _last_drag_msec) / 1000.0)
	_last_pos = pos
	_last_drag_msec = now_ms

	var max_y: float = float(get_max_scroll_y())
	_scroll_f = clampf(_scroll_f - dy, 0.0, max_y)
	target_scroll.scroll_vertical = int(round(_scroll_f))

	var inst_vel: float = clampf(-dy / dt, -MAX_INERTIA_SPEED, MAX_INERTIA_SPEED)
	_velocity_y = lerpf(_velocity_y, inst_vel, 0.55)
	return true


func _end_pointer() -> bool:
	var was_drag: bool = _dragging
	_pointer_down = false
	_pointer_id = -1
	_pointer_is_touch = false
	_dragging = false
	if was_drag:
		_suppress_click_until_msec = Time.get_ticks_msec() + 140
		# If finger paused before lifting, cancel flick inertia
		if Time.get_ticks_msec() - _last_drag_msec > 95:
			_velocity_y = 0.0
		_cancel_pressed_buttons()
	return was_drag


func _cancel_pressed_buttons() -> void:
	if target_scroll == null:
		return
	var vp: Viewport = target_scroll.get_viewport()
	if vp != null:
		vp.gui_release_focus()


func simulate_touch_drag(start_pos: Vector2, end_pos: Vector2, steps: int = 8) -> int:
	## Deterministic touch-drag helper for automated Android gesture verification tests.
	## Works both inside a live SceneTree and in headless unit test harnesses!
	if target_scroll == null:
		return 0
	var s_count: int = maxi(2, steps)
	var in_tree: bool = target_scroll.is_inside_tree() and target_scroll.is_visible_in_tree()
	if in_tree:
		var ev_down: InputEventScreenTouch = InputEventScreenTouch.new()
		ev_down.index = 0
		ev_down.pressed = true
		ev_down.position = start_pos
		_input(ev_down)
		var prev: Vector2 = start_pos
		for i: int in range(1, s_count + 1):
			var u: float = float(i) / float(s_count)
			var cur: Vector2 = start_pos.lerp(end_pos, u)
			var ev_drag: InputEventScreenDrag = InputEventScreenDrag.new()
			ev_drag.index = 0
			ev_drag.position = cur
			ev_drag.relative = cur - prev
			_input(ev_drag)
			prev = cur
		var ev_up: InputEventScreenTouch = InputEventScreenTouch.new()
		ev_up.index = 0
		ev_up.pressed = false
		ev_up.position = end_pos
		_input(ev_up)
	else:
		_begin_pointer(start_pos, 0, true)
		for i: int in range(1, s_count + 1):
			var u: float = float(i) / float(s_count)
			_update_pointer(start_pos.lerp(end_pos, u))
		_end_pointer()
	return target_scroll.scroll_vertical
