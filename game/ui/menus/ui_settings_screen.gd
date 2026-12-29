class_name UiSettingsScreen
extends UiPageScreen
## Every setting that any feature defines in content/settings, one page per category, and the
## controls page.

const CATEGORIES: Array[StringName] = [
	&"gameplay", &"controls", &"video", &"audio", &"interface", &"accessibility"
]

var tabs: UiTabs = null


func _init() -> void:
	super._init()
	screen_id = &"settings"
	title_key = &"ui.settings.title"


## The settings of a category, in the order of their IDs.
static func defs_of(category: StringName) -> Array[SettingDef]:
	var result: Array[SettingDef] = []
	for def: ContentDef in Content.registry(&"settings").all():
		if (def as SettingDef).category == category:
			result.append(def as SettingDef)
	return result


## Shows the page of a category, if it has one.
func open_category(category: StringName) -> void:
	var index: int = _shown_categories().find(category)
	if index >= 0:
		tabs.open(index)


func close() -> void:
	if Settings.save_file() != OK:
		push_warning("The settings could not be saved")
	super.close()


func _body() -> Control:
	tabs = UiTabs.new()
	for category: StringName in _shown_categories():
		tabs.add_page(StringName("ui.category." + category), _page(category))
	return tabs


func _shown_categories() -> Array[StringName]:
	return CATEGORIES.filter(
		func(category: StringName) -> bool:
			return category == &"controls" or not defs_of(category).is_empty()
	)


func _page(category: StringName) -> Control:
	var defs: Array[SettingDef] = defs_of(category)
	var rows: VBoxContainer = UiKit.column(4)
	for def: SettingDef in defs:
		rows.add_child(UiSettingRow.create(def))
	if category == &"controls":
		return UiControlsPage.create(rows)
	var reset: Button = UiKit.button("ui.settings.reset", _reset.bind(defs))
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rows.add_child(_spacer())
	rows.add_child(reset)
	return scroll_list(rows)


func _spacer() -> Control:
	var space: Control = Control.new()
	space.custom_minimum_size.y = UiControlsPage.GAP
	return space


func _reset(defs: Array[SettingDef]) -> void:
	for def: SettingDef in defs:
		Settings.reset_to_default(def.id)
