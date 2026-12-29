extends Node
## Autoload `Services`: single implementations that a feature can replace.
## A file in content/extensions/services/ with a higher order takes over from the stub.

const CORE: Array[StringName] = [&"save", &"audio", &"platform"]

var save: SaveService = null
var audio: AudioService = null
var platform: PlatformService = null

var _others: Dictionary[StringName, Node] = {}


func _ready() -> void:
	save = _create(&"save") as SaveService
	audio = _create(&"audio") as AudioService
	platform = _create(&"platform") as PlatformService
	save.register_section(&"rng", Rng.save_state, Rng.load_state)
	save.register_section(&"clock", GameClock.save_state, GameClock.load_state)
	# Once every autoload is there, because services of features may use any of them.
	start_all.call_deferred()


## Starts the services of features before the first scene opens. One that waited for somebody to
## ask would miss what it listens for, such as the first region of a run.
func start_all() -> void:
	for entry: ExtensionEntry in Extensions.entries(&"services"):
		if entry.id not in CORE:
			other(entry.id)


## A service that a feature added.
func other(id: StringName) -> Node:
	if not _others.has(id):
		_others[id] = _create(id)
	return _others[id]


func _create(id: StringName) -> Node:
	var entry: ExtensionEntry = Extensions.pick(&"services", id)
	if entry == null:
		push_error("No service is registered as %s" % id)
		return null
	var node: Node = entry.create() as Node
	node.name = String(id).to_pascal_case()
	add_child(node)
	return node
