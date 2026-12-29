class_name DenEntrance
extends DenThing
## A `den` marker of a map: the way down into the den below this location.

## For sandboxes. On a map the location decides.
@export var den_id: StringName = &""

var _def: DenDef = null

@onready var _interactable: Interactable = $Interactable


func map_setup(marker: MapMarker) -> void:
	_def = DenDef.below(marker.location.location_id)
	if _def != null:
		den_id = _def.id


func _ready() -> void:
	if den_id != &"":
		_def = Content.registry(&"dens").get_def(den_id) as DenDef
	# Test regions have markers without a den below them.
	visible = _def != null
	_interactable.enabled = _def != null
	if _def == null:
		return
	show_sprite(&"sprite.dens.entrance")
	lie_flat()
	_interactable.hold_seconds = Content.tuning(&"dens").number("enter.hold_seconds")
	_interactable.interacted.connect(_on_interacted)
	_interactable.focus_changed.connect(_on_focus_changed)
	_on_focus_changed(true)


func _on_focus_changed(_focused: bool) -> void:
	var is_cleared: bool = den().state_of(_def.id).is_cleared
	_interactable.prompt_key = &"dens.enter_cleared" if is_cleared else _def.enter_key


func _on_interacted(_actor: Node) -> void:
	# The actor changes its place in the tree, which its Interactor must not see half way.
	den().enter.call_deferred(_def, global_position)
