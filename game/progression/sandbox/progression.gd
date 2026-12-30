class_name ProgressionSandbox
extends Sandbox
## A shelf to search, cloth to work with and a bat for whatever the console sends. The pause
## menu has the skills.


func _ready() -> void:
	super()
	var shelf: LootContainer = LootContainer.create(
		&"loot.common.kitchen", "shelf", &"sandbox.progression.shelf"
	)
	world.spawn(shelf, Vector2(-160, -96), Layers.Level.STREET)
	var inventory: InventoryComponent = InventoryComponent.of(player)
	inventory.give(ItemStack.create(&"item.baseball_bat", 1))
	inventory.give(ItemStack.create(&"item.cloth", 8))


## `params.page` opens the skills in the pause menu. `params.experience` is added to each tree.
func golden_setup(params: Dictionary) -> void:
	UiGallery.stretch(get_viewport())
	super(params)
	for tree: StringName in ProgressionSystem.TREES:
		var amount: float = params.get("experience", 0.0) as float
		ProgressionSystem.current(get_tree()).add_experience(tree, amount)
	if not params.get("page", false) as bool:
		return
	Debug.execute("glyphs %s" % params.get("glyphs", "keyboard"))
	var menu: UiPauseMenu = world.find_children("*", "UiPauseMenu", true, false)[0]
	menu.open()
	for tab: int in menu.screen.tabs.page_count():
		menu.screen.tabs.open(tab)
		if not (
			menu
			. screen
			. tabs
			. find_children("*", "SkillsPage", true, false)
			. filter(func(page: Node) -> bool: return (page as Control).is_visible_in_tree())
			. is_empty()
		):
			return
