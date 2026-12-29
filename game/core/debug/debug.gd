extends CanvasLayer
## Autoload `Debug`: the console, cheat commands and overlays. Off in release builds unless
## the game is started with `-- --debug-tools`. See docs/contracts/debug.md.

const LAYER: int = 120

var enabled: bool = false

var _commands: Dictionary[StringName, DebugCommand] = {}
var _overlays: Dictionary[StringName, CanvasItem] = {}
## Keeps the scripts alive, because a Callable does not hold its object.
var _command_scripts: Array[Object] = []
var _overlay_host: Control = null
var _console: DebugConsole = null


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	enabled = OS.is_debug_build() or "--debug-tools" in OS.get_cmdline_user_args()
	if not enabled:
		return
	_overlay_host = Control.new()
	_overlay_host.name = "Overlays"
	_overlay_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay_host)
	_console = DebugConsole.new()
	_console.visible = false
	add_child(_console)
	register(&"help", "help", "List every command", _help)
	register(&"overlay", "overlay [id]", "Toggle an overlay, or list them", _overlay)
	for entry: ExtensionEntry in Extensions.entries(&"debug_commands"):
		_command_scripts.append(entry.create())


func _input(event: InputEvent) -> void:
	if enabled and event.is_action_pressed(&"debug_console"):
		_console.toggle()
		get_viewport().set_input_as_handled()


## Adds a command. Call it from a script in the `debug_commands` slot.
func register(command: StringName, usage: String, help: String, run: Callable) -> void:
	var entry: DebugCommand = DebugCommand.new()
	entry.usage = usage
	entry.help = help
	entry.run = run
	_commands[command] = entry


## Runs one console line and returns the reply. Tests and bots use this too.
func execute(line: String) -> String:
	var words: PackedStringArray = line.strip_edges().split(" ", false)
	if words.is_empty():
		return ""
	var command: DebugCommand = _commands.get(StringName(words[0]))
	if command == null:
		return "Unknown command: %s. Try help." % words[0]
	return command.run.call(words.slice(1)) as String


func _help(_words: PackedStringArray) -> String:
	var lines: PackedStringArray = []
	for command: DebugCommand in _commands.values():
		lines.append("%s  -  %s" % [command.usage, command.help])
	lines.sort()
	return "\n".join(lines)


## Overlays are created on first use, so unused ones cost nothing.
func _overlay(words: PackedStringArray) -> String:
	if words.is_empty():
		var names: PackedStringArray = []
		for entry: ExtensionEntry in Extensions.entries(&"debug_overlays"):
			names.append(entry.id)
		return "Overlays: " + ", ".join(names)
	var id: StringName = StringName(words[0])
	if not _overlays.has(id):
		var entry: ExtensionEntry = Extensions.pick(&"debug_overlays", id)
		if entry == null:
			return "Unknown overlay: %s" % id
		_overlays[id] = entry.create() as CanvasItem
		_overlay_host.add_child(_overlays[id])
		return "%s on" % id
	_overlays[id].visible = not _overlays[id].visible
	return "%s %s" % [id, "on" if _overlays[id].visible else "off"]
