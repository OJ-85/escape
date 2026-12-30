extends GutTest
## Calmer flashes, weaker infection effects, and signs that say the same as a colour.


func after_each() -> void:
	Settings.reset_to_default(AccessFlash.SETTING)
	Settings.reset_to_default(ViralScreen.SETTING)


func test_stripes_come_and_go_with_the_danger() -> void:
	var bar: ProgressBar = add_child_autofree(ProgressBar.new())
	AccessStripes.mark(bar, false)
	assert_null(bar.get_node_or_null(AccessStripes.NODE_NAME), "nothing is made for calm bars")
	AccessStripes.mark(bar, true)
	var stripes: AccessStripes = bar.get_node(AccessStripes.NODE_NAME) as AccessStripes
	assert_true(stripes.visible)
	AccessStripes.mark(bar, true)
	assert_eq(bar.find_children("AccessStripes*", "", false, false).size(), 1)
	AccessStripes.mark(bar, false)
	assert_false(stripes.visible)


func test_a_failing_lamp_flickers_less() -> void:
	var lamp: WorldLight = WorldLight.new()
	lamp.brightness = 1.0
	lamp.flicker = 1.0
	add_child_autofree(lamp)
	assert_lt(_darkest(lamp), 0.6, "flickers as made")
	Settings.set_value(AccessFlash.SETTING, 0.0)
	assert_almost_eq(_darkest(lamp), 1.0, 0.001, "steady")


func test_blinking_stops_below_half() -> void:
	assert_false(AccessFlash.is_calm())
	Settings.set_value(AccessFlash.SETTING, 0.4)
	assert_true(AccessFlash.is_calm())


func test_infection_effects_can_be_turned_off_but_not_the_help() -> void:
	var viral: ViralScreen = ViralScreen.new()
	add_child_autofree(viral)
	for look: StringName in ViralScreen.LOOKS:
		viral._shown[look] = 0.8
	Settings.set_value(ViralScreen.SETTING, 0.0)
	viral._blend(0.0)
	for look: StringName in ViralScreen.LOOKS:
		var shown: float = viral._material.get_shader_parameter(look) as float
		assert_almost_eq(shown, 0.8 if look == ViralScreen.HELPFUL else 0.0, 0.001, look)


func _darkest(lamp: WorldLight) -> float:
	var least: float = 1.0
	for step: int in 200:
		lamp._process(0.05)
		least = minf(least, lamp.energy)
	return least
