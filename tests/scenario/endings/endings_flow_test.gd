class_name EndingsFlowTest
extends GutTest
## Base of tests that play a real run to its ending, with saves and a record of their own.

const FOLDER: String = "user://test_endings_saves"
const SLOT: StringName = &"slot_1"
const RECORD: String = "user://test_endings.cfg"

var _flow: FlowService = null
var _saves: SaveFiles = null
var _test_scene: Node = null
var _record: EndingRecord = null
var _usual_folder: String = ""
var _usual_record: String = ""


func before_each() -> void:
	_flow = Services.other(&"flow") as FlowService
	_saves = Services.save as SaveFiles
	_usual_folder = _saves.folder
	_saves.folder = FOLDER
	_empty_folder()
	_record = EndingRecord.current()
	_usual_record = _record.path
	_record.path = RECORD
	DirAccess.remove_absolute(RECORD)
	_record.load_file()
	_test_scene = get_tree().current_scene
	# The flow frees the current scene, which must not be the test runner.
	get_tree().current_scene = null
	GameFlow.force(GameFlow.State.BOOT)


func after_each() -> void:
	_flow.autosave.stop()
	if get_tree().current_scene != null:
		get_tree().current_scene.free()
	get_tree().current_scene = _test_scene
	GameFlow.force(GameFlow.State.BOOT)
	_empty_folder()
	_saves.reset()
	_saves.folder = _usual_folder
	GameClock.reset()
	DirAccess.remove_absolute(RECORD)
	_record.path = _usual_record
	_record.next_memento = &""
	_record.load_file()


func _empty_folder() -> void:
	if DirAccess.dir_exists_absolute(FOLDER):
		for file: String in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))
