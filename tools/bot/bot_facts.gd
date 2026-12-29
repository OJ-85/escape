class_name BotFacts
extends RefCounted
## What a scenario can ask about the game. Every public method can be used in an `expect`
## expression, such as "health('Husk') < 60 and events('player.died') == 0".

## What the methods answered since the last call of `ask`, for readable failures.
var answers: Dictionary[String, String] = {}

var _tree: SceneTree = null
var _counts: Dictionary[String, int] = {}
var _connections: Array[Callable] = []


func _init(tree: SceneTree) -> void:
	_tree = tree


## Starts counting every event of every domain.
func listen() -> void:
	for property: Dictionary in Events.get_script().get_script_property_list():
		var domain: Variant = Events.get(property["name"] as String)
		if domain is RefCounted:
			_listen_to(property["name"] as String, domain as RefCounted)
	for entry: ExtensionEntry in Extensions.entries(&"event_domains"):
		_listen_to(String(entry.id), Events.domain(entry.id))


func stop_listening() -> void:
	for disconnect_one: Callable in _connections:
		disconnect_one.call()
	_connections.clear()


## Every event with the number of times it was emitted since `listen`.
func event_counts() -> Dictionary[String, int]:
	return _counts.duplicate()


## Evaluates an expression. Returns "" when it is true, otherwise what is wrong.
func ask(expression: String) -> String:
	answers.clear()
	var parser: Expression = Expression.new()
	if parser.parse(expression) != OK:
		return "cannot read '%s': %s" % [expression, parser.get_error_text()]
	var result: Variant = parser.execute([], self, false)
	if parser.has_execute_failed():
		return "'%s' failed: %s%s" % [expression, parser.get_error_text(), _answers_text()]
	if not result is bool:
		return "'%s' is %s, not true or false" % [expression, result]
	if result as bool:
		return ""
	return "'%s' is false%s" % [expression, _answers_text()]


## An entity in the world by node name, "Player", or "@group" for the nearest of a group.
func node(id: String) -> Node2D:
	var player: Node2D = _tree.get_first_node_in_group(Groups.PLAYER) as Node2D
	if id == "Player":
		return player
	if id.begins_with("@"):
		return _nearest(StringName(id.trim_prefix("@")), player)
	var world: WorldRoot = WorldRoot.current(_tree)
	return null if world == null else world.find_child(id, true, false) as Node2D


## A node below an entity, for what a feature documents, such as part('Player', 'Inventory').
func part(id: String, part_name: String) -> Node:
	var owner: Node = node(id)
	return null if owner == null else owner.find_child(part_name, true, false)


func exists(id: String) -> bool:
	return _note("exists('%s')" % id, node(id) != null)


func health(id: String) -> float:
	var component: HealthComponent = HealthComponent.of(node(id))
	return _note("health('%s')" % id, component.health if component != null else 0.0)


## False when dead, and when the body is already gone.
func alive(id: String) -> bool:
	var component: HealthComponent = HealthComponent.of(node(id))
	return _note("alive('%s')" % id, component != null and not component.is_dead())


## A meter such as 'stamina' or 'viral_load'.
func meter(id: String, meter_id: String) -> float:
	var component: MeterComponent = MeterComponent.of(node(id), StringName(meter_id))
	var value: float = component.value if component != null else 0.0
	return _note("meter('%s', '%s')" % [id, meter_id], value)


## 'below', 'street' or 'roof'.
func level(id: String) -> String:
	return _note("level('%s')" % id, String(Layers.LEVEL_NAMES[LevelBody.level_of(node(id))]))


func metres_between(a: String, b: String) -> float:
	var from: Node2D = node(a)
	var to: Node2D = node(b)
	var units: float = INF
	if from != null and to != null:
		units = from.global_position.distance_to(to.global_position)
	return _note("metres_between('%s', '%s')" % [a, b], Units.to_metres(units))


## How many nodes are in a group, such as 'infected'.
func count(group: String) -> int:
	return _note("count('%s')" % group, _tree.get_node_count_in_group(StringName(group)))


## How often an event was emitted since the scenario began, such as 'combat.entity_died'.
func events(event: String) -> int:
	if not _counts.has(event):
		answers["events('%s')" % event] = "no such event"
		return -1
	return _note("events('%s')" % event, _counts[event])


func day() -> int:
	return _note("day()", GameClock.day())


func hour() -> float:
	return _note("hour()", GameClock.hour())


func paused() -> bool:
	return _note("paused()", _tree.paused)


func _nearest(group: StringName, player: Node2D) -> Node2D:
	var best: Node2D = null
	for candidate: Node in _tree.get_nodes_in_group(group):
		var other: Node2D = candidate as Node2D
		if other == null or (HealthComponent.of(other) != null and not _is_alive(other)):
			continue
		if best == null or player == null:
			best = other
			continue
		var origin: Vector2 = player.global_position
		if (
			origin.distance_squared_to(other.global_position)
			< origin.distance_squared_to(best.global_position)
		):
			best = other
	return best


func _is_alive(entity: Node) -> bool:
	return not HealthComponent.of(entity).is_dead()


func _listen_to(domain_name: String, domain: RefCounted) -> void:
	for info: Dictionary in domain.get_signal_list():
		var event: String = "%s.%s" % [domain_name, info["name"]]
		_counts[event] = 0
		var arguments: int = (info["args"] as Array).size()
		var tally: Callable = _tally.bind(event)
		if arguments > 0:
			tally = tally.unbind(arguments)
		var source: Signal = Signal(domain, StringName(info["name"] as String))
		source.connect(tally)
		_connections.append(source.disconnect.bind(tally))


func _tally(event: String) -> void:
	_counts[event] += 1


func _note(question: String, answer: Variant) -> Variant:
	answers[question] = str(answer)
	return answer


func _answers_text() -> String:
	var lines: PackedStringArray = []
	for question: String in answers:
		lines.append("%s is %s" % [question, answers[question]])
	return "" if lines.is_empty() else ". " + ", ".join(lines)
