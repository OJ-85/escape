class_name Bot
extends RefCounted
## Plays the game through its input actions, as a person would. Knows only the contracts in
## game/core. Used by scenario tests, scenario files and simulations. See docs/features/bot.md.

## How near the bot must come to a corner of its path, in world units.
const CORNER_REACH: float = 4.0
const REPATH_FRAMES: int = 30
## Moving less than this between two looks at the path means that something is in the way.
const STUCK_DISTANCE: float = 8.0
## Frames of unchanged navigation, with a real pause in each, that count as settled.
const QUIET_FRAMES: int = 15
const NOWHERE: Vector2 = Vector2.INF

var tree: SceneTree = null
var player: Node2D:
	get:
		return tree.get_first_node_in_group(Groups.PLAYER) as Node2D

## Asked in every frame on the way. When it returns true, the bot stops where it is and the
## walk counts as not arrived. For callers that have to react to danger.
var interrupted: Callable = Callable()

## Steps back in a fight when several enemies are close.
var avoids_crowds: bool = false

## Whether the engine rebuilds navigation on another thread, so that the bot has to wait for it.
var has_background_navigation: bool = true

var _sidestep: float = 1.0


func _init(scene_tree: SceneTree) -> void:
	tree = scene_tree


## Lets go of every action. Call it when the bot is done.
static func let_go() -> void:
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)


## Creates a sandbox scene, ready to be added to the tree, or null when there is none.
static func load_sandbox(sandbox_name: String) -> Sandbox:
	var path: String = SandboxIndex.find(sandbox_name)
	return null if path == "" else (load(path) as PackedScene).instantiate() as Sandbox


## Tilts one axis of a stick, from -1 to 1.
static func push(positive: StringName, negative: StringName, amount: float) -> void:
	Input.action_release(negative if amount > 0.0 else positive)
	if amount == 0.0:
		Input.action_release(negative)
	else:
		Input.action_press(positive if amount > 0.0 else negative, absf(amount))


func frames(amount: int) -> void:
	for _frame: int in amount:
		await tree.physics_frame


func seconds(amount: float) -> void:
	await frames(_to_frames(amount))


func press(action: StringName) -> void:
	await hold(action, 0.0)
	await frames(2)


func hold(action: StringName, amount: float) -> void:
	Input.action_press(action)
	await frames(maxi(_to_frames(amount), 2))
	Input.action_release(action)


## Waits for a condition. Returns false when it does not come true in time.
func wait_until(condition: Callable, time_limit: float) -> bool:
	for _frame: int in _to_frames(time_limit):
		if condition.call() as bool:
			return true
		await frames(1)
	return condition.call() as bool


## Points the right stick at a place in the world. It stays there until the next call.
func aim_at(point: Vector2) -> void:
	_tilt(&"aim", player.global_position.direction_to(point))


func stop_aiming() -> void:
	_tilt(&"aim", Vector2.ZERO)


## Steers in a straight line. Returns false if it does not arrive in time.
func walk_to(point: Vector2, reach: float = 6.0, time_limit: float = 10.0) -> bool:
	var frames_left: int = _to_frames(time_limit)
	while player.global_position.distance_to(point) > reach and frames_left > 0:
		_tilt(&"move", player.global_position.direction_to(point))
		await frames(1)
		frames_left -= 1
	_tilt(&"move", Vector2.ZERO)
	return frames_left > 0


## Finds a way around walls and opens doors. Without navigation it walks straight.
func go_to(point: Vector2, reach: float = 8.0, time_limit: float = 30.0) -> bool:
	var arrived: Callable = func() -> bool:
		return player.global_position.distance_to(point) <= reach
	return await _travel(func() -> Vector2: return point, arrived, time_limit)


## Goes to something that may move, or disappear on the way.
func go_to_node(node: Node2D, reach: float = 48.0, time_limit: float = 30.0) -> bool:
	var goal: Callable = _position_of.bind(weakref(node))
	var arrived: Callable = func() -> bool:
		return player.global_position.distance_to(goal.call() as Vector2) <= reach
	return await _travel(goal, arrived, time_limit)


## Goes to a thing and interacts with it. Returns whether the thing reacted.
func use(node: Node2D, time_limit: float = 30.0) -> bool:
	var wanted: int = Components.entity_of(node).get_instance_id()
	var in_reach: Callable = func() -> bool:
		var target: Interactable = _interact_target()
		return target != null and Components.entity_of(target).get_instance_id() == wanted
	if not await _travel(_position_of.bind(weakref(node)), in_reach, time_limit):
		return false
	return await _interact()


