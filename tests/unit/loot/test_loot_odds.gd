extends GutTest
## Tiers, scarcity, night finds and used weapons, and the odds over many containers.

const CONTAINERS: int = 1000
const RUNS: int = 10
const TOLERANCE: float = 0.02
## Kinds of items that only loot gives out. Named one by one, so that a feature may add an
## item without touching the tables here. The `loot missing` command lists the rest.
const MUST_BE_FOUND: Array[StringName] = [
	&"item.pistol",
	&"item.shotgun",
	&"item.rifle",
	&"item.crossbow",
	&"item.flare_gun",
	&"item.pistol_rounds",
	&"item.shells",
	&"item.rifle_rounds",
	&"item.bolts",
	&"item.flares",
	&"item.bottle",
	&"item.firecrackers",
	&"item.petrol_bomb",
	&"item.pipe_bomb",
	&"item.uv_flare",
	&"item.shock_coil",
	&"item.burn_wrap",
	&"item.serrated_edge",
	&"item.uv_strip",
	&"item.lockpick",
	&"item.bloom",
]


func before_each() -> void:
	Rng.seed_run(3)


func after_each() -> void:
	Content.tuning(&"loot").clear_overrides()


func _table(rolls: Array[Dictionary]) -> LootTable:
	var table: LootTable = LootTable.new()
	table.id = &"loot.test"
	table.rolls = rolls
	return table


func _found(table: LootTable, scarcity: float, runs: int) -> Dictionary[StringName, float]:
	var shares: Dictionary[StringName, float] = {}
	for run: int in runs:
		Rng.seed_run(run + 1)
		for index: int in CONTAINERS:
			var id: StringName = StringName("%s.%d" % [table.id, index])
			for stack: ItemStack in table.roll(id, scarcity) + table.roll_night(id, scarcity):
				shares[stack.item_id] = shares.get(stack.item_id, 0.0) + 1.0
	for item: StringName in shares:
		shares[item] /= CONTAINERS * runs
	return shares


## One run of 1,000 containers strays by 1.6% on its own, so ten runs are counted together.
func test_a_thousand_containers_match_the_odds_of_every_table() -> void:
	for def: ContentDef in Content.loot.all():
		var table: LootTable = def as LootTable
		if not String(table.id).begins_with("loot.common."):
			continue
		var shares: Dictionary[StringName, float] = _found(table, 0.3, RUNS)
		for entry: Dictionary in table.rolls:
			var items: Array[StringName] = LootTable.items_of(entry)
			var wanted: float = LootTable.chance_of(entry, 0.3) / items.size()
			for item: StringName in items:
				var share: float = shares.get(item, 0.0)
				assert_almost_eq(share, wanted, TOLERANCE, "%s %s" % [table.id, item])


func test_weapons_and_their_parts_can_be_found() -> void:
	var missing: Array[StringName] = LootTable.items_not_found()
	for id: StringName in MUST_BE_FOUND:
		assert_does_not_have(missing, id)


func test_the_shipped_tables_make_sense() -> void:
	for def: ContentDef in Content.loot.all():
		var table: LootTable = def as LootTable
		var slots: int = 0
		var seen: Array[StringName] = []
		for entry: Dictionary in table.rolls:
			var needed: int = 0
			for id: StringName in LootTable.items_of(entry):
				var item: ItemDef = Content.items.get_def(id) as ItemDef
				assert_false(id in seen, "%s has %s once" % [table.id, id])
				seen.append(id)
				var most: float = entry.get("max", entry.get("min", 1.0)) as float
				needed = maxi(needed, ceili(most / item.stack_max))
				if entry.has("condition") or entry.has("loaded"):
					assert_eq(item.category, &"weapon", "%s in %s can be worn" % [id, table.id])
			slots += needed
		var tuning: TuningTable = Content.tuning(&"items")
		var room: int = tuning.integer("container.columns") * tuning.integer("container.rows")
		assert_lte(slots, room, "%s fits in a container" % table.id)


func test_scarcity_takes_common_things_first_and_keeps_promises() -> void:
	var common: Dictionary = {"item": "item.scrap", "chance": 0.5}
	var rare: Dictionary = {"item": "item.pistol", "chance": 0.5, "tier": "rare"}
	assert_eq(LootTable.chance_of(common, 0.0), 0.5)
	assert_lt(LootTable.chance_of(common, 0.5), LootTable.chance_of(rare, 0.5))
	assert_lt(LootTable.chance_of(rare, 0.5), 0.5)
	assert_eq(LootTable.chance_of({"item": "item.gate_key"}, 1.0), 1.0)
	assert_eq(LootTable.scarcity_of("nowhere"), 0.0)
	assert_gt(LootTable.scarcity_of("buffer"), LootTable.scarcity_of("brennock"))


func test_abundance_scales_everything() -> void:
	var entry: Dictionary = {"item": "item.scrap", "chance": 0.4}
	Content.tuning(&"loot").override("abundance", 0.5)
	assert_almost_eq(LootTable.chance_of(entry, 0.0), 0.2, 0.001)
	Content.tuning(&"loot").override("abundance", 10)
	assert_eq(LootTable.chance_of(entry, 0.0), 1.0)


func test_night_finds_are_apart_from_the_rest() -> void:
	var table: LootTable = _table(
		[{"item": "item.cloth"}, {"item": "item.bloom", "tier": "night"}] as Array[Dictionary]
	)
	assert_true(table.has_night_rolls())
	assert_eq(table.roll(&"a").map(_id_of), [&"item.cloth"])
	assert_eq(table.roll_night(&"a").map(_id_of), [&"item.bloom"])


func _id_of(stack: ItemStack) -> StringName:
	return stack.item_id


func test_weapons_are_found_used() -> void:
	var table: LootTable = _table(
		(
			[{"item": "item.pistol", "condition": [0.4, 0.6], "loaded": [1.0, 3.0]}]
			as Array[Dictionary]
		)
	)
	var states: Dictionary[String, bool] = {}
	for index: int in 20:
		var id: StringName = StringName("locker_%d" % index)
		var weapon: WeaponStack = WeaponStack.of(table.roll(id)[0])
		assert_between(weapon.condition(), 0.39, 0.61)
		assert_between(weapon.loaded(), 1, 3)
		assert_eq(table.roll(id)[0].state, weapon.stack.state, "the same every time")
		states[str(weapon.stack.state)] = true
	assert_gt(states.size(), 5, "no two are alike")
