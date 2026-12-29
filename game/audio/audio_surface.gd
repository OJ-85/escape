class_name AudioSurface
extends RefCounted
## What the ground at a place sounds like, from the tile that lies there.
## `surfaces` in content/tuning/audio.json says which tile names belong to which surface.


## Such as &"wood". Empty for plain hard ground and where there is no map.
static func at(tree: SceneTree, place: Vector2, level: Layers.Level) -> StringName:
	var tile: String = tile_at(tree, place, level).get_slice(".", 2)
	if tile == "":
		return &""
	var surfaces: Dictionary = Content.tuning(&"audio").table("surfaces")
	for surface: String in surfaces:
		if (surfaces[surface] as Array).has(tile):
			return StringName(surface)
	return &""


## The asset ID of the ground tile, or "".
static func tile_at(tree: SceneTree, place: Vector2, level: Layers.Level) -> String:
	var streamer: WorldStreamer = WorldStreamer.current(tree)
	if streamer == null:
		return ""
	var result: String = ""
	for chunk: MapChunk in streamer.chunks():
		if chunk.part.level != level:
			continue
		var cell: Vector2i = Vector2i((chunk.to_local(place) / Units.PER_METRE).floor())
		if not Rect2i(0, 0, MapPart.CELLS, MapPart.CELLS).has_point(cell):
			continue
		# Where locations overlap, the later one lies on top.
		for rows: PackedStringArray in [chunk.part.ground, chunk.part.top]:
			var code: int = MapPart.NO_TILE
			if cell.y < rows.size() and cell.x < rows[cell.y].length():
				code = rows[cell.y].unicode_at(cell.x)
			if code != MapPart.NO_TILE:
				var tile: String = chunk.part.palette[code - MapPart.FIRST_TILE]
				result = String(MapTiles.of(chunk.location.region()).asset_id(tile))
	return result
