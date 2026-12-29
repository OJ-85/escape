class_name ViralChoiceScreen
extends UiScreen
## Three mutations side by side, of which the player picks one.

const CARD_SIZE: Vector2 = Vector2(360.0, 200.0)
const CARD_MARGIN: int = 28
const GAP: int = 28
const SHADE: float = 0.78

var has_chosen: bool = false

var _viral: ViralLoad = null
var _state: StringName = &""


static func create(viral: ViralLoad) -> ViralChoiceScreen:
	var screen: ViralChoiceScreen = ViralChoiceScreen.new()
	screen.screen_id = &"viral_choice"
	screen._viral = viral
	screen._state = viral.pending_choice()
	return screen


func _build() -> void:
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(get_theme_color(&"backdrop", &"Palette"), SHADE)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_child(shade)
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_child(centre)
	var column: VBoxContainer = UiKit.column(GAP)
	centre.add_child(column)
	var title: Label = UiKit.label("viral.choice.title", UiKit.HEADING)
	title.add_theme_color_override(&"font_color", get_theme_color(&"infection", &"Palette"))
	column.add_child(title)
	var percent: int = ViralLoad.tuning().integer("states.%s.from" % _state)
	column.add_child(
		UiKit.plain_label(Localization.text(&"viral.choice.hint", {"percent": percent}))
	)
	var cards: HBoxContainer = UiKit.row(GAP)
	column.add_child(cards)
	for mutation: ViralMutationDef in ViralMutationDef.offered_by(_state):
		cards.add_child(_card(mutation))
	column.add_child(UiKit.button("viral.choice.later", close))
	column.add_child(UiPrompt.footer())


func _card(mutation: ViralMutationDef) -> Button:
	var card: Button = UiKit.button("", _pick.bind(mutation))
	card.custom_minimum_size = CARD_SIZE
	var margins: MarginContainer = UiKit.margins(CARD_MARGIN, CARD_MARGIN)
	margins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(margins)
	var lines: VBoxContainer = UiKit.column(14)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margins.add_child(lines)
	lines.add_child(UiKit.label(mutation.name_key, UiKit.SECTION))
	var words: Label = UiKit.label(mutation.desc_key)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lines.add_child(words)
	return card


func _pick(mutation: ViralMutationDef) -> void:
	_viral.choose(mutation)
	has_chosen = true
	close()
