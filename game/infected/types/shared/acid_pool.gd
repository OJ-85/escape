class_name AcidPool
extends InfectedHazard
## Acid on the ground. It burns whoever stands in it except the infected, eats doors and
## barricades quickly, and wears the weapon in the player's hand.


static func spill(tree: SceneTree, at: Vector2, level: Layers.Level) -> AcidPool:
	var world: WorldRoot = WorldRoot.current(tree)
	if world == null:
		return null
	var numbers: TuningTable = Content.tuning(&"infected_types")
	var pool: AcidPool = AcidPool.new()
	pool.radius_m = numbers.number("acid.radius_m")
	pool.seconds_left = numbers.number("acid.seconds")
	world.spawn(pool, at, level)
	return pool


func _ready() -> void:
	_voice = Services.audio.play_on(&"sfx.infected.acid", self)
	add_child(HazardPatch.new(HazardPatch.Kind.ACID, radius_m, LevelBody.level_of(self)))


func _touch(box: Hurtbox, seconds: float) -> void:
	if box.team == &"infected":
		return
	var target: Node = Components.entity_of(box)
	var is_structure: bool = not target is CharacterBody2D
	var amount: float = _tuning.number("acid.damage_per_second") * seconds
	if is_structure:
		amount *= _tuning.number("acid.structure_factor")
	var info: DamageInfo = DamageInfo.create(amount, DamageInfo.ACID, null, &"infected")
	info.level = LevelBody.level_of(self)
	info.position = box.global_position
	if not box.receive(info):
		return
	var fumes := HazardFumes.new(HazardPatch.Kind.ACID, 22.0, info.level, true)
	fumes.position = to_local(info.position).limit_length(Units.m(reach_m()))
	add_child(fumes)
	if not is_structure:
		corrode(target, _tuning.number("acid.wear_per_second") * seconds)


## Wears the weapon somebody holds, by a number of blows.
static func corrode(entity: Node, uses: float) -> void:
	var hands: WeaponHands = WeaponHands.of(entity)
	if hands != null and hands.weapon != null:
		hands.weapon.wear(uses)
		hands.refresh()
