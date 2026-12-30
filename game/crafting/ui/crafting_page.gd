class_name CraftingPage
extends HBoxContainer
## Recipes on the left, the one in focus in the middle, and the queue on the right. Looking at
## a recipe is enough to read it, pressing it starts the work. Also a page of the pause menu,
## where it works with the player's hands.

const GAP: int = 44
const LIST_WIDTH: float = 460.0
const QUEUE_WIDTH: float = 420.0
const WIDEST: float = 0.3
const ICON: int = 44
const SPACE: float = 24.0
const BIG_ICON: float = 128.0

## The player's hands if left empty.
var station: CraftingStation = null

var _system: CraftingSystem = null
var _inventory: InventoryComponent = null
var _shown: RecipeDef = null
var _buttons: Dictionary[StringName, Button] = {}
var _list: VBoxContainer = UiKit.column(4)
var _detail: VBoxContainer = UiKit.column(10)
var _queue: VBoxContainer = UiKit.column(8)


func _ready() -> void:
	add_theme_constant_override(&"separation", GAP)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var list: ScrollContainer = _add_column(_list, LIST_WIDTH)
	var middle: ScrollContainer = _add_column(_detail, 0.0)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_child(UiStickScroll.new())
	var queue: ScrollContainer = _add_column(_queue, QUEUE_WIDTH)
	# With large text on a small screen the outer columns make room for the one in the middle.
	resized.connect(
		func() -> void:
			list.custom_minimum_size.x = minf(LIST_WIDTH, size.x * WIDEST)
			queue.custom_minimum_size.x = minf(QUEUE_WIDTH, size.x * WIDEST)
	)
	_system = CraftingSystem.current(get_tree())
	var player: Node = get_tree().get_first_node_in_group(Groups.PLAYER)
	_inventory = InventoryComponent.of(player) if player != null else null
	if _system == null or _inventory == null:
		return
	if station == null:
		station = _system.hands()
	_fill_list()
	refresh()
	visibility_changed.connect(_on_visibility_changed)


## Shows what the player carries and what the station does now.
func refresh() -> void:
	for id: StringName in _buttons:
		var is_ready: bool = _system.problem(station, RecipeDef.by_id(id), _inventory) == &""
		_buttons[id].modulate.a = 1.0 if is_ready else 0.5
	_show_detail()
	_show_queue()


func button_of(recipe_id: StringName) -> Button:
	return _buttons.get(recipe_id)


# --- Recipes


func _fill_list() -> void:
	var section: String = ""
	for recipe: RecipeDef in _system.recipes_for(station):
		var title: String = _section_of(recipe)
		if title != section:
			section = title
			_list.add_child(UiKit.plain_label(section, UiKit.SECTION))
		_list.add_child(_recipe_button(recipe))
		if _shown == null:
			_shown = recipe


func _section_of(recipe: RecipeDef) -> String:
	if recipe.station != CraftingStation.WORKBENCH:
		return Localization.text(StringName("crafting.section." + recipe.station))
	return Localization.text(&"crafting.section.tier", {"tier": recipe.tier})


func _recipe_button(recipe: RecipeDef) -> Button:
	var button: Button = UiKit.button(recipe.item_def().name_key, _start.bind(recipe))
	button.icon = Assets.texture(recipe.item_def().icon)
	button.expand_icon = true
	button.custom_minimum_size.y = ICON + 16.0
	button.add_theme_constant_override(&"icon_max_width", ICON)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.focus_entered.connect(_show_recipe.bind(recipe))
	_buttons[recipe.id] = button
	return button


func _show_recipe(recipe: RecipeDef) -> void:
	_shown = recipe
	_show_detail()


func _start(recipe: RecipeDef) -> void:
	_shown = recipe
	var problem: StringName = _system.problem(station, recipe, _inventory)
	if problem != &"":
		Services.audio.play_ui(&"sfx.ui.error")
		Events.ui.toast_requested.emit(problem, {"tier": recipe.tier})
		return
	_system.start(station, recipe, _inventory)
	Services.audio.play_ui(&"sfx.crafting.start")
	refresh()


# --- The recipe in focus


func _show_detail() -> void:
	_clear(_detail)
	if _shown == null:
		_detail.add_child(UiKit.label("crafting.none"))
		return
	var def: ItemDef = _shown.item_def()
	var title: String = Localization.text(def.name_key)
	if _shown.count > 1:
		title += "  ×%d" % _shown.count
	var heading: Label = UiKit.plain_label(title, UiKit.HEADING)
	# Never in the middle of a word.
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD
	_detail.add_child(heading)
	var picture: TextureRect = TextureRect.new()
	picture.texture = Assets.texture(def.icon)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.custom_minimum_size = Vector2.ONE * BIG_ICON
	picture.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_detail.add_child(picture)
	var facts_of_it: String = ItemFacts.line_of(_shown.product())
	if facts_of_it != "":
		_detail.add_child(_wrapped(UiKit.plain_label(facts_of_it, UiKit.STRONG)))
	_detail.add_child(_wrapped(UiKit.label(def.desc_key)))
	_detail.add_child(UiKit.label("crafting.needs", UiKit.SECTION))
	_add_costs(_detail, _shown.costs())
	var facts: String = Localization.text(&"crafting.time", {"time": _time(_shown.minutes)})
	var watts: float = station.watts_for(_shown)
	if watts > 0.0:
		facts += "   " + Localization.text(&"crafting.watts", {"watts": roundi(watts)})
	_detail.add_child(UiKit.plain_label(facts, UiKit.CAPTION))
	# Beside this list a tooltip would cover the recipe itself.
	for tip: String in ItemTips.lines_of(_shown.product(), _inventory):
		_detail.add_child(_wrapped(UiKit.plain_label(tip, UiKit.CAPTION)))
	if _shown.tier > station.tier:
		var values: Dictionary = {"tier": _shown.tier}
		_detail.add_child(_warning(Localization.text(&"crafting.problem.tier", values)))


