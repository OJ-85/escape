class_name FlowMachine
extends RefCounted
## Default settings for machines that need others than a desktop computer. They are defaults, so
## what the player chose still counts.

const SCALE: StringName = &"setting.interface.scale"
## With this, the smallest letters are 9 pixels high on a Steam Deck, as Valve asks for.
const HANDHELD: Dictionary[StringName, Variant] = {
	SCALE: 1.3,
	&"setting.video.shadows": "medium",
}
## Without a graphics card every pixel is drawn by the processor.
const SOFTWARE: Dictionary[StringName, Variant] = {
	&"setting.video.shadows": "low",
	&"setting.video.weather": "low",
	&"setting.video.resolution": "720",
}
## How the drivers that draw with the processor call themselves.
const SOFTWARE_NAMES: Array[String] = ["llvmpipe", "softpipe", "swiftshader", "basic render"]
## Browsers hide the name behind an extension.
const BROWSER_NAME: String = """(() => {
	const gl = document.createElement('canvas').getContext('webgl2');
	const names = gl && gl.getExtension('WEBGL_debug_renderer_info');
	const name = names ? gl.getParameter(names.UNMASKED_RENDERER_WEBGL) : '';
	gl?.getExtension('WEBGL_lose_context')?.loseContext();
	return name;
})()"""


## Before the settings are applied.
static func begin() -> void:
	if Services.platform.is_handheld():
		prefer(HANDHELD)
		# Its first screen must already show the buttons it has.
		UiService.current().use_gamepad(0)
	if draws_in_software(_graphics()):
		prefer(SOFTWARE)
		Events.app.flow_changed.connect(warn_in_play)


static func prefer(values: Dictionary[StringName, Variant]) -> void:
	for id: StringName in values:
		(Content.registry(&"settings").get_def(id) as SettingDef).default = values[id]


static func draws_in_software(graphics: String) -> bool:
	return SOFTWARE_NAMES.any(func(name: String) -> bool: return graphics.to_lower().contains(name))


static func _graphics() -> String:
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval(BROWSER_NAME))
	return RenderingServer.get_video_adapter_name()


## Notices belong to the display of the game, which the menu hides, so it waits for the first run.
static func warn_in_play(_from: StringName, to: StringName) -> void:
	if to != GameFlow.STATE_NAMES[GameFlow.State.PLAYING]:
		return
	Events.app.flow_changed.disconnect(warn_in_play)
	var is_web: bool = OS.has_feature("web")
	Events.ui.toast_requested.emit(
		&"flow.graphics.software_web" if is_web else &"flow.graphics.software", {}
	)
