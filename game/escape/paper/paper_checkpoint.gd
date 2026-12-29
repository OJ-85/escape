class_name PaperCheckpoint
extends Node
## The last step of the Paper route: brings the people of the morning shift to Checkpoint 9
## while its quest runs, moves the line and the lieutenant, and says where a contractor may
## be. A world system. The conversations and stages are data, see docs/features/paper.md.

const GROUP: StringName = &"paper_checkpoint"
const QUEST: StringName = &"quest.paper.finale"
const LOCATION: StringName = &"location.buffer.checkpoint_9"
const CREW: StringName = &"paper.crew"
const CAUGHT: StringName = &"paper.caught"
const CALLED: StringName = &"paper.called"
const GAVE_SAMPLE: StringName = &"paper.gave_sample"
const NELL_HELD: StringName = &"paper.nell_held"
## Reyes has given the lieutenant something else to do.
const SUITE: StringName = &"music.way_out"
## Reyes called the lieutenant away, or Strand did, after a letter from Sayre.
const NO_LIEUTENANT: Array[StringName] = [
	&"main.reyes_looks_away", &"strand.sayre_turned", PaperDisguise.TRANSFERRED
]

const MOTT: StringName = &"npc.paper.mott"
const ILVES: StringName = &"npc.paper.ilves"
const DROST: StringName = &"npc.paper.drost"
const NELL: StringName = &"npc.paper.nell"
const HANDS: Array[StringName] = [&"npc.paper.hand_1", &"npc.paper.hand_2"]

var line: PaperLine = null
## Everybody of the shift who is there, by ID.
var cast: Dictionary[StringName, Npc] = {}

var _location: MapLocation = null
var _patient: StringName = &""
var _test_left: float = 0.0
var _has_music: bool = false
var _drost_stop: int = 0
var _drost_rest: float = 0.0
var _has_called_out: bool = false
var _until_check: float = 0.0
var _tuning: TuningTable = Content.tuning(&"paper")


static func current(tree: SceneTree) -> PaperCheckpoint:
	return tree.get_first_node_in_group(GROUP) as PaperCheckpoint


func _enter_tree() -> void:
	add_to_group(GROUP)
	Events.player.died.connect(_on_player_died)


func _exit_tree() -> void:
	Events.player.died.disconnect(_on_player_died)


func _ready() -> void:
	var disguise: PaperDisguise = PaperDisguise.current(get_tree())
	disguise.permits.append(_is_permitted)
	disguise.judges.append(_judge)
	disguise.blown.connect(_on_blown)


func _physics_process(delta: float) -> void:
	_until_check -= delta
	if _until_check <= 0.0:
		_until_check = _tuning.number("shift.check_seconds")
		_check()
	if not is_open():
		return
	_advance_line(delta)
	_advance_drost(delta)
	_call_out()


## Whether the shift is on and the step runs.
func is_open() -> bool:
	return not cast.is_empty() and stage() != &""


func stage() -> StringName:
	var quests: QuestLog = QuestLog.current(get_tree())
	return quests.stage_of(QUEST) if quests != null else &""


## The place of the player in the line, in the world.
func own_place() -> Vector2:
	return _cell_of_place(line.place())


# --- The shift


func _check() -> void:
	if stage() == &"":
		_stop_music()
		_send_home()
		return
	if cast.is_empty() and _find_location() and _is_near():
		_open()
	if not cast.is_empty():
		_clear_sleepers()
		_play_music()


## Quiet as long as nobody wonders, so that the player hears suspicion before reading it.
func _play_music() -> void:
	var audio: AudioWorld = AudioWorld.current(get_tree())
	if audio == null:
		return
	var quiet: float = _tuning.number("shift.music")
	var suspicion: float = PaperDisguise.current(get_tree()).suspicion
	audio.hold_music(SUITE, {&"tension": lerpf(quiet, 1.0, suspicion)})
	_has_music = true


func _stop_music() -> void:
	var audio: AudioWorld = AudioWorld.current(get_tree())
	if _has_music and audio != null:
		audio.let_go_music()
	_has_music = false


func _find_location() -> bool:
	if is_instance_valid(_location):
		return true
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		if (node as MapLocation).location_id == LOCATION:
			_location = node as MapLocation
			return true
	return false


