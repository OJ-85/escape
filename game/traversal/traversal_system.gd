class_name TraversalSystem
extends Node
## One per world. Dims the street while the player is on a roof, and gives new infected their
## moves.

const CHECK_FRAMES: int = 10

var _tuning: TuningTable = Content.tuning(&"traversal")
var _world: WorldRoot = null
var _shown_level: int = -1
var _fade: Tween = null


func _ready() -> void:
	_world = get_parent() as WorldRoot


func _physics_process(_delta: float) -> void:
	_follow_player()
	if Engine.get_physics_frames() % CHECK_FRAMES == 0:
		equip_infected()


## Adds the moves to every infected, but for the types that have a way of their own or none.
func equip_infected() -> void:
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or infected.def == null:
			continue
		var is_able: bool = true
		for tag: String in _tuning.table("infected")["stay_on_level"]:
			is_able = is_able and not infected.def.has_tag(StringName(tag))
		if is_able and not infected.has_node(NodePath(TraversalClimber.NAME)):
			infected.add_child(TraversalClimber.new())


## The street seen from a roof lies in the haze below, so that roofs stand out from it.
func _follow_player() -> void:
	var player: Node = get_tree().get_first_node_in_group(Groups.PLAYER)
	if player == null:
		return
	var level: Layers.Level = LevelBody.level_of(player)
	if level == _shown_level:
		return
	var is_first: bool = _shown_level < 0
	_shown_level = level
	var haze: Array[float] = _tuning.numbers("view.street_from_roof")
	var colour: Color = Color.WHITE
	if level == Layers.Level.ROOF:
		colour = Color(haze[0], haze[1], haze[2])
	var street: Node2D = _world.level_container(Layers.Level.STREET)
	if _fade != null:
		_fade.kill()
	if is_first:
		street.modulate = colour
		return
	_fade = create_tween()
	_fade.tween_property(street, ^"modulate", colour, _tuning.number("view.fade_seconds"))
