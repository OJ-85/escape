class_name PlaythroughBot
extends RefCounted
## Plays a region the way a careful person would: walks the streets, fights what hunts it,
## heals, searches, boards up and sleeps. It cheats only in that it knows the map.

## Nearer than this, a hunter has to be fought.
const THREAT_M: float = 5.0
const FIT: float = 0.6
const HURT: float = 0.5
## From this Viral Load on the bot takes a suppressant, if it has found one.
const INFECTED: float = 45.0
const CURES: Array[StringName] = [&"item.suppressant", &"item.trial_vial"]
## Cells between two stops on a long way. Only the ground near the player can be walked on.
const LEG_CELLS: int = 14
const LEG_SECONDS: float = 12.0
## Legs without getting any nearer before a place counts as out of reach.
const PATIENCE: int = 14
const JUNK: Array[StringName] = [
	&"item.bottle", &"item.tainted_rations", &"item.energy_drink", &"item.chemicals"
]
const WEAPONS: Array[StringName] = [
	&"item.fire_axe",
	&"item.baseball_bat",
	&"item.pipe_wrench",
	&"item.claw_hammer",
	&"item.kitchen_knife"
]

var bot: Bot = null
var tree: SceneTree = null
var skill: float = 0.6
var log_book: PlaythroughLog = null
## Set by a death, until the caller has taken note of it.
var has_died: bool = false
var deaths: PlaythroughDeaths = PlaythroughDeaths.new()
## Called when the bed is in another region than the death, where everything is new.
var woke_elsewhere: Callable = Callable()

## Items that the bot throws away to make room.
var junk: Array[StringName] = JUNK.duplicate()

## Melee weapons, best first.
var weapons: Array[StringName] = WEAPONS.duplicate()
## Takes the last answer when none that it wants is offered, instead of giving up.
var is_talkative: bool = false

var _streets: PlaythroughStreets = null


func _init(scene_tree: SceneTree, book: PlaythroughLog, chance_to_block: float) -> void:
	tree = scene_tree
	log_book = book
	skill = chance_to_block
	bot = Bot.new(tree)
	bot.avoids_crowds = true
	bot.interrupted = has_to_react


# --- About the player


func player() -> Node2D:
	return bot.player


func inventory() -> InventoryComponent:
	return InventoryComponent.of(player())


func health_share() -> float:
	var health: HealthComponent = HealthComponent.of(player())
	return health.health / health.max_health


func is_over() -> bool:
	return GameFlow.state == GameFlow.State.ENDING or not is_instance_valid(player())


# --- Finding things


func things(type: String) -> Array[Node]:
	return tree.current_scene.find_children("*", type, true, false)


## The short name of the open region, such as `millrace`.
func region() -> String:
	return String(RegionService.current().region_id).trim_prefix("region.")


func location(place: String) -> MapLocation:
	for node: Node in tree.get_nodes_in_group(MapLocation.GROUP):
		if (node as MapLocation).location_id == StringName("location.%s.%s" % [region(), place]):
			return node as MapLocation
	return null


func nearest(type: String, reach_m: float = INF) -> Node2D:
	var best: Node2D = null
	var best_m: float = reach_m
	for node: Node in things(type):
		var thing: Node2D = node as Node2D
		var metres: float = Units.to_metres(
			thing.global_position.distance_to(player().global_position)
		)
		if LevelBody.level_of(thing) == LevelBody.level_of(player()) and metres < best_m:
			best = thing
			best_m = metres
	return best


# --- Going places


## Walks through the town. Returns false when it died on the way or did not get there.
func go(point: Vector2, reach_m: float = 1.0) -> bool:
	var nearest_yet: float = INF
	var tries: int = 0
	while tries < PATIENCE:
		if not await cope():
			return false
		var here: Vector2 = player().global_position
		if here.distance_to(point) <= Units.m(reach_m):
			return true
		var next: Vector2 = _next_stop(here, point)
		var is_last: bool = next == point
		await bot.go_to(next, Units.m(reach_m) if is_last else 24.0, LEG_SECONDS)
		if is_over():
			return false
		var left: float = _way_left(player().global_position, point)
		if left < nearest_yet - 32.0:
			nearest_yet = left
			tries = 0
		else:
			tries += 1
			await _step_around(next, tries)
	if player().global_position.distance_to(point) <= Units.m(reach_m):
		return true
	log_book.say("cannot get to %s from %s" % [describe(point), describe(here_now())], player())
	return false


