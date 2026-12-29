class_name SignalDefender
extends RefCounted
## Holds the mast through the longest night like a careful person with a shotgun: stands at the
## transmitter, shoots what comes, puts the reels on, mends, and climbs up when the feed trips.

const SIGHT_M: float = 7.0
const HURT: float = 0.6
const LONGEST_FIGHT: int = 6

## What the night was like, for the numbers in the log.
var kills: int = 0
var broken: int = 0
var least_health: float = 1.0
var least_transmitter: float = 1.0
var trips: int = 0
## Health lost to each kind of enemy, or to a kind of damage that nobody dealt.
var losses: Dictionary[String, float] = {}

## Not while it prepares.
var _is_on: bool = false
var _bot: Bot = null
var _system: SignalSystem = null
var _post: Vector2 = Vector2.ZERO


func _init(bot: Bot, system: SignalSystem) -> void:
	_bot = bot
	_system = system
	_post = system.mast.location.cell_to_world(Vector2i(35, 13))
	_bot.interrupted = func() -> bool: return _is_over() or _target() != null
	Events.combat.entity_died.connect(_on_died)
	_system.broadcast.feed_tripped.connect(func() -> void: trips += 1)
	HealthComponent.of(bot.player).damaged.connect(_on_hurt)
	_transmitter().health.died.connect(func(_info: DamageInfo) -> void: broken += 1)


## Boards up the outer doors, as Wren advises. Without the walk, because there is an evening for
## it before anything goes out.
func prepare() -> void:
	for place: HideoutBarricade in HideoutSystem.current(_bot.tree).barricades(
		_system.mast.area.id
	):
		if not place.is_built:
			place.work(_bot.player)


## Plays until the siege is over. Returns whether the corridor opened.
func run() -> bool:
	_is_on = true
	# A night lasts eight minutes, so more than nine mean that the clock stands still.
	var last_frame: int = Engine.get_physics_frames() + 9 * 60 * Engine.physics_ticks_per_second
	while not _is_over() and Engine.get_physics_frames() < last_frame:
		await _act()
		_note()
	_bot.interrupted = Callable()
	Events.combat.entity_died.disconnect(_on_died)
	return QuestLog.current(_bot.tree).has_flag(SignalSystem.CORRIDOR)


func report() -> String:
	return (
		"kills %d, broken %d, least health %.2f, least transmitter %.2f, trips %d, shells %d, hurt by %s"
		% [kills, broken, least_health, least_transmitter, trips, _shells(), _worst()]
	)


func _worst() -> String:
	var parts: PackedStringArray = []
	for cause: String in losses:
		parts.append("%s %.0f" % [cause, losses[cause]])
	return ", ".join(parts) if not parts.is_empty() else "nobody"


func _on_hurt(info: DamageInfo) -> void:
	var cause: String = String(info.meta.get(&"enemy", info.type)).trim_prefix("enemy.")
	losses[cause] = (losses.get(cause, 0.0) as float) + info.amount


func _act() -> void:
	var task: SignalTransmitter.Task = _transmitter().task()
	if _target() != null:
		await _shoot()
	elif _share(_bot.player) < HURT and await _heal():
		pass
	elif not _system.broadcast.is_feed_up:
		await _reset_feed()
	elif LevelBody.level_of(_bot.player) == Layers.Level.ROOF:
		await _use_stairs(Layers.Level.ROOF)
	elif task != SignalTransmitter.Task.NONE:
		await _bot.use(_transmitter(), 12.0)
	elif _weak_board() != null:
		await _bot.use(_weak_board(), 15.0)
	elif _bot.player.global_position.distance_to(_post) > Units.m(1.0):
		await _bot.go_to(_post, 16.0, 8.0)
	else:
		await _bot.frames(10)


## An outer door that lacks boards, or whose boards are half through. New ones only where
## nobody stands.
func _weak_board() -> HideoutBarricade:
	if InventoryComponent.of(_bot.player).count_of(HideoutBarricade.MATERIAL_ITEM) < 4:
		return null
	for place: HideoutBarricade in HideoutSystem.current(_bot.tree).barricades(
		_system.mast.area.id
	):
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


