class_name Hideout
extends Node2D
## A `hideout` marker of a map: the board that claims the building. Once claimed it is a home
## that the night comes for. The node stands in the middle of the building, the board at the
## marker.

## Shared with the night director, which finds homes and their entrances through this group.
const HOME_GROUP: StringName = &"night_home"

var area: HideoutArea = null
var state: HideoutState = null

## Other features may forbid a claim. Each takes no arguments and returns the reason as a text
## key, or empty.
var claim_rules: Array[Callable] = []

var _marker: MapMarker = null

@onready var _board: Interactable = $Board
@onready var _sign: Node2D = $Board/Sign


func map_setup(marker: MapMarker) -> void:
	_marker = marker
	area = HideoutArea.of_marker(marker)


func _ready() -> void:
	global_position = area.world_rect().get_center()
	_board.global_position = _marker.global_position()
	_board.hold_seconds = Content.tuning(&"hideout").number("claim.hold_seconds")
	_board.interacted.connect(func(_actor: Node) -> void: claim())
	state = HideoutSystem.current(get_tree()).state_of(area.id)
	Events.hideout.claimed.connect(_on_claimed)
	Services.save.loaded.connect(_on_loaded)
	_refresh()


## Why it cannot be claimed yet, as a text key, or empty.
func claim_problem() -> StringName:
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Node2D = node as Node2D
		if LevelBody.level_of(infected) == area.level:
			if area.world_rect().has_point(infected.global_position):
				return &"hideout.claim.not_clear"
	for place: HideoutBarricade in _system().barricades(area.id):
		if place.is_way_in():
			return &"hideout.claim.doors_open"
	for rule: Callable in claim_rules:
		var reason: StringName = rule.call()
		if reason != &"":
			return reason
	return &""


func claim() -> bool:
	if state.is_claimed:
		return false
	var problem: StringName = claim_problem()
	if problem != &"":
		Events.ui.toast_requested.emit(problem, {})
		return false
	state.claim(area)
	Events.ui.toast_requested.emit(&"hideout.claim.done", {})
	return true


# --- What the night director asks


func night_home_id() -> StringName:
	return area.id


func night_home_radius_m() -> float:
	var margin: float = Content.tuning(&"hideout").number("home_margin_m")
	return Units.to_metres(area.world_rect().size.length() / 2.0) + margin


func night_home_rect() -> Rect2:
	return area.world_rect()


## Doors, or the barricades in front of them. Changes whenever one is built or falls.
func night_entrances() -> Array[Node2D]:
	var result: Array[Node2D] = []
	for place: HideoutBarricade in _system().barricades(area.id):
		if place.host is MapDoor:
			var entrance: Node2D = place
			if not place.is_built:
				entrance = place.host
			result.append(entrance)
	return result


## Windows without boards, which some of the infected climb through.
func night_windows() -> Array[MapWindow]:
	var result: Array[MapWindow] = []
	for place: HideoutBarricade in _system().barricades(area.id):
		if place.host is MapWindow and not place.is_built:
			result.append(place.host as MapWindow)
	return result


func _system() -> HideoutSystem:
	return HideoutSystem.current(get_tree())


func _on_claimed(id: StringName) -> void:
	if id == area.id:
		_refresh()


func _on_loaded(_slot: StringName) -> void:
	_refresh()


func _refresh() -> void:
	_board.enabled = not state.is_claimed
	for old: Node in _sign.get_children():
		old.free()
	var look: String = "claimed" if state.is_claimed else "free"
	var sprite: Sprite2D = Assets.sprite(StringName("sprite.hideout.board_" + look))
	sprite.light_mask = Layers.light_bit(area.level)
	_sign.add_child(sprite)
	if state.is_claimed:
		add_to_group(HOME_GROUP)
	elif is_in_group(HOME_GROUP):
		remove_from_group(HOME_GROUP)
