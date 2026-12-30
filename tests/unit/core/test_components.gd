extends GutTest
## Health, meters, hits and interaction.


func _with_health(level: Layers.Level = Layers.Level.STREET) -> Node2D:
	var entity: Node2D = ComponentFixture.entity(level)
	entity.add_child(HealthComponent.new())
	entity.add_child(ComponentFixture.with_shape(Hurtbox.new()))
	add_child_autofree(entity)
	return entity


func test_components_are_found_from_anywhere_in_the_entity() -> void:
	var entity: Node2D = _with_health()
	var deep: Node = Node.new()
	entity.get_child(2).add_child(deep)
	assert_not_null(HealthComponent.of(entity))
	assert_eq(HealthComponent.of(deep), HealthComponent.of(entity))
	assert_null(NoiseEmitter.of(entity))


func test_component_outside_an_entity_is_an_error() -> void:
	add_child_autofree(HealthComponent.new())
	assert_push_error("needs a parent in the group")


func test_damage_modifiers_and_death() -> void:
	var health: HealthComponent = HealthComponent.of(_with_health())
	watch_signals(health)
	health.modifiers.append(func(info: DamageInfo) -> void: info.amount *= 0.5)
	assert_eq(health.apply_damage(DamageInfo.create(40.0, DamageInfo.BLUNT)), 20.0)
	assert_eq(health.health, 80.0)
	assert_eq(health.apply_damage(DamageInfo.create(1000.0, DamageInfo.BLUNT)), 80.0)
	assert_true(health.is_dead())
	assert_eq(health.apply_damage(DamageInfo.create(10.0, DamageInfo.BLUNT)), 0.0)
	assert_signal_emit_count(health, "died", 1)
	health.heal(50.0)
	assert_true(health.is_dead(), "healing does not raise the dead")
	health.revive(30.0)
	assert_eq(health.health, 30.0)


func test_raising_maximum_health_keeps_the_share() -> void:
	var health: HealthComponent = HealthComponent.of(_with_health())
	health.apply_damage(DamageInfo.create(50.0, DamageInfo.BLUNT))
	health.max_health = 200.0
	assert_eq(health.health, 100.0)


func test_meters_are_told_apart_by_id_and_spend_all_or_nothing() -> void:
	var entity: Node2D = ComponentFixture.entity()
	for id: StringName in [MeterComponent.STAMINA, MeterComponent.VIRAL_LOAD]:
		var meter: MeterComponent = MeterComponent.new()
		meter.id = id
		entity.add_child(meter)
	add_child_autofree(entity)
	var stamina: MeterComponent = MeterComponent.of(entity, MeterComponent.STAMINA)
	assert_ne(stamina, MeterComponent.of(entity, MeterComponent.VIRAL_LOAD))
	assert_true(stamina.try_spend(60.0))
	assert_false(stamina.try_spend(60.0))
	assert_eq(stamina.value, 40.0)


func _attacker(team: StringName, level: Layers.Level) -> Hitbox:
	var entity: Node2D = ComponentFixture.entity(level)
	var hitbox: Hitbox = ComponentFixture.with_shape(Hitbox.new()) as Hitbox
	hitbox.team = team
	entity.add_child(hitbox)
	add_child_autofree(entity)
	return hitbox


func test_a_swing_hits_each_target_once() -> void:
	var target: Node2D = _with_health()
	var hitbox: Hitbox = _attacker(&"player", Layers.Level.STREET)
	hitbox.activate(DamageInfo.create(10.0, DamageInfo.SLASH))
	await wait_physics_frames(6)
	assert_eq(HealthComponent.of(target).health, 90.0)
	hitbox.deactivate()
	await wait_physics_frames(2)
	hitbox.activate(DamageInfo.create(10.0, DamageInfo.SLASH))
	await wait_physics_frames(6)
	assert_eq(HealthComponent.of(target).health, 80.0, "a second swing hits again")


func test_a_swing_misses_other_levels_and_its_own_team() -> void:
	var above: Node2D = _with_health(Layers.Level.ROOF)
	var friend: Node2D = _with_health()
	(friend.get_child(2) as Hurtbox).team = &"player"
	var hitbox: Hitbox = _attacker(&"player", Layers.Level.STREET)
	hitbox.activate(DamageInfo.create(10.0, DamageInfo.SLASH))
	await wait_physics_frames(6)
	assert_eq(HealthComponent.of(above).health, 100.0)
	assert_eq(HealthComponent.of(friend).health, 100.0)


func test_interactor_prefers_rank_then_distance() -> void:
	var actor: Node2D = ComponentFixture.entity()
	var interactor: Interactor = ComponentFixture.with_shape(Interactor.new(), 50.0) as Interactor
	actor.add_child(interactor)
	var near: Interactable = ComponentFixture.with_shape(Interactable.new()) as Interactable
	near.position = Vector2(10, 0)
	var far: Interactable = ComponentFixture.with_shape(Interactable.new()) as Interactable
	far.position = Vector2(40, 0)
	for target: Interactable in [near, far]:
		var holder: Node2D = ComponentFixture.entity()
		holder.add_child(target)
		add_child_autofree(holder)
	add_child_autofree(actor)
	await wait_physics_frames(4)
	assert_eq(interactor.target, near)
	far.rank = 1
	await wait_physics_frames(2)
	assert_eq(interactor.target, far)
	near.blocks_way = true
	await wait_physics_frames(2)
	assert_eq(interactor.target, near, "rank does not reach over a shut door")
	near.position = Vector2(45, 0)
	await wait_physics_frames(2)
	assert_eq(interactor.target, far, "which has to be nearer for that")
	near.position = Vector2(10, 0)
	near.blocks_way = false
	await wait_physics_frames(2)
	assert_eq(interactor.target, far)
	far.condition = func(_actor: Node) -> bool: return false
	await wait_physics_frames(2)
	assert_eq(interactor.target, near)
	watch_signals(near)
	assert_true(interactor.use())
	assert_signal_emitted_with_parameters(near, "interacted", [actor])
	near.get_parent().free()
	await wait_physics_frames(3)
	assert_null(interactor.target, "a freed target is dropped")


func test_changing_level_after_a_part_was_freed_is_safe() -> void:
	var entity: Node2D = _with_health()
	entity.get_child(2).free()
	LevelBody.of(entity).level = Layers.Level.ROOF
	assert_eq(LevelBody.level_of(entity), Layers.Level.ROOF)
