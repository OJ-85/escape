class_name AchievementService
extends Node
## Watches every run for achievements and tells the store. They are kept on this computer as
## well, so nothing is lost without a store. `AchievementService.current()`.

signal earned(id: StringName)

const SERVICE: StringName = &"achievements"
## Runs that play by themselves earn nothing.
const AUTOMATIC: Array[String] = ["--smoke-test", "--benchmark"]
const LOOK_SECONDS: float = 2.0
const RUNNING: Array[GameFlow.State] = [
	GameFlow.State.PLAYING, GameFlow.State.PAUSED, GameFlow.State.ENDING
]
const SAVE_SECONDS: float = 20.0

var record: AchievementRecord = null

var _until_look: float = 0.0
var _until_save: float = SAVE_SECONDS
var _is_automatic: bool = false
## Since dusk: whether the home was attacked, and whether the player died.
var _was_besieged: bool = false
var _has_died: bool = false
## Whom the player has hurt, by instance ID. Those who bleed to death die without an attacker.
var _hurt: Dictionary[int, bool] = {}


static func current() -> AchievementService:
	return Services.other(SERVICE) as AchievementService


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if AUTOMATIC.any(func(start: String) -> bool: return argument.begins_with(start)):
			_is_automatic = true
	record = AchievementRecord.of_user(Services.platform.user_id())
	_listen()
	tell_store.call_deferred()
	_catch_up_endings.call_deferred()


func _process(delta: float) -> void:
	_until_save -= delta
	if _until_save <= 0.0:
		_until_save = SAVE_SECONDS
		record.save()
	_until_look -= delta
	if _until_look <= 0.0 and GameFlow.state == GameFlow.State.PLAYING:
		_until_look = LOOK_SECONDS
		look()


func _exit_tree() -> void:
	record.save()


## Everything earned goes to the store again, in case it was offline or not there at the time.
func tell_store() -> void:
	for id: StringName in record.earned():
		if Content.registry(AchievementDef.KIND).has(id):
			Services.platform.unlock_achievement(id)


## Only a run that is kept in a slot counts, so sandboxes and samples do not.
func is_counting() -> bool:
	var flow: FlowService = Services.other(&"flow") as FlowService
	return not _is_automatic and GameFlow.state in RUNNING and flow.current_slot != &""


## Something happened, such as `kill` with the ID of the enemy.
func note(event: StringName, what: StringName) -> void:
	if is_counting():
		_count(event, what, false)


## Checks the achievements that only depend on how the run stands.
func look() -> void:
	if not is_counting():
		return
	for def: AchievementDef in AchievementDef.all():
		if def.on == &"" and not record.is_earned(def.id) and StoryRules.all_met(def.when):
			_earn(def)


## What an older run had reached before there were achievements.
func catch_up() -> void:
	if not is_counting():
		return
	var quests: QuestLog = QuestLog.current(get_tree())
	if quests != null:
		for id: StringName in quests.ended():
			if quests.progress_of(id).state == QuestLog.COMPLETED:
				_count_quest(id, true)
	var dens: DenSystem = DenSystem.current(get_tree())
	if dens != null:
		for def: ContentDef in Content.registry(&"dens").all():
			if dens.state_of(def.id).is_cleared:
				_count(&"den", def.id, true)
	_count(&"region", RegionService.current().region_id, true)


# --- Counting


func _count(event: StringName, what: StringName, again: bool) -> void:
	if what == &"":
		return
	for def: AchievementDef in AchievementDef.all():
		if record.is_earned(def.id) or not def.wants(event, what):
			continue
		if (again and not def.can_catch_up()) or not StoryRules.all_met(def.when):
			continue
		if record.add(def.id, what, def.distinct) >= def.count:
			_earn(def)


## Quests that the journal does not show are only the works behind the story.
## An older save may name one that is gone.
func _count_quest(id: StringName, again: bool) -> void:
	if not Content.quests.has(id):
		return
	var def: QuestDef = Content.quests.get_def(id) as QuestDef
	if not def.hidden:
		_count(&"quest", id, again)


