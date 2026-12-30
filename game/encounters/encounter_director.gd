class_name EncounterDirector
extends Node
## Lets the player run into things on the road by day. Now and then it chooses an encounter that
## fits the region and the day, sets it up ahead of the player outside the picture, and clears
## it away once the player has left. A play system. See docs/features/encounters.md.

const GROUP: StringName = &"encounter_director"
const SECTION: StringName = &"encounters"
const STREAM: StringName = &"encounters"

var picker: EncounterPicker = EncounterPicker.new()
## The encounter that stands in the world, or null.
var stage: EncounterStage = null
## The ground of the region. Sandboxes set it, a run brings its own.
var fill: RegionFill = null

var _until_check: float = 0.0
var _last_at: Vector2 = Vector2.INF
var _heading: Vector2 = Vector2.ZERO
var _tuning: TuningTable = Content.tuning(&"encounters")


static func current(tree: SceneTree) -> EncounterDirector:
	return tree.get_first_node_in_group(GROUP) as EncounterDirector


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	Services.save.register_section(SECTION, picker.save_state, _load_state)


func _physics_process(delta: float) -> void:
	_until_check -= delta
	if _until_check > 0.0:
		return
	_until_check = _tuning.number("check_seconds")
	var walker: Node2D = QuestObjective.player()
	if walker == null or not walker.is_inside_tree() or ground() == null:
		return
	_note_heading(walker.global_position)
	if stage != null:
		_watch(walker)
	elif GameClock.total_minutes() >= picker.next_at and _is_on_the_road(walker):
		_begin_something(walker)


func ground() -> RegionFill:
	if fill == null and RegionPlay.current(get_tree()) != null:
		fill = RegionPlay.current(get_tree()).fill
	return fill


## The region word, such as &"millrace".
func region() -> StringName:
	return StringName(String(ground().plan.def.id).get_slice(".", 1))


## Sets one up now, whatever the hour. Returns false when there is no room for it nearby.
func begin(def: EncounterDef) -> bool:
	var walker: Node2D = QuestObjective.player()
	var random: RandomNumberGenerator = Rng.stream(STREAM)
	var place: Dictionary = EncounterGround.new(ground()).find(
		def, walker.global_position, _heading, random
	)
	if place.is_empty():
		return false
	clear()
	stage = EncounterStage.new(self, def)
	stage.at = place["at"]
	stage.turn = place["turn"]
	stage.roll = random.randf()
	stage.ends_at = GameClock.total_minutes() + def.minutes
	picker.note(def, GameClock.total_minutes(), random)
	if def.is_far():
		stage.show_smoke(walker.global_position)
		_say(def.smoke["seen_key"] as String)
	else:
		stage.raise()
	return true


func clear() -> void:
	if stage != null:
		stage.clear_away()
		stage = null


## Where somebody can join from without appearing before the player's eyes.
func way_in(near: Vector2) -> Vector2:
	var hidden: Vector2 = NightEntry.new(WorldRoot.current(get_tree())).find(
		QuestObjective.player().global_position, Rng.stream(STREAM)
	)
	return hidden if hidden != NightEntry.NOWHERE else near


func _begin_something(walker: Node2D) -> void:
	var random: RandomNumberGenerator = Rng.stream(STREAM)
	var now: float = GameClock.total_minutes()
	var def: EncounterDef = picker.choose(
		region(),
		now,
		random,
		func(each: EncounterDef) -> bool: return StoryRules.all_met(each.when)
	)
	if def == null or not begin(def):
		# Nothing fits here. A few steps on it may.
		picker.next_at = now + _tuning.number("again_after_minutes")
	elif Units.to_metres(stage.at.distance_to(walker.global_position)) < 1.0:
		push_error("%s stands on the player" % def.id)


## On the street, awake to it, and with nothing else going on.
func _is_on_the_road(walker: Node2D) -> bool:
	if GameFlow.state != GameFlow.State.PLAYING or GameClock.is_night():
		return false
	if LevelBody.level_of(walker) != Layers.Level.STREET:
		return false
	var cell: Vector2i = ground().plan.world_to_cell(walker.global_position)
	return EncounterGround.new(ground()).is_open(cell)


func _watch(walker: Node2D) -> void:
	var distance: float = Units.to_metres(stage.at.distance_to(walker.global_position))
	if not stage.is_standing and distance <= _tuning.number("place.farthest_m"):
		stage.raise()
	if not stage.is_met and stage.is_standing and distance <= _tuning.number("meet_m"):
		stage.is_met = true
		picker.met[stage.def.id] = true
		if stage.def.hint_key != &"" and not stage.is_settled:
			_say(stage.def.hint_key, stage.def.speaker_key)
	if stage.is_met and stage.is_silent() and stage.is_clear():
		stage.settle()
	if GameClock.total_minutes() >= stage.ends_at:
		stage.settle()
	var limit: String = "leave_far_m" if stage.def.is_far() else "leave_m"
	if stage.is_settled:
		limit = "clear_m"
	if distance > _tuning.number(limit):
		clear()


func _say(line: StringName, speaker: StringName = &"") -> void:
	Events.ui.subtitle_requested.emit(speaker, line, NpcRadio.reading_seconds(line))


func _note_heading(at: Vector2) -> void:
	if _last_at.is_finite() and at.distance_to(_last_at) > Units.m(0.3):
		_heading = _last_at.direction_to(at)
	_last_at = at


func _load_state(state: Dictionary) -> void:
	clear()
	picker.load_state(state)
