extends StoryRule
## The effects that come with the quests feature.


func apply(rule: StringName, args: Dictionary) -> void:
	match rule:
		&"give_item":
			_give(ItemStack.create(id_in(args, "item"), count_in(args)))
		&"take_item":
			_take(id_in(args, "item"), count_in(args))
		&"viral_load":
			var meter: MeterComponent = MeterComponent.of(player(), &"viral_load")
			if meter != null:
				meter.value = clampf(meter.value + (args["amount"] as float), 0.0, meter.maximum)
		&"pass_time":
			GameClock.advance(args["minutes"] as float)
		&"toast":
			Events.ui.toast_requested.emit(id_in(args, "text_key"), {})
		&"ending":
			Events.progress.ending_reached.emit(id_in(args, "ending"))
		&"reputation":
			var factions: Factions = Factions.current(tree())
			if factions != null:
				factions.change(id_in(args, "faction"), int(args["amount"] as float))
		_:
			_apply_to_quests(rule, args)


func _apply_to_quests(rule: StringName, args: Dictionary) -> void:
	var quests: QuestLog = QuestLog.current(tree())
	if quests == null:
		return
	var id: StringName = id_in(args, "quest")
	match rule:
		&"set_flag":
			quests.set_flag(id_in(args, "flag"), args.get("value", true) as bool)
		&"start_quest":
			quests.start(id)
		&"fail_quest":
			quests.fail(id)
		&"finish_objective":
			quests.finish_objective(id, id_in(args, "objective"))
		_:
			push_error("Unknown effect %s" % rule)


## What does not fit in the backpack lands at the player's feet, so a reward is never lost.
## A quest item must not lie around, since the place may close behind the player: it pushes
## something else out instead.
func _give(stack: ItemStack) -> void:
	var carried: InventoryComponent = inventory()
	if carried == null:
		return
	var size: int = ItemDef.of(stack).stack_max
	while stack.count > 0:
		var part: ItemStack = ItemStack.create(stack.item_id, mini(stack.count, size))
		stack.count -= part.count
		if not ItemDef.of(part).can_drop() and carried.backpack.first_empty() < 0:
			_push_out(carried)
		var left: int = carried.pick_up(part)
		if left > 0:
			part.count = left
			ItemPickup.spawn(
				WorldRoot.current(tree()),
				part,
				player().global_position,
				LevelBody.level_of(player())
			)


func _push_out(carried: InventoryComponent) -> void:
	for index: int in range(carried.backpack.size() - 1, -1, -1):
		if carried.drop(carried.backpack, index):
			return


func _take(item: StringName, count: int) -> void:
	var carried: InventoryComponent = inventory()
	if carried != null:
		carried.spend(item, mini(count, carried.count_of(item)))