func _shoot() -> void:
	Input.action_press(&"block")
	for _shot: int in LONGEST_FIGHT:
		var enemy: Node2D = _target()
		if enemy == null or _is_over():
			break
		if _share(_bot.player) < HURT:
			await _bot.press(&"quick_heal")
		_bot.aim_at(enemy.global_position)
		_step_back(enemy)
		await _bot.seconds(0.35)
		if is_instance_valid(enemy):
			_bot.aim_at(enemy.global_position)
		var weapon: WeaponStack = WeaponHands.of(_bot.player).weapon
		if weapon.loaded() == 0:
			await _bot.press(&"reload")
			await _bot.seconds(2.0)
		await _bot.press(&"attack_light")
		_note()
	_bot.steer(Vector2.ZERO)
	Input.action_release(&"block")
	_bot.stop_aiming()


## Keeps out of reach of arms, as far as the walls allow.
func _step_back(enemy: Node2D) -> void:
	var here: Vector2 = _bot.player.global_position
	var away: Vector2 = enemy.global_position.direction_to(here)
	if enemy.global_position.distance_to(here) > Units.m(3.0):
		away = Vector2.ZERO
	for turn: float in [0.0, 0.8, -0.8, 1.6, -1.6]:
		var goal: Vector2 = here + away.rotated(turn) * Units.m(1.5)
		if SightQuery.is_clear(_bot.player, here, goal, LevelBody.level_of(_bot.player)):
			_bot.steer(away.rotated(turn))
			return
	_bot.steer(Vector2.ZERO)


func _heal() -> bool:
	var before: float = _share(_bot.player)
	await _bot.press(&"quick_heal")
	await _bot.seconds(0.5)
	return _share(_bot.player) > before


func _reset_feed() -> void:
	if LevelBody.level_of(_bot.player) != Layers.Level.ROOF:
		await _use_stairs(Layers.Level.STREET)
		return
	for node: Node in _bot.tree.get_nodes_in_group(Groups.ENTITY):
		if node is SignalFeed:
			await _bot.use(node as Node2D, 20.0)
			return


func _use_stairs(from: Layers.Level) -> void:
	for node: Node in _bot.tree.get_nodes_in_group(Groups.ENTITY):
		var link: MapLink = node as MapLink
		if link != null and LevelBody.level_of(link) == from:
			if _system.mast.area.world_rect().has_point(link.global_position):
				# The climb takes a moment, and a second press would lead back again.
				await _bot.use(link, 20.0)
				await _bot.seconds(1.0)
				return
	await _bot.frames(5)


## The nearest one in the open on the same level.
func _target() -> Node2D:
	var best: Node2D = null
	var best_distance: float = Units.m(SIGHT_M)
	var here: Vector2 = _bot.player.global_position
	var level: Layers.Level = LevelBody.level_of(_bot.player)
	for node: Node in _bot.tree.get_nodes_in_group(Groups.INFECTED):
		var body: Node2D = node as Node2D
		var distance: float = body.global_position.distance_to(here)
		if distance >= best_distance or LevelBody.level_of(body) != level:
			continue
		if HealthComponent.of(body).is_dead():
			continue
		if SightQuery.is_clear(_bot.player, here, body.global_position, level):
			best = body
			best_distance = distance
	return best


func _is_over() -> bool:
	var has_ended: bool = _is_on and not _system.is_siege()
	# After a death the player wakes elsewhere, and the mast is no longer loaded.
	return has_ended or _transmitter() == null or HealthComponent.of(_bot.player).is_dead()


func _note() -> void:
	least_health = minf(least_health, _share(_bot.player))
	if _transmitter() != null:
		least_transmitter = minf(least_transmitter, _share(_transmitter()))


func _share(node: Node) -> float:
	var health: HealthComponent = HealthComponent.of(node)
	return health.health / health.max_health


func _shells() -> int:
	return InventoryComponent.of(_bot.player).count_of(&"item.shells")


func _transmitter() -> SignalTransmitter:
	return SignalTransmitter.current(_bot.tree)


func _on_died(entity: Node, _info: DamageInfo) -> void:
	kills += int(entity is Infected)
