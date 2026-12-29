extends RefCounted
## Console command of the route Under.

const USAGE: String = "under [ready | go | blow | dark | out]"


func _init() -> void:
	Debug.register(&"under", USAGE, "Describe or skip ahead on the way below the Line", _run)


func _run(words: PackedStringArray) -> String:
	var system: UnderSystem = UnderSystem.current(Debug.get_tree())
	if system == null:
		return "No world is open"
	var what: String = words[0] if not words.is_empty() else ""
	var done: String = "Usage: " + USAGE
	match what:
		"":
			done = (
				"inside %s, %d charges left, air %d s, collapsing %s"
				% [system.is_open(), system.charges_left(), system.air_left, system.is_collapsing()]
			)
		"ready":
			_make_ready()
			done = "Everything is packed and known"
		"go":
			_make_ready()
			EscapeSystem.current(Debug.get_tree()).begin(UnderSystem.ROUTE)
			system.enter.call_deferred(system.player_body().global_position)
			done = "Down you go"
		"blow":
			system.note_blown(system.next_fall())
			done = "Fire in the hole"
		"dark":
			system.current_left.advance(10000.0)
			done = "Lights out"
		"out":
			system.get_out()
			done = "Out"
	return done


func _make_ready() -> void:
	var escape: EscapeSystem = EscapeSystem.current(Debug.get_tree())
	var quests: QuestLog = QuestLog.current(Debug.get_tree())
	for flag: StringName in [&"main.under_lead", &"under.map", &"under.lamps"]:
		quests.set_flag(flag)
	DenSystem.current(Debug.get_tree()).state_of(&"den.coldwater.mine").is_cleared = true
	escape.reveal(UnderSystem.ROUTE)
	escape.choose(UnderSystem.ROUTE)
	escape.fill_bag(UnderSystem.ROUTE)
