extends GutTest
## Stealth on a real map: the one a new game opens, with its own props and infected.

const FOLDER: String = "user://test_stealth_first_map"
const SLOT: StringName = &"slot_1"
const RUN_SEED: int = 5

var _flow: FlowService = null
var _saves: SaveFiles = null
var _test_scene: Node = null
var _usual_folder: String = ""
var _bot: Bot = null


func before_each() -> void:
	_flow = Services.other(&"flow") as FlowService
	_saves = Services.save as SaveFiles
	_usual_folder = _saves.folder
	_saves.folder = FOLDER
	_test_scene = get_tree().current_scene
	# The flow frees the current scene, which must not be the test runner.
	get_tree().current_scene = null
	GameFlow.force(GameFlow.State.MENU)
	_bot = Bot.new(get_tree())
	await _flow.new_game(SLOT, RUN_SEED)
	await wait_physics_frames(10)


func after_each() -> void:
	Bot.let_go()
	_flow.autosave.stop()
	var opened: Node = get_tree().current_scene
	if opened != null:
		opened.free()
	get_tree().current_scene = _test_scene
	GameFlow.force(GameFlow.State.BOOT)
	if DirAccess.dir_exists_absolute(FOLDER):
		for file: String in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))
	_saves.reset()
	_saves.folder = _usual_folder
	GameClock.reset()


func _spawn(at: Vector2, facing: float) -> Infected:
	var husk: Infected = InfectedSystem.current(get_tree()).spawn(
		&"enemy.husk", at, Layers.Level.STREET
	)
	husk.global_rotation = facing
	await wait_physics_frames(3)
	return husk


func test_a_husk_in_the_bedroom_can_be_taken_down() -> void:
	var player: PlayerController = _bot.player as PlayerController
	var husk: Infected = await _spawn(player.global_position + Vector2(30, 0), 0.0)
	player.rotation = 0.0
	Input.action_press(&"crouch")
	await wait_physics_frames(4)
	await _bot.press(&"interact")
	await _bot.seconds(1.0)
	assert_true(HealthComponent.of(husk).is_dead())


func test_low_props_of_the_map_are_cover() -> void:
	var player: Node2D = _bot.player
	var space: PhysicsDirectSpaceState2D = player.get_world_2d().direct_space_state
	var low: int = Layers.bit(Layers.Category.LOW, Layers.Level.STREET)
	var solid: int = Layers.bit(Layers.Category.SOLID, Layers.Level.STREET)
	var checked: int = 0
	for prop: Node in get_tree().root.find_children("*", "StaticBody2D", true, false):
		if checked >= 5:
			break
		# Moving the player makes the region take away the blocks that are now far off.
		if not is_instance_valid(prop):
			continue
		var body: StaticBody2D = prop as StaticBody2D
		if body.collision_layer & low == 0:
			continue
		var middle: Vector2 = body.global_position
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			middle + Vector2(0, 160), middle, low
		)
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty() or hit["collider"] != body:
			continue
		var hider: Vector2 = (hit["position"] as Vector2) + Vector2(0, 16)
		var viewer: Vector2 = middle + Vector2(0, -200)
		query = PhysicsRayQueryParameters2D.create(hider, viewer, solid)
		if not space.intersect_ray(query).is_empty():
			continue
		player.global_position = hider
		var husk: Infected = await _spawn(viewer, PI / 2.0)
		assert_true(StealthSense.is_behind_cover(husk, player), String(body.name))
		husk.free()
		checked += 1
	assert_gt(checked, 0, "the map has something to hide behind")
