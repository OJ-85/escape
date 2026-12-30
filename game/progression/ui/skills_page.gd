class_name SkillsPage
extends HBoxContainer
## The page of the pause menu with the three trees. Each shows its level and its perks, and a
## perk is learned by pressing it.

const GAP: int = 40
const BAR_HEIGHT: float = 10.0
const CARD_HEIGHT: float = 104.0
const FADED: float = 0.45

var _system: ProgressionSystem = null
var _cards: Dictionary[StringName, Button] = {}
var _columns: Dictionary[StringName, VBoxContainer] = {}


func _ready() -> void:
	add_theme_constant_override(&"separation", GAP)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_system = ProgressionSystem.current(get_tree())
	if _system == null:
		return
	for tree: StringName in ProgressionSystem.TREES:
		var column: VBoxContainer = UiKit.column(10)
		var scroll: ScrollContainer = UiPageScreen.scroll_list(column)
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(scroll)
		_columns[tree] = column
	refresh()


func card_of(perk_id: StringName) -> Button:
	return _cards.get(perk_id)


func refresh() -> void:
	_cards.clear()
	for tree: StringName in _columns:
		var column: VBoxContainer = _columns[tree]
		for old: Node in column.get_children():
			column.remove_child(old)
			old.queue_free()
		_fill(column, tree)


func _fill(column: VBoxContainer, tree: StringName) -> void:
	var level: int = _system.level_of(tree)
	var progress: Vector2 = _system.progress_in(tree)
	column.add_child(UiColumnHeading.create(tr("progression.tree." + tree)))
	column.add_child(_wrapped(UiKit.label("progression.tree.%s.from" % tree, UiKit.CAPTION)))
	column.add_child(_text(&"progression.level", {"level": level}, UiKit.STRONG))
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = BAR_HEIGHT
	bar.max_value = 1.0
	bar.value = progress.x / progress.y if progress.y > 0.0 else 1.0
	column.add_child(bar)
	if progress.y > 0.0:
		var values: Dictionary = {"have": floori(progress.x), "need": roundi(progress.y)}
		column.add_child(_text(&"progression.level.next", values, UiKit.CAPTION))
	else:
		column.add_child(_wrapped(UiKit.label("progression.level.last", UiKit.CAPTION)))
	for at_level: int in range(1, ProgressionSystem.level_costs().size() + 1):
		var perks: Array[PerkDef] = PerkDef.at(tree, at_level)
		if perks.is_empty():
			continue
		column.add_child(_text(_heading_of(perks), {"level": at_level}, UiKit.SECTION))
		for perk: PerkDef in perks:
			column.add_child(_card(perk))


func _heading_of(perks: Array[PerkDef]) -> StringName:
	if perks.any(func(perk: PerkDef) -> bool: return _system.has_perk(perk.id)):
		return &"progression.chosen"
	if _system.problem_with(perks[0]) == &"":
		return &"progression.choose"
	return &"progression.locked"


## Those that cannot be learned keep the focus, so that they can be read with a gamepad.
func _card(perk: PerkDef) -> Button:
	var card: Button = UiKit.button("", _press.bind(perk))
	card.custom_minimum_size.y = CARD_HEIGHT
	var margins: MarginContainer = UiKit.margins(18, 10)
	margins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lines: VBoxContainer = UiKit.column(2)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	margins.add_child(lines)
	var title: Label = _wrapped(UiKit.label(perk.name_key, UiKit.STRONG))
	if _system.has_perk(perk.id):
		title.add_theme_color_override(&"font_color", get_theme_color(&"accent", &"Palette"))
	elif _system.problem_with(perk) != &"":
		lines.modulate.a = FADED
	lines.add_child(title)
	lines.add_child(_wrapped(UiKit.label(perk.desc_key, UiKit.CAPTION)))
	card.add_child(margins)
	# A button does not grow with what lies on it.
	margins.minimum_size_changed.connect(
		func() -> void:
			card.custom_minimum_size.y = maxf(CARD_HEIGHT, margins.get_combined_minimum_size().y)
	)
	_cards[perk.id] = card
	return card


func _press(perk: PerkDef) -> void:
	var problem: StringName = _system.problem_with(perk)
	if problem != &"":
		Services.audio.play_ui(&"sfx.ui.error")
		Events.ui.toast_requested.emit(problem, {})
		return
	var question: UiConfirm = UiConfirm.create(perk.name_key, perk.desc_key, &"progression.take")
	question.confirmed.connect(_learn.bind(perk))
	_screen().push(question)


func _learn(perk: PerkDef) -> void:
	_system.take_perk(perk.id)
	refresh()
	card_of(perk.id).grab_focus.call_deferred()


func _screen() -> UiScreen:
	var node: Node = get_parent()
	while not node is UiScreen:
		node = node.get_parent()
	return node as UiScreen


func _text(key: StringName, values: Dictionary, variation: StringName) -> Label:
	return _wrapped(UiKit.plain_label(Localization.text(key, values), variation))


func _wrapped(label: Label) -> Label:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
