extends RefCounted
## Console commands of the escape feature.


func _init() -> void:
	Debug.register(
		&"route", "route [known|choose|pack|begin <route>]", "List routes or change one", _route
	)
	Debug.register(
		&"cauterize",
		"cauterize [learn|stop|delay <days>|left <days>]",
		"Show or change the deadline",
		_cauterize
	)
	Debug.register(&"board", "board", "Open the escape board", _board)


func _route(words: PackedStringArray) -> String:
	var escape: EscapeSystem = EscapeSystem.current(Debug.get_tree())
	if escape == null:
		return "There is no world"
	if words.size() < 2:
		var lines: PackedStringArray = []
		for def: RouteDef in RouteDef.all():
			lines.append("%s: %s" % [def.id, escape.state_of(def.id)])
		return "\n".join(lines)
	var id: StringName = StringName("route." + words[1])
	if not Content.registry(RouteDef.KIND).has(id):
		return "Unknown route %s" % id
	match words[0]:
		"known":
			escape.reveal(id)
		"choose":
			escape.choose(id)
		"pack":
			escape.fill_bag(id)
		"begin":
			escape.begin(id)
	return "%s: %s" % [id, escape.state_of(id)]


func _cauterize(words: PackedStringArray) -> String:
	var escape: EscapeSystem = EscapeSystem.current(Debug.get_tree())
	if escape == null:
		return "There is no world"
	var days: int = words[1].to_int() if words.size() > 1 else 0
	match words[0] if not words.is_empty() else "":
		"learn":
			escape.learn_cauterize()
		"stop":
			escape.stop_cauterize()
		"delay":
			escape.delay_cauterize(StringName("debug_%d" % Time.get_ticks_usec()), days)
		"left":
			GameClock.set_time(escape.clock.day() - days, GameClock.hour())
	var clock: CauterizeClock = escape.clock
	return (
		"Day %d, %d days left, known %s, %s"
		% [clock.day(), clock.days_left(), clock.is_known, clock.fate()]
	)


func _board(_words: PackedStringArray) -> String:
	var board: EscapeBoardLayer = EscapeBoardLayer.current(Debug.get_tree())
	if board == null:
		return "There is no world"
	board.open()
	return "Opened"
