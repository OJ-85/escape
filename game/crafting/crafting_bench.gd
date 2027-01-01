class_name CraftingBench
extends StaticBody2D
## A `workbench` or `stove` marker of a map. The place to work at; the work itself is in the
## CraftingStation, which goes on when this node is unloaded.

const TITLES: Dictionary[StringName, StringName] = {
	CraftingStation.WORKBENCH: &"crafting.bench.title",
	CraftingStation.STOVE: &"crafting.stove.title",
}
const PROMPTS: Dictionary[StringName, StringName] = {
	CraftingStation.WORKBENCH: &"crafting.bench.use",
	CraftingStation.STOVE: &"crafting.stove.use",
}
const SPRITES: Dictionary[StringName, StringName] = {
	CraftingStation.WORKBENCH: &"sprite.world.workbench",
	CraftingStation.STOVE: &"sprite.crafting.stove",
}
## In world units. A workbench is two cells wide.
const SIZES: Dictionary[StringName, Vector2] = {
	CraftingStation.WORKBENCH: Vector2(62, 26),
	CraftingStation.STOVE: Vector2(28, 24),
}

var _flame: HideoutIndicators
var _id: StringName = &""
var _kind: StringName = CraftingStation.WORKBENCH
## What the map gives. The player may have added tiers since.
var _built_tier: int = 1
## Empty in a location without a hideout. The place then belongs to nobody.
var _hideout_id: StringName = &""

@onready var _interactable: Interactable = $Interactable


func map_setup(marker: MapMarker) -> void:
	_id = marker.save_id
	_kind = marker.type
	_built_tier = clampi(marker.text("tier", "1").to_int(), 1, CraftingStation.TIERS)
	if not marker.location.markers(HideoutArea.TYPE).is_empty():
		_hideout_id = HideoutArea.id_for(marker.location)


func _ready() -> void:
	var sprite: Sprite2D = Assets.sprite(SPRITES[_kind])
	sprite.light_mask = Layers.light_bit(LevelBody.level_of(self))
	add_child(sprite)
	if _kind == CraftingStation.STOVE:
		_flame = HideoutIndicators.new(HideoutIndicators.Kind.STOVE)
		add_child(_flame)
	_shape($Shape as CollisionShape2D, SIZES[_kind])
	_shape($Interactable/Shape as CollisionShape2D, SIZES[_kind] + Vector2.ONE * 24.0)
	_interactable.condition = _is_ours
	# So that the system knows the place even if nobody uses it.
	station()
	_interactable.interacted.connect(_on_interacted)


func _process(delta: float) -> void:
	var bench := station()
	if _flame != null:
		var power := CraftingSystem.current(get_tree()).power_of(bench)
		_flame.feed(
			delta,
			(
				not bench.jobs.is_empty()
				and bench.pause_minutes <= 0.
				and bench.standstill(power) == &""
			)
		)
	_interactable.prompt_key = (PROMPTS[_kind] if bench.tray.is_empty() else &"crafting.tray.take")


func station() -> CraftingStation:
	var found: CraftingStation = CraftingSystem.current(get_tree()).station_of(_id, _kind)
	found.hideout_id = _hideout_id
	found.tier = maxi(found.tier, _built_tier)
	return found


## Finished things come first, so that a quick press at night is enough to grab them.
func _on_interacted(actor: Node) -> void:
	if station().tray.is_empty():
		CraftingLayer.current(get_tree()).open(station())
	else:
		station().collect(InventoryComponent.of(actor))


func _is_ours(_actor: Node) -> bool:
	if _hideout_id == &"":
		return true
	return HideoutSystem.current(get_tree()).state_of(_hideout_id).is_claimed


func _shape(node: CollisionShape2D, size: Vector2) -> void:
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = size
	node.shape = box