## Things that an encounter puts on a road are not part of the navigation, so the way may lead
## straight into them. A person would walk around.
func _step_around(next: Vector2, turn: int) -> void:
	var body: CharacterBody2D = player() as CharacterBody2D
	var ahead: Vector2 = here_now().direction_to(next)
	if not body.test_move(body.global_transform, ahead * 16.0):
		return
	var side: Vector2 = ahead.orthogonal() * (1.0 if turn % 2 == 0 else -1.0)
	bot.steer((side - ahead * 0.5).normalized())
	await bot.seconds(0.4 * turn)
	bot.steer((side * 0.5 + ahead).normalized())
	await bot.seconds(0.6)
	bot.steer(Vector2.ZERO)


func here_now() -> Vector2:
	return player().global_position


## The place and cell of a point, for the log.
func describe(point: Vector2) -> String:
	for node: Node in tree.get_nodes_in_group(MapLocation.GROUP):
		var map: MapLocation = node as MapLocation
		if map.location_id != "location.%s.ground" % region() and map.bounds().has_point(point):
			return "%s %s" % [map.location_id.get_slice(".", 2), map.world_to_cell(point)]
	return "street %s" % RegionPlay.current(tree).plan.world_to_cell(point)


## Goes to a thing and uses it.
func use(thing: Node2D, seconds: float = 20.0, tries: int = 8) -> bool:
	for _try: int in tries:
		if not is_instance_valid(thing) or not await cope():
			return false
		if LevelBody.level_of(player()) == Layers.Level.STREET:
			if thing.global_position.distance_to(player().global_position) > Units.m(8):
				if not await go(thing.global_position, 5.0):
					return false
		if await bot.use(thing, seconds):
			return true
	if is_instance_valid(thing):
		var places: Array[String] = [describe(thing.global_position), describe(here_now())]
		log_book.say(
			"could not use %s at %s from %s" % [thing.name, places[0], places[1]], player()
		)
	return false


## The next point on the street to walk to, on the way through the whole town.
func _next_stop(from: Vector2, to: Vector2) -> Vector2:
	if LevelBody.level_of(player()) != Layers.Level.STREET:
		return to
	var cells: Array[Vector2i] = way(from, to)
	if cells.size() <= LEG_CELLS:
		return to
	return RegionPlay.current(tree).plan.cell_to_world(cells[LEG_CELLS])


func _way_left(from: Vector2, to: Vector2) -> float:
	if LevelBody.level_of(player()) != Layers.Level.STREET:
		return from.distance_to(to)
	return maxf(way(from, to).size() * Units.PER_METRE, from.distance_to(to))


func way(from: Vector2, to: Vector2) -> Array[Vector2i]:
	var plan: RegionPlan = RegionPlay.current(tree).plan
	if _streets == null or _streets.region != RegionService.current().region_id:
		_streets = PlaythroughStreets.new(tree)
		deaths.shun(_streets)
	return _streets.way(plan.world_to_cell(from), plan.world_to_cell(to))


## Whether the way gets there without a key or a lockpick.
func can_reach(point: Vector2) -> bool:
	var cells: Array[Vector2i] = way(here_now(), point)
	if cells.is_empty():
		return false
	var plan: RegionPlan = RegionPlay.current(tree).plan
	return Vector2(cells[-1]).distance_to(Vector2(plan.world_to_cell(point))) <= 1.5


# --- Staying alive


func has_to_react() -> bool:
	return tree.paused or HealthComponent.of(player()).is_dead() or threat() != null


## Deals with whatever stands in the way of going on: a menu, wounds, hunters, death.
## Returns false when the player has died, and is awake again somewhere else.
func cope() -> bool:
	for _round: int in 30:
		if is_over():
			return false
		if HealthComponent.of(player()).is_dead():
			await _wake_up()
			return false
		if tree.paused:
			await _leave_menu()
			continue
		var enemy: Node2D = threat()
		if enemy == null:
			break
		await _fight(enemy)
	await heal(FIT)
	return not is_over() and not HealthComponent.of(player()).is_dead()


