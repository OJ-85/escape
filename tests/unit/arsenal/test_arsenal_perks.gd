extends GutTest
## What each perk of the full set does, on the real player.

const PER_TREE: int = 20
## Perks that only change numbers which others read at the moment of use. For each number: what
## share of its usual value is left. Written out here, so that a slip in the data file shows.
const NUMBERS: Dictionary = {
	"tuck_and_roll": {"traversal.drop.damage": 0.4, "traversal.drop.roll_stamina": 0.5},
	"sidestep": {"player.dodge.stamina": 0.7},
	"hurdler":
	{
		"traversal.vault.speed_mps": 1.4,
		"traversal.vault.min_seconds": 0.7,
		"traversal.mantle.seconds": 0.7,
	},
	"in_the_flow":
	{"traversal.flow.window_seconds": 1.6, "traversal.flow.stamina_cut_per_tier": 2.0},
	"low_profile": {"stealth.crouch.speed": 1.4},
	"free_climber":
	{
		"traversal.climb.seconds": 0.6,
		"traversal.mantle.stamina": 0.6,
		"traversal.jump.stamina": 0.6,
	},
	"catch_your_breath": {"player.stamina.regen_delay_seconds": 0.5},
	"blur": {"player.dodge.distance_m": 1.2, "player.dodge.invulnerable_seconds": 1.25},
	"marathon": {"player.sprint.stamina_per_second": 0.6},
	"sprinter": {"player.sprint.speed_mps": 1.12},
	"second_nature": {"player.dodge.cooldown_seconds": 0.3, "player.dodge.stamina": 0.5},
	"rooftop_ghost":
	{
		"traversal.jump.max_gap_m": 1.2,
		"traversal.jump.long_max_gap_m": 1.2,
		"traversal.drop.damage": 0.0,
	},
	"easy_on_the_tools": {"weapons.wear.per_use": 0.75},
	"steady_aim": {"weapons.aim.settle_seconds": 0.5, "weapons.aim.hasty_spread": 0.7},
	"throwing_arm": {"weapons.throw.seconds": 0.5, "weapons.throw.reach": 1.4},
	"keen_eye": {"loot.abundance": 1.15},
	"quick_search": {"loot.search.pace": 0.6},
	"haggler": {"trade.ask": 0.9, "trade.bid": 1.2},
	"trapper": {"hideout.trap.damage": 1.5},
	"lookout": {"senses.sight.range_m": 1.2},
	"quick_kill": {"stealth.takedown.seconds": 0.5, "stealth.takedown.back_degrees": 1.25},
	"mechanic": {"hideout.generator.idle_l_per_hour": 0.7, "hideout.generator.l_per_kwh": 0.7},
	"carpenter":
	{
		"hideout.barricade.cost": 0.5,
		"hideout.barricade.returned": 0.34,
		"hideout.barricade.repair_health": 2.0,
	},
	"clean_air": {"viral.air.filter_seconds": 1.6},
	"death_from_above": {"stealth.drop.damage": 1.6, "stealth.drop.reach_m": 1.3},
	"workhorse": {"crafting.work_speed": 1.5},
	"quiet_house": {"hideout.heat.noise_factor": 0.5, "hideout.heat.per_kill": 0.5},
}
## Those that have a test of their own below.
const BODILY: Array[String] = [
	"quick_feet",
	"deep_lungs",
	"ghost",
	"breakaway",
	"finisher",
	"braced",
	"haymaker",
	"deep_cuts",
	"cornered",
	"scar_tissue",
	"wide_swing",
	"rooted",
	"no_mercy",
	"grim_harvest",
	"marksman",
	"frenzy",
	"not_today",
	"night_eyes",
	"grey_man",
	"hardened_blood",
	"sixth_sense",
]
## These change numbers and have a test of their own as well.
const BOTH: Array[String] = ["low_profile", "clean_air", "workhorse", "quiet_house"]

var _system: ProgressionSystem = null
var _player: PlayerController = null
var _health: HealthComponent = null
var _melee: MeleeAttacker = null


