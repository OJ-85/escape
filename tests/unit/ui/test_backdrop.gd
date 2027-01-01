extends GutTest


func after_each() -> void:
	Settings.reset_to_default(UiMotion.REDUCE)


func test_reduced_motion_freezes_light_rain_and_fog_but_still_dims() -> void:
	var bg := UiBackdrop.new()
	add_child_autofree(bg)
	var look := bg.material as ShaderMaterial
	Settings.set_value(UiMotion.REDUCE, false)
	bg._process(2.)
	var held := look.get_shader_parameter(&"seconds") as float
	assert_gt(held, 0.)
	Settings.set_value(UiMotion.REDUCE, true)
	bg.dimmed = true
	bg._process(.05)
	assert_almost_eq(look.get_shader_parameter(&"brightness") as float, UiBackdrop.DIMMED, .001)
	bg._process(4.)
	assert_eq(look.get_shader_parameter(&"seconds") as float, held)
	Settings.set_value(UiMotion.REDUCE, false)
	bg._process(.2)
	assert_gt(look.get_shader_parameter(&"seconds") as float, held)


func test_the_title_remains_translatable_and_the_plate_resizes() -> void:
	var placard := UiBackdrop.title()
	add_child_autofree(placard)
	assert_eq(placard.text, "ui.title")
	var plate := placard.get_node(^"Plate") as TextureRect
	var start := plate.size.x
	placard.size.x += 120
	assert_almost_eq(plate.size.x, start + 120., .01)
