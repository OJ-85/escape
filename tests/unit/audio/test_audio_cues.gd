extends GutTest
## Sounds that play by themselves, from what their definitions and the tuning file say.

const STREET: Layers.Level = Layers.Level.STREET

var _audio: AudioSystem = null
var _heard: Array[StringName] = []


func before_all() -> void:
	_audio = Services.audio as AudioSystem


func before_each() -> void:
	_heard.clear()
	(Events.domain(&"audio") as AudioEvents).world_sound_played.connect(_on_played)


func after_each() -> void:
	(Events.domain(&"audio") as AudioEvents).world_sound_played.disconnect(_on_played)
	_audio.stop_world()


func _on_played(def: AudioSoundDef, _at: Vector2, _level: Layers.Level) -> void:
	_heard.append(def.id)


func _person() -> Node2D:
	var world: WorldRoot = WorldRoot.new()
	add_child_autofree(world)
	var person: Node2D = Node2D.new()
	person.add_to_group(Groups.ENTITY)
	person.add_child(LevelBody.new())
	world.spawn(person, Vector2.ZERO, STREET)
	return person


func test_every_event_that_a_sound_waits_for_exists() -> void:
	var count: int = 0
	for def: AudioSoundDef in Content.registry(&"sounds").all():
		if def.on_event == "":
			continue
		count += 1
		var domain: String = def.on_event.get_slice(".", 0)
		var bus: Object = Events.get(domain) as Object
		if bus == null:
			bus = Events.domain(StringName(domain))
		var event: String = def.on_event.get_slice(".", 1)
		assert_true(bus != null and bus.has_signal(event), "%s: %s" % [def.id, def.on_event])
		for index: String in def.when:
			assert_between(index.to_int(), 0, _values_of(bus, event) - 1, String(def.id))
	assert_gt(count, 15)


func test_an_event_plays_its_sound_where_it_happens() -> void:
	var person: Node2D = _person()
	Events.combat.wound_changed.emit(person, &"bleeding", true)
	assert_eq(_heard, [&"sfx.viral.bleeding"] as Array[StringName])


func test_an_event_with_other_values_is_silent() -> void:
	var person: Node2D = _person()
	Events.combat.wound_changed.emit(person, &"bleeding", false)
	Events.combat.wound_changed.emit(person, &"fracture", true)
	assert_eq(_heard, [] as Array[StringName])


func test_every_sound_that_is_named_has_a_file() -> void:
	for def: AudioSoundDef in Content.registry(&"sounds").all():
		var files: Array[StringName] = def.variants
		if files.is_empty():
			files = [def.id]
		for file: StringName in files:
			assert_true(Assets.has(file), "%s: %s" % [def.id, file])


func test_every_surface_has_its_steps() -> void:
	var tuning: TuningTable = Content.tuning(&"audio")
	for surface: String in tuning.table("surfaces"):
		for ending: String in ["", "_run"]:
			var id: StringName = StringName("sfx.step.%s%s" % [surface, ending])
			assert_true(Content.registry(&"sounds").has(id), id)
		for tile: String in tuning.table("surfaces")[surface] as Array:
			assert_true(Assets.has(StringName("tile.world." + tile)), tile)


func test_ground_without_a_map_has_no_surface() -> void:
	assert_eq(AudioSurface.at(get_tree(), Vector2.ZERO, STREET), &"")


func test_far_calls_fit_the_time_of_day() -> void:
	var calls: AudioCalls = AudioCalls.new()
	autofree(calls)
	var by_phase: Dictionary = Content.tuning(&"audio").table("calls.by_phase")
	for phase: String in ["dawn", "day", "dusk", "night"]:
		for _try: int in 20:
			var sound: StringName = calls.pick(StringName(phase))
			assert_true((by_phase[phase] as Dictionary).has(String(sound)))
			assert_true(Content.registry(&"sounds").has(sound), sound)
	assert_eq(calls.pick(&"noon"), &"")


func _values_of(bus: Object, event: String) -> int:
	for info: Dictionary in bus.get_signal_list():
		if info["name"] == event:
			return (info["args"] as Array).size()
	return 0
