class_name CraftingSandbox
extends Sandbox
## A claimed hideout with a workbench and a stove, and materials to use there.

@export var kit: Dictionary[StringName, int] = {}


func _ready() -> void:
	super()
	var inventory: InventoryComponent = InventoryComponent.of(player)
	for id: StringName in kit:
		inventory.give(ItemStack.create(id, kit[id]))
	WorldStreamer.current(get_tree()).load_now(player.global_position)
	Debug.execute("hideout claim")
	if show_hud:
		# A golden case before this one may have left the gamepad's prompts on.
		Debug.execute("glyphs keyboard")


## `params.work` lists recipes to start at the workbench, `params.hand_work` by hand.
func golden_setup(params: Dictionary) -> void:
	GameClock.running = false
	var system: CraftingSystem = CraftingSystem.current(get_tree())
	var places: Dictionary[String, CraftingStation] = {
		"work": bench(CraftingStation.WORKBENCH).station(), "hand_work": system.hands()
	}
	for key: String in places:
		for recipe: String in params.get(key, []):
			Debug.execute("materials " + recipe)
			var id: StringName = StringName("recipe." + recipe)
			places[key].tier = CraftingStation.TIERS
			system.learn(RecipeDef.by_id(id).blueprint)
			system.start(places[key], RecipeDef.by_id(id), InventoryComponent.of(player))
		places[key].advance(params.get("minutes", 0.0) as float)
	super(params)


func bench(kind: StringName) -> CraftingBench:
	for node: Node in find_children("*", "CraftingBench", true, false):
		if (node as CraftingBench).station().kind == kind:
			return node as CraftingBench
	return null
