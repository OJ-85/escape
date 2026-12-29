extends Node
## Autoload `Events`: one signal bus per domain, such as Events.combat.
##
## A feature adds its own domain with a file in content/extensions/event_domains/.
## See docs/contracts/events.md.

var app: AppEvents = AppEvents.new()
var world: WorldEvents = WorldEvents.new()
var combat: CombatEvents = CombatEvents.new()
var player: PlayerEvents = PlayerEvents.new()
var senses: SensesEvents = SensesEvents.new()
var items: ItemEvents = ItemEvents.new()
var hideout: HideoutEvents = HideoutEvents.new()
var progress: ProgressEvents = ProgressEvents.new()
var ui: UiEvents = UiEvents.new()
var fx: FxEvents = FxEvents.new()

var _added: Dictionary[StringName, RefCounted] = {}


## A domain added by a feature. Cast it: `Events.domain(&"example") as ExampleEvents`.
func domain(id: StringName) -> RefCounted:
	if not _added.has(id):
		var entry: ExtensionEntry = Extensions.pick(&"event_domains", id)
		if entry == null:
			push_error("Unknown event domain: %s" % id)
			return null
		_added[id] = entry.create() as RefCounted
	return _added[id]
