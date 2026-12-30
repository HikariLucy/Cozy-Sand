class_name CozyUIAnimator
extends RefCounted

## Reusable Mobile-Game UI Motion & Tactile Feedback System for Cozy Sand.
## Provides non-blocking squash & stretch, elastic spring rebounds, modal pop-in/out,
## breathing CTA pulses, staggered star reveals, and optional audio/haptic sync.
## Strictly NEVER blocks button taps or adds dead interaction latency.

const META_SCALE_TWEEN: StringName = &"_cozy_scale_tw"
const META_PULSE_TWEEN: StringName = &"_cozy_pulse_tw"
const META_MODAL_TWEEN: StringName = &"_cozy_modal_tw"


static func attach_button_juice(btn: BaseButton, sfx: SoundFX = null, haptic_ms: int = 10) -> void:
	if btn == null:
		return
	var sync_pivot: Callable = func() -> void:
		btn.pivot_offset = btn.size * 0.5
	if not btn.resized.is_connected(sync_pivot):
		btn.resized.connect(sync_pivot)
	btn.call_deferred("set", "pivot_offset", btn.size * 0.5)

	btn.button_down.connect(func() -> void:
		if btn.disabled:
			return
		btn.pivot_offset = btn.size * 0.5
		_stop_meta_tween(btn, META_SCALE_TWEEN)
		var tw: Tween = btn.create_tween()
		btn.set_meta(META_SCALE_TWEEN, tw)
		tw.tween_property(btn, "scale", Vector2(1.06, 0.90), 0.065).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if sfx != null and haptic_ms > 0:
			sfx.vibrate(haptic_ms)
	)

	btn.button_up.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
		_stop_meta_tween(btn, META_SCALE_TWEEN)
		var tw: Tween = btn.create_tween()
		btn.set_meta(META_SCALE_TWEEN, tw)
		tw.tween_property(btn, "scale", Vector2(0.97, 1.04), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)

	btn.mouse_entered.connect(func() -> void:
		if btn.disabled or btn.button_pressed:
			return
		btn.pivot_offset = btn.size * 0.5
		_stop_meta_tween(btn, META_SCALE_TWEEN)
		var tw: Tween = btn.create_tween()
		btn.set_meta(META_SCALE_TWEEN, tw)
		tw.tween_property(btn, "scale", Vector2(1.025, 1.025), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)

	btn.mouse_exited.connect(func() -> void:
		if btn.button_pressed:
			return
		btn.pivot_offset = btn.size * 0.5
		_stop_meta_tween(btn, META_SCALE_TWEEN)
		var tw: Tween = btn.create_tween()
		btn.set_meta(META_SCALE_TWEEN, tw)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)


static func pop_in_modal(backdrop: Control, card: Control) -> void:
	if backdrop == null:
		return
	backdrop.visible = true
	if DisplayServer.get_name() == "headless":
		backdrop.modulate = Color(1, 1, 1, 1)
		if card != null:
			card.scale = Vector2.ONE
			card.modulate = Color(1, 1, 1, 1)
		return

	_stop_meta_tween(backdrop, META_MODAL_TWEEN)
	backdrop.modulate = Color(1, 1, 1, 0.0)
	var tw: Tween = backdrop.create_tween().set_parallel(true)
	backdrop.set_meta(META_MODAL_TWEEN, tw)
	tw.tween_property(backdrop, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if card != null:
		card.pivot_offset = card.size * 0.5
		card.scale = Vector2(0.84, 0.84)
		card.modulate = Color(1, 1, 1, 0.0)
		tw.tween_property(card, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


static func pop_out_modal(backdrop: Control, card: Control, on_finished: Callable = Callable()) -> void:
	if backdrop == null or not backdrop.visible:
		if on_finished.is_valid():
			on_finished.call()
		return
	if DisplayServer.get_name() == "headless":
		backdrop.visible = false
		if on_finished.is_valid():
			on_finished.call()
		return

	_stop_meta_tween(backdrop, META_MODAL_TWEEN)
	var tw: Tween = backdrop.create_tween().set_parallel(true)
	backdrop.set_meta(META_MODAL_TWEEN, tw)
	tw.tween_property(backdrop, "modulate:a", 0.0, 0.13).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if card != null:
		card.pivot_offset = card.size * 0.5
		tw.tween_property(card, "scale", Vector2(0.90, 0.90), 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void:
		backdrop.visible = false
		backdrop.modulate = Color(1, 1, 1, 1)
		if card != null:
			card.scale = Vector2.ONE
		if on_finished.is_valid():
			on_finished.call()
	)


static func bounce_pop(node: Control, peak: float = 1.18, delay: float = 0.0) -> void:
	if node == null or not node.is_inside_tree():
		return
	if DisplayServer.get_name() == "headless":
		node.scale = Vector2.ONE
		return
	node.pivot_offset = node.size * 0.5
	var tw: Tween = node.create_tween()
	if delay > 0.0:
		node.scale = Vector2(0.01, 0.01)
		tw.tween_interval(delay)
		tw.tween_property(node, "scale", Vector2(peak, peak), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(node, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		tw.tween_property(node, "scale", Vector2(peak, peak), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(node, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func start_breathing_pulse(node: Control, amp: float = 0.026, half_period: float = 0.95) -> void:
	if node == null or not node.is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	_stop_meta_tween(node, META_PULSE_TWEEN)
	node.pivot_offset = node.size * 0.5
	var tw: Tween = node.create_tween().set_loops()
	node.set_meta(META_PULSE_TWEEN, tw)
	tw.tween_property(node, "scale", Vector2(1.0 + amp, 1.0 + amp), half_period).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(node, "scale", Vector2.ONE, half_period).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


static func stagger_reveal(nodes: Array[Control], step_delay: float = 0.045) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for i: int in range(nodes.size()):
		var n: Control = nodes[i]
		if n == null or not n.is_inside_tree():
			continue
		n.pivot_offset = n.size * 0.5
		n.modulate.a = 0.0
		n.scale = Vector2(0.88, 0.88)
		var tw: Tween = n.create_tween().set_parallel(true)
		tw.tween_interval(float(i) * step_delay)
		tw.chain().tween_property(n, "modulate:a", 1.0, 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(n, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _stop_meta_tween(node: Object, key: StringName) -> void:
	if node.has_meta(key):
		var prev: Variant = node.get_meta(key)
		if prev is Tween and (prev as Tween).is_valid():
			(prev as Tween).kill()
		node.remove_meta(key)
