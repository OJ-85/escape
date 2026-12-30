class_name DenWay
extends DenPart
## One end of another way into a den, besides the stairs: a `den_way way=<name>` marker, once on
## the map of the shell and once inside. What kind of way it is says the definition of the den.
##
## `open` leads both ways. `barred` can only be opened from inside, and then stays open. `drop`
## leads in and not back.

const GROUP: StringName = &"den_ways"
const LOOKS: Dictionary[StringName, StringName] = {
	DenDef.OPEN: &"sprite.dens.entrance",
	DenDef.BARRED: &"sprite.world.link_hatch",
	DenDef.DROP: &"sprite.dens.shaft",
}

## On a map the marker and its location decide these. Sandboxes set them.
var way: StringName = &""
var den_id: StringName = &""

var _def: DenDef = null
var _spot: Interactable = null


func map_setup(from: MapMarker) -> void:
	super(from)
	way = StringName(marker.text("way"))
	if marker.level != Layers.Level.BELOW:
		var below: DenDef = DenDef.below(marker.location.location_id)
		den_id = below.id if below != null else &""


func _ready() -> void:
	add_to_group(GROUP)
	if is_inside():
		_def = den().def
	elif den_id != &"":
		_def = Content.registry(&"dens").get_def(den_id) as DenDef
	if _def == null:
		return
	lie_flat()
	if is_inside() and kind() == DenDef.DROP:
		show_sprite(&"sprite.dens.landing")
		return
	show_sprite(StringName(_def.way(way).get("look", LOOKS[kind()]) as String))
	_spot = add_interactable(&"dens.leave", number("enter.hold_seconds"), 0.7, Vector2.ZERO)
	_spot.condition = _can_be_used
	_spot.interacted.connect(_on_interacted)
	_spot.focus_changed.connect(func(_focused: bool) -> void: _name_it())
	_name_it()


func kind() -> StringName:
	return _def.kind_of(way)


## The end that is in the den itself.
func is_inside() -> bool:
	return level() == Layers.Level.BELOW


func _name_it() -> void:
	var texts: Dictionary = _def.way(way)
	if is_inside():
		_spot.prompt_key = StringName(texts.get("leave_key", "dens.leave") as String)
	elif _is_barred():
		_spot.prompt_key = &"dens.barred"
	elif den().state_of(_def.id).is_cleared:
		_spot.prompt_key = &"dens.enter_cleared"
	else:
		_spot.prompt_key = StringName(texts["enter_key"] as String)


func _is_barred() -> bool:
	return kind() == DenDef.BARRED and not way in den().state_of(_def.id).opened


## A way that lies under water has to be pumped dry first.
func _can_be_used(_actor: Node) -> bool:
	var is_flooded: bool = marker != null and marker.text("under") == "water"
	return not is_flooded or den().state_of(_def.id).is_drained


func _on_interacted(_actor: Node) -> void:
	# The actor changes its place in the tree, which its Interactor must not see half way.
	if is_inside():
		den().leave_by.call_deferred(way)
	elif _is_barred():
		Services.audio.play_at(&"sfx.world.creak", global_position, level())
		Events.ui.toast_requested.emit(&"dens.is_barred", {})
	else:
		den().enter.call_deferred(_def, _door(), way)


## Where the stairs of the den are. Everything inside is placed by them.
func _door() -> Vector2:
	if marker == null:
		return Vector2.ZERO
	return marker.location.markers(&"den")[0].global_position()
