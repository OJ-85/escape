class_name RoostNest
extends Node2D
## A `roost_nest` marker: where the young of the alpha wait for its howl. Tearing one down takes
## a while and makes some noise, but then nothing comes out of it any more.

const GROUP: StringName = &"roost_nests"
const REACH: float = 40.0
const TORN: Color = Color(0.45, 0.42, 0.4, 0.55)

var is_torn: bool = false

var _saveable: Saveable = Saveable.new()
var _interactable: Interactable = Interactable.new()
var _noise: NoiseEmitter = NoiseEmitter.new()


func _init() -> void:
	add_to_group(Groups.ENTITY)
	add_child(LevelBody.new())
	add_child(_saveable)
	_interactable.prompt_key = &"brennock.roost.nest"
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = REACH
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = circle
	_interactable.add_child(shape)
	add_child(_interactable)
	add_child(_noise)


func map_setup(marker: MapMarker) -> void:
	_saveable.save_id = marker.save_id


func _ready() -> void:
	add_to_group(GROUP)
	z_index = -12
	_interactable.hold_seconds = Content.tuning(&"brennock").number("roost_nest.tear_seconds")
	_interactable.condition = func(_actor: Node) -> bool: return not is_torn
	_interactable.interacted.connect(func(_actor: Node) -> void: tear())
	var picture: Sprite2D = Assets.sprite(&"sprite.brennock.nest")
	picture.light_mask = Layers.light_bit(LevelBody.level_of(self))
	add_child(picture)
	move_child(picture, 0)
	_refresh()


func tear() -> void:
	if is_torn:
		return
	is_torn = true
	Services.audio.play_at(&"sfx.dens.cut", global_position, LevelBody.level_of(self))
	_noise.emit_noise(&"noise.roost.nest")
	_refresh()


func save_state() -> Dictionary:
	return {"torn": is_torn}


func load_state(state: Dictionary) -> void:
	is_torn = state.get("torn", false) as bool
	_refresh()


func _refresh() -> void:
	modulate = TORN if is_torn else Color.WHITE
