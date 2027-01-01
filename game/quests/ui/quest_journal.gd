class_name QuestJournal
extends MarginContainer
## The journal: quests, what the factions think, and what was said on the radio. A page of the
## pause menu, and the body of the screen that the journal button opens.

const LIST_WIDTH: float = 396.0
const GAP: int = 48

var _cover := Assets.texture(&"sprite.plates.logbook")
var _pages := UiKit.row(GAP)
var _list: VBoxContainer = UiKit.column(4)
var _detail: VBoxContainer = UiKit.column(14)


func _ready() -> void:
	for side: String in ["left", "top", "right", "bottom"]:
		add_theme_constant_override("margin_" + side, 32)
	add_child(_pages)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left: ScrollContainer = UiPageScreen.scroll_list(_list)
	left.custom_minimum_size.x = LIST_WIDTH
	_pages.add_child(left)
	var right: ScrollContainer = UiPageScreen.scroll_list(_detail)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(UiStickScroll.new())
	_pages.add_child(right)
	_fill_list()


func _draw() -> void:
	# Keep the binding in the gutter, even on a narrow pause page.
	var spine := _cover.get_width() * .5
	var seam := LIST_WIDTH + 32 + GAP * .5
	var page := Vector2(spine, _cover.get_height())
	draw_texture_rect_region(_cover, Rect2(0, 0, seam, size.y), Rect2(Vector2.ZERO, page))
	draw_texture_rect_region(
		_cover, Rect2(seam, 0, size.x - seam, size.y), Rect2(Vector2(spine, 0), page)
	)


func _fill_list() -> void:
	var quests: QuestLog = QuestLog.current(get_tree())
	if quests == null:
		return
	quests.refresh()
	var running: Array[StringName] = _known(quests.active())
	var over: Array[StringName] = _known(quests.ended())
	# The newest first.
	running.reverse()
	over.reverse()
	if not running.is_empty():
		_list.add_child(UiKit.label("quests.journal.running", UiKit.SECTION))
	for id: StringName in running:
		_add_quest(id)
	_list.add_child(UiKit.label("quests.journal.notes", UiKit.SECTION))
	for note: ExtensionEntry in Extensions.entries(&"journal_notes"):
		_add_entry(note.params["title_key"] as String, _show_note.bind(note))
	_add_entry("quests.journal.factions", _show_factions)
	_add_entry("quests.journal.radio", _show_radio)
	var bag := QuestObjective.inventory()
	if bag:
		for item: ItemDef in Content.items.all():
			if is_document(item) and bag.count_of(item.id) > 0:
				_add_entry(item.name_key, _show_document.bind(item))
	if not over.is_empty():
		_list.add_child(UiKit.label("quests.journal.over", UiKit.SECTION))
	for id: StringName in over:
		_add_quest(id)
	if running.is_empty():
		_show_factions()
	else:
		_show_quest(running[0])


func _known(ids: Array[StringName]) -> Array[StringName]:
	return ids.filter(
		func(id: StringName) -> bool: return not (Content.quests.get_def(id) as QuestDef).hidden
	)


func _add_quest(id: StringName) -> void:
	var title_key: StringName = (Content.quests.get_def(id) as QuestDef).title_key
	_add_entry(title_key, _show_quest.bind(id), _track.bind(id))


## Looking at an entry is enough to read it. Pressing one follows the quest.
func _add_entry(text_key: String, shown: Callable, pressed: Callable = Callable()) -> void:
	var button: Button = UiKit.button(text_key, pressed if pressed.is_valid() else shown)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UiKit.let_wrap(button)
	button.focus_entered.connect(shown)
	_list.add_child(button)


func _track(id: StringName) -> void:
	var quests: QuestLog = QuestLog.current(get_tree())
	if quests.stage_of(id) != &"":
		quests.tracked = id
	_show_quest(id)


