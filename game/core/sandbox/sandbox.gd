class_name Sandbox
extends Node2D
## Base of every sandbox scene: a world, a player and the HUD. Inherit sandbox.tscn, then add
## what the feature needs. See docs/contracts/sandboxes.md.

@export var spawn_player: bool = true
@export var player_position: Vector2 = Vector2.ZERO
@export var player_level: Layers.Level = Layers.Level.STREET
@export var show_hud: bool = true
@export var start_hour: float = 12.0
@export var clock_running: bool = false
@export var run_seed: int = 1

var player: Node2D = null

@onready var world: WorldRoot = $World
@onready var _hud: CanvasLayer = $Hud


func _enter_tree() -> void:
	Services.save.reset()
	Rng.seed_run(run_seed)
	GameClock.reset()
	GameClock.set_time(1, start_hour)
	GameClock.running = clock_running
	GameFlow.force(GameFlow.State.PLAYING)


func _ready() -> void:
	# Things placed in the scene by hand belong to the world, like everything else.
	for child: Node in get_children():
		if child.is_in_group(Groups.ENTITY) and child is Node2D:
			var level: Layers.Level = LevelBody.level_of(child)
			child.reparent(world.level_container(level))
	if spawn_player:
		player = Extensions.pick(&"scenes", &"player").create() as Node2D
		world.spawn(player, player_position, player_level)
		Events.player.spawned.emit(player)
	if show_hud:
		_open_hud()


## The display shell attaches the `hud` slot itself. Without one, the sandbox does it.
func _open_hud() -> void:
	var shell: ExtensionEntry = Extensions.pick(&"scenes", &"hud")
	if shell != null:
		add_child(shell.create() as Node)
	else:
		Extensions.attach(&"hud", _hud)


## Prepares a golden screenshot. `params` may hold an "hour" and a list of console "commands".
func golden_setup(params: Dictionary) -> void:
	if params.has("hour"):
		GameClock.set_time(1, params["hour"] as float)
	for command: String in params.get("commands", []):
		Debug.execute(command)
