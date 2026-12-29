extends Sandbox
## A yard where every sample quest can be finished. Crafting and hideouts belong to other
## features, so a bench and a gatehouse here only announce what those features would.


func _ready() -> void:
	super()
	# Away from the people who stand at these places, who would be spoken to instead.
	_stand_in(&"samples.bench", Vector2(-128, 0), &"quests.sandbox.bench", _craft)
	_stand_in(&"samples.fire", Vector2(96, -32), &"quests.sandbox.gatehouse", _claim)
	for at: Vector2 in [Vector2(560, 380), Vector2(480, 200), Vector2(700, 340)]:
		var tape: ItemStack = ItemStack.create(&"item.tape", 1)
		ItemPickup.spawn(world, tape, at, Layers.Level.STREET)


func _stand_in(place: StringName, offset: Vector2, prompt: StringName, action: Callable) -> void:
	var spot: StorySpot = StorySpot.find(get_tree(), place)
	var thing: StoryPlace = (
		(load("res://game/quests/places/story_place.tscn") as PackedScene).instantiate()
		as StoryPlace
	)
	thing.prompt_key = prompt
	world.spawn(thing, spot.position + offset, spot.level)
	thing.name = String(place).get_slice(".", 1).to_pascal_case()
	var interactable: Interactable = thing.get_node("Interactable") as Interactable
	interactable.condition = Callable()
	interactable.interacted.connect(action)


func _craft(actor: Node) -> void:
	var bandage: ItemStack = ItemStack.create(&"item.bandage", 1)
	InventoryComponent.of(actor).pick_up(bandage)
	Events.items.crafted.emit(actor, bandage)


func _claim(_actor: Node) -> void:
	Events.hideout.claimed.emit(&"hideout.samples.gatehouse")


## `commands` run first, then the journal opens if `journal` is set.
func golden_setup(params: Dictionary) -> void:
	UiGallery.stretch(get_viewport())
	super(params)
	if params.get("journal", false):
		(world.get_node("QuestJournal") as QuestJournalLayer).open()