func _earn(def: AchievementDef) -> void:
	record.earn(def.id)
	record.save()
	Services.platform.unlock_achievement(def.id)
	earned.emit(def.id)


## Endings were written down before there were achievements.
func _catch_up_endings() -> void:
	for ending: EndingDef in EndingDef.ways_out():
		if EndingRecord.current().times(ending.short_id()) > 0:
			_count(&"ending", ending.short_id(), true)


# --- Listening


func _listen() -> void:
	Events.app.flow_changed.connect(_on_flow_changed)
	Events.world.phase_changed.connect(_on_phase_changed)
	Events.combat.entity_damaged.connect(_on_entity_damaged)
	Events.combat.entity_died.connect(_on_entity_died)
	Events.player.died.connect(func(_info: DamageInfo) -> void: _has_died = true)
	Events.items.crafted.connect(
		func(_who: Node, stack: ItemStack) -> void: note(&"craft", stack.item_id)
	)
	Events.hideout.claimed.connect(func(id: StringName) -> void: note(&"home", id))
	Events.hideout.siege_started.connect(func(_id: StringName) -> void: _was_besieged = true)
	Events.progress.quest_changed.connect(_on_quest_changed)
	Events.progress.skill_level_reached.connect(
		func(tree: StringName, level: int) -> void:
			note(&"skill", StringName("%s.%d" % [tree, level]))
	)
	Events.progress.viral_state_changed.connect(
		func(_from: StringName, to: StringName) -> void: note(&"viral", to)
	)
	Events.progress.ending_reached.connect(
		func(id: StringName) -> void: note(&"ending", EndingDef.short(id))
	)
	DenEvents.bus().den_cleared.connect(func(id: StringName) -> void: note(&"den", id))
	CompanionEvents.bus().reached_home.connect(
		func(npc: StringName) -> void: note(&"companion", npc)
	)


func _on_flow_changed(from: StringName, to: StringName) -> void:
	record.save()
	if to != GameFlow.STATE_NAMES[GameFlow.State.PLAYING]:
		return
	if from == GameFlow.STATE_NAMES[GameFlow.State.LOADING]:
		_was_besieged = false
		_has_died = false
		_hurt.clear()
		catch_up()


## Dusk begins a new night. Whoever died in it did not live through it.
func _on_phase_changed(from: StringName, to: StringName) -> void:
	if to == GameClock.DUSK:
		_was_besieged = false
		_has_died = false
	elif to == GameClock.DAWN and from == GameClock.NIGHT and not _has_died:
		note(&"night", RunMode.current().id)
		if _was_besieged:
			note(&"siege", RunMode.current().id)


func _on_quest_changed(id: StringName, state: StringName) -> void:
	if state == QuestLog.COMPLETED and is_counting():
		_count_quest(id, false)


func _on_entity_damaged(entity: Node, info: DamageInfo) -> void:
	if _is_by_player(info):
		_hurt[entity.get_instance_id()] = true


## `fallen` counts whoever is dead, whatever killed them, and `kill` only the player's work.
func _on_entity_died(entity: Node, info: DamageInfo) -> void:
	var kind: Variant = entity.get(&"def_id")
	var was_hurt: bool = _hurt.erase(entity.get_instance_id())
	if not kind is StringName or not Content.enemies.has(kind as StringName):
		return
	note(&"fallen", kind as StringName)
	if _is_by_player(info) or (was_hurt and not is_instance_valid(info.source)):
		note(&"kill", kind as StringName)
		if info.meta.has(&"takedown"):
			note(&"takedown", kind as StringName)


## Traps and fire carry the player's team, even when they have no source.
func _is_by_player(info: DamageInfo) -> bool:
	if info.team == Groups.PLAYER:
		return true
	return is_instance_valid(info.source) and info.source.is_in_group(Groups.PLAYER)
