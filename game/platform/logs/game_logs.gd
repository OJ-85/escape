class_name GameLogs
extends RefCounted
## Where the engine writes its logs. It keeps the last few and renames the older ones.

const SETTING: String = "debug/file_logging/log_path"


static func folder() -> String:
	return (ProjectSettings.get_setting(SETTING) as String).get_base_dir()


## False in the browser, which has no folder to open.
static func are_there() -> bool:
	return not OS.has_feature("web")


## The log of the time before this one, or empty.
static func previous(in_folder: String = folder()) -> String:
	var current: String = (ProjectSettings.get_setting(SETTING) as String).get_file()
	var newest: String = ""
	var newest_time: int = -1
	if not DirAccess.dir_exists_absolute(in_folder):
		return ""
	for file: String in DirAccess.get_files_at(in_folder):
		if file == current or file.get_extension() != "log":
			continue
		var time: int = FileAccess.get_modified_time(in_folder.path_join(file))
		# Files of the same second are told apart by the time in their name.
		if time > newest_time or (time == newest_time and file > newest):
			newest = file
			newest_time = time
	return newest


## What whoever reads a report wants to know first. No names and no paths.
static func details() -> String:
	var version: String = ProjectSettings.get_setting("application/config/version", "") as String
	return (
		"\n"
		. join(
			[
				"Escape %s" % (version if version != "" else "(no version)"),
				"Store: %s" % Services.platform.store_name(),
				"System: %s %s" % [OS.get_distribution_name(), OS.get_version()],
				"Processor: %s" % OS.get_processor_name(),
				"Graphics: %s" % RenderingServer.get_video_adapter_name(),
				"Driver: %s" % RenderingServer.get_video_adapter_api_version(),
				"Window: %s" % DisplayServer.window_get_size(),
			]
		)
	)


static func open(path: String) -> void:
	if DirAccess.make_dir_recursive_absolute(path) != OK:
		push_warning("There is no folder %s" % path)
	OS.shell_open(ProjectSettings.globalize_path(path))
