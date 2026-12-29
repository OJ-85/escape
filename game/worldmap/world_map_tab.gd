class_name WorldMapTab
extends VBoxContainer
## The map in the pause menu, for players whose gamepad has no button left for it.


func _init() -> void:
	add_theme_constant_override(&"separation", UiPageScreen.GAP)


func _ready() -> void:
	var service: WorldMapService = WorldMapService.current()
	if service.plan == null:
		add_child(UiKit.label("worldmap.no_map"))
		return
	var view: WorldMapView = WorldMapView.create(
		service.plan, service.record(), service.player_cell()
	)
	view.is_usable = false
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(view)
	add_child(UiKit.button("worldmap.unfold", _unfold, UiKit.LIST_BUTTON))


func _unfold() -> void:
	var node: Node = get_parent()
	while not node is UiScreen:
		node = node.get_parent()
	(node as UiScreen).push(WorldMapScreen.new())
