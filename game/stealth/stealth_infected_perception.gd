class_name StealthInfectedPerception
extends InfectedPerception
## The senses of an infected, with the rules of stealth on top.

var _watcher: StealthWatcher = null


func _init(body: Infected, watcher: StealthWatcher) -> void:
	super(body)
	_watcher = watcher
	var before: InfectedPerception = body.perception
	target = before.target
	awareness = before.awareness
	sees_target = before.sees_target
	last_known = before.last_known
	unseen_seconds = before.unseen_seconds
	quiet_seconds = before.quiet_seconds


func notice_rate(candidate: Node2D) -> float:
	return StealthSense.judge(_watcher, candidate, super(candidate))
