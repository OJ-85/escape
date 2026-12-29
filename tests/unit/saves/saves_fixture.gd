class_name SavesFixture
extends GutTest
## Base of the save tests: an empty folder of its own, and an empty world.

const FOLDER: String = "user://test_saves"
const BEACON: String = "res://game/example_feature/example_beacon.tscn"

var saves: SaveFiles = null
var world: WorldRoot = null

var _usual_folder: String = ""


func before_each() -> void:
	saves = Services.save as SaveFiles
	_usual_folder = saves.folder
	saves.folder = FOLDER
	_empty_folder()
	saves.reset()
	new_world()


func after_each() -> void:
	world.free()
	_empty_folder()
	saves.reset()
	saves.folder = _usual_folder
	saves.migrations = SaveMigrations.new(Extensions.entries(SaveMigrations.SLOT))
	GameClock.reset()
	Rng.seed_run(0)


## Replaces the world, as leaving a run and opening it again does.
func new_world() -> void:
	if is_instance_valid(world):
		world.free()
	world = WorldRoot.new()
	add_child(world)


func spawn_beacon(id: StringName) -> ExampleBeacon:
	var beacon: ExampleBeacon = (load(BEACON) as PackedScene).instantiate() as ExampleBeacon
	(beacon.get_node("Saveable") as Saveable).save_id = id
	world.spawn(beacon, Vector2.ZERO, Layers.Level.STREET)
	return beacon


func path_of(slot: StringName) -> String:
	return FOLDER.path_join(slot + SaveFile.EXTENSION)


## Changes one byte in the middle of a file.
func damage(path: String) -> void:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var at: int = floori(bytes.size() * 0.75)
	bytes[at] = bytes[at] ^ 1
	write_bytes(path, bytes)


func write_bytes(path: String, bytes: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _empty_folder() -> void:
	if DirAccess.dir_exists_absolute(FOLDER):
		for file: String in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))
