class_name UiMotion
extends RefCounted
## Visual feedback only. Selection, input ownership and settings take effect immediately.

const REDUCE := &"setting.accessibility.reduce_ui_motion"


static func quiet() -> bool:
	return Settings.is_on(REDUCE)


static func slide(host: Control, from: Control, to: Control) -> void:
	if quiet() or not from.is_visible_in_tree() or not host.is_ancestor_of(to):
		return
	var bar := ColorRect.new()
	bar.name = "FocusSlide"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.color = host.get_theme_color(&"accent", &"Palette")
	var inverse := host.get_global_transform().affine_inverse()
	var start := inverse * from.get_global_rect()
	var end := inverse * to.get_global_rect()
	bar.size = Vector2(4., minf(start.size.y, 44.))
	bar.position = Vector2(start.position.x, start.get_center().y - bar.size.y * .5)
	host.add_child(bar, false, Node.INTERNAL_MODE_BACK)
	var travel := bar.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	travel.tween_property(
		bar, ^"position", Vector2(end.position.x, end.get_center().y - bar.size.y * .5), .09
	)
	travel.tween_callback(bar.queue_free)


static func count(label: Label, to: float) -> void:
	var current := label.text.trim_suffix("%").to_float()
	var slot := &"ui_count"
	if label.has_meta(slot):
		(label.get_meta(slot) as Tween).kill()
		label.remove_meta(slot)
	if quiet() or absf(current - to * 100.) < 2.:
		label.text = UiSettingRow.percent(to)
		return
	var tween := label.create_tween()
	label.set_meta(slot, tween)
	tween.tween_method(
		func(value: float) -> void: label.text = UiSettingRow.percent(value), current * .01, to, .12
	)
	tween.tween_callback(label.remove_meta.bind(slot))
