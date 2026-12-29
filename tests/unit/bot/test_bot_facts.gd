extends GutTest
## Questions about the game, and answers that explain a failure.

var _facts: BotFacts = null


func before_each() -> void:
	_facts = BotFacts.new(get_tree())
	GameClock.reset()


func test_a_true_expression_has_no_problem() -> void:
	assert_eq(_facts.ask("day() == 1 and count('nobody') == 0"), "")


func test_a_false_expression_says_what_the_values_were() -> void:
	assert_eq(_facts.ask("day() > 3"), "'day() > 3' is false. day() is 1")


func test_broken_expressions_are_problems() -> void:
	assert_string_contains(_facts.ask("day() >"), "cannot read")
	assert_string_contains(_facts.ask("nonsense()"), "failed")
	assert_string_contains(_facts.ask("day()"), "not true or false")


func test_entities_are_found_by_name_and_by_nearest_of_a_group() -> void:
	var world: WorldRoot = WorldRoot.new()
	add_child_autofree(world)
	var player: Node2D = _entity(world, "Someone", Vector2.ZERO)
	player.add_to_group(Groups.PLAYER)
	_entity(world, "Far", Vector2(320, 0)).add_to_group(&"rats")
	_entity(world, "Near", Vector2(-64, 0)).add_to_group(&"rats")
	assert_eq(_facts.node("Player"), player)
	assert_eq(_facts.node("@rats").name, &"Near")
	assert_eq(_facts.metres_between("Player", "Far"), 10.0)
	assert_eq(_facts.metres_between("Player", "Nobody"), INF)
	assert_false(_facts.exists("Nobody"))
	assert_false(_facts.alive("Nobody"))


func test_events_are_counted_whatever_their_arguments() -> void:
	_facts.listen()
	Events.world.day_started.emit(2)
	Events.senses.player_lost.emit(self)
	Events.senses.player_lost.emit(self)
	assert_eq(_facts.ask("events('world.day_started') == 1"), "")
	assert_eq(_facts.ask("events('senses.player_lost') == 2"), "")
	_facts.stop_listening()
	Events.world.day_started.emit(3)
	assert_eq(_facts.events("world.day_started"), 1)
	assert_string_contains(_facts.ask("events('world.typo') == 0"), "no such event")


func _entity(world: WorldRoot, entity_name: String, at: Vector2) -> Node2D:
	var entity: Node2D = Node2D.new()
	entity.name = entity_name
	entity.add_to_group(Groups.ENTITY)
	world.spawn(entity, at, Layers.Level.STREET)
	return entity