## Fights hand to hand until one side is dead. `skill` is the chance, from 0 to 1, that the
## bot blocks an attack it sees coming. Returns whether the bot won in time.
func fight(
	enemy: Node2D, time_limit: float = 30.0, skill: float = 1.0, strike_reach: float = 40.0
) -> bool:
	var fighter: BotFighter = BotFighter.new(self, enemy, skill, strike_reach)
	var won: bool = await fighter.run(_to_frames(time_limit))
	_tilt(&"move", Vector2.ZERO)
	stop_aiming()
	return won


## Moves the left stick. For steps of one frame; the methods above stop by themselves.
func steer(direction: Vector2) -> void:
	_tilt(&"move", direction)


## The next point on the way, for callers that steer frame by frame.
func path_to(point: Vector2) -> PackedVector2Array:
	var level: Layers.Level = LevelBody.level_of(player)
	return NavigationServer2D.map_get_path(
		player.get_world_2d().navigation_map,
		player.global_position,
		point,
		true,
		Layers.nav_bit(Layers.NavKind.WALK, level)
	)


## The engine updates navigation on another thread, in real time, while headless frames take
## almost none. So wait until it has stopped changing.
func navigation_settled() -> void:
	var map: RID = player.get_world_2d().navigation_map
	var last: int = -1
	var quiet: int = 0
	while quiet < QUIET_FRAMES:
		OS.delay_msec(5)
		await frames(1)
		var now: int = NavigationServer2D.map_get_iteration_id(map)
		quiet = quiet + 1 if now == last else 0
		last = now


func _travel(goal: Callable, arrived: Callable, time_limit: float) -> bool:
	if has_background_navigation:
		await navigation_settled()
	var path: PackedVector2Array = []
	var last: Vector2 = NOWHERE
	var success: bool = false
	for frame: int in _to_frames(time_limit):
		# Reaching an exit ends the scene, and the player with it.
		if not is_instance_valid(player):
			break
		var point: Vector2 = goal.call()
		if not point.is_finite():
			break
		if arrived.call() as bool:
			success = true
			break
		if interrupted.is_valid() and interrupted.call() as bool:
			break
		var here: Vector2 = player.global_position
		if frame % REPATH_FRAMES == 0:
			if last.is_finite() and here.distance_to(last) < STUCK_DISTANCE:
				await _clear_the_way(here.direction_to(point if path.is_empty() else path[0]))
			last = player.global_position
			path = path_to(point)
		while not path.is_empty() and here.distance_to(path[0]) < CORNER_REACH:
			path.remove_at(0)
		steer(here.direction_to(point if path.is_empty() else path[0]))
		await frames(1)
	steer(Vector2.ZERO)
	return success


## Opens what stands in the way. If there is nothing to open, takes a step to the side.
func _clear_the_way(direction: Vector2) -> void:
	var target: Interactable = _interact_target()
	if target != null:
		var towards: Vector2 = player.global_position.direction_to(target.global_position)
		var door: MapDoor = Components.entity_of(target) as MapDoor
		if door != null and door.is_open:
			# One half of a double door is open already, and the bot leans on the post between them.
			steer(towards)
			await seconds(0.25)
			return
		# A stove or workbench never gives way, it only opens its screen over the game.
		if towards.dot(direction) > 0.5 and Components.entity_of(target) is not CraftingBench:
			steer(Vector2.ZERO)
			await _interact()
			return
	_sidestep = -_sidestep
	steer(direction.orthogonal() * _sidestep)
	await seconds(0.25)


func _interact() -> bool:
	var target: Interactable = _interact_target()
	var reactions: Array[Node] = []
	var on_used: Callable = func(actor: Node) -> void: reactions.append(actor)
	target.interacted.connect(on_used)
	# A held interaction needs a moment more than its length.
	await hold(&"interact", target.hold_seconds + 0.1 if target.hold_seconds > 0.0 else 0.0)
	if is_instance_valid(target):
		target.interacted.disconnect(on_used)
	await frames(2)
	return not reactions.is_empty()


func _interact_target() -> Interactable:
	var interactor: Interactor = Interactor.of(player)
	if interactor == null or not is_instance_valid(interactor.target):
		return null
	return interactor.target


func _position_of(node: WeakRef) -> Vector2:
	var target: Node2D = node.get_ref() as Node2D
	return target.global_position if target != null and target.is_inside_tree() else NOWHERE


func _tilt(stick: String, direction: Vector2) -> void:
	push(StringName(stick + "_right"), StringName(stick + "_left"), direction.x)
	push(StringName(stick + "_down"), StringName(stick + "_up"), direction.y)


## Seconds of play. With a slower game speed each of them takes more frames.
func _to_frames(amount: float) -> int:
	return maxi(roundi(amount * Engine.physics_ticks_per_second / AccessSpeed.share()), 1)
