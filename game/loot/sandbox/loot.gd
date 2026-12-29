extends Sandbox
## Things to search, by day and by night. The one on the right has something only at night.

const CONTAINERS: Array[Dictionary] = [
	{"name": "Fridge", "kind": "fridge", "loot": &"loot.common.kitchen", "at": Vector2(-96, -64)},
	{"name": "Shelf", "kind": "shelf", "loot": &"loot.common.pharmacy", "at": Vector2(0, -64)},
	{"name": "Locker", "kind": "locker", "loot": &"loot.sandbox.guns", "at": Vector2(96, -64)},
	{"name": "Growth", "kind": "crate", "loot": &"loot.sandbox.night", "at": Vector2(160, 32)},
]


func _ready() -> void:
	super()
	for data: Dictionary in CONTAINERS:
		var id: StringName = StringName("sandbox.loot.%s" % (data["name"] as String).to_lower())
		var container: LootContainer = LootContainer.create(
			data["loot"] as StringName, data["kind"] as String, id
		)
		container.name = data["name"] as String
		world.spawn(container, data["at"] as Vector2, Layers.Level.STREET)
