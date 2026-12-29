extends Node
## Hotbar and healing actions of the player.
##
## The selected item is in the hand. A consumable in the hand is used with the light attack,
## or by pressing its number again.

@onready var _inventory: InventoryComponent = InventoryComponent.of(self)


func _physics_process(_delta: float) -> void:
	for index: int in _inventory.hotbar.size():
		var action: StringName = StringName("hotbar_%d" % (index + 1))
		if InputMap.has_action(action) and Input.is_action_just_pressed(action):
			if index == _inventory.selected:
				_use_held()
			else:
				_inventory.select(index)
	if Input.is_action_just_pressed(&"hotbar_next"):
		_inventory.select(_inventory.selected + 1)
	if Input.is_action_just_pressed(&"hotbar_previous"):
		_inventory.select(_inventory.selected - 1)
	if Input.is_action_just_pressed(&"quick_heal"):
		_inventory.use_best_healing()
	if Input.is_action_just_pressed(&"attack_light"):
		_use_held()


func _use_held() -> void:
	_inventory.use(_inventory.hotbar, _inventory.selected)
