extends Node
## Autoload `Rng`: named random streams that all follow from one run seed.
## A stream's results do not change when another feature draws more or fewer numbers.

var run_seed: int = 0

var _streams: Dictionary[StringName, RandomNumberGenerator] = {}


## Starts a new run. The same seed always gives the same streams.
func seed_run(new_seed: int) -> void:
	run_seed = new_seed
	_streams.clear()


## A running stream, such as `Rng.stream(&"loot")`. Its position is saved with the game.
func stream(id: StringName) -> RandomNumberGenerator:
	if not _streams.has(id):
		_streams[id] = _create(id)
	return _streams[id]


## A fresh generator that depends only on the seed and these names, never on what was drawn
## before. Use it for things made on demand: `Rng.fixed(&"loot", container_id)`.
func fixed(id: StringName, key: StringName) -> RandomNumberGenerator:
	return _create(StringName("%s/%s" % [id, key]))


## Seeds and states are 64-bit and JSON numbers are not, so they are saved as text.
func save_state() -> Dictionary:
	var states: Dictionary = {}
	for id: StringName in _streams:
		states[String(id)] = str(_streams[id].state)
	return {"seed": str(run_seed), "streams": states}


func load_state(data: Dictionary) -> void:
	seed_run((data["seed"] as String).to_int())
	var states: Dictionary = data["streams"]
	for id: String in states:
		stream(StringName(id)).state = (states[id] as String).to_int()


## SHA-256 is stable across platforms and engine versions, unlike the built-in hash.
func _create(id: StringName) -> RandomNumberGenerator:
	var generator: RandomNumberGenerator = RandomNumberGenerator.new()
	generator.seed = ("%d:%s" % [run_seed, id]).sha256_buffer().decode_s64(0)
	return generator
