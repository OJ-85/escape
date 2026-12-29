extends Node
## The first scene. Opens the game, or a sandbox when started with `-- --sandbox=<name>`.
## With `-- --smoke-test` it proves that the build runs, then quits.

const SMOKE_TEST_FRAMES: int = 60
## Loading a world in the background takes a different time on every machine.
const SMOKE_TEST_LOAD_SECONDS: float = 30.0


func _ready() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var scene: Node = _first_scene(arguments)
	# The root is still adding this node, so its siblings have to wait a moment.
	get_tree().root.add_child.call_deferred(scene)
	get_tree().set_deferred(&"current_scene", scene)
	if "--smoke-test" in arguments:
		_run_smoke_test()
	else:
		queue_free()


func _first_scene(arguments: PackedStringArray) -> Node:
	for argument: String in arguments:
		if argument.begins_with("--sandbox="):
			var path: String = SandboxIndex.find(argument.trim_prefix("--sandbox="))
			if path != "":
				return (load(path) as PackedScene).instantiate()
			push_error("No such sandbox. Known: %s" % ", ".join(SandboxIndex.all().keys()))
	return Extensions.pick(&"scenes", &"main").create() as Node


func _run_smoke_test() -> void:
	var give_up_at: float = Time.get_ticks_msec() + SMOKE_TEST_LOAD_SECONDS * 1000.0
	while WorldRoot.current(get_tree()) == null and Time.get_ticks_msec() < give_up_at:
		await get_tree().process_frame
	for _frame: int in SMOKE_TEST_FRAMES:
		await get_tree().process_frame
	if not Content.errors.is_empty() or WorldRoot.current(get_tree()) == null:
		printerr("SMOKE TEST FAILED")
		get_tree().quit(1)
		return
	print("SMOKE TEST OK, %d kinds of content" % Content.kinds().size())
	get_tree().quit()
