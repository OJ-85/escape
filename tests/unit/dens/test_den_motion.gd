extends GutTest


func test_calm_keeps_the_roots_steady_and_softens_the_pulse() -> void:
	var original := AccessFlash.amount()
	var organ := preload("res://game/dens/den_heart.tscn").instantiate() as DenGrowth
	(organ.get_node("Saveable") as Saveable).save_id = "test.calm"
	add_child_autofree(organ)
	organ._process(.27)
	var height := organ._sprite.scale.y
	assert_gt(organ._veins.self_modulate.r, 1.)
	Settings.set_value(AccessFlash.SETTING, .35)
	organ._beat = 0.
	organ._process(.27)
	assert_lt(organ._sprite.scale.y, height)
	assert_eq(organ._veins.self_modulate, Color.WHITE)
	Settings.set_value(AccessFlash.SETTING, original)


func test_the_flower_opens_from_the_centre_and_folds_back() -> void:
	var base := Assets.sprite(&"sprite.world.den_bloom")
	add_child_autofree(base)
	var flower := DenTissue.attach(base, DenTissue.Kind.BLOOM, Layers.Level.BELOW)
	var petal := flower._petals[0]
	var folded := petal.position.length()
	flower._breathe(2.)
	assert_gt(petal.position.length(), folded * 2.)
	flower._light = 1.
	flower._breathe(1.)
	assert_almost_eq(petal.position.length(), folded, .01)