func before_each() -> void:
	Services.save.reset()
	Rng.seed_run(1)
	GameClock.set_time(1, 12.0)
	_system = ProgressionSystem.new()
	add_child_autofree(_system)
	for tree: StringName in ProgressionSystem.TREES:
		_system.add_experience(tree, 100000.0)
	_player = (load("res://game/player/player.tscn") as PackedScene).instantiate()
	add_child_autofree(_player)
	_health = HealthComponent.of(_player)
	_melee = MeleeAttacker.of(_player)


func after_each() -> void:
	Services.save.reset()
	GameClock.reset()


func _take(perk: String) -> void:
	assert_true(_system.take_perk(StringName("perk." + perk)), perk)


func _number(path: String) -> float:
	var dot: int = path.find(".")
	return Content.tuning(StringName(path.left(dot))).number(path.substr(dot + 1))


## The scale of a blow as it starts, from the same beginning every time.
func _scale(move: StringName = MeleeMoveset.LIGHT) -> float:
	_melee.move_started.emit(move)
	return _melee.moveset.damage_scale


func _speed() -> float:
	var result: float = 1.0
	for modifier: Callable in _player.speed_modifiers:
		result *= modifier.call() as float
	return result


## Somebody with health, and a body that can be thrown off balance.
func _dummy() -> Node2D:
	var dummy: Node2D = ComponentFixture.entity()
	var health: HealthComponent = HealthComponent.new()
	dummy.add_child(health)
	dummy.add_child(CombatBody.new())
	add_child_autofree(dummy)
	return dummy


func _kill_an_infected() -> void:
	var husk: Infected = (load("res://game/infected/infected.tscn") as PackedScene).instantiate()
	(husk.get_node("Saveable") as Saveable).save_id = &"test.husk"
	add_child_autofree(husk)
	var info: DamageInfo = DamageInfo.create(10.0, DamageInfo.BLUNT, _player, &"player")
	Events.combat.entity_died.emit(husk, info)


func _hurt(amount: float) -> float:
	var foe: Node2D = autofree(Node2D.new())
	return _health.apply_damage(DamageInfo.create(amount, DamageInfo.FIRE, foe, &"accident"))


func test_every_level_of_every_tree_offers_two_perks() -> void:
	assert_eq(Content.registry(PerkDef.KIND).size(), PER_TREE * ProgressionSystem.TREES.size())
	for tree: StringName in ProgressionSystem.TREES:
		for level: int in range(1, ProgressionSystem.level_costs().size() + 1):
			assert_eq(PerkDef.at(tree, level).size(), 2, "%s %d" % [tree, level])


func test_no_perk_is_without_a_test() -> void:
	for def: ContentDef in Content.registry(PerkDef.KIND).all():
		var perk: PerkDef = def as PerkDef
		if not perk.name_key.begins_with("arsenal."):
			continue
		var short: String = String(perk.id).get_slice(".", 1)
		assert_eq(short in BODILY or short in BOTH, not perk.effects.is_empty(), short)
		assert_eq(NUMBERS.has(short), not perk.tuning.is_empty(), short)


func test_perks_that_change_numbers() -> void:
	for perk: String in NUMBERS:
		var usual: Dictionary = NUMBERS[perk]
		var before: Dictionary[String, float] = {}
		for path: String in usual:
			before[path] = _number(path)
			assert_gt(before[path], 0.0, path)
		_take(perk)
		assert_eq(PerkDef.by_id(StringName("perk." + perk)).tuning.size(), usual.size(), perk)
		for path: String in usual:
			var wanted: float = before[path] * (usual[path] as float)
			assert_almost_eq(_number(path), wanted, 0.001, "%s: %s" % [perk, path])
		_forget_all()


func _forget_all() -> void:
	var state: Dictionary = _system.save_state()
	state["perks"] = []
	_system.load_state(state)


