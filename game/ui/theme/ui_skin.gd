class_name UiSkin
extends RefCounted
## Small, tileable nine-patches. Keep the original text margins and flat high
## contrast styles. Each surface is made once, even in a full inventory.

const PANELS := ["Panel", "PanelContainer", "DialogPanel"]
const STRIPS := ["VScrollBar", "HSlider"]
const TYPES := ["Button", "ListButton", "LineEdit", "TabButton", "RowPanel", "RowPanelFocused"]
const GOLD := Color("d3a959")
const IRON := Color("677375")

static var _original: Dictionary[String,StyleBox] = {}
static var _worked: Dictionary[String, StyleBoxTexture] = {}


static func apply(theme: Theme, textured: bool) -> void:
	if _original.is_empty():
		for kind: String in PANELS + STRIPS + TYPES:
			for state: String in theme.get_stylebox_list(kind):
				var style := theme.get_stylebox(state, kind)
				if state == "focus" and kind != "ListButton":
					continue
				if not style is StyleBoxFlat and kind != "TabButton":
					continue
				var path := kind + "/" + state
				_original[path] = style
				_worked[path] = _make(kind, state, style)
		if DisplayServer.get_name() != "headless":
			Input.set_custom_mouse_cursor(pointer(), Input.CURSOR_ARROW, Vector2(2, 2))
	for path: String in _original:
		var box: StyleBox = _worked[path] if textured else _original[path]
		theme.set_stylebox(path.get_slice("/", 1), path.get_slice("/", 0), box)


static func _make(kind: String, state: String, old: StyleBox) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	var strip := kind in STRIPS
	var image := Image.create(16 if strip else 120, 16 if strip else 64, false, Image.FORMAT_RGBA8)
	var flat := old as StyleBoxFlat
	var base := flat.bg_color if flat != null else Color("171b1c")
	if strip:
		_rail(image, base, kind == "VScrollBar", state.begins_with("grabber"))
	elif kind in PANELS:
		_paper(image, kind == "DialogPanel")
	elif kind in ["Button", "LineEdit"]:
		_stamp(image, base, flat.border_color)
	else:
		_paint(image, kind, state)
	style.texture = ImageTexture.create_from_image(image)
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, 2. if strip else 18.)
		style.set_content_margin(side, old.get_margin(side))
	return style


static func _paper(sheet: Image, dialog: bool) -> void:
	# Two folded strips at opposite corners leave the reading column free.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5031
	for y: int in sheet.get_height():
		for x: int in sheet.get_width():
			var edge := mini(mini(x, 119 - x), mini(y, 63 - y))
			var fold := mini(x + y, 182 - x - y)
			var colour := Color("171918").lerp(Color("252521"), rng.randf() * .68)
			if edge == 0:
				colour = Color("625a48")
			if dialog and y < 3:
				colour = GOLD
			if fold < 17 and fold >= 5:
				colour = Color("a08553").lerp(Color("524731"), rng.randf() * .66)
			elif fold < 4:
				colour.a = 0.
			elif edge == 3 and rng.randf() < .78:
				colour = Color("33332a")
			sheet.set_pixel(x, y, colour)


static func _stamp(sheet: Image, base: Color, rim: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5040
	for y: int in 64:
		var brush := rng.randf() * .019
		for x: int in 120:
			var edge := mini(mini(x, 119 - x), mini(y, 63 - y))
			var corner := mini(x, 119 - x) + mini(y, 63 - y)
			var ink := base.lightened(brush + rng.randf() * .018)
			if edge == 0 or corner == 5:
				ink = rim.lerp(IRON, rng.randf() * .36)
			elif edge == 1:
				ink = base.lightened(.11) if x == 1 or y == 1 else base.darkened(.64)
			elif edge == 3:
				ink = base.darkened(.32)
			if corner < 5:
				ink.a = 0.
			sheet.set_pixel(x, y, ink)
	# Rivets at the opposing ends of the die.
	for pin: Vector2i in [Vector2i(7, 7), Vector2i(111, 55)]:
		sheet.fill_rect(Rect2i(pin, Vector2i(3, 3)), Color("080b0c"))
		sheet.fill_rect(Rect2i(pin, Vector2i(2, 2)), IRON)


static func _paint(sheet: Image, kind: String, state: String) -> void:
	var tab := kind == "TabButton"
	var selected := state in ["pressed", "hover_pressed", "focus"] or kind == "RowPanelFocused"
	var tint := Color("382f20") if selected else Color("191e20")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5062
	for y: int in 64:
		for x: int in 120:
			var ink := tint.lightened(rng.randf() * .025)
			if tab:
				if y > 59:
					ink = GOLD if selected else IRON
				if y < 2:
					ink = tint.lightened(.15)
				if (119 - x) + y < 9:
					ink.a = 0.
			elif x < 5:
				ink = GOLD if selected else IRON
			elif x < 11 and selected and (x + y) % 8 < 3:
				ink = GOLD.darkened(.5)
			elif y == 0 or y == 63:
				ink = tint.lightened(.08)
			ink.a *= .94 if selected or tab else .6
			sheet.set_pixel(x, y, ink)


static func _rail(sheet: Image, base: Color, vertical: bool, grip: bool) -> void:
	sheet.fill(base)
	for i: int in 16:
		for j: int in 16:
			var mark := base
			if grip and (i + j) % 8 < 2:
				mark = base.darkened(.24)
			if j == 0:
				mark = base.lightened(.22)
			elif j == 15:
				mark = base.darkened(.35)
			sheet.set_pixel(j if vertical else i, i if vertical else j, mark)


static func pointer() -> ImageTexture:
	var sheet := Image.create(26, 32, false, Image.FORMAT_RGBA8)
	var tip := PackedVector2Array(
		[
			Vector2(2, 2),
			Vector2(21, 17),
			Vector2(13, 17),
			Vector2(18, 27),
			Vector2(14, 29),
			Vector2(9, 19),
			Vector2(3, 25)
		]
	)
	for y: int in 32:
		for x: int in 26:
			if Geometry2D.is_point_in_polygon(Vector2(x, y), tip):
				sheet.fill_rect(Rect2i(x - 2, y - 2, 5, 5), Color("0c0d0e"))
	for y: int in 32:
		for x: int in 26:
			if Geometry2D.is_point_in_polygon(Vector2(x, y), tip):
				sheet.set_pixel(x, y, GOLD if x + y > 27 else Color("fbf6e5"))
	return ImageTexture.create_from_image(sheet)
