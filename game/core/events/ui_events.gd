class_name UiEvents
extends RefCounted
## Requests to the interface. Anyone may emit them.

@warning_ignore_start("unused_signal")
signal toast_requested(text_key: StringName, params: Dictionary)
signal subtitle_requested(speaker_key: StringName, text_key: StringName, seconds: float)
## The player's current target, or null.
signal interact_target_changed(target: Interactable)
signal screen_opened(screen: StringName)
signal screen_closed(screen: StringName)