func test_workhorse_finishes_sooner() -> void:
	var station: CraftingStation = CraftingStation.new(&"test", CraftingStation.WORKBENCH)
	for def: ContentDef in Content.registry(RecipeDef.KIND).all():
		if (def as RecipeDef).id == &"recipe.bandage":
			station.add(def as RecipeDef)
	var usual: float = station.minutes_left()
	assert_gt(usual, 0.0)
	_take("workhorse")
	assert_almost_eq(station.minutes_left(), usual / 1.5, 0.001)
	station.advance(usual / 1.5 + 0.001)
	assert_true(station.jobs.is_empty())


func test_workhorse_leaves_a_material_over() -> void:
	var system: CraftingSystem = CraftingSystem.new()
	add_child_autofree(system)
	var inventory: InventoryComponent = InventoryComponent.of(_player)
	var recipe: RecipeDef = RecipeDef.by_id(&"recipe.bandage")
	inventory.give(ItemStack.create(&"item.cloth", 4))
	assert_true(system.start(system.hands(), recipe, inventory))
	system.advance(recipe.minutes)
	assert_eq(inventory.count_of(&"item.cloth"), 2, "nothing comes back yet")
	_take("workhorse")
	assert_true(system.start(system.hands(), recipe, inventory))
	system.advance(recipe.minutes)
	assert_eq(inventory.count_of(&"item.cloth"), 1)
	assert_eq(inventory.count_of(&"item.bandage"), 2)
	assert_eq(RecipeDef.by_id(&"recipe.kevlar_vest").main_material(), &"item.scrap")
	assert_eq(RecipeDef.by_id(&"recipe.suppressant").main_material(), &"item.chemicals")


func test_quiet_house_holds_back_the_first_wave_while_heat_is_low() -> void:
	var waves: Array[int] = []
	for heat: float in [10.0, 10.0, 60.0]:
		var plan: NightPlan = NightPlan.make(
			NightConditions.create(9, &"brennock", heat), Rng.fixed(&"test", &"night")
		)
		var planned: int = plan.waves.size()
		NightDirector.events().night_planned.emit(plan)
		waves.append(planned - plan.waves.size())
		if waves.size() == 1:
			_take("quiet_house")
	assert_eq(waves, [0, 1, 0] as Array[int])


func test_clean_air_needs_no_filter_in_a_den_but_does_in_gas() -> void:
	var viral: ViralLoad = ViralLoad.of(_player)
	var inventory: InventoryComponent = InventoryComponent.of(_player)
	var air: ViralAir = ViralAir.new()
	air.points_per_second = 0.2
	add_child_autofree(air)
	_take("clean_air")
	viral.breath._physics_process(1.0)
	assert_almost_eq(viral.amount(), 0.2, 0.001, "a respirator is still needed")
	inventory.give(ItemStack.create(&"item.respirator"))
	assert_true(inventory.equip(inventory.backpack, 0))
	var mask: ItemStack = viral.breath.respirator()
	mask.state[ViralBreath.FILTER] = 0.0
	viral.breath._physics_process(5.0)
	assert_almost_eq(viral.amount(), 0.2, 0.001, "even with a spent filter")
	air.points_per_second = 0.9
	viral.breath._physics_process(1.0)
	assert_almost_eq(viral.amount(), 1.1, 0.001)


func test_low_profile_hides_only_while_crouching() -> void:
	_take("low_profile")
	assert_almost_eq(SkillBody.of(_player).effect(&"crouch_visibility"), 0.8, 0.001)
	assert_almost_eq(SkillBody.of(_player).effect(&"visibility"), 1.0, 0.001)


func test_easy_on_the_tools_saves_the_weapon() -> void:
	var worn: Array[float] = []
	for _time: int in 2:
		var weapon: WeaponStack = WeaponStack.of(ItemStack.create(&"item.crowbar"))
		var full: float = weapon.durability()
		weapon.wear(10.0 * _number("weapons.wear.per_use"))
		worn.append(full - weapon.durability())
		if _time == 0:
			_take("easy_on_the_tools")
	assert_almost_eq(worn[1], worn[0] * 0.75, 0.001)


