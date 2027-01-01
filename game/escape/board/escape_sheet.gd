class_name EscapeSheet
extends PanelContainer
## The paper on the escape board that tells about one route.

const INK: Color = Color(0.13, 0.105, 0.075)
const FADED: Color = Color(0.13, 0.105, 0.075, 0.9)
const FOCUS: Color = Color(0.95, 0.78, 0.42)
const DONE: String = "✓"
const OPEN: String = "–"
const MARK_WIDTH: float = 28.0

var _lines: VBoxContainer = UiKit.column(14)
var _scroll := UiPageScreen.scroll_list(_lines)


## Paper for a button, with a border that shows the focus.
static func make_paper(button: Button, route: StringName) -> void:
	var photo := photograph(route)
	if Assets.has(photo):
		button.icon = Assets.texture(photo)
		button.expand_icon = true
		button.add_theme_constant_override(&"icon_max_width", 76)
		button.add_theme_constant_override(&"h_separation", 16)
		button.custom_minimum_size.y = 120
	for part: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		button.add_theme_stylebox_override(part, clipping(22))
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = FOCUS
	ring.set_border_width_all(5)
	button.add_theme_stylebox_override(&"focus", ring)
	for colour: StringName in [
		&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color"
	]:
		button.add_theme_color_override(colour, INK)


static func state_key(state: StringName) -> StringName:
	return StringName("escape.state.%s" % state)


func _init() -> void:
	add_theme_stylebox_override(&"panel", clipping(44))
	_scroll.add_child(UiStickScroll.new())
	add_child(_scroll)


func show_route(escape: EscapeSystem, def: RouteDef) -> void:
	_scroll.scroll_vertical = 0
	for old: Node in _lines.get_children():
		_lines.remove_child(old)
		old.queue_free()
	_lines.add_child(_text(Localization.text(def.name_key), UiKit.HEADING))
	_lines.add_child(_text(Localization.text(def.plan_key)))
	var met: int = (
		def
		. needs
		. filter(func(need: RouteRequirement) -> bool: return escape.is_met(def.id, need))
		. size()
	)
	var counts: Dictionary = {"done": met, "all": def.needs.size()}
	_lines.add_child(_text(Localization.text(&"escape.board.needs", counts), UiKit.STRONG))
	if escape.is_too_late(def.id):
		var times: Dictionary = {
			"hours": ceili(escape.hours_needed(def.id)),
			"left": maxi(floori(escape.clock.hours_left()), 0),
		}
		_lines.add_child(_text(Localization.text(&"escape.board.too_late", times), UiKit.STRONG))
	for need: RouteRequirement in def.needs:
		_lines.add_child(_need_line(escape, def, need))


func _need_line(escape: EscapeSystem, def: RouteDef, need: RouteRequirement) -> Control:
	var is_met: bool = escape.is_met(def.id, need)
	var line: HBoxContainer = UiKit.row(12)
	var mark: Label = _text(DONE if is_met else OPEN, UiKit.STRONG)
	mark.autowrap_mode = TextServer.AUTOWRAP_OFF
	mark.custom_minimum_size.x = MARK_WIDTH
	mark.size_flags_horizontal = Control.SIZE_FILL
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	line.add_child(mark)
	var words: VBoxContainer = UiKit.column(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	var text: String = Localization.text(need.text_key)
	if need.item != &"" and need.count > 1:
		text += "  %d/%d" % [escape.packed(def.id, need), need.count]
	words.add_child(_text(text))
	if is_met:
		line.modulate.a = 0.78
		return line
	var notes: Array[String] = [Localization.text(StringName("escape.kind.%s" % need.kind))]
	if need.hint_key != &"":
		notes.append(Localization.text(need.hint_key))
	if need.faction != &"":
		var faction: FactionDef = Content.registry(&"factions").get_def(need.faction) as FactionDef
		var who: Dictionary = {"faction": Localization.text(faction.name_key)}
		notes.append(Localization.text(&"escape.board.help", who))
	var note: Label = _text("  ·  ".join(notes), UiKit.CAPTION)
	note.add_theme_color_override(&"font_color", FADED)
	words.add_child(note)
	return line


func _text(text: String, variation: StringName = &"") -> Label:
	var label: Label = UiKit.plain_label(text, variation)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override(&"font_color", INK)
	return label


static func photograph(route: StringName) -> StringName:
	if route == &"route.signal":
		# This is the one photograph kept for the demo.
		return &"sprite.plates.signal.photo"
	return StringName("sprite.%s.photo" % String(route).replace("route.", "plates."))


static func clipping(margin: int) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = Assets.texture(&"sprite.plates.clipping")
	style.set_content_margin_all(margin)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, 52 if side in [SIDE_TOP, SIDE_RIGHT] else 30)
	return style
