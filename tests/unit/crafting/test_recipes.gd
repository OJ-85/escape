extends GutTest
## What the recipe files promise. Unknown items are also caught by the schema.

const SCHEMA: String = "res://content/recipes/_schema/schema.json"

var _recipes: Array[RecipeDef] = []


func before_all() -> void:
	_recipes.assign(Content.registry(RecipeDef.KIND).all())


func test_there_are_enough_recipes_for_every_station_and_tier() -> void:
	assert_gte(_recipes.size(), 25)
	var places: Dictionary[String, bool] = {}
	for recipe: RecipeDef in _recipes:
		places["%s %d" % [recipe.station, recipe.tier]] = true
	for place: String in ["hand 1", "stove 1", "workbench 1", "workbench 2", "workbench 4"]:
		assert_true(places.has(place), place)


func test_an_unknown_item_is_rejected() -> void:
	var schema: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SCHEMA))
	var recipe: Dictionary = {
		"id": "recipe.odd",
		"item": "item.bandage",
		"needs": [{"item": "item.moon_dust", "count": 1.0}],
		"station": "hand",
		"minutes": 1.0,
	}
	var validator: SchemaValidator = SchemaValidator.new()
	assert_true(validator.validate(recipe, schema), str(validator.errors))
	var loader: ContentLoader = ContentLoader.new()
	loader.registries = {&"items": Content.items}
	for link: Dictionary in validator.references:
		link["origin"] = "test"
		loader._references.append(link)
	loader._check_references()
	assert_eq(loader.errors.size(), 1)
	assert_string_contains(loader.errors[0], "names the unknown items 'item.moon_dust'")
	recipe["tier"] = 5.0
	assert_false(validator.validate(recipe, schema), "there are four tiers")


func test_materials_are_listed_once_and_have_no_state_to_lose() -> void:
	for recipe: RecipeDef in _recipes:
		var costs: Dictionary[StringName, int] = recipe.costs()
		assert_eq(costs.size(), recipe.needs.size(), recipe.id)
		assert_false(costs.has(recipe.item), "%s needs itself" % recipe.id)
		for id: StringName in costs:
			assert_ne((Content.items.get_def(id) as ItemDef).category, &"weapon", recipe.id)


func test_only_workbench_recipes_have_a_tier() -> void:
	for recipe: RecipeDef in _recipes:
		if recipe.station != CraftingStation.WORKBENCH:
			assert_eq(recipe.tier, 1, recipe.id)


func test_every_blueprint_teaches_something_and_can_be_read() -> void:
	var taught: Array[StringName] = []
	for recipe: RecipeDef in _recipes:
		if recipe.blueprint != &"" and recipe.blueprint not in taught:
			taught.append(recipe.blueprint)
	var blueprints: Array[ContentDef] = Content.items.with_tag(&"blueprint")
	assert_eq(blueprints.size(), taught.size())
	for def: ContentDef in blueprints:
		assert_has(taught, def.id)
		var effect: String = (def as ItemDef).use_effects[0]["effect"]
		var entry: ExtensionEntry = Extensions.pick(&"item_effects", StringName(effect))
		assert_not_null(entry, effect)
		assert_eq(entry.params["blueprint"], String(def.id))


func test_every_trap_and_lamp_of_the_hideout_can_be_made() -> void:
	var made: Array = _recipes.map(func(recipe: RecipeDef) -> StringName: return recipe.item)
	for def: ContentDef in Content.registry(HideoutFitting.KIND).all():
		assert_has(made, (def as HideoutFittingDef).item)


func test_every_tier_has_an_upgrade_from_known_items_and_a_wattage() -> void:
	var tuning: TuningTable = Content.tuning(&"crafting")
	assert_eq(tuning.numbers("bench.watts").size(), CraftingStation.TIERS)
	var bench: CraftingStation = CraftingStation.new(&"b", CraftingStation.WORKBENCH)
	for tier: int in range(1, CraftingStation.TIERS):
		bench.tier = tier
		assert_false(bench.upgrade_cost().is_empty())
		for id: StringName in bench.upgrade_cost():
			assert_true(Content.items.has(id), id)
	bench.tier = CraftingStation.TIERS
	assert_true(bench.upgrade_cost().is_empty())
