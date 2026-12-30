class_name HomeDefender
extends RefCounted
## Holds a home through one night like a careful but mediocre person: fights whoever gets in,
## shoots while there are rounds, heals, and mends the boards between two waves.

const SIGHT_M: float = 6.5
const HURT: float = 0.55
const SHOTS: int = 5

var kills: int = 0
var least_health: float = 1.0
var damage: float = 0.0
## Damage by kind of enemy.
var losses: Dictionary[String, float] = {}

var _bot: Bot = null
var _home: Hideout = null
var _skill: float = 0.6
var _post: Vector2 = Vector2.ZERO
var _melee: StringName = &""
var _gun: StringName = &""


func _init(bot: Bot, home: Hideout, skill: float, melee: StringName, gun: StringName) -> void:
	_bot = bot
	_home = home
	_skill = skill
	_melee = melee
	_gun = gun
	_post = bot.player.global_position
	_bot.interrupted = func() -> bool: return is_over() or _target() != null
	Events.combat.entity_died.connect(_on_died)
	HealthComponent.of(bot.player).damaged.connect(_on_hurt)


## Plays until dawn or death. Returns whether the player saw the morning.
func run() -> bool:
	while not is_over():
		await _act()
	_bot.interrupted = Callable()
	Events.combat.entity_died.disconnect(_on_died)
	return not _is_dead()


func is_over() -> bool:
	return _is_dead() or not GameClock.is_night()


func worst() -> String:
	var parts: PackedStringArray = []
	for cause: String in losses:
		parts.append("%s:%.0f" % [cause, losses[cause]])
	return " ".join(parts)


func _is_dead() -> bool:
	return HealthComponent.of(_bot.player).is_dead()


func _act() -> void:
	if _bot.tree.paused:
		await leave_menu(_bot)
		return
	var enemy: Node2D = _target()
	if enemy != null:
		if _rounds() > 0:
			await _shoot()
		else:
			await _strike(enemy)
	elif _health() < HURT and await _heal():
		pass
	elif _weak_board() != null:
		await _bot.use(_weak_board(), 10.0)
	elif _bot.player.global_position.distance_to(_post) > Units.m(1.0):
		await _bot.go_to(_post, 16.0, 6.0)
	elif _is_quiet():
		_pass_time()
		await _bot.frames(2)
	else:
		await _bot.frames(10)


func _is_quiet() -> bool:
	var director: NightDirector = NightDirector.current(_bot.tree)
	return not director.is_attacking() and director.active_events.is_empty()


## Lies down until the next wave, where the difficulty allows it, or else waits for it. Either
## way nothing happens, so the clock may run ahead.
func _pass_time() -> void:
	var hours: float = 1.0 / 30.0
	hours = minf(hours, NightDirector.current(_bot.tree).minutes_to_next() / 60.0)
	hours = maxf(hours, 0.001)
	var tuning: TuningTable = Content.tuning(&"hideout")
	if tuning.number("sleep.at_night") > 0.0:
		var health: HealthComponent = HealthComponent.of(_bot.player)
		health.heal(health.max_health * tuning.number("sleep.healed_per_hour") * hours)
	GameClock.advance(hours * 60.0)


## A choice of a mutation waits for an answer.
static func leave_menu(with: Bot) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = &"ui_accept"
		event.pressed = pressed
		Input.parse_input_event(event)
		await with.frames(5)


func _strike(enemy: Node2D) -> void:
	_hold(_melee)
	if _health() < HURT:
		await _heal()
	if is_instance_valid(enemy):
		await _bot.fight(enemy, 5.0, _skill)


func _shoot() -> void:
	_hold(_gun)
	Input.action_press(&"block")
	for _shot: int in SHOTS:
		var enemy: Node2D = _target()
		if enemy == null or is_over() or _rounds() == 0:
			break
		if _health() < HURT:
			await _bot.press(&"quick_heal")
		_bot.aim_at(enemy.global_position)
		_step_back(enemy)
		await _bot.seconds(0.4)
		if is_instance_valid(enemy):
			_bot.aim_at(enemy.global_position)
		if WeaponHands.of(_bot.player).weapon.loaded() == 0:
			await _bot.press(&"reload")
			await _bot.seconds(2.0)
		await _bot.press(&"attack_light")
	_bot.steer(Vector2.ZERO)
	Input.action_release(&"block")
	_bot.stop_aiming()


