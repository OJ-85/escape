class_name ItemPickup
extends Node2D
## A stack of items lying in the world.

const SCENE: String = "res://game/items/item_pickup.tscn"
## Below characters on the same level.
const DRAW_ORDER: int = -10
## Icons are drawn larger than life, so they are shown smaller on the ground.
const ICON_SCALE: float = 0.6

## Set these for an item placed by hand. Items dropped in play use `spawn`.
@export var item_id: StringName = &""
@export var count: int = 1

var stack: ItemStack = null

var _icon: Sprite2D = null

@onready var _interactable: Interactable = $Interactable
@onready var _saveable: Saveable = $Saveable


static func spawn(
	world: WorldRoot, dropped: ItemStack, at: Vector2, level: Layers.Level
) -> ItemPickup:
	var pickup: ItemPickup = (load(SCENE) as PackedScene).instantiate() as ItemPickup
	var saveable: Saveable = pickup.get_node("Saveable") as Saveable
	saveable.save_id = Saveable.make_id("items.drop")
	saveable.respawn_scene = SCENE
	pickup.stack = dropped
	# Keeps several drops in one place from hiding each other.
	var rng: RandomNumberGenerator = Rng.stream(&"items.drop")
	var reach: float = Units.m(Content.tuning(&"items").number("drop_scatter_m"))
	var offset: Vector2 = Vector2.from_angle(rng.randf() * TAU) * rng.randf() * reach
	world.spawn(pickup, at + offset, level)
	return pickup


func _ready() -> void:
	if stack == null and item_id != &"":
		stack = ItemStack.create(item_id, count)
	_interactable.interacted.connect(_on_interacted)
	_show_stack()


func save_state() -> Dictionary:
	return {"stack": stack.to_dict()}


func load_state(state: Dictionary) -> void:
	stack = ItemStack.from_dict(state["stack"] as Dictionary)
	_show_stack()


## What does not fit stays on the ground.
func _on_interacted(actor: Node) -> void:
	var inventory: InventoryComponent = InventoryComponent.of(actor)
	if inventory == null or stack == null:
		return
	stack.count = inventory.pick_up(stack)
	if stack.count <= 0:
		_interactable.enabled = false
		_saveable.mark_destroyed()
		queue_free()


func _show_stack() -> void:
	if _icon != null:
		_icon.queue_free()
		_icon = null
	if stack == null:
		return
	_icon = Assets.sprite(ItemDef.of(stack).icon)
	_icon.scale *= ICON_SCALE
	_icon.z_index = DRAW_ORDER
	add_child(_icon)
