class_name NpcActivity
extends Node
## A visual pass after movement and before takedowns. Only these two actors keep
## gesturing in a paused conversation. Orders, facing and world time never change.

var resident := PerformancePose.new()
var visitor := PerformancePose.new()
var _person: Npc
var _station: StorySpot
var _crossing: StringName
var _progress: float
var _speech := 0.
var _heated := false
var _gesture: StringName
var _handover := -1.
var _wait := 0.
var _greeted := false
var _equipment := NpcWorkProps.new()
var _companion: CompanionState
var _motion: ArtRigDef
var _reply_time := 0.
var _line: Dictionary


func _init(person: Npc, rig: ArtRig) -> void:
	_person = person
	resident.figure = rig
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 5


func _ready() -> void:
	_motion = Content.registry(&"rigs").get_def(&"rig.human") as ArtRigDef
	var data := _person.def
	resident.phase = float(String(data.id).hash() % 127) / 127.
	if data.station != &"":
		_station = StorySpot.find(get_tree(), data.station)
	var friends := CompanionSystem.current(get_tree())
	if friends != null:
		_companion = friends.state_of(data.id)
	resident.figure.add_child(_equipment)


func _exit_tree() -> void:
	visitor.clear()


func cross(kind: StringName, progress: float) -> bool:
	_crossing = &"zip" if kind == TraversalMove.ZIPLINE else kind
	_progress = progress
	return _crossing in [&"climb", &"vault", &"zip"]


func receive() -> void:
	# Interaction may open a paused conversation mid-step. Let the last step settle.
	_wait = .42
	_handover = 0.


func knock() -> void:
	_gesture = &"knock"
	_speech = _motion.clips[_gesture].seconds


func greet(focused: bool) -> void:
	if not focused or _greeted or _speech > 0 or _person.is_walking():
		return
	if _person.def.occupation not in [&"guard", &"write", &"work_bench", &"carry"]:
		return
	_greeted = true
	_gesture = &"wave" if _person.def.occupation == &"guard" else &"beckon"
	_speech = _motion.clips[_gesture].seconds


func speak(seconds: float, heated: bool) -> void:
	_gesture = &""
	_speech = seconds
	_heated = heated


func _process(delta: float) -> void:
	var stage := DialogueStage.current(get_tree()) if get_tree().paused else null
	var screen := stage.screen if stage != null else null
	if screen != null and screen.runner.def.npc == _person.npc_id:
		_converse(screen, delta)
		return
	if not get_tree().paused and _handover >= 0:
		if _exchange(delta):
			return
		_handover = -1.
	if visitor.key != &"":
		visitor.clear()
		_line = {}
		resident.clear()
	if get_tree().paused:
		return
	_speech = maxf(_speech - delta, 0)
	if _crossing in [&"climb", &"vault", &"zip"] and not HealthComponent.of(_person).is_dead():
		_equipment.show_task(&"")
		resident.clear()
		var samples := PackedVector3Array()
		samples.resize(_motion.targets.size())
		_motion.clips[_crossing].add_to(samples, _progress, 1.)
		resident.figure.draw_pose(samples)
		return
	var job := occupation(GameClock.hour())
	if job == &"":
		resident.clear()
		_equipment.show_task(&"")
		return
	var angle := _person.global_rotation
	if _speech <= 0 and _station != null and _station.level == LevelBody.level_of(_person):
		var offset := _station.position - _person.global_position
		if offset.length_squared() > 1.:
			angle = offset.angle()
	var distance := _person.velocity.length() * delta
	resident.draw(_motion, job, angle, delta, distance)
	_equipment.show_task(job)


func occupation(hour: float) -> StringName:
	if HealthComponent.of(_person).is_dead() or resident.figure.is_acting():
		return &""
	if _companion != null and _companion.is_down():
		return &""
	if _speech > 0:
		return _speaking()
	var task := _person.def.occupation
	if _person.is_walking() or not _person.velocity.is_zero_approx():
		return task if task in [&"carry", &"push"] else &""
	if _companion != null and _companion.is_with_us():
		return _at_home(hour)
	if String(_person.npc_id).begins_with("npc.night_visits."):
		return &"guard"
	return _daily(task, hour)


func _speaking() -> StringName:
	if _gesture != &"":
		return _gesture
	if _heated and _speech <= _motion.clips[&"shake_head"].seconds:
		return &"shake_head"
	return &"talk_heated" if _heated else &"talk"


