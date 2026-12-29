class_name StealthHumanSenses
extends HumanSenses
## The senses of a human enemy, with the rules of stealth on top.

var _watcher: StealthWatcher = null


func _init(unit: HumanUnit, watcher: StealthWatcher) -> void:
	super(unit)
	_watcher = watcher
	var before: HumanSenses = unit.senses
	target = before.target
	awareness = before.awareness
	sees_target = before.sees_target
	last_known = before.last_known
	unseen_seconds = before.unseen_seconds


func notice_rate(candidate: Node2D) -> float:
	return StealthSense.judge(_watcher, candidate, super(candidate))
