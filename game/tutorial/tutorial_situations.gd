class_name TutorialSituations
extends RefCounted
## Answers whether the player is in a situation that a lesson is about. Each public method that
## takes nothing and returns a bool is a situation, and its name is what the data files use.

var player: Node2D = null
## How far the player has walked since the run was opened.
var walked_m: float = 0.0

var _last_at: Vector2 = Vector2.INF
## During one look at all lessons, most of them ask about the same enemies.
var _is_looking: bool = false
var _known: Array[StealthWatcher] = []
var _is_hunted: bool = false
var _tuning: TuningTable = Content.tuning(&"tutorial")


static func names() -> Array[StringName]:
	var result: Array[StringName] = []
	for method: Dictionary in (TutorialSituations as GDScript).get_script_method_list():
		var name: String = method["name"] as String
		var returns: Dictionary = method["return"]
		var is_question: bool = (
			returns["type"] == TYPE_BOOL and (method["args"] as Array).is_empty()
		)
		if is_question and not name.begins_with("_"):
			result.append(StringName(name))
	return result


## Whether there is time to read. In a siege only what keeps the player alive is said.
func allows(moment: StringName) -> bool:
	match moment:
		&"any":
			return true
		&"hunted":
			return not is_besieged()
	return not is_besieged() and not is_hunted()


func holds(situation: StringName) -> bool:
	return call(situation) as bool


func track(who: Node2D) -> void:
	player = who
	# A longer way than anybody walks between two looks is a journey or a new game.
	if _last_at.is_finite():
		var step: float = Units.to_metres(_last_at.distance_to(who.global_position))
		walked_m += step if step < _tuning.number("longest_step_m") else 0.0
	_last_at = who.global_position


## Until `end_look`, nothing in the world moves, so every enemy is only judged once.
func begin_look() -> void:
	_known = _active()
	_is_hunted = is_hunted()
	_is_looking = true


func end_look() -> void:
	_is_looking = false
	_known.clear()


# --- Getting around


func always() -> bool:
	return true


func has_walked() -> bool:
	return walked_m >= _tuning.number("walked_m")


func has_gone_far() -> bool:
	return walked_m >= _tuning.number("far_m") and WorldMapService.current().plan != null


func is_dark() -> bool:
	var torch: TorchLight = TorchLight.of(player)
	var sensor: LightSensor = LightSensor.of(player)
	if torch == null or sensor == null or torch.enabled or not torch.available:
		return false
	return sensor.exposure < _tuning.number("dark_below")


## Indoors every table can be climbed, and nobody wants to.
func can_vault() -> bool:
	return _would_do(TraversalMove.VAULT) and not has_target() and not _is_indoors()


func can_jump() -> bool:
	return _would_do(TraversalMove.JUMP)


func can_drop() -> bool:
	return _would_do(TraversalMove.DROP)


# --- Enemies


func is_hunted() -> bool:
	if _is_looking:
		return _is_hunted
	return _nearest(_tuning.number("hunted_m"), _is_hunting) != null


func is_in_reach() -> bool:
	return _nearest(_tuning.number("reach_m"), _is_hunting) != null


## More than one of them is close, which is when it pays to cripple some.
func is_outnumbered() -> bool:
	return _count(_tuning.number("hunted_m") * 0.5, _is_hunting) > 1


func has_crippled() -> bool:
	return _count(_tuning.number("hunted_m"), _is_crawling) > 0


func is_near_sleeper() -> bool:
	return not is_hunted() and _nearest(_tuning.number("sleeper_m"), _is_asleep) != null


func is_beside_sleeper() -> bool:
	return not is_hunted() and _nearest(_tuning.number("beside_m"), _is_asleep) != null


func is_besieged() -> bool:
	var system: HideoutSystem = HideoutSystem.current(player.get_tree())
	return system != null and system.is_besieged


func is_infected() -> bool:
	var meter: MeterComponent = MeterComponent.of(player, &"viral_load")
	return meter != null and meter.value > 0.0


# --- Things


func has_target() -> bool:
	var interactor: Interactor = Interactor.of(player)
	return interactor != null and interactor.target != null


func has_weapon_packed() -> bool:
	var inventory: InventoryComponent = InventoryComponent.of(player)
	if inventory == null or _is_kind(inventory.held(), &"weapon"):
		return false
	return _carries(inventory, &"weapon")


func holds_throwable() -> bool:
	var inventory: InventoryComponent = InventoryComponent.of(player)
	return inventory != null and _is_kind(inventory.held(), &"throwable")


func can_heal() -> bool:
	var health: HealthComponent = HealthComponent.of(player)
	var wounds: CombatWounds = CombatWounds.of(player)
	var inventory: InventoryComponent = InventoryComponent.of(player)
	if health == null or inventory == null or health.is_dead():
		return false
	var is_hurt: bool = health.health < health.max_health * _tuning.number("hurt_below")
	if not is_hurt and (wounds == null or not wounds.has(CombatWounds.BLEEDING)):
		return false
	return _any_stack(
		inventory,
		func(stack: ItemStack) -> bool:
			return ItemDef.of(stack).has_tag(InventoryComponent.HEALING_TAG)
	)


