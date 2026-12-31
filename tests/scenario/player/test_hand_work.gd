extends ScenarioTest


func _look() -> PlayerLook:
	for child: Node in sandbox.player.get_children():
		if child is PlayerLook:
			return child as PlayerLook
	return null


func test_a_blow_takes_over_the_hand_and_puts_the_axe_back() -> void:
	await open_sandbox("player")
	var actor := sandbox.player
	var rig := actor.get_node("Visual") as ArtRig
	var inventory := InventoryComponent.of(actor)
	inventory.pick_up(ItemStack.create(&"item.fire_axe", 1))
	await seconds(.4)
	inventory.give(ItemStack.create(&"item.bandage", 1))
	var health := HealthComponent.of(actor)
	health.health *= .5
	assert_true(inventory.use_best_healing())
	await seconds(.2)
	assert_eq(rig._action, &"bandage")
	var look := _look()
	assert_eq(look._prop.get_parent(), rig.socket(&"hand_r"))
	assert_true(MeleeAttacker.of(actor).attack_light())
	await seconds(.05)
	assert_null(look._prop)
	assert_eq(rig._action, &"backhand")
	assert_eq(rig._held[&"hand_r"].texture, Assets.texture(&"sprite.weapons.fire_axe"))


func test_limp_stops_with_treatment_and_cough_starts_at_the_noise() -> void:
	await open_sandbox("player")
	var actor := sandbox.player
	var rig := actor.get_node("Visual") as ArtRig
	var wounds := CombatWounds.of(actor)
	wounds.inflict(CombatWounds.FRACTURE)
	await seconds(.1)
	assert_eq(rig._stance, &"hurt_idle")
	Input.action_press(&"move_right")
	await seconds(.3)
	assert_eq(rig._only_gait, &"limp")
	wounds.treat(CombatWounds.FRACTURE)
	await seconds(.1)
	Input.action_release(&"move_right")
	assert_eq(rig._only_gait, &"")
	ViralLoad.of(actor).breath._cough(.1)
	assert_eq(rig._action, &"cough")


func test_letting_go_or_losing_the_target_removes_the_tool() -> void:
	await open_sandbox("player")
	var actor := sandbox.player
	var rig := actor.get_node("Visual") as ArtRig
	var interactor := Interactor.of(actor)
	interactor.set_physics_process(false)
	var target := Interactable.new()
	actor.add_child(target)
	target.prompt_key = &"hideout.barricade.build"
	interactor.target = target
	var look := _look()
	for lost: bool in [false, true]:
		interactor.hold_progress = .3
		await seconds(.15)
		assert_eq(rig._stance, &"barricade")
		assert_eq(look._tool, &"sprite.weapons.claw_hammer")
		if lost:
			target.queue_free()
		else:
			interactor.hold_progress = 0
		await seconds(.05)
		assert_ne(rig._stance, &"barricade")
		assert_null(look._prop)


func test_craft_follows_the_queue_and_stops_during_a_pause() -> void:
	await open_sandbox("player")
	var hands := CraftingSystem.current(get_tree()).hands()
	var rig := sandbox.player.get_node("Visual") as ArtRig
	var look := _look()
	hands.add(RecipeDef.by_id(&"recipe.bandage"))
	await seconds(.1)
	assert_eq(rig._stance, &"craft")
	assert_eq(look._tool, &"icon.items.cloth")
	hands.pause_minutes = 2
	await seconds(.1)
	assert_null(look._prop)
	hands.pause_minutes = 0
	await seconds(.1)
	assert_eq(rig._stance, &"craft")
	hands.remove(0)
	await seconds(.1)
	assert_ne(rig._stance, &"craft")
	assert_null(look._prop)
