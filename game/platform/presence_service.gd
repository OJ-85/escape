class_name PresenceService
extends Node
## Tells friends at the store where the player is. Only the day and the region, never the story.

const MENU: StringName = &"presence.menu"
const BY_DAY: StringName = &"presence.day"
const BY_NIGHT: StringName = &"presence.night"
const ENDING: StringName = &"presence.ending"


func _ready() -> void:
	Events.app.flow_changed.connect(_update.unbind(2))
	Events.world.phase_changed.connect(_update.unbind(2))
	Events.world.day_started.connect(_update.unbind(1))


## The text key for this moment, or empty while nothing has changed, such as during loading.
static func text_now() -> StringName:
	match GameFlow.state:
		GameFlow.State.MENU:
			return MENU
		GameFlow.State.ENDING:
			return ENDING
		GameFlow.State.PLAYING:
			return BY_NIGHT if GameClock.is_night() else BY_DAY
	return &""


func _update() -> void:
	var text: StringName = text_now()
	if text in [BY_DAY, BY_NIGHT]:
		var region: StringName = RegionService.current().region_id
		# Sandboxes are nowhere.
		if region != &"":
			var facts: Dictionary = {
				"day": GameClock.day(), "region": RegionDef.find(region).name_key
			}
			Services.platform.set_presence(text, facts)
	elif text != &"":
		Services.platform.set_presence(text)
