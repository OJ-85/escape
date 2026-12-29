extends GutTest
## The alpha is a Nightjar to the code that moves it, so it must never lack anything of one.


func _clips(rig_id: StringName) -> Dictionary:
	return (Content.registry(&"rigs").get_def(rig_id) as ArtRigDef).clips


func test_it_has_every_animation_of_its_pack_and_the_cry() -> void:
	var own: Dictionary = _clips(&"rig.roost_alpha")
	for clip: StringName in _clips(&"rig.nightjar"):
		assert_true(own.has(clip), "animation %s" % clip)
	assert_true(own.has(&"cry"))
	assert_false((own[&"cry"] as ArtRigAnimation).loops())


func test_its_pictures_exist() -> void:
	var def: ArtRigDef = Content.registry(&"rigs").get_def(&"rig.roost_alpha") as ArtRigDef
	for piece: Dictionary in def.parts:
		assert_true(Assets.has(StringName(piece["sprite"] as String)), piece["sprite"] as String)
	for limb: Dictionary in def.arms:
		for part: String in ["upper", "lower"]:
			assert_true(Assets.has(StringName(limb[part] as String)), limb[part] as String)
