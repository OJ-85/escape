extends GutTest
## Rooms stay hidden until the player has looked into them.

const SIZE: Vector2i = Vector2i(5, 3)

var _world: WorldRoot = null
var _senses: SensesSystem = null
var _room: InteriorShade = null
var _field: SightField = null
var _mask: UnseenMask = null


func before_each() -> void:
	GameClock.reset()
	GameClock.running = false
	GameClock.set_time(1, 12.0)
	SeenRooms.current().load_state({})
	_world = WorldRoot.new()
	add_child_autofree(_world)
	_senses = SensesSystem.current(get_tree())
	_room = InteriorShade.new()
	_room.id = SeenRooms.id_of(&"test.house.street.4_4", "8x8")
	_room.size = Vector2(8, 8) * Units.PER_METRE
	_room.position = Vector2(8, 0) * Units.PER_METRE
	_room.daylight = 1.0
	_world.add_child(_room)
	_field = SightField.new()
	_mask = UnseenMask.new()


func after_each() -> void:
	GameClock.reset()
	SeenRooms.current().load_state({})


func _look(facing: float) -> void:
	await wait_physics_frames(2)
	_field.facing = facing
	for _look_number: int in 4:
		_field.cast(_senses)
		_mask.look(_senses, _field)


func _is_hidden(x: float, y: float) -> bool:
	return _mask.is_hidden(Vector2(x, y) * Units.PER_METRE)


func test_a_room_out_of_sight_is_a_roof() -> void:
	await _look(PI)
	assert_true(_is_hidden(8, 0))
	assert_false(_is_hidden(-8, 0), "the street never is")


func test_what_was_seen_stays_known() -> void:
	await _look(0.0)
	assert_false(_is_hidden(8, 0))
	await _look(PI)
	assert_false(_is_hidden(8, 0))


func test_walls_keep_a_room_unknown() -> void:
	var scene: PackedScene = load("res://game/core/sandbox/wall.tscn")
	var wall: Node2D = scene.instantiate() as Node2D
	wall.scale = Vector2(1.0, 20.0)
	_world.spawn(wall, Vector2(2.5, 0) * Units.PER_METRE, Layers.Level.STREET)
	await _look(0.0)
	assert_true(_is_hidden(8, 0))


func test_a_dark_room_is_not_known_by_looking_in() -> void:
	_room.daylight = 0.0
	await _look(0.0)
	assert_true(_is_hidden(8, 0))


func test_it_survives_a_save() -> void:
	var seen: SeenRooms = SeenRooms.current()
	var id: String = SeenRooms.id_of(&"test.shop.street.1_1", "5x3")
	seen.see(id, SIZE, Vector2i(4, 2))
	seen.see("%s12" % SeenRooms.UNNAMED, SIZE, Vector2i.ZERO)
	var state: Dictionary = JSON.parse_string(JSON.stringify(seen.save_state()))
	assert_eq(state.keys(), [id], "rooms without a name are not saved")
	seen.load_state(state)
	assert_true(seen.sees(id, SIZE, Vector2i(4, 2)))
	assert_false(seen.sees(id, SIZE, Vector2i(3, 2)))