func _is_near() -> bool:
	var player: Node2D = StoryRule.player()
	if player == null:
		return false
	var reach: float = Units.m(_tuning.number("shift.near_m"))
	return _location.bounds().grow(reach).has_point(player.global_position)


func _open() -> void:
	PaperDisguise.current(get_tree()).reset()
	for unit: HumanUnit in _troops():
		# A new shift, which knows nothing of what the last one saw.
		unit.is_provoked = false
	_has_called_out = false
	_patient = &""
	_drost_stop = 0
	_bring(MOTT, _cell("cells.mott"))
	_bring(ILVES, _cell("cells.ilves"))
	if not NO_LIEUTENANT.any(_has):
		_bring(DROST, _drost_route()[0])
	var people: Array[StringName] = []
	if not _has(CALLED):
		people = [HANDS[0], HANDS[1], NELL]
	line = PaperLine.new(people)
	line.is_player_called = _has(CALLED)
	line.called.connect(_on_called)
	for index: int in people.size():
		_bring(people[index], _cell_of_place(index))
	_place_companions()


func _bring(id: StringName, at: Vector2) -> void:
	var person: Npc = Npc.create(id)
	WorldRoot.current(get_tree()).spawn(person, at, Layers.Level.STREET)
	person.global_rotation = PI
	cast[id] = person


## After a failure they stay until the player is gone, and nobody vanishes in plain sight.
func _send_home() -> void:
	if cast.is_empty():
		return
	var player: Node2D = StoryRule.player()
	var reach: float = Units.m(_tuning.number("shift.leave_m"))
	for id: StringName in cast.keys():
		var person: Npc = cast[id]
		if (
			not is_instance_valid(person)
			or player == null
			or person.global_position.distance_to(player.global_position) > reach
		):
			_dismiss(id)


func _dismiss(id: StringName) -> void:
	if is_instance_valid(cast[id]):
		cast[id].queue_free()
	cast.erase(id)


## Nobody would leave sleeping infected beside a line of people.
func _clear_sleepers() -> void:
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected.state == Infected.State.DORMANT:
			if _location.bounds().has_point(infected.global_position):
				infected.queue_free()


func _troops() -> Array[HumanUnit]:
	return HumanSystem.current(get_tree()).units().filter(
		func(unit: HumanUnit) -> bool:
			return (
				is_instance_valid(unit)
				and unit.team() == PaperDisguise.TEAM
				and _location.bounds().has_point(unit.global_position)
			)
	)


## A crew that is on the sheet went ahead with the early shift. Others wait at home.
func _place_companions() -> void:
	var companions: CompanionSystem = CompanionSystem.current(get_tree())
	if companions == null:
		return
	if _has(CREW):
		companions.muster(StorySpot.find(get_tree(), &"buffer.checkpoint.gate"))
		return
	for state: CompanionState in companions.followers():
		if not companions.give_order(state.def.npc, CompanionState.HOME):
			companions.give_order(state.def.npc, CompanionState.WAIT)


# --- The line


func _advance_line(delta: float) -> void:
	var player: Node2D = StoryRule.player()
	if stage() == &"line" and player != null:
		line.advance(delta, _is_in_place(player))
	for index: int in line.ahead.size():
		if cast.has(line.ahead[index]):
			cast[line.ahead[index]].go_to(_cell_of_place(index))
	_advance_patient(delta)
	for id: StringName in cast.keys():
		if cast[id].global_position.distance_to(_cell("cells.exit")) < Units.m(1.0):
			_dismiss(id)


func _advance_patient(delta: float) -> void:
	if _patient == &"":
		return
	var person: Npc = cast[_patient]
	var chair: Vector2 = _cell("cells.patient")
	if person.global_position.distance_to(chair) > Units.m(0.8):
		person.go_to(chair)
		return
	person.face(cast[ILVES].global_position)
	_test_left -= delta
	if _test_left > 0.0:
		return
	if _patient == NELL and not _has(GAVE_SAMPLE):
		QuestLog.current(get_tree()).set_flag(NELL_HELD)
		person.go_to(_cell("cells.held"))
		_say(ILVES, &"paper.ilves.nell_held")
	else:
		person.go_to(_cell("cells.exit"))
		_say(ILVES, &"paper.ilves.clean")
	_patient = &""
	line.is_busy = false


