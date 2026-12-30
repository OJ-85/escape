class_name ItemStorage
extends Node
## Makes an entity a container. Using the entity's Interactable opens it.

const KEY: StringName = &"item_storage"

@export var title_key: StringName = &"items.container"
## Zero uses the size in content/tuning/items.json.
@export var columns: int = 0
@export var rows: int = 0
## What it holds before anyone has touched it: item ID and count.
@export var contents: Dictionary[StringName, int] = {}

## The screen offers to put all materials in at once.
@export var takes_materials: bool = false

var grid: ItemGrid = null


static func of(node: Node) -> ItemStorage:
	return Components.find(node, KEY) as ItemStorage


func _enter_tree() -> void:
	Components.register(self, KEY)
	if grid != null:
		return
	var tuning: TuningTable = Content.tuning(&"items")
	grid = ItemGrid.new(
		columns if columns > 0 else tuning.integer("container.columns"),
		rows if rows > 0 else tuning.integer("container.rows")
	)
	for id: StringName in contents:
		grid.add(ItemStack.create(id, contents[id]))


func _exit_tree() -> void:
	Components.unregister(self, KEY)


func _ready() -> void:
	for node: Node in Components.entity_of(self).find_children("*", "Interactable", true, false):
		(node as Interactable).interacted.connect(open)


## The inventory screen listens to this event and shows the contents.
func open(actor: Node) -> void:
	Events.items.container_opened.emit(actor, Components.entity_of(self))


func save_state() -> Dictionary:
	return grid.save_state()


func load_state(state: Dictionary) -> void:
	grid.load_state(state)
