extends GutTest
## The rules of the heists, without a world.

const GEARBOX: StringName = &"heist.river.gearbox"


func _new() -> HeistSystem:
	return autofree(HeistSystem.new()) as HeistSystem


func test_every_heist_sends_somebody_before_it_can_be_over() -> void:
	for one: ContentDef in Content.registry(HeistDef.KIND).all():
		var def: HeistDef = one as HeistDef
		assert_lt(def.waves[0]["after_s"] as float, def.least_seconds, String(def.id))
		assert_ne(def.waves[0].get("text_key", ""), "", "%s says what is going on" % def.id)


func test_a_result_is_kept() -> void:
	var system: HeistSystem = _new()
	assert_eq(system.state_of(GEARBOX), &"")
	system.running = HeistDef.find(GEARBOX)
	assert_eq(system.state_of(GEARBOX), HeistSystem.RUNNING)
	system.finish(HeistSystem.LOST)
	assert_eq(system.state_of(GEARBOX), HeistSystem.LOST)
	assert_null(system.running)


func test_a_heist_goes_on_after_loading() -> void:
	var system: HeistSystem = _new()
	system.running = HeistDef.find(GEARBOX)
	var other: HeistSystem = _new()
	var text: String = JSON.stringify(system.save_state())
	other.load_state(JSON.parse_string(text) as Dictionary)
	assert_eq(other.state_of(GEARBOX), HeistSystem.RUNNING)


func test_something_heavy_slows_the_player_only_while_it_runs() -> void:
	var system: HeistSystem = _new()
	assert_eq(system._carry(), 1.0)
	system.running = HeistDef.find(GEARBOX)
	assert_lt(system._carry(), 1.0)


## A choice that nobody hears of again is none.
func test_every_choice_is_told_at_the_end_of_its_route() -> void:
	var choices: Dictionary[StringName, StringName] = {
		&"river": RiverRun.PAID,
		&"under": UnderSystem.FAN,
		&"paper": PaperDisguise.TRANSFERRED,
		&"signal": SignalNight.DECOY,
		&"air": AirFlightLayer.TRANSPONDER,
	}
	for route: StringName in choices:
		var slides: String = JSON.stringify(EndingDef.find(route).slides)
		assert_string_contains(slides, String(choices[route]))


## WLD-11: nobody has to reach the third region to hear that there is a way out.
func test_every_route_can_be_found_in_the_first_two_regions() -> void:
	var leads: Dictionary[StringName, StringName] = {
		&"route.river": &"side_spot.heists_satchel",
		&"route.under": &"side_spot.heists_survey",
		&"route.air": &"side_spot.heists_log",
	}
	for route: StringName in leads:
		var spot: SideSpotDef = (
			Content.registry(SideSystem.KIND).get_def(leads[route]) as SideSpotDef
		)
		assert_true(String(spot.location).get_slice(".", 1) in ["millrace", "brennock"])
		var flag: String = (spot.when[0] as Dictionary)["flag"]
		var talk: String = JSON.stringify(DialogueDef.find(spot.dialogue).nodes)
		assert_string_contains(talk, flag)
		assert_string_contains(JSON.stringify(RouteDef.find(route).known_when), flag)
