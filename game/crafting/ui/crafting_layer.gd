class_name CraftingLayer
extends UiLayer
## Opens the crafting screen: for the player's hands on the `craft` action, or for a workbench
## or stove. Pauses the game meanwhile. A world system.

const GROUP: StringName = &"crafting_layer"
const LAYER: int = 46

var screen: CraftingScreen = null

var _inventory: InventoryComponent = null
## Waits for the buttons to be let go, so that closing does nothing in the game.
var _resuming: bool = false


static func current(tree: SceneTree) -> CraftingLayer:
	return tree.get_first_node_in_group(GROUP) as CraftingLayer


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	super()
	Events.app.flow_changed.connect(_on_flow_changed)


func _process(_delta: float) -> void:
	if _resuming:
		for action: StringName in [&"ui_accept", &"ui_cancel", &"pause", &"craft"]:
			if Input.is_action_pressed(action):
				return
		_resuming = false
		GameFlow.change_to(GameFlow.State.PLAYING)
	elif Input.is_action_just_pressed(&"craft"):
		open(CraftingSystem.current(get_tree()).hands())


func is_open() -> bool:
	return screen != null


func open(station: CraftingStation) -> void:
	if is_open() or GameFlow.state != GameFlow.State.PLAYING:
		return
	GameFlow.change_to(GameFlow.State.PAUSED)
	_inventory = InventoryComponent.of(get_tree().get_first_node_in_group(Groups.PLAYER))
	if _inventory != null:
		_inventory.reach = CraftingSystem.current(get_tree()).stash_of(station)
	screen = CraftingScreen.create(station)
	screen.closed.connect(_on_closed)
	root.add_child(screen)


func _on_closed() -> void:
	screen = null
	_step_back()
	_resuming = true


## The flow moved on without this screen, for example to the main menu.
func _on_flow_changed(_from: StringName, _to: StringName) -> void:
	if GameFlow.state == GameFlow.State.PAUSED:
		return
	_resuming = false
	if is_open():
		screen.closed.disconnect(_on_closed)
		screen.close()
		screen = null
		_step_back()


## Away from the bench nothing is within reach.
func _step_back() -> void:
	if is_instance_valid(_inventory):
		_inventory.reach = null
	_inventory = null
