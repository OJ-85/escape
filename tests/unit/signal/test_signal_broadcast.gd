extends GutTest
## The arithmetic of the broadcast.

var _out: SignalBroadcast = null
var _trips: Array[float] = []
var _sent: Array[int] = []


func before_each() -> void:
	_out = SignalBroadcast.new()
	_trips.clear()
	_sent.clear()
	_out.feed_tripped.connect(func() -> void: _trips.append(_out.share()))
	_out.reel_sent.connect(func(index: int) -> void: _sent.append(index))


## Someone who puts every reel on and resets every breaker at once.
func _send_all() -> float:
	var on_air: float = 0.0
	while not _out.is_sent() and on_air < 2000.0:
		_out.load_reel()
		_out.reset_feed()
		_out.advance(1.0)
		on_air += 1.0
	return on_air


func test_nothing_goes_out_without_a_reel_or_a_feed_line() -> void:
	_out.advance(5.0)
	assert_eq(_out.minutes, 0.0)
	assert_true(_out.load_reel())
	assert_false(_out.load_reel(), "one at a time")
	_out.advance(5.0)
	assert_eq(_out.minutes, 5.0)
	_out.is_feed_up = false
	_out.advance(5.0)
	assert_eq(_out.minutes, 5.0)


func test_three_reels_go_out_in_order_and_the_feed_trips_on_the_way() -> void:
	var needed: float = _out.minutes_left()
	assert_almost_eq(_send_all(), needed, 1.0)
	assert_eq(_sent, [0, 1, 2] as Array[int])
	assert_eq(_trips.size(), Content.tuning(&"signal").numbers("feed.trips_at").size())
	assert_eq(_out.share(), 1.0)
	assert_eq(_out.minutes_left(), 0.0)
	assert_false(_out.load_reel(), "there is no fourth")


func test_it_fits_into_a_night_with_time_to_lose() -> void:
	var tuning: TuningTable = Content.tuning(&"signal")
	var until_open: float = 7.0 * 60.0
	var spare: float = until_open - _out.minutes_left()
	assert_between(spare, 60.0, 150.0, "for the roof, the repairs and a late start")
	assert_gt(tuning.number("broadcast.spare_minutes"), 0.0)


func test_it_survives_saving() -> void:
	_out.load_reel()
	_out.advance(_out.reel_minutes() + 1.0)
	_out.load_reel()
	_out.advance(12.0)
	var copy: SignalBroadcast = SignalBroadcast.new()
	copy.load_state(JSON.parse_string(JSON.stringify(_out.save_state())) as Dictionary)
	assert_eq(copy.save_state(), _out.save_state())
