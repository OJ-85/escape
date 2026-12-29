class_name HideoutSandbox
extends Sandbox
## A building to claim and hold, with a kit to do it. `besiege` stands in for the night
## director: it sends infected that know where the player is.

const SMELL_SECONDS: float = 2.0

@export var kit: Dictionary[StringName, int] = {}

var besiegers: Array[Infected] = []

var _until_smell: float = 0.0


func _ready() -> void:
	super()
	var inventory: InventoryComponent = InventoryComponent.of(player)
	for id: StringName in kit:
		inventory.give(ItemStack.create(id, kit[id]))
	WorldStreamer.current(get_tree()).load_now(player.global_position)


## Infected outside both doors, in turn.
func besiege(count: int, enemy: StringName = &"enemy.husk") -> void:
	Events.hideout.siege_started.emit(hideout().area.id)
	for index: int in count:
		var side: float = -1.0 if index % 2 == 0 else 1.0
		var row: float = floorf(index / 2.0)
		var at: Vector2 = Vector2(side * 112.0 + row * 28.0, 200.0 + row * 12.0)
		var system: InfectedSystem = InfectedSystem.current(get_tree())
		besiegers.append(system.spawn(enemy, at, Layers.Level.STREET))


func hideout() -> Hideout:
	return find_children("*", "Hideout", true, false)[0] as Hideout


func _physics_process(delta: float) -> void:
	_until_smell -= delta
	if _until_smell > 0.0 or besiegers.is_empty():
		return
	_until_smell = SMELL_SECONDS
	for node: Variant in besiegers:
		if not is_instance_valid(node) or HealthComponent.of(player).is_dead():
			continue
		var infected: Infected = node as Infected
		if (
			infected.state
			in [Infected.State.IDLE, Infected.State.INVESTIGATE, Infected.State.CHASE]
		):
			infected.perception.alert_to(player)
			if infected.state != Infected.State.CHASE:
				infected.set_state(Infected.State.CHASE)
