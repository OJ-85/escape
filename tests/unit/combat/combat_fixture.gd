class_name CombatFixture
extends RefCounted
## Builds fighters for combat tests, without any scene.


class Mover:
	extends CharacterBody2D
	## Offers the hooks that the player and the infected offer.
	var speed_modifiers: Array[Callable] = []
	var reacts_to_hits: bool = true

	func speed_scale() -> float:
		var result: float = 1.0
		for modifier: Callable in speed_modifiers:
			result *= modifier.call() as float
		return result


static func fighter(
	team: StringName, profile: StringName = &"default", level: Layers.Level = Layers.Level.STREET
) -> Mover:
	var root: Mover = Mover.new()
	root.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	root.add_to_group(Groups.ENTITY)
	var level_body: LevelBody = LevelBody.new()
	level_body.level = level
	root.add_child(level_body)
	root.add_child(HealthComponent.new())
	root.add_child(MeterComponent.new())
	var hurtbox: Hurtbox = ComponentFixture.with_shape(Hurtbox.new()) as Hurtbox
	hurtbox.team = team
	root.add_child(hurtbox)
	var body: CombatBody = CombatBody.new()
	body.profile = profile
	root.add_child(body)
	root.add_child(CombatWounds.new())
	var melee: MeleeAttacker = MeleeAttacker.new()
	melee.team = team
	root.add_child(melee)
	return root


static func hit(amount: float, type: StringName = DamageInfo.BLUNT) -> DamageInfo:
	return DamageInfo.create(amount, type)
