class_name MapWindow
extends MapThing
## A window. The frame blocks walking like any low obstacle. The glass can be smashed, by hand
## or by damage; until then nothing should climb through.

var is_smashed: bool = false

var _side: float = 1.0

@onready var _health: HealthComponent = $Health
@onready var _hurt_shape: CollisionShape2D = $Hurtbox/Shape
@onready var _noise: NoiseEmitter = $NoiseEmitter


func _ready() -> void:
	_health.max_health = tuning().number("window.health")
	_health.died.connect(_on_hit)
	interactable.hold_seconds = tuning().number("window.smash_seconds")
	super()


func _on_hit(info: DamageInfo) -> void:
	_side = ThingMotion.impact(visual, info.direction, info.source)
	smash()


func smash() -> void:
	if is_smashed:
		return
	is_smashed = true
	_noise.emit_noise(&"noise.world.glass")
	_refresh()
	ThingMotion.scatter(visual, &"sprite.world.shard", _side, 11)
	world_events().window_smashed.emit(self)


func save_state() -> Dictionary:
	return {"smashed": is_smashed}


func load_state(state: Dictionary) -> void:
	is_smashed = state["smashed"] as bool
	if not is_smashed:
		_health.revive(_health.max_health)
	_refresh()


func _on_interacted(actor: Node) -> void:
	_side = ThingMotion.impact(visual, Vector2.ZERO, actor)
	smash()


func _refresh() -> void:
	if not is_node_ready():
		return
	interactable.enabled = not is_smashed
	_hurt_shape.set_deferred("disabled", is_smashed)
	show_sprite(&"sprite.world.window_smashed" if is_smashed else &"sprite.world.window")
	if is_smashed:
		# The same fragments remain outside the frame after streaming or loading.
		for point: Vector2 in [Vector2(6, 19), Vector2(-7, 22), Vector2(2, -19), Vector2(-3, 17)]:
			var glass := ThingMotion.part(visual, &"sprite.world.shard", point)
			glass.rotation = point.x * 1.34
			glass.scale *= .76
