class_name FullRunBot
extends PlaythroughBot
## The playthrough bot for a whole run: it also shoots, and keeps only what it needs.

const SHOTS: int = 6
## How far it shoots at infected, and at people, who shoot back from further away.
const SIGHT_M: float = 7.0
const PEOPLE_M: float = 14.0
const GUNS: Array[StringName] = [
	&"item.shotgun", &"item.rifle", &"item.revolver", &"item.pistol", &"item.nail_gun"
]
const MELEE: Array[StringName] = [
	&"item.halligan_bar",
	&"item.saw_axe",
	&"item.combat_knife",
	&"item.sign_glaive",
	&"item.sabre",
	&"item.machete",
	&"item.fire_axe",
	&"item.nail_bat",
	&"item.boar_spear",
	&"item.meat_cleaver",
	&"item.hatchet",
	&"item.crowbar",
	&"item.baseball_bat",
	&"item.pipe_wrench",
	&"item.sledgehammer",
	&"item.hunting_knife",
	&"item.frying_pan",
	&"item.claw_hammer",
	&"item.kitchen_knife"
]
## How much each place further down that list takes from a weapon's worth.
const STEP_DOWN: float = 0.04
const SPARES: int = 2
## What it carries at most of the things that have no other limit.
const LIMITS: Dictionary[StringName, int] = {
	&"item.wood": 24,
	&"item.scrap": 12,
	&"item.cloth": 10,
	&"item.tape": 6,
	&"item.electronics": 8,
	&"item.fuel": 6,
	&"item.battery": 2,
	&"item.chemicals": 0,
	&"item.respirator_filter": 3
}
const BROKEN: float = 0.2
const MOST_OF_A_CURE: int = 8
## Free slots that the backpack should have after a search.
const ROOM: int = 4

## More than the usual limits, for what the route needs.
var wanted: Dictionary[StringName, int] = {}


func _init(scene_tree: SceneTree, book: PlaythroughLog, chance_to_block: float) -> void:
	super(scene_tree, book, chance_to_block)
	is_talkative = true
	weapons = MELEE.duplicate()


## Whether it holds everything in the list.
func has_all(list: Dictionary[StringName, int]) -> bool:
	return list.keys().all(func(id: StringName) -> bool: return count_with_worn(id) >= list[id])


func count_with_worn(id: StringName) -> int:
	return inventory().count_of(id) + inventory().equipment.count_of(id)


## What is packed at the board, or handed over, must not be worn.
func take_off(slot: StringName) -> void:
	var bag: InventoryComponent = inventory()
	if bag.worn(slot) == null:
		return
	var index: int = InventoryComponent.EQUIPMENT_SLOTS.find(slot)
	if not ItemGrid.move(bag.equipment, index, bag.backpack, bag.backpack.first_empty()):
		log_book.say("no room to take off the %s" % bag.worn(slot).item_id, player())


## What it is gathering for the route does not go into a repair, unless it is about to be unarmed.
func may_repair(weapon: WeaponStack) -> bool:
	if weapon.condition() < BROKEN:
		return true
	var cost: Dictionary[StringName, int] = weapon.repair_cost()
	return cost.keys().all(
		func(id: StringName) -> bool:
			return not wanted.has(id) or count_with_worn(id) - cost[id] >= wanted[id]
	)


func spare_wood() -> int:
	return super() - (wanted.get(&"item.wood", 0) as int)


## Everything on it, for the log.
func carried() -> String:
	var names: Array[String] = []
	for grid: ItemGrid in [inventory().hotbar, inventory().backpack, inventory().equipment]:
		for index: int in grid.size():
			if grid.at(index) != null:
				var id: String = String(grid.at(index).item_id).trim_prefix("item.")
				names.append("%s %d" % [id, grid.at(index).count])
		names.append("/")
	return ", ".join(names)


func threat(reach_m: float = THREAT_M) -> Node2D:
	var near: Node2D = super(reach_m)
	if near != null or _gun() == &"" or reach_m != THREAT_M:
		return near
	return _shooting_target()


## Somebody who hunts the player and stands in the open.
func _shooting_target() -> Node2D:
	var best: Node2D = null
	var best_distance: float = INF
	var level: Layers.Level = LevelBody.level_of(player())
	var hunters: Array[Node] = tree.get_nodes_in_group(Groups.INFECTED)
	hunters.append_array(tree.get_nodes_in_group(HumanSystem.UNITS))
	for node: Node in hunters:
		var body: Node2D = node as Node2D
		var distance: float = body.global_position.distance_to(here_now())
		var reach: float = Units.m(PEOPLE_M if body is HumanUnit else SIGHT_M)
		if distance > minf(reach, best_distance) or LevelBody.level_of(body) != level:
			continue
		if _hunts(body) and SightQuery.is_clear(player(), here_now(), body.global_position, level):
			best = body
			best_distance = distance
	return best


