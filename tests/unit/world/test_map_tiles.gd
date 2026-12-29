extends GutTest
## Tile names and the assets behind them.


func test_tiles_fall_back_to_the_shared_look() -> void:
	var tiles: MapTiles = MapTiles.of("sandbox")
	assert_eq(tiles.asset_id("wall"), &"tile.world.wall")
	assert_eq(tiles.asset_id("tile.other.sand"), &"tile.other.sand")
	assert_eq(tiles.source("wall"), tiles.source("wall"), "each tile is added once")


func test_a_region_puts_its_own_ground_in_place_of_the_shared_one() -> void:
	assert_eq(MapTiles.of("brennock").asset_id("tile.world.concrete"), &"tile.brennock.concrete")
	assert_eq(MapTiles.of("sandbox").asset_id("tile.world.concrete"), &"tile.world.concrete")
	assert_eq(MapTiles.of("brennock").asset_id("tile.world.floor_wood"), &"tile.world.floor_wood")
