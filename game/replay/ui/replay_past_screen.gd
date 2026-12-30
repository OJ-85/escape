class_name ReplayPastScreen
extends UiPageScreen
## Every way out on every difficulty, and the runs that are over. An entry of the main menu,
## once there is a run to show.

const WIDTH: float = 1180.0
const FIRST_WIDTH: float = 200.0
const ROW_GAP: int = 12
const COLUMN_GAP: int = 36


func _init() -> void:
	super()
	screen_id = &"replay_past"
	title_key = &"replay.past.title"


func is_available() -> bool:
	return not ReplayService.current().archive.runs().is_empty()


## The table stays in view, because a gamepad has nothing in it to scroll to.
func _body() -> Control:
	var page: VBoxContainer = UiKit.column(20)
	page.add_child(_routes())
	page.add_child(UiKit.label("replay.past.runs", UiKit.SECTION))
	var rows: VBoxContainer = UiKit.column(8)
	rows.custom_minimum_size.x = WIDTH
	rows.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for run: ReplayRun in ReplayService.current().archive.runs():
		var about: String = "%s   %s" % [ReplayFacts.rules_of(run), ReplayFacts.playtime_of(run)]
		var open: Callable = func() -> void: push(ReplayRunScreen.create(run))
		rows.add_child(UiSlotsScreen.save_button(run.title(), about, open))
	var list: ScrollContainer = scroll_list(rows)
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(list)
	return page


## Mode by mode the earliest day, with the highest step of New Game Plus. The last column also
## knows the escapes from before the game kept this record.
func _routes() -> Control:
	var grid: GridContainer = GridContainer.new()
	grid.columns = RunMode.MODES.size() + 2
	grid.custom_minimum_size.x = WIDTH
	grid.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	grid.add_theme_constant_override(&"h_separation", COLUMN_GAP)
	grid.add_theme_constant_override(&"v_separation", ROW_GAP)
	_cell(grid, UiKit.label("replay.past.routes", UiKit.CAPTION), true)
	for mode: StringName in RunMode.MODES:
		_cell(grid, UiKit.label("progression.mode." + mode, UiKit.CAPTION))
	_cell(grid, UiKit.label("replay.past.times", UiKit.CAPTION))
	var archive: ReplayArchive = ReplayService.current().archive
	for def: EndingDef in EndingDef.ways_out():
		if not def.escaped:
			continue
		var id: StringName = def.short_id()
		var times: int = maxi(EndingRecord.current().times(id), archive.times_in_all(id))
		_cell(grid, UiKit.label(def.title_key if times > 0 else &"ways_out.unknown"), true)
		for mode: StringName in RunMode.MODES:
			_cell(grid, UiKit.plain_label(_best(archive, id, mode), UiKit.STRONG))
		_cell(grid, UiKit.plain_label(str(times) if times > 0 else "–"))
	return grid


func _best(archive: ReplayArchive, id: StringName, mode: StringName) -> String:
	if archive.times(id, mode) == 0:
		return "–"
	var text: String = Localization.text(&"replay.past.day", {"day": archive.best_day(id, mode)})
	var plus: int = archive.best_plus(id, mode)
	return text if plus == 0 else "%s (+%d)" % [text, plus]


func _cell(grid: GridContainer, label: Label, is_first: bool = false) -> void:
	if is_first:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = FIRST_WIDTH
	else:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	grid.add_child(label)
