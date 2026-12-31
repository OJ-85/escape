extends ScenarioTest


func test_a_husk_keeps_its_face_across_running_crawling_and_falling() -> void:
	await open_sandbox("art/rigs")
	var actor := ArtRig.new()
	actor.rig_id = &"rig.husk"
	sandbox.world.add_child(actor)
	actor.set_process(false)
	actor.become("millrace.1")
	var face := actor.def.wardrobe.pick("millrace.1", actor.def.targets).looks.head
	var head: Sprite2D = actor._film._layers[2]
	actor.velocity = Vector2.RIGHT * Units.m(3.2)
	actor.advance(.2)
	assert_eq(head.texture, Assets.texture(actor.def.sheet_id(&"run", "head", face, false)))
	actor.set_only_gait(&"crawl")
	actor.advance(.4)
	assert_false(actor._film.active)
	actor.set_only_gait(&"")
	actor.velocity = Vector2.ZERO
	actor.react(Vector2.RIGHT, true)
	actor.advance(1.)
	assert_true(actor._film.active)
	assert_eq(head.texture, Assets.texture(actor.def.sheet_id(&"dead_back", "head", face, false)))
	assert_eq(actor._film._index, 22)
