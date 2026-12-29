extends GutTest
## Vibration of the gamepad.

var _rumble: FeelRumble = null
var _felt: Array[Array] = []


func before_each() -> void:
	_felt = []
	UiService.current().use_gamepad(0)
	_rumble = FeelRumble.new()
	_rumble.start = func(joy: int, light: float, heavy: float, seconds: float) -> void:
		_felt.append([joy, light, heavy, seconds])
	_rumble.stop = func() -> void: _felt.append(["stop"])
	add_child_autofree(_rumble)


func after_each() -> void:
	UiService.current().use_keyboard()
	Settings.set_value(FeelRumble.SETTING, 1.0)


func test_what_shakes_the_view_is_felt() -> void:
	Events.fx.shake_requested.emit(0.5, 0.2)
	assert_eq(_felt.size(), 1)


func test_a_weak_one_does_not_cut_a_strong_one_short() -> void:
	_rumble.rumble(0.0, 1.0, 0.5)
	_rumble.rumble(0.2, 0.2, 0.1)
	assert_eq(_felt.size(), 1)
	_rumble._process(0.6)
	_rumble.rumble(0.2, 0.2, 0.1)
	assert_eq(_felt.size(), 2, "it counts once the strong one is over")


func test_nothing_with_a_keyboard_or_when_turned_off() -> void:
	Settings.set_value(FeelRumble.SETTING, 0.0)
	_rumble.rumble(1.0, 1.0, 0.5)
	Settings.set_value(FeelRumble.SETTING, 1.0)
	UiService.current().use_keyboard()
	_rumble.rumble(1.0, 1.0, 0.5)
	assert_eq(_felt, [])


func test_small_steady_damage_is_not_felt() -> void:
	var player: Node = add_child_autofree(Node.new())
	player.add_to_group(Groups.PLAYER)
	var info: DamageInfo = DamageInfo.new()
	info.amount = 1.0
	Events.combat.entity_damaged.emit(player, info)
	assert_eq(_felt, [])
	info.amount = 18.0
	Events.combat.entity_damaged.emit(player, info)
	assert_eq(_felt.size(), 1)


func test_it_stops_when_the_world_closes() -> void:
	_rumble.rumble(0.0, 1.0, 5.0)
	remove_child(_rumble)
	assert_eq(_felt.back(), ["stop"])
	add_child(_rumble)
