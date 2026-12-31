class_name ArtRigWardrobe
extends RefCounted
## What the creatures of one kind may look like, so that a crowd is not one person many times.
## The format is explained in docs/style/rigs.md.

const FABRIC: Shader = preload("res://game/art/rig/fabric.gdshader")

var _dyes: Dictionary
var _materials: Dictionary[String, ShaderMaterial] = {}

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
	var dyes: Dictionary = {}

	func layers() -> Dictionary:
		return {
			"body": looks.get("torso", ""),
			"legs": looks.get("leg", ""),
			"head": looks.get("head", "")
		}

	## The picture it wears in place of `original`.
	func picture(original: String) -> StringName:
		for piece: String in looks:
			if original.ends_with("_" + piece):
				var dye: Dictionary = dyes.get(looks[piece], {})
				var suffix: String = dye.get("puppet", looks[piece])
				if suffix != "":
					return StringName("%s_%s" % [original, suffix])
		return StringName(original)


func _init(data: Dictionary) -> void:
	_dyes = data.get("dyes", {})
	_sets = data["sets"]
	_builds = data["builds"]


func pick(who: String, targets: Dictionary[StringName, int]) -> Person:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = who.hash()
	var person: Person = Person.new()
	person.dyes = _dyes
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
				person.dyes = _dyes
				person.looks[piece] = look
				if original.ends_with("_" + piece):
					found.append(person.picture(original))
	return found


func _spread(random: RandomNumberGenerator, key: String) -> float:
	return random.randf_range(-1.0, 1.0) * (_builds[key] as float)


func sheet(look: String) -> String:
	var dye: Dictionary = _dyes.get(look, {})
	return dye.get("sheet", look)


## One material per garment in the definition. Puppets normally have their own
## painted clothes. Only borrowed puppet parts need a dye.
func material(look: String, original: ShaderMaterial, puppet: bool = false) -> ShaderMaterial:
	var dye: Dictionary = _dyes.get(look, {})
	if dye.is_empty() or (puppet and not dye.has("puppet")):
		return original
	if not _materials.has(look):
		var cloth := ShaderMaterial.new()
		cloth.shader = FABRIC
		for parameter: StringName in [&"lift", &"rim"]:
			cloth.set_shader_parameter(parameter, original.get_shader_parameter(parameter))
		cloth.set_shader_parameter(&"fabric", Color(dye["fabric"] as String))
		cloth.set_shader_parameter(&"trim", Color(dye["trim"] as String))
		cloth.set_shader_parameter(&"cool", dye["cool"])
		_materials[look] = cloth
	return _materials[look]
