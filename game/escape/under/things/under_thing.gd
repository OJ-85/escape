class_name UnderThing
extends Node2D
## Base of what the map of the gallery places. Built in code, so that a marker needs no scene.

var marker: MapMarker = null

var _sprite: Sprite2D = null


func _init() -> void:
	add_to_group(Groups.ENTITY)
	var body: LevelBody = LevelBody.new()
	body.name = "LevelBody"
	add_child(body)


func map_setup(from: MapMarker) -> void:
	marker = from


func system() -> UnderSystem:
	return UnderSystem.current(get_tree())


func level() -> Layers.Level:
	return LevelBody.level_of(self)


func show_sprite(id: StringName) -> void:
	if _sprite != null:
		_sprite.queue_free()
	_sprite = Assets.sprite(id)
	_sprite.light_mask = Layers.light_bit(level())
	add_child(_sprite)
	move_child(_sprite, 0)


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


func add_noise() -> NoiseEmitter:
	var noise: NoiseEmitter = NoiseEmitter.new()
	noise.name = "NoiseEmitter"
	noise.team = Groups.PLAYER
	add_child(noise)
	return noise


## Under the feet of everybody on the level.
func lie_flat() -> void:
	z_index = Layers.z_for(level()) - 12
