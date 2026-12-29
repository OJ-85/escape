extends Sandbox
## Hollis, who trades, and a backpack with things to offer.

const HOLLIS: StringName = &"npc.samples.hollis"
const TRADER: StringName = &"trader.samples.hollis"
const GOODS: Dictionary[StringName, int] = {
	&"item.canned_food": 4,
	&"item.scrap": 14,
	&"item.suppressant": 1,
	&"item.bottle": 3,
	&"item.baseball_bat": 1,
}


func _ready() -> void:
	super()
	var inventory: InventoryComponent = InventoryComponent.of(player)
	for id: StringName in GOODS:
		inventory.give(ItemStack.create(id, GOODS[id]))
	var person: Npc = Npc.create(HOLLIS)
	person.name = "Hollis"
	world.spawn(person, Vector2(96, 0), Layers.Level.STREET)


## Opens the screen. `offer` lists what is on the table: "theirs" or "ours", slot and count.
func golden_setup(params: Dictionary) -> void:
	super(params)
	var stage: TradeStage = TradeStage.current(get_tree())
	stage.open(TRADER)
	var deal: TradeDeal = stage.screen.deal
	for entry: Array in params.get("offer", []):
		var grid: ItemGrid = deal.stock if entry[0] == "theirs" else deal.inventory.backpack
		deal.add(grid, int(entry[1] as float), int(entry[2] as float))
