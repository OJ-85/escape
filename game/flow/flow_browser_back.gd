class_name FlowBrowserBack
extends Node
## Tells the page of the browser version when a screen shows no way back of its own, so that
## the page shows one. Only for touch screens.

var _is_needed: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	var needed: bool = is_needed(get_tree())
	if needed != _is_needed:
		_is_needed = needed
		JavaScriptBridge.eval("window.escapeNeedsBack?.(%s)" % ("true" if needed else "false"))


static func is_needed(tree: SceneTree) -> bool:
	if GameFlow.state in [GameFlow.State.PLAYING, GameFlow.State.LOADING]:
		return false
	return not tree.get_nodes_in_group(UiPrompt.WAY_BACK).any(
		func(node: Node) -> bool: return (node as CanvasItem).is_visible_in_tree()
	)
