class_name UiFieldPrint
extends RefCounted
## Registration cuts in the margins of the display. Leave the safe area,
## translated text, stacking and the lifetime of each widget to its owner.

const BOSSES: Array[StringName] = [
	&"den_mother_bar", &"foreman_bar", &"roost_bar", &"deep_choir_bar", &"gavel_bar"
]


static func dress(widget: Node, id: StringName) -> void:
	if id in BOSSES:
		for child: Node in widget.find_children("*", "Label", false, false):
			var label := child as Label
			label.add_theme_constant_override(&"outline_size", 5)
			label.add_theme_color_override(&"font_outline_color", Color.BLACK)
			label.add_theme_color_override(&"font_color", Color("fff4df"))
		var bars := widget.find_children("*", "ProgressBar", false, false)
		for node: Node in bars:
			var bar := node as ProgressBar
			bar.draw.connect(_crest.bind(bar, id))
	elif id == &"item_hotbar" or id == &"viral_conditions":
		widget.child_entered_tree.connect(_dress_row)
		for row: Node in widget.get_children():
			_dress_row(row)


static func _dress_row(row: Node) -> void:
	if row is ItemSlot:
		var slot := row as ItemSlot
		slot.draw.connect(_slot.bind(slot))
	elif row is PanelContainer:
		var panel := row as PanelContainer
		panel.draw.connect(stamp.bind(panel, 3))


static func plate_opacity(selected: bool, high_contrast: bool) -> float:
	return 1. if selected or high_contrast else .58


static func _slot(slot: ItemSlot) -> void:
	# Leave numbers, pictures and counts at full opacity.
	slot.self_modulate.a = plate_opacity(slot.marked, Settings.is_on(UiContrast.SETTING))
	if slot.marked:
		var mid := Vector2(slot.size.x * .5, 0)
		var gold := slot.get_theme_color(&"accent", &"Palette")
		slot.draw_colored_polygon(
			[mid + Vector2(-11, -7), mid + Vector2(11, -7), mid + Vector2(0, 6)], gold
		)


## One cut for a notice, two for speech, three for a condition.
static func stamp(panel: PanelContainer, cuts: int) -> void:
	var ink := panel.get_theme_color(&"text" if cuts == 3 else &"accent", &"Palette")
	var edge := panel.size.y
	panel.draw_line(Vector2(2, 2), Vector2(2, edge - 2), ink, 2.)
	for i: int in cuts:
		var at := Vector2(4, edge * .5 + 4 * (i - (cuts - 1) * .5))
		panel.draw_line(at + Vector2(0, 2), at + Vector2(6, -2), ink, 2., true)


static func _crest(bar: ProgressBar, id: StringName) -> void:
	var ink := bar.get_theme_color(&"text", &"Palette")
	var dark := bar.get_theme_color(&"backdrop", &"Palette")
	var gold := bar.get_theme_color(&"accent", &"Palette")
	var box := Rect2(Vector2.ZERO, bar.size)
	bar.draw_rect(box.grow(1.), dark, false, 2.)
	for i: int in range(1, 4):
		var at := Vector2(bar.size.x * i * .25, 0)
		bar.draw_line(at, at + Vector2(0, bar.size.y), dark, 2.)
		bar.draw_line(at, at + Vector2(0, 4), ink, 2.)
	# Alongside the title, within the width of the health bar.
	bar.draw_set_transform(Vector2(18, -16))
	var badge := PackedVector2Array(
		[Vector2(-16, -14), Vector2(16, -14), Vector2(16, 6), Vector2(0, 15), Vector2(-16, 6)]
	)
	bar.draw_colored_polygon(badge, dark)
	badge.append(badge[0])
	bar.draw_polyline(badge, gold, 2., true)
	match id:
		&"den_mother_bar":
			bar.draw_circle(Vector2(0, 2), 5, ink)
			for side: int in [-1, 1]:
				bar.draw_polyline(
					[Vector2(0, -4), Vector2(7 * side, -8), Vector2(10 * side, 2)], ink, 2.5, true
				)
		&"foreman_bar":
			bar.draw_set_transform(Vector2(18, -16), -.65)
			bar.draw_rect(Rect2(-8, -9, 16, 7), ink)
			bar.draw_rect(Rect2(-2, -2, 4, 11), ink)
		&"roost_bar":
			for side: int in [-1, 1]:
				bar.draw_colored_polygon(
					[Vector2(0, 8), Vector2(12 * side, -9), Vector2(3 * side, -5)], ink
				)
		&"deep_choir_bar":
			for i: int in range(-1, 2):
				bar.draw_rect(Rect2(i * 7 - 2, -10 + absi(i) * 5, 4, 17 - absi(i) * 7), ink)
		&"gavel_bar":
			for i: int in 4:
				var tip := Vector2.from_angle(PI * .5 * i + .785) * 10
				bar.draw_line(Vector2.ZERO, tip, ink, 2.)
				bar.draw_circle(tip, 3.3, ink)
			bar.draw_circle(Vector2.ZERO, 4., gold)
	bar.draw_set_transform(Vector2.ZERO)