## The nearest one that hunts the player and can reach them.
func threat(reach_m: float = THREAT_M) -> Node2D:
	var best: Node2D = null
	var best_distance: float = Units.m(reach_m)
	var here: Vector2 = player().global_position
	var level: Layers.Level = LevelBody.level_of(player())
	var hunters: Array[Node] = tree.get_nodes_in_group(Groups.INFECTED)
	hunters.append_array(tree.get_nodes_in_group(HumanSystem.UNITS))
	for node: Node in hunters:
		var body: Node2D = node as Node2D
		var distance: float = body.global_position.distance_to(here)
		if distance >= best_distance or LevelBody.level_of(body) != level:
			continue
		if _hunts(body) and _has_way_to(body.global_position, best_distance * 1.6):
			best = body
			best_distance = distance
	return best


func _hunts(body: Node2D) -> bool:
	if HealthComponent.of(body).is_dead():
		return false
	var infected: Infected = body as Infected
	if infected != null:
		return infected.state in [Infected.State.CHASE, Infected.State.ATTACK]
	var human: HumanUnit = body as HumanUnit
	return human != null and human.is_active() and not human.is_calm()


func _has_way_to(point: Vector2, longest: float) -> bool:
	var path: PackedVector2Array = bot.path_to(point)
	if path.is_empty():
		return true
	var length: float = path[-1].distance_to(point)
	for index: int in range(1, path.size()):
		length += path[index - 1].distance_to(path[index])
	return length <= longest


func _fight(enemy: Node2D) -> void:
	hold_best_weapon()
	var level: Layers.Level = LevelBody.level_of(player())
	if not SightQuery.is_clear(player(), here_now(), enemy.global_position, level):
		# Around the corner, or behind a door that has to be opened.
		bot.interrupted = Callable()
		await bot.go_to_node(enemy, Units.m(1.5), 3.0)
		bot.interrupted = has_to_react
		if not is_instance_valid(enemy):
			return
	await bot.fight(enemy, 6.0, skill)
	if health_share() < HURT:
		await heal(HURT)


## Uses medicine until the player is well enough, or there is none left.
func heal(until_share: float) -> void:
	if not HealthComponent.of(player()).is_dead():
		_treat_infection()
	for _dose: int in 5:
		if is_over() or HealthComponent.of(player()).is_dead():
			return
		var bleeds: bool = CombatWounds.of(player()).has(CombatWounds.BLEEDING)
		if health_share() >= until_share and not bleeds:
			return
		if count_healing() == 0 and not await _make_bandage():
			return
		await bot.press(&"quick_heal")
		await bot.seconds(0.2)


func _treat_infection() -> void:
	for grid: ItemGrid in [inventory().hotbar, inventory().backpack]:
		for index: int in grid.size():
			if ViralLoad.of(player()).amount() < INFECTED:
				return
			if grid.at(index) != null and grid.at(index).item_id in CURES:
				inventory().use(grid, index)


func count_healing() -> int:
	var total: int = 0
	for grid: ItemGrid in [inventory().hotbar, inventory().backpack]:
		for index: int in grid.size():
			var def: ItemDef = ItemDef.of(grid.at(index))
			if def != null and def.has_tag(InventoryComponent.HEALING_TAG):
				total += grid.at(index).count
	return total


func _make_bandage() -> bool:
	return threat(12.0) == null and await craft_by_hand(&"recipe.bandage")


## Work done by hand goes on while the player stands still.
func craft_by_hand(recipe_id: StringName) -> bool:
	var crafting: CraftingSystem = CraftingSystem.current(tree)
	var recipe: RecipeDef = Content.registry(&"recipes").get_def(recipe_id) as RecipeDef
	var before: int = inventory().count_of(recipe.item)
	if crafting.problem(crafting.hands(), recipe, inventory()) != &"":
		return false
	crafting.start(crafting.hands(), recipe, inventory())
	var is_made: Callable = func() -> bool:
		return is_over() or tree.paused or inventory().count_of(recipe.item) > before
	return await bot.wait_until(is_made, 20.0)


