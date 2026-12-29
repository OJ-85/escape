extends SimModel
## Counts every event of the game, day by day. The table leaves out those that never happen.

var _facts: BotFacts = null
var _before: Dictionary[String, int] = {}


func begin() -> void:
	_facts = BotFacts.new(simulation.sandbox.get_tree())
	_facts.listen()


func end_day() -> Dictionary[String, Variant]:
	var result: Dictionary[String, Variant] = {}
	var now: Dictionary[String, int] = _facts.event_counts()
	for event: String in now:
		result[event] = now[event] - (_before.get(event, 0) as int)
	_before = now
	return result
