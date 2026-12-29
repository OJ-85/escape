class_name LootContainer
extends MapContainer
## A container on a map that holds items, filled from the loot table named in the blueprint.

@onready var _storage: ItemStorage = $Storage


func _ready() -> void:
	super()
	var table: StringName = loot()
	# Sandbox maps may name tables that do not exist yet.
	if Content.loot.has(table):
		for stack: ItemStack in (Content.loot.get_def(table) as LootTable).roll(marker.save_id):
			_storage.grid.add(stack)


func save_state() -> Dictionary:
	var state: Dictionary = super()
	state["items"] = _storage.save_state()
	return state


func load_state(state: Dictionary) -> void:
	super(state)
	if state.has("items"):
		_storage.load_state(state["items"] as Dictionary)


## The storage announces that it was opened.
func _on_interacted(_actor: Node) -> void:
	is_opened = true
