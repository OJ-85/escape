class_name CraftingStation
extends RefCounted
## A place where things are made: the player's hands, a workbench or a stove. It has a queue,
## and a tray for what is finished. CraftingSystem owns it, so it works on in in-game time
## while the player is elsewhere or asleep.

## The queue or the tray is different now. Progress alone does not count.
signal changed
signal finished(recipe: RecipeDef)

const HAND: StringName = &"hand"
const WORKBENCH: StringName = &"workbench"
const STOVE: StringName = &"stove"
const TIERS: int = 4
## Minutes that count as nothing, against rounding.
const TINY: float = 0.0001


class Job:
	extends RefCounted
	var recipe: RecipeDef = null
	## In-game minutes of work so far.
	var done: float = 0.0

	func _init(job_recipe: RecipeDef, minutes_done: float = 0.0) -> void:
		recipe = job_recipe
		done = minutes_done

	func left() -> float:
		return recipe.minutes - done


var id: StringName = &""
var kind: StringName = HAND
var tier: int = 1
## The hideout whose generator feeds it, or empty.
var hideout_id: StringName = &""
## The first one is being worked on.
var jobs: Array[Job] = []
var tray: Array[ItemStack] = []
## In-game minutes until work goes on after an interruption.
var pause_minutes: float = 0.0

var _tuning: TuningTable = Content.tuning(&"crafting")


func _init(station_id: StringName, station_kind: StringName) -> void:
	id = station_id
	kind = station_kind


## Whether this is the right kind of place. A workbench is also good for work by hand.
func offers(recipe: RecipeDef) -> bool:
	return recipe.station == kind or (kind == WORKBENCH and recipe.station == HAND)


func is_full() -> bool:
	return jobs.size() >= _tuning.integer("queue_length")


## In-game minutes until everything is done, if nothing stops the work.
func minutes_left() -> float:
	var total: float = pause_minutes
	for job: Job in jobs:
		total += job.left() / _tuning.number("work_speed")
	return total


## What a recipe draws while it is worked on.
func watts_for(recipe: RecipeDef) -> float:
	if recipe.station != WORKBENCH:
		return 0.0
	return _tuning.numbers("bench.watts")[recipe.tier - 1]


## Materials for the next tier. Empty when there is none.
func upgrade_cost() -> Dictionary[StringName, int]:
	var result: Dictionary[StringName, int] = {}
	if kind != WORKBENCH or tier >= TIERS:
		return result
	var cost: Dictionary = _tuning.table("bench.upgrades")[str(tier + 1)]
	for item: String in cost:
		result[StringName(item)] = int(cost[item] as float)
	return result


func add(recipe: RecipeDef) -> void:
	jobs.append(Job.new(recipe))
	changed.emit()


func remove(index: int) -> RecipeDef:
	var recipe: RecipeDef = jobs[index].recipe
	jobs.remove_at(index)
	changed.emit()
	return recipe


## Does the work of some in-game minutes. `power` is null where there is no generator.
func advance(minutes: float, power: HideoutPower = null) -> void:
	var left: float = minutes - minf(pause_minutes, minutes)
	pause_minutes -= minutes - left
	var speed: float = _tuning.number("work_speed")
	while not jobs.is_empty() and left > TINY and _is_fed(power):
		var job: Job = jobs[0]
		var step: float = minf(job.left() / speed, left)
		job.done += step * speed
		left -= step
		if job.left() <= TINY:
			jobs.remove_at(0)
			_put_on_tray(job.recipe.product())
			finished.emit(job.recipe)
			changed.emit()
	if jobs.is_empty() and power != null:
		power.disconnect_load(load_id())


## Why the work stands still, as a text key, or empty.
func standstill(power: HideoutPower = null) -> StringName:
	if jobs.is_empty() or watts_for(jobs[0].recipe) <= 0.0:
		return &""
	if power == null or not power.is_powered():
		return &"crafting.wait.power"
	return &"" if power.feeds(load_id()) else &"crafting.wait.overload"


func load_id() -> StringName:
	return StringName("crafting." + id)


## Hands over what fits and returns whether the tray is empty now.
func collect(inventory: InventoryComponent) -> bool:
	if tray.is_empty():
		return true
	var kept: Array[ItemStack] = []
	for stack: ItemStack in tray:
		var left: int = inventory.pick_up(stack)
		if left > 0:
			kept.append(ItemStack.create(stack.item_id, left, stack.state))
	tray = kept
	changed.emit()
	return tray.is_empty()


func save_state() -> Dictionary:
	var saved_jobs: Array = []
	for job: Job in jobs:
		saved_jobs.append({"recipe": String(job.recipe.id), "done": job.done})
	return {
		"kind": String(kind),
		"tier": tier,
		"hideout": String(hideout_id),
		"pause": pause_minutes,
		"jobs": saved_jobs,
		"tray": tray.map(func(stack: ItemStack) -> Dictionary: return stack.to_dict()),
	}


## Recipes and items that no longer exist are dropped with a warning.
func load_state(state: Dictionary) -> void:
	kind = StringName(state["kind"] as String)
	tier = int(state["tier"] as float)
	hideout_id = StringName(state["hideout"] as String)
	pause_minutes = state["pause"] as float
	jobs.clear()
	for saved: Dictionary in state["jobs"] as Array:
		var recipe_id: StringName = StringName(saved["recipe"] as String)
		if Content.registry(RecipeDef.KIND).has(recipe_id):
			jobs.append(Job.new(RecipeDef.by_id(recipe_id), saved["done"] as float))
		else:
			push_warning("The save holds the unknown recipe %s" % recipe_id)
	tray.clear()
	for saved: Dictionary in state["tray"] as Array:
		var stack: ItemStack = ItemStack.from_dict(saved)
		if Content.items.has(stack.item_id):
			tray.append(stack)
		else:
			push_warning("The save holds the unknown item %s" % stack.item_id)
	changed.emit()


## Draws power only while something that needs it is being made.
func _is_fed(power: HideoutPower) -> bool:
	var watts: float = watts_for(jobs[0].recipe)
	if watts <= 0.0:
		if power != null:
			power.disconnect_load(load_id())
		return true
	return power != null and power.connect_load(load_id(), watts) and power.feeds(load_id())


func _put_on_tray(stack: ItemStack) -> void:
	for lying: ItemStack in tray:
		if lying.can_merge(stack):
			lying.count += stack.count
			return
	tray.append(stack)
