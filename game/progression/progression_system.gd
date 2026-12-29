class_name ProgressionSystem
extends Node
## What the player has learned: experience, levels and perks. One per world, saved as the
## section `progression`.
##
## Anyone gives experience with Events.progress.experience_gained. SkillSources does it for
## fights, searches and crafts.

## Experience, a level or a perk is different now.
signal changed
signal perks_changed

const GROUP: StringName = &"progression_system"
const SECTION: StringName = &"progression"
const PERKS: StringName = &"perks"
const AGILITY: StringName = &"agility"
const FORCE: StringName = &"force"
const WITS: StringName = &"wits"
const TREES: Array[StringName] = [AGILITY, FORCE, WITS]

var sources: SkillSources = SkillSources.new()

## The day on which the player last cheated death, or 0.
var cheated_on_day: int = 0

var _experience: Dictionary[StringName, float] = {}
var _perks: Array[PerkDef] = []


static func current(tree: SceneTree) -> ProgressionSystem:
	return tree.get_first_node_in_group(GROUP) as ProgressionSystem


static func tuning() -> TuningTable:
	return Content.tuning(&"progression")


## What each level costs, starting with the first.
static func level_costs() -> Array[float]:
	return tuning().numbers("experience.level_costs")


static func level_at(experience: float) -> int:
	var level: int = 0
	var left: float = experience
	for cost: float in level_costs():
		left -= cost
		if left < 0.0:
			break
		level += 1
	return level


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	add_child(sources)
	# Creates the service, so that the mode is saved with the run.
	RunMode.current()
	Events.progress.experience_gained.connect(_on_experience_gained)
	Services.save.register_section(SECTION, save_state, load_state)


func _exit_tree() -> void:
	RunRules.current().set_factors(PERKS, {})


# --- Levels


func experience_in(tree: StringName) -> float:
	return _experience.get(tree, 0.0)


func level_of(tree: StringName) -> int:
	return level_at(experience_in(tree))


## Experience since the last level, and what the next one costs. The cost is 0 after the last.
func progress_in(tree: StringName) -> Vector2:
	var left: float = experience_in(tree)
	for cost: float in level_costs():
		if left < cost:
			return Vector2(left, cost)
		left -= cost
	return Vector2.ZERO


## Adds experience as it is, without the bonus of the night.
func add_experience(tree: StringName, amount: float) -> void:
	if not tree in TREES or amount <= 0.0:
		return
	var before: int = level_of(tree)
	_experience[tree] = experience_in(tree) + amount
	for level: int in range(before + 1, level_of(tree) + 1):
		Events.progress.skill_level_reached.emit(tree, level)
	if level_of(tree) > before:
		_tell(tree, before)
	changed.emit()


# --- Perks


func perks() -> Array[PerkDef]:
	return _perks.duplicate()


func has_perk(id: StringName) -> bool:
	return _perks.any(func(perk: PerkDef) -> bool: return perk.id == id)


## Why a perk cannot be taken now, as a text key, or empty.
func problem_with(perk: PerkDef) -> StringName:
	if has_perk(perk.id):
		return &"progression.refused.taken"
	for other: PerkDef in _perks:
		if other.tree == perk.tree and other.level == perk.level:
			return &"progression.refused.passed"
	return &"progression.refused.locked" if level_of(perk.tree) < perk.level else &""


func take_perk(id: StringName) -> bool:
	var perk: PerkDef = PerkDef.by_id(id)
	if perk == null or problem_with(perk) != &"":
		return false
	_perks.append(perk)
	_apply_perks()
	return true


## The strength of an effect from all perks together. See PerkDef.FACTORS.
func effect(id: StringName) -> float:
	return PerkDef.total(_perks, id)


# --- Saving


func save_state() -> Dictionary:
	var experience: Dictionary = {}
	for tree: StringName in _experience:
		experience[String(tree)] = _experience[tree]
	return {
		"experience": experience,
		"perks": _perks.map(func(perk: PerkDef) -> String: return String(perk.id)),
		"searched": sources.save_state(),
		"made": sources.made.map(func(id: StringName) -> String: return String(id)),
		"cheated_on_day": cheated_on_day,
	}


## Perks that no longer exist are dropped, and their choice is open again.
func load_state(state: Dictionary) -> void:
	_experience.clear()
	var experience: Dictionary = state["experience"]
	for tree: String in experience:
		_experience[StringName(tree)] = experience[tree] as float
	sources.load_state(state["searched"] as Array)
	sources.made.clear()
	for id: String in state.get("made", []):
		sources.made.append(StringName(id))
	cheated_on_day = int(state.get("cheated_on_day", 0.0) as float)
	_perks.clear()
	for id: String in state["perks"]:
		if Content.registry(PerkDef.KIND).has(StringName(id)):
			_perks.append(PerkDef.by_id(StringName(id)))
		else:
			push_warning("The save holds the unknown perk %s" % id)
	_apply_perks()


func _apply_perks() -> void:
	var factors: Dictionary = {}
	for perk: PerkDef in _perks:
		for path: String in perk.tuning:
			factors[path] = (factors.get(path, 1.0) as float) * (perk.tuning[path] as float)
	RunRules.current().set_factors(PERKS, factors)
	perks_changed.emit()
	changed.emit()


func _on_experience_gained(tree: StringName, amount: float) -> void:
	var factor: float = tuning().number("experience.night_factor") if GameClock.is_night() else 1.0
	add_experience(tree, amount * factor)


## One message, also when several levels are passed at once.
func _tell(tree: StringName, level_before: int) -> void:
	var level: int = level_of(tree)
	var key: StringName = &"progression.level_up"
	for passed: int in range(level_before + 1, level + 1):
		if not PerkDef.at(tree, passed).is_empty():
			key = &"progression.level_up.choice"
	var tree_name: String = Localization.text(StringName("progression.tree." + tree))
	Events.ui.toast_requested.emit(key, {"tree": tree_name, "level": level})
