class_name LostBackpack
extends Node2D
## The backpack of a player who died, with everything that was in it. Using it takes back all
## that fits.

const SCENE: String = "res://game/progression/lost_backpack.tscn"
const GROUP: StringName = &"progression_backpack"
## Below characters on the same level.
const DRAW_ORDER: int = -10

var stacks: Array[ItemStack] = []

@onready var _interactable: Interactable = $Interactable
@onready var _saveable: Saveable = $Saveable


static func spawn(
	world: WorldRoot, contents: Array[ItemStack], at: Vector2, level: Layers.Level
) -> LostBackpack:
	var pack: LostBackpack = (load(SCENE) as PackedScene).instantiate() as LostBackpack
	pack.stacks = contents
	var saveable: Saveable = pack.get_node("Saveable") as Saveable
	saveable.save_id = Saveable.make_id("progression.backpack")
	saveable.respawn_scene = SCENE
	world.spawn(pack, at, level)
	return pack


func _ready() -> void:
	add_to_group(GROUP)
	var picture: Sprite2D = Assets.sprite(&"sprite.progression.backpack")
	picture.z_index = DRAW_ORDER
	add_child(picture)
	_interactable.interacted.connect(_on_interacted)


func save_id() -> StringName:
	return _saveable.save_id


func save_state() -> Dictionary:
	return {"stacks": stacks.map(func(stack: ItemStack) -> Dictionary: return stack.to_dict())}


## Items that no longer exist are dropped with a warning.
func load_state(state: Dictionary) -> void:
	stacks.clear()
	for saved: Dictionary in state["stacks"] as Array:
		var stack: ItemStack = ItemStack.from_dict(saved)
		if Content.items.has(stack.item_id):
			stacks.append(stack)
		else:
			push_warning("The save holds the unknown item %s" % stack.item_id)


func _on_interacted(actor: Node) -> void:
	var inventory: InventoryComponent = InventoryComponent.of(actor)
	if inventory == null:
		return
	var left: Array[ItemStack] = []
	for stack: ItemStack in stacks:
		var rest: int = inventory.give(stack)
		if rest > 0:
			left.append(ItemStack.create(stack.item_id, rest, stack.state))
	stacks = left
	if not stacks.is_empty():
		Events.ui.toast_requested.emit(&"progression.backpack.full", {})
		return
	Events.ui.toast_requested.emit(&"progression.backpack.taken", {})
	_interactable.enabled = false
	_saveable.mark_destroyed()
	var system: DeathSystem = DeathSystem.current(get_tree())
	if system != null:
		system.forget_backpack()
	queue_free()