func test_quick_feet_and_breakaway() -> void:
	_take("quick_feet")
	assert_almost_eq(_speed(), 1.06, 0.001)
	_take("breakaway")
	assert_almost_eq(_speed(), 1.06, 0.001, "nothing has happened yet")
	_hurt(5.0)
	assert_almost_eq(_speed(), 1.06 * 1.25, 0.001)
	SkillBody.of(_player)._physics_process(_number("progression.skills.hurt_speed_seconds") + 0.1)
	assert_almost_eq(_speed(), 1.06, 0.001, "it passes")


func test_deep_lungs_and_after_a_save() -> void:
	var stamina: MeterComponent = MeterComponent.of(_player, MeterComponent.STAMINA)
	var usual: float = stamina.maximum
	_take("deep_lungs")
	assert_eq(stamina.maximum, usual + 25.0)
	assert_eq(stamina.value, usual + 25.0)
	_system.load_state(_system.save_state())
	assert_eq(stamina.maximum, usual + 25.0, "counted once")


func test_ghost_and_grey_man() -> void:
	var emitter: NoiseEmitter = NoiseEmitter.of(_player)
	_take("ghost")
	assert_almost_eq(emitter.radius_scale, 0.75, 0.001)
	_take("grey_man")
	assert_almost_eq(emitter.radius_scale, 0.75, 0.001, "another perk does not repeat it")
	assert_almost_eq(SkillBody.of(_player).effect(&"visibility"), 0.8, 0.001)
	_forget_all()
	assert_almost_eq(emitter.radius_scale, 1.0, 0.001)


func test_finisher_and_haymaker() -> void:
	var usual: float = _scale()
	_take("finisher")
	_take("haymaker")
	assert_almost_eq(_scale(), usual, 0.001)
	assert_almost_eq(_scale(MeleeMoveset.LIGHT_FINISHER), usual * 1.4, 0.001)
	assert_almost_eq(_scale(MeleeMoveset.HEAVY), usual * 1.25, 0.001)
	assert_almost_eq(_scale(MeleeMoveset.CHARGED), usual * 1.25, 0.001)


func test_cornered_and_frenzy() -> void:
	var usual: float = _scale()
	_take("cornered")
	_take("frenzy")
	assert_almost_eq(_scale(), usual, 0.001)
	_health.health = 30.0
	assert_almost_eq(_scale(), usual * 1.35, 0.001)
	_health.health = 100.0
	_kill_an_infected()
	assert_almost_eq(_scale(), usual * 1.4, 0.001)


func test_braced_blocks_from_the_side() -> void:
	_melee.set_blocking(true)
	_melee._physics_process(0.0)
	assert_true(_melee.is_blocking())
	var half: float = _number("combat.block.arc_degrees") / 2.0
	var facing: Vector2 = Vector2.from_angle(_melee.global_rotation)
	var blow: DamageInfo = DamageInfo.create(4.0, DamageInfo.BLUNT)
	blow.direction = -facing.rotated(deg_to_rad(half * 1.2))
	watch_signals(_melee)
	_health.apply_damage(blow.copy())
	assert_signal_not_emitted(_melee, "blocked")
	_take("braced")
	_health.apply_damage(blow.copy())
	assert_signal_emitted(_melee, "blocked")
	assert_almost_eq(_melee.guard_factors["break_stagger_seconds"], 0.5, 0.001)


func test_wide_swing() -> void:
	_scale()
	var usual: float = _melee.moveset.number(MeleeMoveset.LIGHT, "arc_degrees")
	_take("wide_swing")
	_scale()
	assert_almost_eq(_melee.moveset.number(MeleeMoveset.LIGHT, "arc_degrees"), usual * 1.3, 0.01)


