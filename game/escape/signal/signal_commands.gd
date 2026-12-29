extends RefCounted
## Console command of the Signal route.


func _init() -> void:
	Debug.register(
		&"signal", "signal [ready|start|sent|trip|lose]", "Show or steer the broadcast", _signal
	)


func _signal(words: PackedStringArray) -> String:
	var system: SignalSystem = SignalSystem.current(Debug.get_tree())
	if system == null:
		return "There is no world"
	var out: SignalBroadcast = system.broadcast
	match words[0] if not words.is_empty() else "":
		"ready":
			_make_ready(system)
		"start":
			system.start()
		"sent":
			out.is_feed_up = true
			out.advance(out.reel_minutes())
		"trip":
			out.is_feed_up = false
			out.feed_tripped.emit()
		"lose":
			system.lose()
	return (
		"stage %s, trouble %s, reel %d, %.0f minutes left"
		% [
			system.stage(),
			SignalSystem.Trouble.keys()[system.trouble()],
			out.reel,
			out.minutes_left()
		]
	)


## Everything up to the last step, for free.
func _make_ready(system: SignalSystem) -> void:
	var escape: EscapeSystem = EscapeSystem.current(Debug.get_tree())
	var quests: QuestLog = QuestLog.current(Debug.get_tree())
	for flag: StringName in [
		&"act1.wren_trust", &"signal.repaired", SignalSystem.POWERED, &"signal.feed", &"signal.wren"
	]:
		quests.set_flag(flag)
	escape.reveal(&"route.signal")
	escape.choose(&"route.signal")
	escape.fill_bag(&"route.signal")
	escape.begin(&"route.signal")
	if system.mast != null:
		system.mast.open_up()
