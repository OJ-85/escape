class_name EscapeSandbox
extends Sandbox
## A small sample route that can be taken from the board to its ending. A sandbox is not a
## run, so this also does what the flow service would do at the end: it shows the ending.

const PICTURES: Dictionary[String, StringName] = {
	"Survey": &"sprite.world.papers",
	"Radio": &"sprite.world.container_crate",
	"Grate": &"sprite.world.drain",
	"Hatch": &"sprite.world.manhole",
}

## The ending screen, once there is one.
var ending: Node = null


func _ready() -> void:
	super()
	for place: String in PICTURES:
		var node: Node2D = world.find_child(place, true, false) as Node2D
		var sprite: Sprite2D = Assets.sprite(PICTURES[place])
		sprite.light_mask = Layers.light_bit(player_level)
		node.add_child(sprite)
	for at: Vector2 in [Vector2(-160, 48), Vector2(160, 32)]:
		ItemPickup.spawn(world, ItemStack.create(&"item.tape", 1), at, player_level)
	QuestLog.current(get_tree()).set_flag(&"samples.escape.known")
	Events.progress.ending_reached.connect(_on_ending_reached)


func _on_ending_reached(ending_id: StringName) -> void:
	if ending != null:
		return
	GameFlow.force(GameFlow.State.ENDING)
	world.process_mode = Node.PROCESS_MODE_DISABLED
	ending = Extensions.pick(&"scenes", &"ending").create() as Node
	if ending.has_method(&"ending_setup"):
		ending.call(&"ending_setup", ending_id)
	add_child(ending)


## `commands` run first, then the board opens if `board` is set.
func golden_setup(params: Dictionary) -> void:
	UiGallery.stretch(get_viewport())
	super(params)
	if params.get("board", false):
		EscapeBoardLayer.current(get_tree()).open()