func can_make_bandage() -> bool:
	var inventory: InventoryComponent = InventoryComponent.of(player)
	if inventory == null or is_hunted() or inventory.count_of(&"item.bandage") > 0:
		return false
	return CraftingSystem.can_pay(RecipeDef.by_id(&"recipe.bandage").costs(), inventory)


func has_quests() -> bool:
	var quests: QuestLog = QuestLog.current(player.get_tree())
	return quests != null and quests.tracked != &"" and not is_hunted()


## The field guide has a page about one of the Pale that nobody has opened yet.
func has_met_somebody_new() -> bool:
	var guide: GuideLog = GuideLog.current(player.get_tree())
	return guide != null and guide.has_unread(&"infected") and not is_hunted()


# --- Home


## At home before the night, with a door or window that stands open to whoever comes.
func is_home_unboarded() -> bool:
	if GameClock.phase() not in [&"dusk", &"night"]:
		return false
	return not _boards().is_empty() and not has_boards()


func has_boards() -> bool:
	return _boards().any(func(place: HideoutBarricade) -> bool: return place.is_built)


## At home with a generator that stands still, and with something to burn in it.
func has_idle_generator() -> bool:
	var home: HideoutState = _home()
	if home == null or home.power.is_powered():
		return false
	var inventory: InventoryComponent = InventoryComponent.of(player)
	return home.power.fuel_l > 0.0 or inventory.count_of(HideoutGenerator.FUEL_ITEM) > 0


func has_power() -> bool:
	var home: HideoutState = _home()
	return home != null and home.power.is_powered()


func is_by_bed() -> bool:
	if _home() == null:
		return false
	return player.get_tree().get_nodes_in_group(HideoutBed.GROUP).any(
		func(bed: Node2D) -> bool:
			var distance: float = bed.global_position.distance_to(player.global_position)
			return distance <= Units.m(_tuning.number("bed_m"))
	)


func has_slept() -> bool:
	var system: HideoutSystem = HideoutSystem.current(player.get_tree())
	return system != null and system.last_slept != &""


# --- Inside


func _home() -> HideoutState:
	var system: HideoutSystem = HideoutSystem.current(player.get_tree())
	if system == null:
		return null
	var margin: float = Content.tuning(&"hideout").number("home_margin_m")
	return system.home_at(player.global_position, LevelBody.level_of(player), margin)


func _boards() -> Array[HideoutBarricade]:
	var home: HideoutState = _home()
	if home == null:
		return []
	return HideoutSystem.current(player.get_tree()).barricades(home.id)


func _is_indoors() -> bool:
	return player.get_tree().get_nodes_in_group(InteriorShade.GROUP).any(
		func(shade: InteriorShade) -> bool:
			return (
				shade.level == LevelBody.level_of(player) and shade.covers(player.global_position)
			)
	)


func _would_do(kind: StringName) -> bool:
	var traversal: TraversalComponent = TraversalComponent.of(player)
	if traversal == null or traversal.is_moving():
		return false
	var move: TraversalMove = traversal.plan()
	return move.kind == kind and move.is_possible()


func _is_crawling(watcher: StealthWatcher) -> bool:
	var infected: Infected = watcher.body as Infected
	return infected != null and infected.is_crawling()


func _is_asleep(watcher: StealthWatcher) -> bool:
	return watcher.is_asleep()


func _is_hunting(watcher: StealthWatcher) -> bool:
	return watcher.mood() == StealthWatcher.Mood.HUNTING


## The nearest enemy on the player's level that `wanted` accepts, or null.
func _nearest(within_m: float, wanted: Callable) -> StealthWatcher:
	var best: StealthWatcher = null
	var best_distance: float = Units.m(within_m)
	for watcher: StealthWatcher in _within(within_m, wanted):
		var distance: float = watcher.body.global_position.distance_to(player.global_position)
		if distance <= best_distance:
			best = watcher
			best_distance = distance
	return best


func _count(within_m: float, wanted: Callable) -> int:
	return _within(within_m, wanted).size()


func _within(within_m: float, wanted: Callable) -> Array[StealthWatcher]:
	var limit: float = Units.m(within_m)
	return (_known if _is_looking else _active()).filter(
		func(watcher: StealthWatcher) -> bool:
			var distance: float = watcher.body.global_position.distance_to(player.global_position)
			return distance <= limit and wanted.call(watcher) as bool
	)


## Every living enemy on the player's level.
func _active() -> Array[StealthWatcher]:
	var result: Array[StealthWatcher] = []
	var system: StealthSystem = StealthSystem.current(player.get_tree())
	if system == null:
		return result
	var level: Layers.Level = LevelBody.level_of(player)
	for watcher: StealthWatcher in system.watchers():
		if is_instance_valid(watcher.body) and watcher.is_active():
			if LevelBody.level_of(watcher.body) == level:
				result.append(watcher)
	return result


func _is_kind(stack: ItemStack, category: StringName) -> bool:
	return stack != null and ItemDef.of(stack).category == category


func _carries(inventory: InventoryComponent, category: StringName) -> bool:
	return _any_stack(inventory, func(stack: ItemStack) -> bool: return _is_kind(stack, category))


func _any_stack(inventory: InventoryComponent, wanted: Callable) -> bool:
	for grid: ItemGrid in [inventory.backpack, inventory.hotbar]:
		for index: int in grid.size():
			var stack: ItemStack = grid.at(index)
			if stack != null and wanted.call(stack):
				return true
	return false