func _add_costs(rows: VBoxContainer, costs: Dictionary[StringName, int]) -> void:
	for id: StringName in costs:
		var have: int = _inventory.at_hand(id)
		var values: Dictionary = {
			"item": Localization.text((Content.items.get_def(id) as ItemDef).name_key),
			"have": have,
			"need": costs[id],
		}
		var text: String = Localization.text(&"crafting.cost", values)
		rows.add_child(UiKit.plain_label(text) if have >= costs[id] else _warning(text))


# --- The queue


func _show_queue() -> void:
	var focus: int = _queue_buttons().find(get_viewport().gui_get_focus_owner() as Button)
	_clear(_queue)
	_queue.add_child(UiKit.label("crafting.queue", UiKit.SECTION))
	for index: int in station.jobs.size():
		_queue.add_child(_job_button(index))
	var standstill: StringName = station.standstill(_system.power_of(station))
	if standstill != &"":
		_queue.add_child(_warning(Localization.text(standstill)))
	var hint: String = (
		"crafting.queue.empty" if station.jobs.is_empty() else "crafting.queue.cancel"
	)
	_queue.add_child(_wrapped(UiKit.label(hint, UiKit.CAPTION)))
	if station.kind == CraftingStation.WORKBENCH:
		_show_tier()
	if focus >= 0:
		_restore_focus(focus)


func _job_button(index: int) -> Button:
	var job: CraftingStation.Job = station.jobs[index]
	var values: Dictionary = {
		"item": Localization.text(job.recipe.item_def().name_key), "time": _time(job.left())
	}
	return _plain_button(Localization.text(&"crafting.queue.job", values), _cancel.bind(index))


func _cancel(index: int) -> void:
	_system.cancel(station, index, _inventory)
	# Deferred, because the button that was pressed is replaced.
	refresh.call_deferred()


func _show_tier() -> void:
	var title: String = Localization.text(&"crafting.tier", {"tier": station.tier})
	var space: Control = Control.new()
	space.custom_minimum_size.y = SPACE
	_queue.add_child(space)
	_queue.add_child(UiKit.plain_label(title, UiKit.SECTION))
	var cost: Dictionary[StringName, int] = station.upgrade_cost()
	if cost.is_empty() or station.hideout_id == &"":
		return
	var button: Button = _plain_button(
		Localization.text(&"crafting.tier.add", {"tier": station.tier + 1}), _upgrade
	)
	button.disabled = not CraftingSystem.can_pay(cost, _inventory)
	_queue.add_child(button)
	_add_costs(_queue, cost)


func _upgrade() -> void:
	if _system.upgrade(station, _inventory):
		Services.audio.play_ui(&"sfx.hideout.hammer")
	refresh.call_deferred()


## A gamepad has to stay where it was after the queue is built again.
func _restore_focus(index: int) -> void:
	var usable: Array[Button] = _queue_buttons().filter(
		func(button: Button) -> bool: return not button.disabled
	)
	if not usable.is_empty():
		usable[mini(index, usable.size() - 1)].grab_focus()
	elif _shown != null:
		_buttons[_shown.id].grab_focus()


func _queue_buttons() -> Array[Button]:
	var result: Array[Button] = []
	for child: Node in _queue.get_children():
		if child is Button:
			result.append(child as Button)
	return result


# --- Building


func _add_column(rows: VBoxContainer, width: float) -> ScrollContainer:
	var scroll: ScrollContainer = UiPageScreen.scroll_list(rows)
	scroll.custom_minimum_size.x = width
	add_child(scroll)
	return scroll


func _plain_button(text: String, action: Callable) -> Button:
	var button: Button = UiKit.button(text, action)
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return button


func _warning(text: String) -> Label:
	var label: Label = _wrapped(UiKit.plain_label(text))
	var colour: Color = get_theme_color(&"danger", &"Palette").lightened(0.25)
	label.add_theme_color_override(&"font_color", colour)
	return label


func _wrapped(label: Label) -> Label:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


## In-game time, such as "1 h 30 min".
func _time(minutes: float) -> String:
	var whole: int = ceili(minutes)
	if whole < 60:
		return Localization.text(&"crafting.minutes", {"minutes": whole})
	var values: Dictionary = {"hours": floori(whole / 60.0), "minutes": whole % 60}
	return Localization.text(&"crafting.hours", values)


func _clear(rows: VBoxContainer) -> void:
	for child: Node in rows.get_children():
		rows.remove_child(child)
		child.queue_free()


## Another page may have spent the materials.
func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		refresh()
