class_name GuidePage
extends HBoxContainer
## The field guide, a page of the pause menu: chapters that open and close on the left, the
## entry in focus on the right.

const LIST_WIDTH: float = 460.0
const WIDEST: float = 0.36
const GAP: int = 48
const ICON: int = 44
const BIG_ICON: float = 128.0
const FEET: float = 3.281
## Chapters whose entries are definitions in content/guide.
const WRITTEN: Array[StringName] = [&"basics", &"infected", &"people"]
## Chapters of things that the player has carried.
const THINGS: Array[StringName] = [
	&"weapons", &"mods", &"supplies", &"materials", &"gear", &"papers"
]
const CHAPTER_OF: Dictionary[StringName, StringName] = {
	&"weapon": &"weapons",
	&"throwable": &"weapons",
	&"ammo": &"weapons",
	&"consumable": &"supplies",
	&"material": &"materials",
	&"gear": &"gear",
	&"tool": &"gear",
	&"quest": &"papers",
}

var _book: GuideLog = null
var _open: StringName = GuideEntryDef.BASICS
var _headings: Dictionary[StringName, Button] = {}
var _rows: Dictionary[StringName, VBoxContainer] = {}
var _list: VBoxContainer = UiKit.column(4)
var _detail: VBoxContainer = UiKit.column(12)


func _ready() -> void:
	add_theme_constant_override(&"separation", GAP)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left: ScrollContainer = UiPageScreen.scroll_list(_list)
	left.custom_minimum_size.x = LIST_WIDTH
	add_child(left)
	var right: ScrollContainer = UiPageScreen.scroll_list(_detail)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(UiStickScroll.new())
	add_child(right)
	# With large text on a small screen the list makes room for the entry.
	resized.connect(func() -> void: left.custom_minimum_size.x = minf(LIST_WIDTH, size.x * WIDEST))
	_book = GuideLog.current(get_tree())
	for chapter: StringName in WRITTEN + THINGS:
		_add_chapter(chapter)
		if _book != null and _book.has_unread(chapter):
			_open = chapter
	_show_open()
	visibility_changed.connect(_on_visibility_changed)


## The chapter that an item belongs to.
static func chapter_of(item: ItemDef) -> StringName:
	if item.has_tag(&"blueprint"):
		return &"papers"
	if item.has_tag(&"weapon_mod"):
		return &"mods"
	return CHAPTER_OF[item.category]


func heading_of(chapter: StringName) -> Button:
	return _headings.get(chapter)


func entries_of(chapter: StringName) -> Array[Node]:
	return _rows[chapter].get_children()


# --- The list


func _add_chapter(chapter: StringName) -> void:
	var heading: Button = _button("", _toggle.bind(chapter))
	heading.add_theme_font_override(&"font", get_theme_font(&"font", UiKit.STRONG))
	_headings[chapter] = heading
	_list.add_child(heading)
	var rows: VBoxContainer = UiKit.column(4)
	_rows[chapter] = rows
	_list.add_child(rows)


## The tabs give the focus to the first heading, but somebody who comes here wants to read.
func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		_show_open()


func open_chapter(chapter: StringName) -> void:
	_open = chapter
	_show_open()


func _toggle(chapter: StringName) -> void:
	open_chapter(&"" if _open == chapter else chapter)


func _show_open() -> void:
	for chapter: StringName in _rows:
		var rows: VBoxContainer = _rows[chapter]
		for old: Node in rows.get_children():
			rows.remove_child(old)
			old.queue_free()
		if chapter in WRITTEN:
			_fill_written(chapter, rows)
		else:
			_fill_things(chapter, rows)
		rows.visible = chapter == _open
	_clear()
	if _open == &"":
		return
	var first: Button = null
	if _rows[_open].get_child_count() > 0:
		first = _rows[_open].get_child(0) as Button
	if first == null:
		_add_text(Localization.text(&"guide.empty"))
	elif is_visible_in_tree():
		_focus_first.call_deferred()


## Deferred, and by then the list may have been filled again.
func _focus_first() -> void:
	if is_visible_in_tree() and _open != &"" and _rows[_open].get_child_count() > 0:
		(_rows[_open].get_child(0) as Button).grab_focus()


func _fill_written(chapter: StringName, rows: VBoxContainer) -> void:
	var all: Array[GuideEntryDef] = GuideEntryDef.of_chapter(chapter)
	var known: Array[GuideEntryDef] = all.filter(
		func(entry: GuideEntryDef) -> bool:
			return entry.enemies.is_empty() or (_book != null and _book.knows(entry))
	)
	var values: Dictionary = {"have": known.size(), "all": all.size()}
	_name_heading(chapter, &"guide.count_of", values, chapter != GuideEntryDef.BASICS)
	if chapter != _open:
		return
	for entry: GuideEntryDef in known:
		var title: String = Localization.text(entry.title_key)
		var is_new: bool = _book != null and _book.is_unread(entry.id)
		var text: String = Localization.text(&"guide.unread", {"title": title}) if is_new else title
		var button: Button = _button(text, _show_entry.bind(entry))
		button.focus_entered.connect(_show_entry.bind(entry))
		button.focus_exited.connect(func() -> void: button.text = title)
		rows.add_child(button)


