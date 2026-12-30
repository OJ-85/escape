class_name EndingSummaryScreen
extends UiScreen
## The last page of a run: what it is called, how it went, and where to go from here. Entries of
## the slot `run_summary` add to how it went.

const WIDTH: float = 900.0
const SLOT: StringName = &"run_summary"

var _outcome: EscapeOutcome = null
var _ways_on: VBoxContainer = UiKit.column(14)


static func create(outcome: EscapeOutcome) -> EndingSummaryScreen:
	var screen: EndingSummaryScreen = EndingSummaryScreen.new()
	screen.screen_id = &"ending_summary"
	screen.can_go_back = false
	screen._outcome = outcome
	return screen


## Weekly saves of the run that an ending without escape offers, the newest first.
func resumable() -> Array[SaveInfo]:
	var result: Array[SaveInfo] = []
	var def: EndingDef = EndingDef.find(_outcome.ending_id)
	var saves: SaveFiles = Services.save as SaveFiles
	if def == null or not def.resume or saves == null:
		return result
	var slot: StringName = (Services.other(&"flow") as FlowService).current_slot
	for save: SaveInfo in saves.saves_of(slot):
		if save.kind == SaveInfo.KEEPSAKE and not save.damaged:
			result.append(save)
	return result


static func has_credits(outcome: EscapeOutcome) -> bool:
	var def: EndingDef = EndingDef.find(outcome.ending_id)
	return def != null and def.is_way_out() and not def.resume


## Opens a save from here. The flow only goes from an ending to the menu, so it passes through.
## Static, because this screen is freed on the way.
static func resume(id: StringName) -> void:
	var flow: FlowService = Services.other(&"flow") as FlowService
	await flow.open_menu()
	await flow.load_save(id)


func _build() -> void:
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_child(centre)
	var column: VBoxContainer = UiKit.column(14)
	column.custom_minimum_size.x = WIDTH
	centre.add_child(column)
	column.add_child(_wrapped(UiKit.label(_title(), UiKit.TITLE)))
	for line: String in _facts():
		column.add_child(_wrapped(UiKit.plain_label(line)))
	Extensions.attach(SLOT, column)
	var gap: Control = Control.new()
	gap.custom_minimum_size.y = 24.0
	column.add_child(gap)
	column.add_child(_ways_on)
	for save: SaveInfo in resumable():
		var button: Button = UiKit.button("", resume.bind(save.id), UiKit.LIST_BUTTON)
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.text = Localization.text(&"escape.ending.resume", {"day": save.day})
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_ways_on.add_child(button)
	var next: String = "escape.ending.%s" % ("next" if has_credits(_outcome) else "menu")
	var leave: Button = UiKit.button(next, close, UiKit.LIST_BUTTON)
	leave.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_ways_on.add_child(leave)


## What was added above may have buttons too, but going on comes first.
func _first_focus() -> Control:
	return UiKit.first_focus(_ways_on)


## An ending without a definition may still have a name.
func _title() -> StringName:
	var def: EndingDef = EndingDef.find(_outcome.ending_id)
	if def != null and def.title_key != &"":
		return def.title_key
	var key: StringName = StringName("ending.%s.title" % _outcome.ending_id)
	return key if Localization.has_key(key) else &"flow.ending.title"


func _facts() -> Array[String]:
	var lines: Array[String] = [Localization.text(&"flow.ending.days", {"days": _outcome.day})]
	var def: EndingDef = EndingDef.find(_outcome.ending_id)
	if def == null or not def.escaped:
		return lines
	var saved: Dictionary = {"count": _outcome.survivors.size()}
	lines.append(Localization.text(&"escape.ending.survivors", saved))
	var pallor: StringName = &"carrier" if _outcome.is_carrier else &"clean"
	lines.append(Localization.text(StringName("escape.ending.%s" % pallor)))
	lines.append(Localization.text(StringName("escape.ending.fate.%s" % _outcome.cauterize)))
	return lines


func _wrapped(label: Label) -> Label:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