func _step_back(enemy: Node2D) -> void:
	var here: Vector2 = _bot.player.global_position
	var away: Vector2 = enemy.global_position.direction_to(here)
	if enemy.global_position.distance_to(here) > Units.m(3.0):
		_bot.steer(Vector2.ZERO)
		return
	for turn: float in [0.0, 0.8, -0.8, 1.6, -1.6]:
		var goal: Vector2 = here + away.rotated(turn) * Units.m(1.5)
		if SightQuery.is_clear(_bot.player, here, goal, LevelBody.level_of(_bot.player)):
			_bot.steer(away.rotated(turn))
			return
	_bot.steer(Vector2.ZERO)


func _heal() -> bool:
	var before: float = _health()
	await _bot.press(&"quick_heal")
	await _bot.seconds(0.5)
	return _health() > before


func _hold(item: StringName) -> void:
	var inventory: InventoryComponent = InventoryComponent.of(_bot.player)
	if inventory.held() != null and inventory.held().item_id == item:
		return
	for grid: ItemGrid in [inventory.hotbar, inventory.backpack]:
		for index: int in grid.size():
			if grid.at(index) != null and grid.at(index).item_id == item:
				inventory.equip(grid, index)
				return


## In the gun and in the pockets.
func _rounds() -> int:
	if _gun == &"":
		return 0
	var inventory: InventoryComponent = InventoryComponent.of(_bot.player)
	for grid: ItemGrid in [inventory.hotbar, inventory.backpack]:
		for index: int in grid.size():
			if grid.at(index) != null and grid.at(index).item_id == _gun:
				var weapon: WeaponStack = WeaponStack.of(grid.at(index))
				if weapon.condition() <= 0.0:
					return 0
				return weapon.loaded() + inventory.count_of(weapon.def.ammo)
	return 0


func _weak_board() -> HideoutBarricade:
	if InventoryComponent.of(_bot.player).count_of(HideoutBarricade.MATERIAL_ITEM) < 4:
		return null
	for place: HideoutBarricade in HideoutSystem.current(_bot.tree).barricades(_home.area.id):
		if not place.host is MapDoor:
			continue
		if place.is_built and _share(place) < 0.5:
			return place
		if not place.is_built and not _is_crowded(place.global_position):
			return place
	return null


func _is_crowded(at: Vector2) -> bool:
	for infected: Infected in NightDirector.current(_bot.tree).attackers():
		if infected.global_position.distance_to(at) < Units.m(6.0):
			return true
	return false


func _target() -> Node2D:
	var best: Node2D = null
	var best_distance: float = Units.m(SIGHT_M)
	var here: Vector2 = _bot.player.global_position
	var level: Layers.Level = LevelBody.level_of(_bot.player)
	for node: Node in _bot.tree.get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or HealthComponent.of(infected).is_dead():
			continue
		var distance: float = infected.global_position.distance_to(here)
		if distance >= best_distance or LevelBody.level_of(infected) != level:
			continue
		if infected.state == Infected.State.DORMANT:
			continue
		if SightQuery.is_clear(_bot.player, here, infected.global_position, level):
			best = infected
			best_distance = distance
	return best


func _health() -> float:
	return _share(_bot.player)


func _share(node: Node) -> float:
	var health: HealthComponent = HealthComponent.of(node)
	return health.health / health.max_health


func _on_hurt(info: DamageInfo) -> void:
	var cause: String = String(info.meta.get(&"enemy", info.type)).trim_prefix("enemy.")
	losses[cause] = (losses.get(cause, 0.0) as float) + info.amount
	damage += info.amount
	least_health = minf(least_health, _health())


func _on_died(entity: Node, _info: DamageInfo) -> void:
	kills += int(entity is Infected)