func _fight(enemy: Node2D) -> void:
	var gun: StringName = _gun()
	if gun == &"" or _shooting_target() == null:
		await super(enemy)
		return
	_hold(gun)
	Input.action_press(&"block")
	for _shot: int in SHOTS:
		var target: Node2D = _shooting_target()
		if target == null or _gun() == &"" or HealthComponent.of(player()).is_dead():
			break
		if health_share() < HURT and count_healing() > 0:
			await bot.press(&"quick_heal")
		bot.aim_at(target.global_position)
		_step_back(target)
		await bot.seconds(0.4)
		if is_instance_valid(target):
			bot.aim_at(target.global_position)
		var weapon: WeaponStack = WeaponHands.of(player()).weapon
		if weapon != null and weapon.loaded() == 0:
			await bot.press(&"reload")
			await bot.seconds(2.0)
		await bot.press(&"attack_light")
	bot.steer(Vector2.ZERO)
	Input.action_release(&"block")
	bot.stop_aiming()


## Away from whoever is close, as far as the walls allow.
func _step_back(enemy: Node2D) -> void:
	var here: Vector2 = here_now()
	var away: Vector2 = enemy.global_position.direction_to(here)
	if enemy.global_position.distance_to(here) > Units.m(3.0):
		bot.steer(Vector2.ZERO)
		return
	for turn: float in [0.0, 0.8, -0.8, 1.6, -1.6]:
		var goal: Vector2 = here + away.rotated(turn) * Units.m(1.5)
		if SightQuery.is_clear(player(), here, goal, LevelBody.level_of(player())):
			bot.steer(away.rotated(turn))
			return
	bot.steer(Vector2.ZERO)


## The best gun that works and has rounds, or empty.
func _gun() -> StringName:
	for id: StringName in GUNS:
		for grid: ItemGrid in [inventory().hotbar, inventory().backpack]:
			for index: int in grid.size():
				if grid.at(index) == null or grid.at(index).item_id != id:
					continue
				var weapon: WeaponStack = WeaponStack.of(grid.at(index))
				var rounds: int = weapon.loaded() + inventory().count_of(weapon.def.ammo)
				if weapon.condition() > 0.05 and rounds > 0:
					return id
	return &""


func _hold(id: StringName) -> void:
	if inventory().held() != null and inventory().held().item_id == id:
		return
	for grid: ItemGrid in [inventory().hotbar, inventory().backpack]:
		for index: int in grid.size():
			if grid.at(index) != null and grid.at(index).item_id == id:
				inventory().equip(grid, index)
				return


## Drops what is worth least until a few slots are free.
func _make_room() -> void:
	var backpack: ItemGrid = inventory().backpack
	for index: int in backpack.size():
		var stack: ItemStack = backpack.at(index)
		if stack != null and _free_slots() < ROOM and not _is_worth_keeping(stack):
			inventory().drop(backpack, index)


func _free_slots() -> int:
	var free: int = 0
	for index: int in inventory().backpack.size():
		free += int(inventory().backpack.at(index) == null)
	return free


## What it would not even barter away.
func is_needed(stack: ItemStack) -> bool:
	var id: StringName = stack.item_id
	if ItemDef.of(stack).category == &"quest" or String(id).begins_with("item.evidence"):
		return true
	if wanted.has(id) or id in GUNS or id == &"item.shells" or (id in weapons):
		return true
	return RouteDef.all().any(func(route: RouteDef) -> bool: return _asks_for(route, id))


func _is_worth_keeping(stack: ItemStack) -> bool:
	var id: StringName = stack.item_id
	var def: ItemDef = ItemDef.of(stack)
	if def.category == &"quest":
		return true
	if def.has_tag(InventoryComponent.HEALING_TAG):
		return inventory().count_of(id) <= MOST_OF_A_CURE
	if id in CURES or String(id).begins_with("item.evidence") or wanted.has(id):
		return true
	if LIMITS.has(id):
		return inventory().count_of(id) <= LIMITS[id]
	if RouteDef.all().any(func(route: RouteDef) -> bool: return _asks_for(route, id)):
		return true
	if id in GUNS or id == &"item.shells" or String(id).ends_with("_rounds"):
		return true
	return id in weapons and _is_among_the_best(WeaponStack.of(stack))


func _asks_for(route: RouteDef, item: StringName) -> bool:
	return route.needs.any(func(need: RouteRequirement) -> bool: return need.item == item)


## One in hand and some spares, because a worn one does little.
func _is_among_the_best(weapon: WeaponStack) -> bool:
	var better: int = 0
	for grid: ItemGrid in [inventory().hotbar, inventory().backpack]:
		for index: int in grid.size():
			var other: WeaponStack = WeaponStack.of(grid.at(index))
			if other != null and other.stack.item_id in weapons and other.stack != weapon.stack:
				better += int(worth_of(other) >= worth_of(weapon))
	return better <= SPARES


## A fresh hammer beats a broken machete.
func worth_of(weapon: WeaponStack) -> float:
	return weapon.power() * (1.0 - STEP_DOWN * weapons.find(weapon.stack.item_id))
