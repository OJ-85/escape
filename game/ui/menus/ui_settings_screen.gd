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


## The settings of a category, in the order that they ask for.
static func defs_of(category: StringName) -> Array[SettingDef]:
	var result: Array[SettingDef] = []
	for def: ContentDef in Content.registry(&"settings").all():
		var setting: UiSettingDef = def as UiSettingDef
		if setting.category == category and setting.is_offered(DisplayServer.get_screen_count()):
			result.append(setting)
	result.sort_custom(
		func(a: UiSettingDef, b: UiSettingDef) -> bool:
			return a.order < b.order if a.order != b.order else String(a.id) < String(b.id)
	)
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
		return UiControlsPage.create(rows, defs)
	var reset: Button = UiKit.button("ui.settings.reset", _reset.bind(defs))
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rows.add_child(_spacer())
	rows.add_child(reset)
	var page: VBoxContainer = UiKit.column(UiControlsPage.GAP)
	var list: ScrollContainer = scroll_list(rows)
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(list)
	page.add_child(_about_line(defs, rows))
	return page


## Says what the setting with the focus does. Below the list, where the eye can find it.
func _about_line(defs: Array[SettingDef], rows: VBoxContainer) -> Label:
	var about: Label = UiKit.plain_label("")
	for index: int in defs.size():
		var def: UiSettingDef = defs[index] as UiSettingDef
		# Asked each time, because the language may have changed.
		(rows.get_child(index) as UiRow).focused.connect(
			func() -> void:
				about.text = Localization.text(def.about_key()) if def.has_about() else ""
		)
	return about


func _spacer() -> Control:
	var space: Control = Control.new()
	space.custom_minimum_size.y = UiControlsPage.GAP
	return space


func _reset(defs: Array[SettingDef]) -> void:
	for def: SettingDef in defs:
		Settings.reset_to_default(def.id)
