extends Sandbox
## A yard at night with all gear and supplies in the backpack, and infected to try them on.

const HUSKS: Array[Vector2] = [Vector2(330, -40), Vector2(400, 60), Vector2(-420, 160)]

@export var kit: Dictionary[StringName, int] = {}


func _ready() -> void:
	super()
	var inventory: InventoryComponent = InventoryComponent.of(player)
	for item: StringName in kit:
		inventory.give(ItemStack.create(item, kit[item]))
	for place: Vector2 in HUSKS:
		InfectedSystem.current(get_tree()).spawn(&"enemy.husk", place, Layers.Level.STREET)
	if show_hud:
		# A golden case before this one may have left the gamepad's prompts on.
		Debug.execute("glyphs keyboard")


## `params.wear` lists what to put on, `params.buffs` what to have taken.
func golden_setup(params: Dictionary) -> void:
	GameClock.running = false
	var inventory: InventoryComponent = InventoryComponent.of(player)
	for item: String in params.get("wear", []):
		for index: int in inventory.backpack.size():
			var stack: ItemStack = inventory.backpack.at(index)
			if stack != null and stack.item_id == StringName(item):
				inventory.equip(inventory.backpack, index)
				break
	for buff: String in params.get("buffs", []):
		ArsenalEffects.of(player).start(StringName(buff), 99.5)
	TorchLight.of(player).switch(params.get("torch", false) as bool)
	super(params)
