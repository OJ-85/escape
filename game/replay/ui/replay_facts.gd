class_name ReplayFacts
extends VBoxContainer
## The numbers of one run in two columns, and its code with a button that copies it.

const GAP: int = 8
const COLUMN_GAP: int = 28
const METRES_PER_MILE: float = 1609.344

## In the order in which they are read, left to right.
const COUNTED: Array[StringName] = [
	ReplayStats.INFECTED,
	ReplayStats.PEOPLE,
	ReplayStats.SEARCHED,
	ReplayStats.CRAFTED,
	ReplayStats.DENS,
	ReplayStats.QUESTS,
	ReplayStats.DEATHS,
]

var run: ReplayRun = null


static func create(of: ReplayRun) -> ReplayFacts:
	var facts: ReplayFacts = ReplayFacts.new()
	facts.run = of
	return facts


## The difficulty with what was added to it, such as "Harsh, no deadline, New Game Plus 2".
static func rules_of(which: ReplayRun) -> String:
	var parts: PackedStringArray = [Localization.text(StringName("progression.mode." + which.mode))]
	if which.has_open_clock:
		parts.append(Localization.text(&"replay.rules.open_clock"))
	if which.plus > 0:
		parts.append(Localization.text(&"replay.rules.plus", {"step": which.plus}))
	return ", ".join(parts)


static func playtime_of(which: ReplayRun) -> String:
	return UiRun.playtime(which)


func _ready() -> void:
	add_theme_constant_override(&"separation", GAP)
	add_child(UiKit.plain_label(rules_of(run), UiKit.SECTION))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", COLUMN_GAP)
	grid.add_theme_constant_override(&"v_separation", GAP)
	add_child(grid)
	_add(grid, &"playtime", playtime_of(run))
	var way: Dictionary = {
		"miles": "%.1f" % (run.metres / METRES_PER_MILE), "km": "%.1f" % (run.metres / 1000.0)
	}
	_add(grid, &"distance", Localization.text(&"replay.fact.miles", way))
	for what: StringName in COUNTED:
		_add(grid, what, str(run.count(what)))
	_add(grid, &"perks", str(run.perks.size()))
	if not run.is_whole:
		var note: Label = UiKit.label("replay.run.partial", UiKit.CAPTION)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(note)
	_add_code()


func _add(grid: GridContainer, what: StringName, value: String) -> void:
	var about: Label = UiKit.label("replay.fact.%s" % what)
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(about)
	var number: Label = UiKit.plain_label(value, UiKit.STRONG)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(number)


func _add_code() -> void:
	var line: HBoxContainer = UiKit.row(16)
	line.add_child(UiKit.label("replay.code"))
	line.add_child(UiKit.plain_label(run.code(), UiKit.STRONG))
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		line.add_child(UiKit.button("replay.code.copy", _copy))
	add_child(line)


func _copy() -> void:
	DisplayServer.clipboard_set(run.code())
	Events.ui.toast_requested.emit(&"replay.code.copied", {})
	for button: Node in find_children("*", "Button", true, false):
		(button as Button).text = "replay.code.copied"
