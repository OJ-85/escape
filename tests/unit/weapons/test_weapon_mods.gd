extends GutTest


func test_every_finish_is_clipped_to_its_own_silhouette() -> void:
	for id: StringName in Assets.ids("sprite.weapons."):
		var sprite := Assets.sprite(id)
		add_child_autofree(sprite)
		var fresh := sprite.texture as CanvasTexture
		var mods := WeaponMods.new(sprite)
		assert_eq(mods.position, sprite.offset)
		assert_null(mods.coating)
		var shape := fresh.diffuse_texture.get_image()
		var original := shape.get_data()
		var covers: Array[PackedByteArray] = []
		for phase: int in [1, 2, 3]:
			mods.apply_finish(phase if phase < 3 else 0, phase == 3)
			var layer := mods.coating.get_image()
			assert_eq(layer.get_size(), shape.get_size())
			assert_true(layer.has_mipmaps())
			assert_gt(layer.get_used_rect().get_area(), 0, String(id))
			assert_false(layer.get_data() in covers)
			covers.append(layer.get_data())
			var outside := 0
			for y: int in layer.get_height():
				for x: int in layer.get_width():
					if layer.get_pixel(x, y).a > 0 and shape.get_pixel(x, y).a < .65:
						outside += 1
			assert_eq(outside, 0, String(id))
		mods.apply_finish(0, false)
		assert_null(mods.coating)
		assert_same(sprite.texture, fresh)
		assert_eq(fresh.diffuse_texture.get_image().get_data(), original)


func test_marks_follow_the_working_part_and_leave_its_shared_texture_untouched() -> void:
	var gun := Assets.sprite(&"sprite.weapons.shotgun")
	add_child_autofree(gun)
	var mechanism := WeaponMechanism.new(gun, &"shotgun")
	var mods := WeaponMods.new(gun, mechanism)
	mods.apply_finish(1, true)
	var original := mods.coating
	mechanism.move(.6)
	assert_same(mechanism.coating, original)
	mods.apply_finish(1, true)
	assert_same(mods.coating, original)
	assert_same(gun.texture, Assets.texture(&"sprite.weapons.shotgun"))
	mods.apply_finish(0, false)
	assert_null(mechanism.coating)
