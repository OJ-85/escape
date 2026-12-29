extends GutTest
## Rules for item data that the schema cannot express.

## Effects that items name before the feature that owns them has registered them.
const PENDING_EFFECTS: Array[StringName] = [&"stop_bleeding", &"mend_fracture"]


func test_there_are_thirty_items_with_art() -> void:
	assert_gte(Content.items.size(), 30)
	for def: ContentDef in Content.items.all():
		assert_true(Assets.has((def as ItemDef).icon), "%s has an icon" % def.id)


func test_worn_items_do_not_stack() -> void:
	for def: ContentDef in Content.items.all():
		var item: ItemDef = def as ItemDef
		if item.equip_slot != &"" or item.category == &"weapon":
			assert_eq(item.stack_max, 1, item.id)
		if item.equip_slot != &"":
			assert_has(InventoryComponent.EQUIPMENT_SLOTS, item.equip_slot)


func test_every_effect_is_known() -> void:
	for def: ContentDef in Content.items.all():
		for use: Dictionary in (def as ItemDef).use_effects:
			var effect: StringName = StringName(use["effect"] as String)
			var known: bool = Extensions.pick(&"item_effects", effect) != null
			assert_true(known or effect in PENDING_EFFECTS, "%s uses %s" % [def.id, effect])
