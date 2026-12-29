extends "res://game/worldgen/sandbox/region.gd"
## The test region with a map of it. Press M.


func _ready() -> void:
	super()
	WorldMapService.current().reset()
	WorldMapService.current().open(plan, player)


func layer() -> WorldMapLayer:
	return world.find_children("*", "WorldMapLayer", true, false)[0] as WorldMapLayer


## `params` may hold "seen", a list of [x, y, radius] in cells, "visited" and "notes". "screen"
## is "map", "note" or "pause".
func golden_setup(params: Dictionary) -> void:
	UiGallery.stretch(get_viewport())
	var record: WorldMapRecord = WorldMapService.current().record()
	for seen: Array in params.get("seen", []):
		record.explore(Vector2(seen[0] as float, seen[1] as float), seen[2] as float)
	for place: String in params.get("visited", []):
		record.visit(StringName("location.worldgen." + place))
	for note: Array in params.get("notes", []):
		var cell: Vector2 = Vector2(note[0] as float, note[1] as float)
		record.add_note(cell, StringName(note[2] as String), note[3] as String)
	if params.get("glyphs", "keyboard") == "gamepad":
		UiService.current().use_gamepad(0)
	else:
		UiService.current().use_keyboard()
	if params["screen"] == "pause":
		var menu: UiPauseMenu = world.find_children("*", "UiPauseMenu", true, false)[0]
		menu.open()
		menu.screen.tabs.open(1)
		return
	layer().open()
	if params["screen"] == "note":
		# The view has no size before the first frame.
		await get_tree().process_frame
		layer().screen.view.chosen.emit(layer().screen.view.centre + Vector2(12, 6))
