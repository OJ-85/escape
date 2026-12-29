extends QuestObjective
## Live to see a number of dawns.
##
## With `fell_flag`, the first dawn after a death does not count, and sets that flag instead.
## Only the first, so that nobody is stuck behind a night that is too hard for them.


func begin() -> void:
	Events.world.day_started.connect(_on_day_started)


func end() -> void:
	Events.world.day_started.disconnect(_on_day_started)


func _on_day_started(_day: int) -> void:
	var flag: StringName = text("fell_flag")
	var quests: QuestLog = QuestLog.current(tree())
	# The clock moves on to the dawn before the dead player gets up.
	var has_fallen: bool = player() != null and HealthComponent.of(player()).is_dead()
	if flag != &"" and has_fallen and not quests.has_flag(flag):
		quests.set_flag(flag)
		return
	add()