func _fill_things(chapter: StringName, rows: VBoxContainer) -> void:
	var things: Array[ItemDef] = []
	for id: StringName in _book.items() if _book != null else ([] as Array[StringName]):
		var item: ItemDef = Content.items.get_def(id) as ItemDef
		if chapter_of(item) == chapter:
			things.append(item)
	_name_heading(chapter, &"guide.count", {"have": things.size()}, not things.is_empty())
	if chapter != _open:
		return
	things.sort_custom(
		func(a: ItemDef, b: ItemDef) -> bool:
			return Localization.text(a.name_key) < Localization.text(b.name_key)
	)
	for item: ItemDef in things:
		var button: Button = _button(Localization.text(item.name_key), _show_item.bind(item))
		button.icon = Assets.texture(item.icon)
		button.expand_icon = true
		button.custom_minimum_size.y = ICON + 16.0
		button.add_theme_constant_override(&"icon_max_width", ICON)
		button.focus_entered.connect(_show_item.bind(item))
		rows.add_child(button)


func _name_heading(
	chapter: StringName, key: StringName, values: Dictionary, has_count: bool
) -> void:
	var title: String = Localization.text(StringName("guide.chapter." + chapter))
	values["title"] = title
	_headings[chapter].text = Localization.text(key, values) if has_count else title


func _button(text: String, action: Callable) -> Button:
	var button: Button = UiKit.button(text, action)
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return button


# --- The entry in focus


func _show_entry(entry: GuideEntryDef) -> void:
	_clear()
	(_detail.get_parent().get_parent() as ScrollContainer).scroll_vertical = 0
	if _book != null:
		_book.read(entry.id)
	_add_heading(Localization.text(entry.title_key))
	if not entry.enemies.is_empty():
		_detail.add_child(GuidePortrait.create(entry.enemy()))
	_add_text(Localization.text(entry.text_key))
	if entry.tip_key != &"":
		_detail.add_child(UiKit.label("guide.tip", UiKit.SECTION))
		_add_text(Localization.text(entry.tip_key))
	if not entry.actions.is_empty():
		_detail.add_child(UiKit.label("guide.buttons", UiKit.SECTION))
	for action: StringName in entry.actions:
		var prompt: UiPrompt = UiPrompt.create(action, StringName("ui.action." + action))
		_detail.add_child(prompt)
	if not entry.enemies.is_empty() and _book != null:
		_add_measure(entry)


func _add_measure(entry: GuideEntryDef) -> void:
	_detail.add_child(UiKit.label("guide.measure", UiKit.SECTION))
	var kills: int = _book.kills_of(entry)
	if not _book.is_studied(entry):
		var left: int = entry.kills_to_study() - kills
		_add_text(Localization.text(&"guide.measure.more", {"count": left}))
		return
	for line: String in measure_of(entry):
		_add_text(line)
	_add_text(Localization.text(&"guide.killed", {"count": kills}))


## The strength of an enemy in words that mean something to somebody who has to face it.
static func measure_of(entry: GuideEntryDef) -> PackedStringArray:
	var enemy: EnemyDef = entry.enemy()
	var lines: PackedStringArray = []
	lines.append(Localization.text(&"guide.health", {"value": roundi(enemy.health)}))
	# People strike and shoot with weapons, which have numbers of their own.
	if enemy.team == &"infected":
		lines.append(Localization.text(&"guide.damage", {"value": roundi(enemy.attack_damage)}))
	var feet: int = roundi(enemy.sight_range_m * FEET / 5.0) * 5
	lines.append(Localization.text(&"guide.sight", {"feet": feet}))
	if not entry.stands:
		lines.append(Localization.text(_speed_key(enemy.chase_speed_mps)))
	return lines


static func _speed_key(speed: float) -> StringName:
	var player: TuningTable = Content.tuning(&"player")
	for pace: String in ["walk", "jog", "sprint"]:
		if speed < player.number(pace + ".speed_mps"):
			return StringName("guide.speed." + pace)
	return &"guide.speed.none"


func _show_item(item: ItemDef) -> void:
	_clear()
	_add_heading(Localization.text(item.name_key))
	var picture: TextureRect = TextureRect.new()
	picture.texture = Assets.texture(item.icon)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.custom_minimum_size = Vector2.ONE * BIG_ICON
	picture.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_detail.add_child(picture)
	var facts: String = ItemFacts.line_of(ItemStack.create(item.id, 1))
	if facts != "":
		_detail.add_child(UiKit.plain_label(facts, UiKit.STRONG))
	_add_text(Localization.text(item.desc_key))
	_add_names("guide.used_for", GuideRecipes.uses_of(get_tree(), item.id))
	_add_names("guide.made_from", GuideRecipes.materials_of(get_tree(), item.id))


func _add_names(title_key: String, names: PackedStringArray) -> void:
	if names.is_empty():
		return
	_detail.add_child(UiKit.label(title_key, UiKit.SECTION))
	_add_text(", ".join(names))


func _add_heading(text: String) -> void:
	var heading: Label = UiKit.plain_label(text, UiKit.HEADING)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD
	_detail.add_child(heading)


func _add_text(text: String) -> void:
	var label: Label = UiKit.plain_label(text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(label)


func _clear() -> void:
	for old: Node in _detail.get_children():
		_detail.remove_child(old)
		old.queue_free()
