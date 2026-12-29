class_name MapRoom
extends Node2D
## A `room` marker of a map: keeps the daylight out of a rectangle and gives it an echo. The
## marker is its top left cell.


func map_setup(marker: MapMarker) -> void:
	# Both read their size when they become ready, which is before this node does.
	var cells: PackedStringArray = marker.text("size").split("x")
	var size: Vector2 = Vector2(cells[0].to_int(), cells[1].to_int()) * Units.PER_METRE
	var middle: Vector2 = (size - Vector2.ONE * Units.PER_METRE) / 2.0
	var shade: InteriorShade = get_node("Shade") as InteriorShade
	shade.size = size
	shade.position = middle
	shade.id = SeenRooms.id_of(marker.save_id, marker.text("size"))
	shade.daylight = marker.props.get("daylight", shade.daylight) as float
	var echo: AudioReverbZone = get_node("Echo") as AudioReverbZone
	echo.size = size
	echo.position = middle
	echo.space = marker.text("sound", "interior")
