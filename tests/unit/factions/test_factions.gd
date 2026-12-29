extends GutTest
## Reputation, its bands and what harming people costs.

const HOLDOUTS: StringName = &"faction.holdouts"
const CHOIR: StringName = &"faction.choir"

var factions: Factions = null


func before_each() -> void:
	Services.save.reset()
	GameClock.reset()
	factions = add_child_autofree(Factions.new()) as Factions


func _person(team: StringName) -> Node2D:
	var person: Node2D = add_child_autofree(Node2D.new()) as Node2D
	person.add_to_group(Groups.HUMAN)
	var hurtbox: Hurtbox = Hurtbox.new()
	hurtbox.team = team
	person.add_child(hurtbox)
	hurtbox.owner = person
	return person


func _hit_by_player() -> DamageInfo:
	var player: Node2D = add_child_autofree(Node2D.new()) as Node2D
	player.add_to_group(Groups.PLAYER)
	return DamageInfo.create(5.0, DamageInfo.BLUNT, player, Groups.PLAYER)


func test_a_gain_costs_with_rivals_and_a_loss_does_not() -> void:
	var before: int = factions.reputation(CHOIR)
	watch_signals(Events.progress)
	factions.change(HOLDOUTS, 20)
	assert_eq(factions.reputation(HOLDOUTS), 20)
	assert_eq(factions.reputation(CHOIR), before - 10)
	assert_signal_emitted_with_parameters(Events.progress, "reputation_changed", [HOLDOUTS, 20], 0)
	factions.change(HOLDOUTS, -5)
	assert_eq(factions.reputation(CHOIR), before - 10)


func test_reputation_stays_in_its_limits() -> void:
	factions.change(HOLDOUTS, 500)
	assert_eq(factions.reputation(HOLDOUTS), 100)
	assert_eq(factions.standing(HOLDOUTS), &"allied")
	factions.change(HOLDOUTS, -500)
	assert_eq(factions.reputation(HOLDOUTS), -100)
	assert_true(factions.is_hostile(HOLDOUTS))


func test_better_standing_means_better_prices() -> void:
	var last: float = INF
	for value: int in [-100, -40, 0, 40, 80]:
		factions.change(HOLDOUTS, value - factions.reputation(HOLDOUTS))
		var factor: float = factions.price_factor(HOLDOUTS)
		assert_lt(factor, last, "at %d" % value)
		last = factor


func test_harm_counts_once_per_fight() -> void:
	var person: Node2D = _person(&"holdouts")
	var hit: DamageInfo = _hit_by_player()
	for _blow: int in 3:
		Events.combat.entity_damaged.emit(person, hit)
	assert_eq(factions.reputation(HOLDOUTS), -8)
	Events.combat.entity_died.emit(person, hit)
	assert_eq(factions.reputation(HOLDOUTS), -38)
	Events.combat.entity_damaged.emit(_person(&"holdouts"), DamageInfo.create(5.0, &"blunt"))
	assert_eq(factions.reputation(HOLDOUTS), -38, "not the player's doing")
	Events.combat.entity_damaged.emit(_person(&"scavengers"), hit)
	assert_eq(factions.reputation(HOLDOUTS), -38, "no faction of theirs")


func test_bleeding_to_death_counts_for_whoever_drew_blood() -> void:
	var person: Node2D = _person(&"holdouts")
	var bleed: DamageInfo = DamageInfo.create(1.0, &"bleed")
	Events.combat.entity_died.emit(person, bleed)
	assert_eq(factions.reputation(HOLDOUTS), 0)
	Events.combat.entity_damaged.emit(person, _hit_by_player())
	Events.combat.entity_died.emit(person, bleed)
	assert_eq(factions.reputation(HOLDOUTS), -38)


func test_reputation_survives_a_save() -> void:
	factions.change(HOLDOUTS, 33)
	Services.save.save_game(&"rep")
	factions.change(HOLDOUTS, 10)
	Services.save.load_game(&"rep")
	assert_eq(factions.reputation(HOLDOUTS), 33)
