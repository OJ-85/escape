extends GutTest
## Every noise in content/noise carries exactly as far as its file says.

const ROOT: String = "res://content/noise"

var _entity: Node2D = null
var _emitter: NoiseEmitter = null
var _heard: Array[NoiseEvent] = []


func before_each() -> void:
	_entity = Node2D.new()
	_entity.add_to_group(Groups.ENTITY)
	_emitter = NoiseEmitter.new()
	_entity.add_child(_emitter)
	add_child_autofree(_entity)
	_heard.clear()
	Events.senses.noise_emitted.connect(_on_noise)


func after_each() -> void:
	Events.senses.noise_emitted.disconnect(_on_noise)


func _on_noise(noise: NoiseEvent) -> void:
	_heard.append(noise)


func test_radii_match_the_data_files() -> void:
	var count: int = 0
	for file: String in DirAccess.get_files_at(ROOT):
		if file.get_extension() != "json":
			continue
		var text: String = FileAccess.get_file_as_string(ROOT.path_join(file))
		for entry: Dictionary in JSON.parse_string(text) as Array:
			_emitter.emit_noise(StringName(entry["id"] as String))
			var noise: NoiseEvent = _heard.back()
			var radius: float = entry["radius_m"]
			assert_eq(noise.radius_m, radius, entry["id"] as String)
			var inside: Vector2 = Vector2(Units.m(radius) * 0.98, 0)
			var outside: Vector2 = Vector2(Units.m(radius) * 1.02, 0)
			assert_gt(noise.loudness_at(inside, Layers.Level.STREET), 0.0)
			assert_eq(noise.loudness_at(outside, Layers.Level.STREET), 0.0)
			count += 1
	assert_gt(count, 5)


func test_plan_radii() -> void:
	var expected: Dictionary[StringName, float] = {
		&"noise.walk": 3.0,
		&"noise.sprint": 9.0,
		&"noise.door_kick": 12.0,
		&"noise.generator": 15.0,
		&"noise.gunshot": 45.0,
	}
	for id: StringName in expected:
		_emitter.emit_noise(id)
		assert_eq(_heard.back().radius_m, expected[id], id)
