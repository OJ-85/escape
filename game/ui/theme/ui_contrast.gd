class_name UiContrast
extends RefCounted
## High contrast: solid panels with a clear edge, and no grey text. Changes the theme of the
## whole game, and remembers the usual look to go back to it.

const SETTING: StringName = &"setting.accessibility.high_contrast"
const TEXT: Color = Color.WHITE
const MUTED: Color = Color(0.86, 0.86, 0.82)
const ACCENT: Color = Color(1.0, 0.82, 0.4)
const EDGE: Color = Color(0.8, 0.8, 0.78)
## The theme types whose panels lie over the game or the menus.
const PANELS: Array[StringName] = [&"HudPanel", &"ToastPanel", &"PanelContainer", &"DialogPanel"]
## Greyer or darker than this counts as muted.
const MUTED_BELOW: float = 0.7
const STRENGTH: float = 0.3

static var _colours: Dictionary[String, Color] = {}
static var _panels: Dictionary[StringName, StyleBox] = {}


static func apply(is_on: bool) -> void:
	var theme: Theme = ThemeDB.get_project_theme()
	var is_raised: bool = not _colours.is_empty()
	if theme == null:
		return
	if not is_raised:
		UiSkin.apply(theme, not is_on)
	if is_on == is_raised:
		return
	if is_on:
		_raise(theme)
	else:
		_restore(theme)
		UiSkin.apply(theme, true)


static func _raise(theme: Theme) -> void:
	for type: String in theme.get_color_type_list():
		for id: String in theme.get_color_list(type):
			var usual: Color = theme.get_color(id, type)
			_colours["%s/%s" % [type, id]] = usual
			theme.set_color(id, type, _clear(id, usual))
	for type: StringName in PANELS:
		var usual: StyleBoxFlat = theme.get_stylebox(&"panel", type) as StyleBoxFlat
		_panels[type] = usual
		var solid: StyleBoxFlat = usual.duplicate() as StyleBoxFlat
		solid.bg_color = Color.BLACK
		solid.border_color = ACCENT if usual.border_width_left >= 4 else EDGE
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			solid.set_border_width(side, maxi(usual.get_border_width(side), 2))
		theme.set_stylebox(&"panel", type, solid)


static func _restore(theme: Theme) -> void:
	for path: String in _colours:
		theme.set_color(path.get_slice("/", 1), path.get_slice("/", 0), _colours[path])
	for type: StringName in _panels:
		theme.set_stylebox(&"panel", type, _panels[type])
	_colours.clear()
	_panels.clear()


## Text and lines only. Red stays red, and the dark of a background stays dark.
static func _clear(id: String, usual: Color) -> Color:
	if id in ["backdrop", "panel", "danger", "infection"]:
		return usual
	if usual.s > STRENGTH:
		return Color(ACCENT, usual.a)
	return Color(TEXT if usual.v >= MUTED_BELOW else MUTED, maxf(usual.a, 0.7))
