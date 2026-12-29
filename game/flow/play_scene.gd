class_name PlayScene
extends Node2D
## The scene that is open while a run is played: the world, the player and the display.
## Inherit play.tscn to build another one, and register it as `play` in the `scenes` slot.
##
## Unlike a sandbox it leaves the save, the seed and the clock alone.

@export var player_position: Vector2 = Vector2.ZERO
@export var player_level: Layers.Level = Layers.Level.STREET

var player: Node2D = null

@onready var world: WorldRoot = $World


func _ready() -> void:
	# Things placed in the scene by hand belong to the world, like everything else.
	for child: Node in get_children():
		if child.is_in_group(Groups.ENTITY) and child is Node2D:
			child.reparent(world.level_container(LevelBody.level_of(child)))


## Awaited behind the loading screen, so it may take many frames. Call `report` with 0 to 1.
## To build a world, override it and call this at the end, when the ground exists.
func prepare(report: Callable) -> void:
	player = Extensions.pick(&"scenes", &"player").create() as Node2D
	world.spawn(player, player_position, player_level)
	(Services.save as SaveFiles).respawn_missing(world)
	Extensions.attach(&"play_systems", self)
	_add_hud()
	Events.player.spawned.emit(player)
	report.call(1.0)


## The interface feature provides a shell that scales the display. Without it, a bare layer does.
func _add_hud() -> void:
	var shell: ExtensionEntry = Extensions.pick(&"scenes", &"hud")
	if shell != null:
		add_child(shell.create() as Node)
		return
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	Extensions.attach(&"hud", layer)
