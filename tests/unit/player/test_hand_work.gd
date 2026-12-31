extends GutTest


func test_tools_and_consumables_have_tracks() -> void:
	var rig := Content.registry(&"rigs").get_def(&"rig.player") as ArtRigDef
	for clip: StringName in PlayerLook.TOOLS:
		assert_true(Assets.has(PlayerLook.TOOLS[clip]), clip)
		assert_true(rig.clips[clip].loops(), clip)
	for definition: ContentDef in Content.items.all():
		var item := definition as ItemDef
		if item.is_usable():
			assert_true(rig.clips.has(PlayerLook.use_pose(item.id)), item.id)
	assert_eq(PlayerLook.use_pose(&"item.canned_food"), &"eat")
	assert_eq(PlayerLook.use_pose(&"item.splint"), &"bandage")
	assert_eq(PlayerLook.use_pose(&"item.adrenaline_shot"), &"inject")
	assert_eq(PlayerLook.use_pose(&"item.water_bottle"), &"swallow")
	assert_eq(PlayerLook.use_pose(&"item.blueprint_crossbow"), &"read")


func test_the_prompt_distinguishes_building_mending_and_removing() -> void:
	assert_eq(PlayerLook.hold_pose(&"hideout.barricade.build_window"), &"barricade")
	assert_eq(PlayerLook.hold_pose(&"hideout.barricade.repair"), &"repair")
	assert_eq(PlayerLook.hold_pose(&"hideout.barricade.remove"), &"pry")
	assert_eq(PlayerLook.hold_pose(&"world.container.search"), &"search")


func test_falls_settle_and_hold_in_both_directions() -> void:
	var rig := ArtRig.new()
	rig.rig_id = &"rig.player"
	add_child_autofree(rig)
	rig.rotation = PI / 2
	for incoming: Vector2 in [Vector2.UP, Vector2.DOWN]:
		rig.react(incoming, true)
		rig.advance(2)
		assert_eq(rig._action, &"dead" if incoming == Vector2.UP else &"dead_back")
		assert_eq(rig.def.clips[rig._action].seconds, 1.0)
		rig.release()


## The strip inspector captures 32 samples for a puppet. Check the in-between
## poses used on a 60 Hz display, including pauses to press a bandage or listen.
func test_long_tracks_keep_moving_between_strip_samples() -> void:
	var rig := Content.registry(&"rigs").get_def(&"rig.player") as ArtRigDef
	for track: StringName in [
		&"search",
		&"lockpick",
		&"craft",
		&"repair",
		&"bandage",
		&"eat",
		&"radio",
		&"read",
		&"sleep",
		&"get_up",
		&"sit",
		&"warm_hands",
		&"steer",
		&"hurt_idle",
		&"turning",
		&"change"
	]:
		var clip := rig.clips[track]
		var before := PackedVector3Array()
		before.resize(rig.targets.size())
		clip.add_to(before, 0, 1)
		var still := 0
		var longest := 0
		var frames := roundi(clip.seconds * 60)
		for tick: int in range(1, frames + 1):
			var pose := PackedVector3Array()
			pose.resize(before.size())
			clip.add_to(pose, float(tick) / frames, 1)
			still = still + 1 if pose == before else 0
			longest = maxi(longest, still)
			before = pose
		assert_lt(longest, 30, track)
