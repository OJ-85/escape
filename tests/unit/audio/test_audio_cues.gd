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
			var is_known: bool = false
			for theme: String in ["world", "millrace", "brennock", "stacks", "coldwater", "buffer"]:
				is_known = is_known or Assets.has(StringName("tile.%s.%s" % [theme, tile]))
			assert_true(is_known, tile)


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


func test_every_region_adds_calls_of_its_own() -> void:
	var calls: AudioCalls = AudioCalls.new()
	autofree(calls)
	var by_region: Dictionary = Content.tuning(&"audio").table("calls.by_region")
	for region: String in by_region:
		var own: Dictionary = by_region[region]
		var heard: bool = false
		for _try: int in 200:
			heard = heard or own.has(String(calls.pick(&"day", StringName(region))))
		assert_true(heard, region)
		for sound: String in own:
			assert_true(Content.registry(&"sounds").has(StringName(sound)), sound)


func test_items_have_the_sounds_they_name() -> void:
	var used: Dictionary = Content.tuning(&"audio").table("cues.used")
	for item: String in used:
		assert_true(Content.items.has(StringName(item)), item)
		assert_true(Assets.has(StringName(used[item] as String)), used[item] as String)


## Every enemy can be told by ear: each has all its sounds, and none borrows another's call.
func test_every_enemy_has_its_own_voice() -> void:
	var owners: Dictionary[StringName, StringName] = {}
	for def: EnemyDef in Content.enemies.all():
		if def.has_tag(&"machine"):
			continue
		for sound: StringName in [def.sound_notice, def.sound_hurt, def.sound_step]:
			var known: bool = Content.registry(&"sounds").has(sound) or Assets.has(sound)
			assert_true(known, "%s: %s" % [def.id, sound])
		var family: StringName = StringName(String(def.id).trim_suffix("_gunman"))
		var first: StringName = owners.get_or_add(def.sound_notice, family)
		assert_eq(first, family, "%s borrows its voice" % def.id)


func test_a_door_opens_and_closes_with_different_sounds() -> void:
	var person: Node2D = _person()
	Events.world.door_changed.emit(person, true)
	Events.world.door_changed.emit(person, false)
	assert_eq(_heard, [&"sfx.world.door", &"sfx.world.door_close"] as Array[StringName])


func test_blows_sound_by_weight_and_by_what_they_meet() -> void:
	var person: Node2D = _person()
	var blow: DamageInfo = DamageInfo.create(20.0, DamageInfo.BLUNT)
	CombatImpact.show(person, person, blow, 0.0)
	blow.stagger = 90.0
	CombatImpact.show(person, person, blow, 0.0)
	blow.type = DamageInfo.PIERCE
	CombatImpact.show(person, person, blow, 0.0)
	var expected: Array[StringName] = [
		&"sfx.combat.hit_blunt", &"sfx.combat.hit_heavy", &"sfx.combat.hit_pierce"
	]
	assert_eq(_heard, expected)
