class_name DenPart
extends DenThing
## Base of the things of a den that are built in code, so that a marker needs no scene.

var marker: MapMarker = null


func _init() -> void:
	add_to_group(Groups.ENTITY)
	var body: LevelBody = LevelBody.new()
	body.name = "LevelBody"
	add_child(body)


func map_setup(from: MapMarker) -> void:
	marker = from


func level() -> Layers.Level:
	return LevelBody.level_of(self)


func number(key: String) -> float:
	return Content.tuning(&"dens").number(key)


## Something to use within `reach_m` of `at`, which is relative to this.
func add_interactable(prompt: StringName, hold: float, reach_m: float, at: Vector2) -> Interactable:
	var spot: Interactable = Interactable.new()
	spot.name = "Interactable"
	spot.prompt_key = prompt
	spot.hold_seconds = hold
	spot.rank = 1
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = Units.m(reach_m)
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = circle
	spot.add_child(shape)
	spot.position = at
	add_child(spot)
	return spot


## Something the player did here that can be heard.
func be_heard(noise_id: StringName) -> void:
	var noise: NoiseEmitter = NoiseEmitter.of(self)
	if noise == null:
		noise = NoiseEmitter.new()
		noise.name = "NoiseEmitter"
		noise.team = Groups.PLAYER
		add_child(noise)
	noise.emit_noise(noise_id)


## The area of a marker with `size=<width>x<height>`, from its own cell to the right and down.
## In cells, relative to that cell.
static func size_of(from: MapMarker) -> Vector2i:
	var sides: PackedStringArray = from.text("size", "1x1").split("x")
	return Vector2i(sides[0].to_int(), sides[1].to_int())