func _show_quest(id: StringName) -> void:
	_clear()
	var quests: QuestLog = QuestLog.current(get_tree())
	var progress: QuestProgress = quests.progress_of(id)
	var def: QuestDef = progress.def
	_detail.add_child(UiKit.label(def.title_key, UiKit.STRONG))
	if def.faction != &"":
		var faction: FactionDef = Content.registry(&"factions").get_def(def.faction) as FactionDef
		var byline := UiKit.row(12)
		byline.add_child(_badge(faction))
		byline.add_child(UiKit.label(faction.name_key, UiKit.CAPTION))
		_detail.add_child(byline)
	if (
		id
		in [
			&"quest.act1.job_letters",
			&"quest.buffer.job_letters",
			&"quest.side.locker_31",
			&"quest.side.dead_letters"
		]
	):
		_clipping(def.summary_key)
	else:
		_add_text(Localization.text(def.summary_key))
	if progress.state != QuestLog.ACTIVE:
		_add_text(Localization.text(StringName("quests.state.%s" % progress.state)))
		return
	var stage_key: String = def.stage(progress.stage).get("text_key", "")
	if stage_key != "":
		_add_text(Localization.text(StringName(stage_key)))
	for line: Dictionary in QuestText.objectives(progress):
		_detail.add_child(QuestText.objective_label(line))
	if is_finite(progress.hours_left()):
		var hours: int = maxi(ceili(progress.hours_left()), 0)
		_add_text(Localization.text(&"quests.journal.hours_left", {"hours": hours}))
	var hint: String = "quests.journal.tracked" if quests.tracked == id else "quests.journal.track"
	_detail.add_child(UiKit.label(hint, UiKit.CAPTION))


## Pages that other features add. The slot is `journal_notes`.
func _show_note(note: ExtensionEntry) -> void:
	_clear()
	_detail.add_child(note.create() as Node)


func _show_factions() -> void:
	_clear()
	var factions: Factions = Factions.current(get_tree())
	for def: ContentDef in Content.registry(&"factions").all():
		var faction: FactionDef = def as FactionDef
		var standing: String = "factions.standing.%s" % factions.standing(faction.id)
		var line: HBoxContainer = UiKit.row(16)
		line.add_child(_badge(faction))
		line.add_child(UiKit.label(faction.name_key, UiKit.STRONG))
		line.add_child(UiKit.label(standing, UiKit.SECTION))
		_detail.add_child(line)
		_add_text(Localization.text(faction.desc_key))


func _show_radio() -> void:
	_clear()
	var lines: Array[Dictionary] = NpcRadio.current(get_tree()).history.duplicate()
	if lines.is_empty():
		_add_text(Localization.text(&"npc.radio.silence"))
	lines.reverse()
	for line: Dictionary in lines:
		var day: Dictionary = {"day": int(line["day"] as float)}
		var speaker: String = Localization.text(&"quests.journal.day", day)
		var npc_id: StringName = StringName(line["npc"] as String)
		if Content.registry(&"npcs").has(npc_id):
			var npc: NpcDef = Content.registry(&"npcs").get_def(npc_id) as NpcDef
			speaker += "   " + Localization.text(npc.name_key)
		_detail.add_child(UiKit.plain_label(speaker, UiKit.CAPTION))
		_add_text(Localization.text(StringName(line["text_key"] as String)))


func _clear() -> void:
	for old: Node in _detail.get_children():
		_detail.remove_child(old)
		old.queue_free()


func _add_text(text: String) -> void:
	var label: Label = UiKit.plain_label(text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(label)


static func is_document(item: ItemDef) -> bool:
	return item.has_tag(&"evidence") or item.id in [&"item.courier_bag", &"item.paper_orders"]


func _badge(faction: FactionDef) -> TextureRect:
	var seal := TextureRect.new()
	seal.texture = Assets.texture(
		StringName(String(faction.id).replace("faction.", "icon.factions."))
	)
	seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	seal.custom_minimum_size = Vector2(42, 42)
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return seal


func _show_document(item: ItemDef) -> void:
	_clear()
	_detail.add_child(UiKit.label(item.name_key, UiKit.STRONG))
	_clipping(item.desc_key, item.icon)


func _clipping(key: StringName, icon: StringName = &"") -> void:
	var note := PanelContainer.new()
	var paper := StyleBoxTexture.new()
	paper.texture = Assets.texture(&"sprite.plates.clipping")
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		paper.set_texture_margin(side, 50 if side in [SIDE_TOP, SIDE_RIGHT] else 28)
	paper.set_content_margin_all(32)
	paper.set_content_margin(SIDE_RIGHT, 56)
	note.add_theme_stylebox_override(&"panel", paper)
	var row := UiKit.row(18)
	note.add_child(row)
	if icon != &"":
		var picture := TextureRect.new()
		picture.texture = Assets.texture(icon)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(76, 76)
		row.add_child(picture)
	var words := UiKit.label(key)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_color_override(&"font_color", Color("261c11"))
	row.add_child(words)
	_detail.add_child(note)
