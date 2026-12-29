class_name TraderDef
extends ContentDef
## Someone who barters, from content/traders. See docs/features/trade.md.

const KIND: StringName = &"traders"

var npc: StringName = &""
## Zero uses the usual time.
var restock_hours: float = 0.0
## Each is {"item", "category" or "tag": <name>, "factor": <number>}.
var wants: Array[Dictionary] = []
## Entries like those of a loot table, and "standing" for what only friends are offered.
var stock: Array[Dictionary] = []


static func find(trader_id: StringName) -> TraderDef:
	return Content.registry(KIND).get_def(trader_id) as TraderDef


## The faction whose opinion sets the prices, or empty.
func faction() -> StringName:
	return (Content.registry(&"npcs").get_def(npc) as NpcDef).faction


## How much they care for an item: above 1 gladly, 0 not at all.
func interest_in(item: ItemDef) -> float:
	for want: Dictionary in wants:
		if (
			want.get("item", "") == String(item.id)
			or want.get("category", "") == String(item.category)
			or item.has_tag(StringName(want.get("tag", "") as String))
		):
			return want["factor"] as float
	return 1.0


func minutes_between_deliveries() -> float:
	var hours: float = restock_hours
	if hours <= 0.0:
		hours = Content.tuning(&"trade").number("restock_hours")
	# A difficulty mode may make them wait longer.
	return hours * Content.tuning(&"trade").number("restock_factor") * 60.0
