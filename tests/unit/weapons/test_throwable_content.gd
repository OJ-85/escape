extends GutTest
## Rules for throwables that the schema cannot express.


func test_every_throwable_item_can_be_thrown() -> void:
	var count: int = 0
	for def: ContentDef in Content.items.all():
		if (def as ItemDef).category == &"throwable":
			count += 1
			assert_not_null(ThrowableDef.of(ItemStack.create(def.id)), def.id)
	assert_gte(count, 5)
	assert_null(ThrowableDef.of(ItemStack.create(&"item.bandage")))


func test_zones_are_complete() -> void:
	for def: ContentDef in Content.registry(&"throwables").all():
		var zone: Dictionary = (def as ThrowableDef).zone
		if zone.has("damage_per_second"):
			assert_true(zone.has("radius_m") and zone.has("type"), def.id)
		if zone.has("noise"):
			assert_true(zone.has("noise_seconds"), def.id)
