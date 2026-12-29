extends GutTest
## Tile names and the assets behind them.


func test_tiles_fall_back_to_the_shared_look() -> void:
	var tiles: MapTiles = MapTiles.of("sandbox")
	assert_eq(tiles.asset_id("wall"), &"tile.world.wall")
	assert_eq(tiles.asset_id("tile.other.sand"), &"tile.other.sand")
	assert_eq(tiles.source("wall"), tiles.source("wall"), "each tile is added once")
