extends GutTest
## The rules of weak roofs and car alarms that need no world.


func test_a_roof_warns_twice_before_it_falls() -> void:
	var warnings: Array[float] = Content.tuning(&"brennock").numbers("weak_roof.warnings")
	assert_eq(DowntownWeakRoof.stage_of(0.0, warnings), 0)
	assert_eq(DowntownWeakRoof.stage_of(warnings[0], warnings), 1)
	assert_eq(DowntownWeakRoof.stage_of(0.99, warnings), 2)


func test_jogging_over_a_new_roof_once_is_safe() -> void:
	var tuning: TuningTable = Content.tuning(&"brennock")
	var speed: float = Content.tuning(&"player").number("jog.speed_mps")
	# The longest one on the maps is 6 metres.
	assert_lt(6.0 / speed * tuning.number("weak_roof.jog_per_s"), 1.0)
	assert_lt(tuning.number("weak_roof.landing"), 1.0, "one jump onto it is safe as well")


func test_a_noise_shakes_a_car_only_from_close_by() -> void:
	var share: float = Content.tuning(&"brennock").number("car_alarm.shake_share")
	var noise: NoiseEvent = NoiseEvent.new()
	noise.radius_m = (Content.noises.get_def(&"noise.weapons.bottle") as NoiseDef).radius_m
	assert_true(DowntownCarAlarm.shakes(noise, Units.m(1.0), share), "a bottle against it")
	assert_false(DowntownCarAlarm.shakes(noise, Units.m(3.0), share), "a bottle next to it")
	noise.radius_m = (Content.noises.get_def(&"noise.weapons.explosion") as NoiseDef).radius_m
	assert_true(DowntownCarAlarm.shakes(noise, Units.m(6.0), share))
	assert_false(DowntownCarAlarm.shakes(noise, Units.m(12.0), share))


## A hole must never cut a roof in two: every roof can still be crossed around it.
func test_weak_roofs_leave_a_way_around() -> void:
	for place: String in ["city_hall", "crash_tower", "department_store", "market_hall"]:
		var info: RegionPlaceInfo = RegionPlaceInfo.of(StringName("location.brennock." + place))
		var ports: Array[Vector2i] = info.marker_cells(&"roof_port")
		for marker: Dictionary in info.markers(&"weak_roof"):
			var sides: PackedStringArray = (
				((marker["props"] as Dictionary)["size"] as String).split("x")
			)
			var hole: Rect2i = Rect2i(
				marker["cell"] as Vector2i, Vector2i(sides[0].to_int(), sides[1].to_int())
			)
			for port: Vector2i in ports:
				assert_false(hole.grow(1).has_point(port), "%s keeps its ports" % place)