func _on_called(who: StringName) -> void:
	_say(ILVES, &"paper.ilves.next")
	if who == &"":
		QuestLog.current(get_tree()).set_flag(CALLED)
		return
	_patient = who
	_test_left = _tuning.number("line.test_seconds")


func _is_in_place(player: Node2D) -> bool:
	var gap: float = player.global_position.distance_to(own_place())
	return gap <= Units.m(_tuning.number("line.place_m"))


# --- The lieutenant


func _advance_drost(delta: float) -> void:
	if not cast.has(DROST):
		return
	var drost: Npc = cast[DROST]
	var goal: Vector2 = _drost_route()[_drost_stop]
	if drost.global_position.distance_to(goal) > Units.m(0.8):
		drost.go_to(goal)
		_drost_rest = _tuning.number("drost.rest_seconds")
		return
	_drost_rest -= delta
	if _drost_rest <= 0.0:
		_drost_stop = (_drost_stop + 1) % 2


func _drost_route() -> Array[Vector2]:
	return [_cell("cells.drost_east"), _cell("cells.drost_west")]


## Drost knows the face that belongs to the name. The player hides theirs by turning away.
func sees_face(player: Node2D) -> bool:
	if not cast.has(DROST):
		return false
	var drost: Npc = cast[DROST]
	var there: Vector2 = player.global_position - drost.global_position
	if there.length() > Units.m(_tuning.number("drost.sight_m")):
		return false
	var off_view: float = absf(angle_difference(drost.global_rotation, there.angle()))
	var off_face: float = absf(angle_difference(player.global_rotation, (-there).angle()))
	if rad_to_deg(off_view) > _tuning.number("drost.view_degrees") / 2.0:
		return false
	if rad_to_deg(off_face) > _tuning.number("drost.face_degrees") / 2.0:
		return false
	return SightQuery.is_clear(
		drost, drost.global_position, player.global_position, Layers.Level.STREET
	)


## The last fright, a few steps from the gate. Only running makes it more than that.
func _call_out() -> void:
	if _has_called_out or stage() != &"out" or not cast.has(MOTT):
		return
	var line_x: float = _cell("cells.call_out").x
	if StoryRule.player().global_position.x < line_x:
		return
	_has_called_out = true
	_say(MOTT, &"paper.mott.you")
	await get_tree().create_timer(_tuning.number("shift.call_out_seconds"), false, true).timeout
	if is_inside_tree() and is_open() and cast.has(MOTT):
		_say(MOTT, &"paper.mott.luck")


# --- What the disguise asks


func _is_permitted(at: Vector2) -> bool:
	if not is_open():
		return false
	var cell: Vector2 = (at - _location.global_position) / Units.PER_METRE
	for zone: Array in _tuning.table("zones").get(String(stage()), []) as Array:
		var area: Rect2 = Rect2(
			zone[0] as float, zone[1] as float, zone[2] as float, zone[3] as float
		)
		if area.has_point(cell):
			return true
	return false


func _judge(conduct: PaperConduct, player: Node2D) -> void:
	if not is_open():
		return
	if sees_face(player):
		conduct.shows_face = true
		conduct.attention = 1.0
	if stage() == &"line" and line.is_out_of_place(_is_in_place(player)):
		conduct.is_out_of_line = true
		conduct.attention = maxf(conduct.attention, _tuning.number("line.attention"))


func _on_blown() -> void:
	if stage() != &"" and not cast.is_empty():
		QuestLog.current(get_tree()).set_flag(CAUGHT)


func _on_player_died(_info: DamageInfo) -> void:
	if stage() != &"":
		QuestLog.current(get_tree()).set_flag(CAUGHT)


# --- Helpers


func _has(flag: StringName) -> bool:
	return QuestLog.current(get_tree()).has_flag(flag)


func _say(who: StringName, text_key: StringName) -> void:
	var def: NpcDef = Content.registry(&"npcs").get_def(who) as NpcDef
	Events.ui.subtitle_requested.emit(def.name_key, text_key, NpcRadio.reading_seconds(text_key))


func _cell(key: String) -> Vector2:
	var pair: PackedFloat64Array = _tuning.numbers(key)
	return _location.cell_to_world(Vector2i(int(pair[0]), int(pair[1])))


func _cell_of_place(index: int) -> Vector2:
	var step: float = Units.m(_tuning.number("line.spacing_m"))
	return _cell("cells.front") + Vector2(step * index, 0)
