class_name FullRunAirGuard
extends RefCounted
## Guards the helicopter for a night: fights what comes near, starts the generator again, and
## patches the hull.

const NEAR_M: float = 7.0
const FAR_M: float = 14.0
const LONGEST_SECONDS: float = 900.0
## Fights in vain with one enemy before it counts as out of reach, behind a wall for example.
const MOST_FIGHTS: int = 4

var _me: FullRunBot = null
## Beside the helicopter. The cot it may have rested on is so far away that the work stops.
var _post: Vector2 = Vector2.ZERO
var _least_hull: float = 1.0
var _fights: Dictionary[int, int] = {}


func _init(bot: FullRunBot, post: Vector2) -> void:
	_me = bot
	_post = post


func report() -> String:
	return "least hull %.2f" % _least_hull


func run() -> void:
	var field: AirField = AirField.current(_me.tree)
	var left: int = roundi(LONGEST_SECONDS * Engine.physics_ticks_per_second)
	var last: int = Engine.get_physics_frames() + left
	while field.defence != null and field.flight == null and Engine.get_physics_frames() < last:
		if HealthComponent.of(_me.player()).is_dead():
			return
		if _me.tree.paused:
			await _me._leave_menu()
			continue
		_least_hull = minf(_least_hull, field.defence.hull_share())
		await _act(field)


func _act(field: AirField) -> void:
	var enemy: Node2D = _nearest(NEAR_M)
	if _me.health_share() < 0.55 and _me.count_healing() > 0:
		await _me.bot.press(&"quick_heal")
		await _me.bot.seconds(0.4)
	elif enemy != null:
		await _fight(enemy)
	elif field.helicopter() == null or _me.nearest("AirGenerator") == null:
		# So far away that the field is not loaded.
		await _me.go(_post, 2.0)
		await _me.bot.frames(6)
	elif not field.defence.has_power:
		await _me.bot.use(_me.nearest("AirGenerator"), 15.0)
	elif field.defence.hull_share() < 0.7 and _nearest(FAR_M) == null:
		await _me.bot.use(field.helicopter(), 8.0)
	elif _nearest(FAR_M) != null:
		await _me.bot.go_to(_nearest(FAR_M).global_position, 160.0, 2.0)
	elif _me.here_now().distance_to(_post) > 90.0:
		await _me.bot.go_to(_post, 40.0, 4.0)
	else:
		await _me.bot.frames(6)


func _fight(enemy: Node2D) -> void:
	var id: int = enemy.get_instance_id()
	var health: float = HealthComponent.of(enemy).health
	await _me._fight(enemy)
	var is_unharmed: bool = is_instance_valid(enemy) and HealthComponent.of(enemy).health >= health
	_fights[id] = (_fights.get(id, 0) as int) + 1 if is_unharmed else 0


func _nearest(metres: float) -> Node2D:
	var best: Node2D = null
	var best_distance: float = Units.m(metres)
	for node: Node in _me.tree.get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		var distance: float = infected.global_position.distance_to(_me.here_now())
		if HealthComponent.of(infected).is_dead() or distance >= best_distance:
			continue
		if LevelBody.level_of(infected) != Layers.Level.STREET:
			continue
		if (_fights.get(infected.get_instance_id(), 0) as int) >= MOST_FIGHTS:
			continue
		if infected.state != Infected.State.DORMANT:
			best = infected
			best_distance = distance
	return best
