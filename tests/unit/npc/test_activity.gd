extends GutTest


func test_shared_pose_indices_and_daily_work() -> void:
	var human := Content.registry(&"rigs").get_def(&"rig.human") as ArtRigDef
	var actors := Content.registry(&"npcs")
	for record: ContentDef in actors.all():
		var person := record as NpcDef
		var rig := Content.registry(&"rigs").get_def(person.rig) as ArtRigDef
		assert_eq(rig.targets, human.targets)
		assert_true(human.clips.has(person.occupation))
		for hour: int in [2, 6, 14, 19, 23]:
			var job := NpcActivity._daily(person.occupation, hour)
			assert_true(human.clips[job].loops(), job)
	assert_eq(NpcActivity._daily(&"write", 23.), &"sleep")
	assert_eq(NpcActivity._daily(&"guard", 3.), &"guard")
	assert_eq(NpcActivity._daily(&"carry", 14.), &"work_bench")


func test_entering_a_seated_pose_moves_less_than_six_cm_on_the_first_frame() -> void:
	var human := Content.registry(&"rigs").get_def(&"rig.human") as ArtRigDef
	var drawing := NpcActivity.PerformancePose.new()
	var actor := ArtRig.new()
	actor.rig_id = &"rig.player"
	add_child_autofree(actor)
	actor.wear(&"nurse")
	drawing.figure = actor
	var foot := actor.socket(&"leg_l")
	drawing.draw(human, &"listen", 0., 1.)
	var before := foot.position
	drawing.draw(human, &"sit_floor", 0., 1. / 24)
	assert_lt(before.distance_to(foot.position), Units.m(.06))
	drawing.draw(human, &"sit_floor", 0., .25)
	assert_gt(before.distance_to(foot.position), Units.m(.30))
