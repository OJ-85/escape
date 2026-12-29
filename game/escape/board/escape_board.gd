class_name EscapeBoard
extends Node2D
## The board on the wall of a hideout where escapes are planned. On a map, an `escape_board`.

## On a map, how far outside the building the board still counts as inside.
const HOME_MARGIN_M: float = 0.5

## Whether the hideout around it has to be claimed first.
@export var needs_home: bool = false

@onready var _interactable: Interactable = $Interactable


func map_setup(marker: MapMarker) -> void:
	needs_home = not marker.location.markers(&"hideout").is_empty()


func _ready() -> void:
	var sprite: Sprite2D = Assets.sprite(&"sprite.escape.board")
	sprite.light_mask = Layers.light_bit(LevelBody.level_of(self))
	add_child(sprite)
	_interactable.condition = _is_ours
	_interactable.interacted.connect(_on_interacted)


func _is_ours(_actor: Node) -> bool:
	if not needs_home:
		return true
	var system: HideoutSystem = HideoutSystem.current(get_tree())
	var level: Layers.Level = LevelBody.level_of(self)
	return system != null and system.home_at(global_position, level, HOME_MARGIN_M) != null


func _on_interacted(_actor: Node) -> void:
	EscapeBoardLayer.current(get_tree()).open()
