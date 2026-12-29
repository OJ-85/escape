class_name ArtRigWardrobe
extends RefCounted
## What the creatures of one kind may look like, so that a crowd is not one person many times.
## The format is explained in docs/style/rigs.md.

## Sets of pictures that go together, such as a coat and its sleeves.
var _sets: Array = []
var _builds: Dictionary = {}


## One creature of the kind.
class Person:
	extends RefCounted

	var build: Vector2 = Vector2.ONE
	var shade: Color = Color.WHITE
	var clock: float = 0.0
	var phase: float = 0.0
	var tempo: float = 1.0
	var slouch: PackedVector3Array = []
	## The look of every piece that has one.
	var looks: Dictionary[String, String] = {}

	## The picture it wears in place of `original`.
	func picture(original: String) -> StringName:
		for piece: String in looks:
			if looks[piece] != "" and original.ends_with("_" + piece):
				return StringName("%s_%s" % [original, looks[piece]])
		return StringName(original)


func _init(data: Dictionary) -> void:
	_sets = data["sets"]
	_builds = data["builds"]


func pick(who: String, targets: Dictionary[StringName, int]) -> Person:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = who.hash()
	var person: Person = Person.new()
	for outfit: Dictionary in _sets:
		var looks: Array = outfit["looks"]
		var look: String = looks[random.randi() % looks.size()]
		for piece: String in outfit["pieces"]:
			person.looks[piece] = look
	var size: float = 1.0 + _spread(random, "size")
	person.build = Vector2(size, size * (1.0 + _spread(random, "width")))
	person.shade = Color.WHITE.darkened(random.randf() * (_builds["shade"] as float))
	person.clock = random.randf() * 60.0
	person.phase = random.randf()
	person.tempo = 1.0 + _spread(random, "tempo")
	person.slouch.resize(targets.size())
	var slouch: Dictionary = _builds["slouch"]
	for target: String in slouch:
		var most: Array = slouch[target]
		person.slouch[targets[StringName(target)]] = Vector3(
			Units.m(random.randf_range(-1.0, 1.0) * (most[0] as float)),
			Units.m(random.randf_range(-1.0, 1.0) * (most[1] as float)),
			deg_to_rad(random.randf_range(-1.0, 1.0) * (most[2] as float))
		)
	return person


## Every picture that somebody could wear in place of `original`, for tests.
func pictures(original: String) -> Array[StringName]:
	var found: Array[StringName] = []
	for outfit: Dictionary in _sets:
		for piece: String in outfit["pieces"]:
			for look: String in outfit["looks"]:
				var person: Person = Person.new()
				person.looks[piece] = look
				if original.ends_with("_" + piece):
					found.append(person.picture(original))
	return found


func _spread(random: RandomNumberGenerator, key: String) -> float:
	return random.randf_range(-1.0, 1.0) * (_builds[key] as float)
