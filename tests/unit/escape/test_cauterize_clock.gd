extends GutTest
## The deadline: when it falls, how it moves, what the player hears, and that it ends the run
## on the right day.

var escape: EscapeSystem = null
var _toasts: Array[Array] = []


func before_each() -> void:
	Services.save.reset()
	GameClock.reset()
	add_child_autofree(QuestLog.new())
	escape = add_child_autofree(EscapeSystem.new()) as EscapeSystem
	_toasts.clear()
	Events.ui.toast_requested.connect(_on_toast)
	watch_signals(Events.progress)


func after_each() -> void:
	Events.ui.toast_requested.disconnect(_on_toast)
	Content.tuning(&"escape").clear_overrides()
	GameClock.reset()


func _on_toast(key: StringName, params: Dictionary) -> void:
	_toasts.append([key, params])


func _times_ended() -> int:
	return get_signal_emit_count(Events.progress, "ending_reached")


func test_it_ends_the_run_on_day_40_at_dusk() -> void:
	GameClock.set_time(39, 12.0)
	GameClock.advance(24.0 * 60.0)
	assert_eq(GameClock.day(), 40)
	assert_eq(_times_ended(), 0, "the last day can be used")
	GameClock.advance(8.9 * 60.0)
	assert_eq(_times_ended(), 0)
	GameClock.advance(12.0)
	assert_eq(_times_ended(), 1)
	assert_signal_emitted_with_parameters(Events.progress, "ending_reached", [&"ash"])
	assert_eq(EscapeOutcome.last.day, 40)
	assert_eq(EscapeOutcome.last.cauterize, CauterizeClock.LANDS)
	GameClock.advance(600.0)
	assert_eq(_times_ended(), 1, "only once")


func test_sleeping_past_it_does_not_change_the_day() -> void:
	GameClock.set_time(39, 12.0)
	GameClock.advance(5 * 1440.0)
	assert_eq(EscapeOutcome.last.day, 40)
	assert_eq(_times_ended(), 1)


func test_a_jump_of_the_clock_is_noticed_too() -> void:
	GameClock.set_time(41, 12.0)
	await wait_process_frames(2)
	assert_eq(_times_ended(), 1)


func test_delays_move_the_day() -> void:
	escape.delay_cauterize(&"a", 4)
	escape.delay_cauterize(&"a", 4)
	assert_eq(escape.clock.day(), 44, "each action counts once")
	GameClock.set_time(43, 23.0)
	GameClock.advance(17.0 * 60.0)
	assert_eq(GameClock.day(), 44)
	assert_eq(_times_ended(), 0)
	GameClock.advance(6.0 * 60.0)
	assert_eq(_times_ended(), 1)
	assert_eq(EscapeOutcome.last.day, 44)
	assert_eq(EscapeOutcome.last.cauterize, CauterizeClock.DELAYED)


func test_ten_days_is_the_most() -> void:
	assert_eq(escape.clock.delay(&"a", 7), 7)
	assert_eq(escape.clock.delay(&"b", 7), 3)
	assert_eq(escape.clock.delay(&"c", 7), 0)
	assert_eq(escape.clock.day(), 50)


func test_stopped_or_switched_off_it_never_falls() -> void:
	escape.stop_cauterize()
	assert_eq(escape.clock.fate(), CauterizeClock.STOPPED)
	GameClock.set_time(60, 12.0)
	GameClock.advance(1440.0)
	assert_eq(_times_ended(), 0)
	escape.clock.is_stopped = false
	Content.tuning(&"escape").override("cauterize.enabled", 0)
	GameClock.advance(1440.0)
	assert_eq(_times_ended(), 0)


func test_warnings_come_only_to_those_who_know_until_the_last_days() -> void:
	GameClock.set_time(29, 23.0)
	GameClock.advance(1440.0)
	assert_eq(_toasts, [] as Array[Array], "ten days left, but nobody told the player")
	escape.learn_cauterize()
	assert_eq(_toasts.pop_back(), [&"escape.toast.learned", {"day": 40}])
	GameClock.set_time(34, 23.0)
	GameClock.advance(1440.0)
	assert_eq(_toasts, [[&"escape.cauterize.warning", {"days": 5}]] as Array[Array])
	escape.clock.is_known = false
	GameClock.set_time(36, 23.0)
	GameClock.advance(1440.0)
	assert_true(escape.clock.is_known)
	assert_eq(_toasts.pop_back(), [&"escape.cauterize.warning", {"days": 3}])
	GameClock.set_time(39, 23.0)
	GameClock.advance(480.0)
	assert_eq(_toasts.pop_back(), [&"escape.cauterize.today", {}])


func test_the_last_day_is_counted_down_on_the_radio() -> void:
	watch_signals(Events.ui)
	GameClock.set_time(40, 7.0)
	GameClock.advance(13.5 * 60.0)
	var heard: Array[float] = Content.tuning(&"escape").numbers("cauterize.broadcast_hours_left")
	assert_signal_emit_count(Events.ui, "subtitle_requested", heard.size())
	for hours: float in heard:
		var key: StringName = StringName("escape.cauterize.broadcast.%d" % roundi(hours))
		assert_true(Localization.has_key(key), key)


func test_it_survives_a_save() -> void:
	escape.learn_cauterize()
	escape.delay_cauterize(&"a", 3)
	var state: Dictionary = JSON.parse_string(JSON.stringify(escape.save_state()))
	escape.clock = CauterizeClock.new()
	escape.load_state(state)
	assert_true(escape.clock.is_known)
	assert_eq(escape.clock.day(), 43)
	assert_eq(escape.clock.delay(&"a", 3), 0, "still counts once")
