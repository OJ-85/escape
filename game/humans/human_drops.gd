class_name HumanDrops
extends RefCounted
## What people leave on the ground, from `drops` in their definition.


## Drops everything on death. What was in the hand is left out if it has fallen before.
static func leave(human: HumanUnit, with_held: bool) -> void:
	for drop: Dictionary in human.traits.drops:
		if with_held or not drop.get("held", false) as bool:
			_roll(human, drop)


## Lets go of the weapon, such as to surrender.
static func let_go(human: Human) -> void:
	for drop: Dictionary in human.traits.drops:
		if drop.get("held", false) as bool:
			_roll(human, drop)


static func _roll(human: HumanUnit, drop: Dictionary) -> void:
	var random: RandomNumberGenerator = Rng.stream(&"humans.drops")
	if random.randf() >= (drop.get("chance", 1.0) as float):
		return
	var least: int = int(drop.get("min", 1) as float)
	var most: int = maxi(int(drop.get("max", least) as float), least)
	var stack: ItemStack = ItemStack.create(
		StringName(drop["item"] as String), random.randi_range(least, most)
	)
	_use_up(stack, random)
	ItemPickup.spawn(
		WorldRoot.current(human.get_tree()), stack, human.global_position, human.level()
	)


## Weapons of people out here have seen better days.
static func _use_up(stack: ItemStack, random: RandomNumberGenerator) -> void:
	if WeaponDef.of(stack) == null:
		return
	var tuning: TuningTable = Content.tuning(&"humans")
	var left: float = random.randf_range(
		tuning.number("drops.condition_min"), tuning.number("drops.condition_max")
	)
	var weapon: WeaponStack = WeaponStack.of(stack)
	weapon.wear(weapon.durability() * (1.0 - left))
