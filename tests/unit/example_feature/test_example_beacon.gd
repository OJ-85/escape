extends GutTest
## The beacon's own rule: only so many can be lit.


func before_each() -> void:
	Services.save.reset()


func _beacon(id: String) -> ExampleBeacon:
	var scene: PackedScene = load("res://game/example_feature/example_beacon.tscn")
	var beacon: ExampleBeacon = scene.instantiate() as ExampleBeacon
	(beacon.get_node("Saveable") as Saveable).save_id = StringName(id)
	add_child_autofree(beacon)
	return beacon


func test_only_the_allowed_number_can_be_lit() -> void:
	watch_signals(Events.ui)
	var beacons: Array[ExampleBeacon] = [_beacon("a"), _beacon("b"), _beacon("c")]
	assert_true(beacons[0].switch())
	assert_true(beacons[1].switch())
	assert_false(beacons[2].switch())
	assert_signal_emitted(Events.ui, "toast_requested")
	beacons[0].switch()
	assert_true(beacons[2].switch(), "one went out, so another may be lit")


func test_switching_is_announced_and_heard() -> void:
	var events: ExampleEvents = Events.domain(&"example") as ExampleEvents
	watch_signals(events)
	watch_signals(Events.senses)
	var beacon: ExampleBeacon = _beacon("a")
	beacon.switch()
	assert_signal_emitted_with_parameters(events, "beacon_switched", [beacon, true])
	assert_signal_emitted(Events.senses, "noise_emitted")
