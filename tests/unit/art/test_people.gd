extends GutTest


func test_every_npc_look_loads_on_the_player_skeleton() -> void:
	var actor := ArtRig.new()
	actor.rig_id = &"rig.player"
	add_child_autofree(actor)
	actor.set_process(false)
	var seen := {}
	for record: ContentDef in Content.registry(&"npcs").all():
		var look := (record as NpcDef).look
		if seen.has(look):
			continue
		seen[look] = true
		actor.wear(look)
		actor.velocity = Vector2(63., 0.)
		actor.advance(.17)
		for part: StringName in [&"head", &"torso", &"leg_l", &"leg_r"]:
			var picture := actor.socket(part) as Sprite2D
			var part_name := "leg" if String(part).begins_with("leg") else String(part)
			var key := StringName("sprite.people.%s_%s" % [look, part_name])
			assert_true(picture.visible, key)
			assert_eq(picture.texture, Assets.texture(key), key)
			assert_eq(picture.offset, -Assets.pivot(key), key)
		for arm: ArtRigArm in actor._arms.values():
			for half: String in ["upper", "lower"]:
				var key := StringName("sprite.people.%s_arm_%s" % [look, half])
				var picture := arm._upper if half == "upper" else arm._lower
				assert_eq(picture.texture, Assets.texture(key), key)
				assert_eq(picture.offset, -Assets.pivot(key), key)
	assert_gte(seen.size(), 12)


func test_millrace_people_have_different_heads_and_coats_before_tinting() -> void:
	var heads := []
	var coats := []
	for id: String in [
		"act1.haddad",
		"act1.calloway",
		"act1.dunn",
		"act1.marsh",
		"millrace.pruitt",
		"companions.teo"
	]:
		var person := Content.registry(&"npcs").get_def(StringName("npc." + id)) as NpcDef
		var head := Assets.texture(StringName("sprite.people.%s_head" % person.look))
		var coat := Assets.texture(StringName("sprite.people.%s_torso" % person.look))
		assert_false(head in heads, id)
		assert_false(coat in coats, id)
		heads.append(head)
		coats.append(coat)
