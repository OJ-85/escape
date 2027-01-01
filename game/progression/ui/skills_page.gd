class_name SkillsPage
extends VBoxContainer
## One shared scroll keeps levels aligned between trees. The description stays
## pinned so a focus change never needs another scroll to read the effect.

const GAP := 30
var _system: ProgressionSystem
var _cards: Dictionary[StringName,Button] = {}
var _heads: HBoxContainer
var _steps: VBoxContainer
var _scroll: ScrollContainer
var _name: Label
var _effect: Label
var _status: Label


func _ready() -> void:
	add_theme_constant_override(&"separation", 12)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_system = ProgressionSystem.current(get_tree())
	if _system == null:
		return
	_heads = UiKit.row(GAP)
	_steps = UiKit.column(0)
	_name = UiKit.plain_label("", UiKit.SECTION)
	_effect = UiKit.plain_label("")
	_status = UiKit.plain_label("", UiKit.STRONG)
	var inset := UiKit.margins(0, 0)
	inset.add_theme_constant_override(&"margin_right", 32)
	inset.add_child(_heads)
	add_child(inset)
	_scroll = UiPageScreen.scroll_list(_steps)
	var edges := _steps.get_parent() as MarginContainer
	edges.add_theme_constant_override(&"margin_top", 4)
	edges.add_theme_constant_override(&"margin_bottom", 4)
	_scroll.resized.connect(_keep_focus, CONNECT_DEFERRED)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_scroll)
	var panel := PanelContainer.new()
	var row := UiKit.row(GAP)
	var words := UiKit.column(2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(_wrapped(_name))
	words.add_child(_wrapped(_effect))
	row.add_child(words)
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.add_theme_color_override(&"font_color", get_theme_color(&"accent", &"Palette"))
	row.add_child(_status)
	panel.add_child(row)
	add_child(panel)
	refresh()


func card_of(perk_id: StringName) -> Button:
	return _cards.get(perk_id)


func refresh() -> void:
	_cards.clear()
	for container: Container in [_heads, _steps]:
		for old: Node in container.get_children():
			container.remove_child(old)
			old.queue_free()
	for tree: StringName in ProgressionSystem.TREES:
		_heads.add_child(_header(tree))
	var count := ProgressionSystem.level_costs().size()
	var above: Array[Button] = []
	for level: int in range(1, count + 1):
		var row := UiKit.row(GAP)
		var across: Array[Button] = []
		_steps.add_child(row)
		for tree: StringName in ProgressionSystem.TREES:
			var perks := PerkDef.at(tree, level)
			var fork := SkillFork.new(tree, level, _system.level_of(tree) >= level, level == count)
			row.add_child(fork)
			if perks.size() != 2:
				continue
			for i: int in perks.size():
				if _system.has_perk(perks[i].id):
					fork.taken = i
			fork.pair(_card(perks[0]), _card(perks[1]))
			for perk: PerkDef in perks:
				across.append(card_of(perk.id))
		_link(across, above)
		above = across
	if not _cards.is_empty():
		_describe(PerkDef.by_id(_cards.keys()[0]))


# Automatic focus search can jump up to a partially visible choice in
# another row. Neighbours here follow level and tree even when clipped.
func _link(across: Array[Button], above: Array[Button]) -> void:
	for i: int in across.size():
		var card := across[i]
		if i > 0:
			card.focus_neighbor_left = card.get_path_to(across[i - 1])
			across[i - 1].focus_neighbor_right = across[i - 1].get_path_to(card)
		if i < above.size():
			card.focus_neighbor_top = card.get_path_to(above[i])
			above[i].focus_neighbor_bottom = above[i].get_path_to(card)


func _header(tree: StringName) -> VBoxContainer:
	var box := UiKit.column(3)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line := UiKit.row(8)
	var title := UiColumnHeading.create(tr("progression.tree." + tree))
	title.theme_type_variation = UiKit.SECTION
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(title)
	var number := _text(&"progression.level", {"level": _system.level_of(tree)}, UiKit.CAPTION)
	number.autowrap_mode = TextServer.AUTOWRAP_OFF
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(number)
	box.add_child(line)
	var progress := _system.progress_in(tree)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 8
	bar.max_value = 1
	bar.value = progress.x / progress.y if progress.y > 0 else 1.0
	box.add_child(bar)
	if progress.y > 0:
		box.add_child(
			_text(
				&"progression.level.next",
				{"have": floori(progress.x), "need": roundi(progress.y)},
				UiKit.CAPTION
			)
		)
	else:
		box.add_child(_wrapped(UiKit.label("progression.level.last", UiKit.CAPTION)))
	box.add_child(_wrapped(UiKit.label("progression.tree.%s.from" % tree, UiKit.CAPTION)))
	return box


func _card(perk: PerkDef) -> Button:
	var card := UiKit.button("", _press.bind(perk))
	card.flat = true
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 162
	card.add_theme_stylebox_override(&"hover", StyleBoxEmpty.new())
	var face := UiKit.margins(2, 14)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lines := UiKit.column(3)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stamp := TextureRect.new()
	stamp.texture = Assets.texture(StringName(String(perk.id).replace("perk.", "icon.perks.")))
	stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	stamp.custom_minimum_size.y = SkillFork.STAMP
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_child(stamp)
	var title := _wrapped(UiKit.label(perk.name_key, UiKit.CAPTION))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lines.add_child(title)
	face.add_child(lines)
	card.add_child(face)
	var chosen := _system.has_perk(perk.id)
	if chosen:
		title.add_theme_color_override(&"font_color", get_theme_color(&"accent", &"Palette"))
	elif _system.problem_with(perk) != &"":
		stamp.modulate.a = .62
		title.add_theme_color_override(&"font_color", get_theme_color(&"muted", &"Palette"))
	face.minimum_size_changed.connect(
		func() -> void: card.custom_minimum_size.y = maxf(162, face.get_combined_minimum_size().y)
	)
	card.focus_entered.connect(_describe.bind(perk))
	card.focus_entered.connect(_keep_focus, CONNECT_DEFERRED)
	card.accessibility_name = tr(perk.name_key)
	card.accessibility_description = tr(perk.desc_key)
	_cards[perk.id] = card
	return card


# ScrollContainer rounds the offset down at fractional interface scales.
# Leave room for the bottom focus stroke, including after the caption wraps.
func _keep_focus() -> void:
	var card := get_viewport().gui_get_focus_owner()
	if card == null or not _steps.is_ancestor_of(card):
		return
	var box := _scroll.get_global_rect()
	var rect := card.get_global_rect()
	if rect.end.y >= box.end.y - 1:
		_scroll.scroll_vertical += ceili((rect.end.y - box.end.y + 3) * _scroll.size.y / box.size.y)
	elif rect.position.y < box.position.y + 1:
		_scroll.scroll_vertical -= ceili(
			(box.position.y - rect.position.y + 3) * _scroll.size.y / box.size.y
		)


func _describe(perk: PerkDef) -> void:
	_name.text = tr("progression.tree." + perk.tree) + "   /   " + tr(perk.name_key)
	_effect.text = tr(perk.desc_key)
	var problem := _system.problem_with(perk)
	var key := &"progression.choose" if problem == &"" else &"progression.locked"
	if problem in [&"progression.refused.taken", &"progression.refused.passed"]:
		_status.text = tr(problem)
	else:
		_status.text = Localization.text(key, {"level": perk.level})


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