## The first of the list that is not badly worn, or else the least worn of them. It repairs
## what it can on the way, without walking to the bench.
func hold_best_weapon() -> void:
	var best_grid: ItemGrid = null
	var best_index: int = -1
	var best_score: float = -INF
	for grid: ItemGrid in [inventory().hotbar, inventory().backpack]:
		for index: int in grid.size():
			var weapon: WeaponStack = WeaponStack.of(grid.at(index))
			if weapon == null or not weapon.stack.item_id in weapons:
				continue
			if weapon.condition() < 0.5 and may_repair(weapon):
				weapon.repair(inventory())
			var score: float = worth_of(weapon)
			if score > best_score:
				best_grid = grid
				best_index = index
				best_score = score
	if best_grid != null and best_grid.at(best_index) != inventory().held():
		inventory().equip(best_grid, best_index)


## A choice of a mutation takes the first one, and any other menu is closed.
func _leave_menu() -> void:
	if DialogueStage.current(tree) != null and DialogueStage.current(tree).is_open():
		await _hear_out()
		return
	for node: Node in things("ViralChoiceLayer"):
		if (node as ViralChoiceLayer).screen != null:
			await _press_button(&"ui_accept")
			return
	await _press_button(&"ui_cancel")


## Menus need real input events. Pressed actions alone do not reach a button.
func _press_button(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await bot.frames(5)


func _wake_up() -> void:
	has_died = true
	deaths.note(here_now(), LevelBody.level_of(player()), tree)
	_streets = null
	var held: ItemStack = inventory().held()
	var weapon: String = "bare hands"
	if held != null and WeaponStack.of(held) != null:
		weapon = "%s at %d%%" % [held.item_id, roundi(WeaponStack.of(held).condition() * 100.0)]
	log_book.say("died at %s with %s" % [describe(here_now()), weapon], player())
	var is_shown: Callable = func() -> bool: return not things("DeathScreen").is_empty()
	if not await bot.wait_until(is_shown, 10.0):
		log_book.fail("no death screen came", player())
		return
	await bot.seconds(0.3)
	await _press_button(&"ui_accept")
	var is_back: Callable = func() -> bool:
		var health: HealthComponent = HealthComponent.of(player()) if player() != null else null
		return not tree.paused and health != null and not health.is_dead()
	if not await bot.wait_until(is_back, 30.0):
		log_book.fail("the player did not wake up again", player())
	await bot.seconds(2.0)
	if RegionService.current().region_id != deaths.region and woke_elsewhere.is_valid():
		await woke_elsewhere.call()


# --- Searching


## Goes back for what a death left behind.
func fetch_backpack() -> void:
	if deaths.region != RegionService.current().region_id:
		# A day's walk back is not worth it, for nothing the story needs is ever lost.
		deaths.lost_at = Vector2.INF
	var at: Vector2 = deaths.lost_at
	if at == Vector2.INF or not await go(at, 2.0):
		return
	deaths.lost_at = Vector2.INF
	var pack: Node2D = nearest("LostBackpack", 6.0)
	if pack != null and await use(pack, 8.0, 3):
		log_book.say("fetched the backpack", player())


## Searches what stands open around the player, up to a number of containers.
func loot(most: int, reach_m: float = 14.0) -> void:
	var skipped: Array[Node] = []
	for _index: int in most:
		var best: LootContainer = null
		var best_distance: float = Units.m(reach_m)
		for node: Node in things("LootContainer"):
			var box: LootContainer = node as LootContainer
			var distance: float = box.global_position.distance_to(here_now())
			if box.is_opened or box.is_locked or box in skipped or distance >= best_distance:
				continue
			if LevelBody.level_of(box) != LevelBody.level_of(player()):
				continue
			if _stands_open(box) and _has_way_to(box.global_position, Units.m(reach_m * 1.8)):
				best = box
				best_distance = distance
		if best == null:
			return
		skipped.append(best)
		if not await _search(best) and has_died:
			return


## A way on foot always ends somewhere, also in front of a locked door.
func _stands_open(box: Node2D) -> bool:
	var path: PackedVector2Array = bot.path_to(box.global_position)
	if path.is_empty() or path[-1].distance_to(box.global_position) > Units.m(1.6):
		return false
	# Ways lead through locked doors too, because the infected break them.
	for node: Node in things("MapDoor"):
		var door: MapDoor = node as MapDoor
		if door.is_locked and _passes(path, door.global_position):
			return false
	return true


func _passes(path: PackedVector2Array, point: Vector2) -> bool:
	for index: int in range(1, path.size()):
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(
			point, path[index - 1], path[index]
		)
		if near.distance_to(point) < Units.m(0.5):
			return true
	return false


func _search(box: LootContainer) -> bool:
	if not await use(box, 8.0, 2):
		return false
	var screen: InventoryScreen = (
		tree.get_first_node_in_group(InventoryScreen.GROUP) as InventoryScreen
	)
	if screen.visible:
		screen.take_all()
		await bot.press(&"inventory")
	_wear_gear()
	_make_room()
	return true


## Throws away what the bot never uses, so that a full backpack does not leave medicine behind.
func _make_room() -> void:
	var backpack: ItemGrid = inventory().backpack
	for index: int in backpack.size():
		if backpack.at(index) != null and backpack.at(index).item_id in junk:
			inventory().drop(backpack, index)


func worth_of(weapon: WeaponStack) -> float:
	return weapon.power() * 10.0 - weapons.find(weapon.stack.item_id)


func may_repair(_weapon: WeaponStack) -> bool:
	return true


## Wood that may go into boards.
func spare_wood() -> int:
	return inventory().count_of(&"item.wood")


func _wear_gear() -> void:
	var backpack: ItemGrid = inventory().backpack
	for index: int in backpack.size():
		var def: ItemDef = ItemDef.of(backpack.at(index))
		if def == null or def.equip_slot == &"":
			continue
		if inventory().worn(def.equip_slot) == null:
			inventory().equip(backpack, index)


# --- Talking


func say(answers: Array[String], goodbyes: Array[String]) -> bool:
	var stage: DialogueStage = DialogueStage.current(tree)
	var left: Array[String] = answers.duplicate()
	for _step: int in 800:
		if not is_instance_valid(stage) or not stage.is_open():
			break
		var screen: DialogueScreen = stage.screen
		if screen.is_revealed() and not screen.runner.choices.is_empty():
			var index: int = _pick(screen.runner.choices, left, goodbyes)
			if index < 0:
				log_book.fail("no answer fits: %s" % [screen.runner.choices], player())
				return false
			screen.answer(index)
		else:
			screen.proceed()
		await bot.frames(2)
	if not left.is_empty():
		if is_talkative:
			log_book.say("never offered: %s" % [left], player())
			return true
		log_book.fail("never offered: %s" % [left], player())
		return false
	await bot.seconds(0.6)
	return true


## Somebody started a conversation, which cannot be waved away. The last answer usually ends it.
func _hear_out() -> void:
	var stage: DialogueStage = DialogueStage.current(tree)
	for _step: int in 200:
		if not is_instance_valid(stage) or not stage.is_open():
			break
		var choices: Array = stage.screen.runner.choices
		if stage.screen.is_revealed() and not choices.is_empty():
			stage.screen.answer(choices.size() - 1)
		else:
			stage.screen.proceed()
		await bot.frames(2)
	await bot.seconds(0.6)


func _pick(choices: Array, left: Array[String], goodbyes: Array[String]) -> int:
	for index: int in choices.size():
		var key: String = (choices[index] as Dictionary)["text_key"]
		if not left.is_empty() and key == left[0]:
			left.pop_front()
			return index
	for index: int in choices.size():
		if (choices[index] as Dictionary)["text_key"] as String in goodbyes:
			return index
	return choices.size() - 1 if is_talkative else -1


# --- Helpers


## The engine rebuilds navigation on other threads in real time, while headless frames take
## almost none. Without this no two playthroughs of a seed are the same. The map has to be
## finished first, or it never is.
func calm_navigation() -> void:
	await bot.navigation_settled()
	NavigationServer2D.map_set_use_async_iterations(tree.root.world_2d.navigation_map, false)
	bot.has_background_navigation = false