func test_deep_cuts_makes_some_blows_bleed() -> void:
	_take("deep_cuts")
	var info: DamageInfo = DamageInfo.create(5.0, DamageInfo.BLUNT, _player, &"player")
	var bleeding: int = 0
	for _blow: int in 200:
		var dummy: Node2D = _dummy()
		_melee.move_landed.emit(dummy, info)
		var wounds: CombatWounds = CombatWounds.of(dummy)
		if wounds != null and wounds.has(CombatWounds.BLEEDING):
			bleeding += 1
	assert_between(bleeding, 25, 80)
	info.meta[CombatDamage.META_MOVE] = MeleeMoveset.SHOVE
	for _shove: int in 50:
		var dummy: Node2D = _dummy()
		_melee.move_landed.emit(dummy, info)
		assert_null(CombatWounds.of(dummy))


func test_scar_tissue_and_marksman() -> void:
	_take("scar_tissue")
	assert_almost_eq(CombatWounds.of(_player).chance_scale, 0.5, 0.001)
	_take("marksman")
	assert_almost_eq(WeaponShooter.of(_player).damage_scale, 1.25, 0.001)


func test_rooted_takes_a_stagger_that_would_fell_others() -> void:
	var body: CombatBody = CombatBody.of(_player)
	var poise: float = _number("combat.bodies.%s.poise" % body.profile)
	var push: DamageInfo = DamageInfo.create(1.0, DamageInfo.FIRE)
	push.stagger = poise * 1.2
	_take("rooted")
	_health.apply_damage(push.copy())
	assert_false(body.is_staggered())
	_forget_all()
	_health.apply_damage(push.copy())
	assert_true(body.is_staggered())


func test_no_mercy_for_those_off_balance() -> void:
	_take("no_mercy")
	_scale()
	var blow: DamageInfo = _melee.moveset.damage_info(MeleeMoveset.LIGHT, _player, &"player")
	blow.stagger = 0.0
	var dummy: Node2D = _dummy()
	var usual: float = HealthComponent.of(dummy).apply_damage(blow.copy())
	CombatBody.of(dummy).stagger(1.0)
	var now: float = HealthComponent.of(dummy).apply_damage(blow.copy())
	var staggered: float = CombatDamage.tuning().number("bodies.default.staggered_damage")
	assert_almost_eq(now, usual * staggered * 1.4, 0.01)


func test_grim_harvest_heals_on_a_kill() -> void:
	_take("grim_harvest")
	_health.health = 50.0
	_kill_an_infected()
	assert_almost_eq(_health.health, 56.0, 0.01)


func test_not_today_works_once_a_day_and_the_save_knows() -> void:
	_take("not_today")
	_hurt(500.0)
	assert_almost_eq(_health.health, 1.0, 0.01)
	_health.health = 50.0
	_system.load_state(JSON.parse_string(JSON.stringify(_system.save_state())) as Dictionary)
	_hurt(500.0)
	assert_true(_health.is_dead(), "only once")
	GameClock.set_time(2, 12.0)
	_health.revive(50.0)
	_hurt(500.0)
	assert_false(_health.is_dead(), "a new day")
	_health.apply_damage(DamageInfo.create(500.0, ViralBody.LOST_TYPE))
	assert_true(_health.is_dead())


func test_the_infection_cannot_be_cheated() -> void:
	_take("not_today")
	_health.apply_damage(DamageInfo.create(500.0, ViralBody.LOST_TYPE))
	assert_true(_health.is_dead())


func test_senses_that_work_like_the_infection() -> void:
	var viral: ViralLoad = ViralLoad.of(_player)
	assert_eq(viral.effect(&"night_vision"), 0.0)
	_take("night_eyes")
	assert_almost_eq(viral.effect(&"night_vision"), 0.2, 0.001)
	_take("sixth_sense")
	assert_almost_eq(viral.effect(&"sense_m"), 6.0, 0.001)
	_take("hardened_blood")
	viral.add(10.0)
	assert_almost_eq(viral.amount(), 7.5, 0.001)
	viral.add(-2.0)
	assert_almost_eq(viral.amount(), 5.5, 0.001, "treatment works in full")