func _at_home(hour: float) -> StringName:
	if not _companion.is_home():
		return &""
	match _companion.role:
		&"watch":
			return &"guard"
		&"repair":
			return &"hammer"
		&"nurse":
			return &"tend"
	if hour >= 18 and hour < 23:
		return &"warm_hands" if _person.def.occupation == &"hammer" else &"sit"
	return _daily(_person.def.occupation, hour)


static func _daily(task: StringName, hour: float) -> StringName:
	if task in [&"wounded", &"guard", &"grieve", &"cower"]:
		return task
	if hour < 6 or hour >= 23:
		return &"sleep"
	if task == &"carry":
		return &"work_bench"
	if task == &"push":
		return &"lean"
	return task


func _exchange(delta: float) -> bool:
	var hero := get_tree().get_first_node_in_group(Groups.PLAYER) as CharacterBody2D
	if hero == null:
		return false
	var body := hero.get_node_or_null("Visual") as ArtRig
	var gap := hero.global_position.distance_to(_person.global_position)
	if body == null or gap > Units.m(2.) or resident.figure.is_acting():
		return false
	if hero.velocity.length() > 1 or _person.velocity.length() > 1 or body.is_acting():
		_wait -= delta
		if _handover == 0. and _wait > 0:
			visitor.clear()
			resident.clear()
			return true
		return false
	if HealthComponent.of(_person).is_dead() or HealthComponent.of(hero).is_dead():
		return false
	_handover += delta / _motion.clips[&"hand_over"].seconds
	if _handover >= 1.:
		return false
	visitor.figure = body
	_equipment.show_task(&"")
	var facing := hero.global_position.angle_to_point(_person.global_position)
	resident.draw(_motion, &"hand_over", facing + PI, delta)
	visitor.draw(_motion, &"hand_over", facing, delta)
	var take := resident.figure.socket(&"hand_l")
	var offer := body.socket(&"hand_r")
	var weight := smoothstep(.2, .52, _handover) * (1. - smoothstep(.71, 1., _handover))
	var slide := (take.global_position - offer.global_position) * weight * .5
	resident.drawing.global_position -= slide
	visitor.drawing.global_position += slide
	return true


func _converse(screen: DialogueScreen, delta: float) -> void:
	var hero := get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	if hero == null or hero.global_position.distance_to(_person.global_position) > Units.m(4):
		return
	var rig := hero.get_node_or_null("Visual") as ArtRig
	if rig == null or HealthComponent.of(_person).is_dead():
		return
	visitor.figure = rig
	_equipment.show_task(&"")
	_speech = 0
	var runner := screen.runner
	if not is_same(_line, runner.line):
		_line = runner.line
		_reply_time = 0
	_reply_time += delta
	var replying := screen.is_revealed() and not runner.choices.is_empty()
	var speaking := runner.speaker() == _person.npc_id and not replying
	var facing := hero.global_position.angle_to_point(_person.global_position)
	var seated := _person.def.occupation in [&"sit", &"sit_floor"]
	var job := &"sit_talk" if seated else &"talk"
	resident.draw(_motion, job if speaking else &"listen", facing + PI, delta)
	var gesture := &"talk" if replying else (&"nod" if _reply_time < .8 else &"listen")
	visitor.draw(_motion, gesture, facing, delta)


class PerformancePose:
	var figure: ArtRig
	var drawing: Node2D
	var key: StringName
	var phase := 0.
	var _weight := 0.
	var _previous := PackedVector3Array()
	var _shown := PackedVector3Array()

	func clear() -> void:
		if key == &"":
			return
		key = &""
		_shown.clear()
		if is_instance_valid(figure) and figure.is_inside_tree():
			figure.rotation = 0.
			figure.advance(0.)

	func draw(
		source: ArtRigDef, job: StringName, angle: float, delta: float, distance: float = 0.
	) -> void:
		var action := source.clips[job]
		if job != key:
			_weight = 0.
			_previous = _shown.duplicate()
			_previous.resize(source.targets.size())
			if not action.loops() or key != &"":
				phase = 0.
			key = job
		figure.global_rotation = rotate_toward(figure.global_rotation, angle, delta * 7.)
		phase += distance / action.stride if action.stride > 0 else delta / action.seconds
		phase = fposmod(phase, 1.) if action.loops() else minf(phase, 1.)
		_weight = minf(1., _weight + delta / .22)
		var blend := smoothstep(0, 1, _weight)
		_shown.resize(source.targets.size())
		for i: int in _shown.size():
			_shown[i] = _previous[i] * (1. - blend)
		action.add_to(_shown, phase, blend)
		drawing = figure.draw_pose(_shown.duplicate())
