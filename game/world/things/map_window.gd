class_name MapWindow
extends MapThing
## A window. The frame blocks walking like any low obstacle. The glass can be smashed, by hand
## or by damage; until then nothing should climb through.

var is_smashed: bool = false

@onready var _health: HealthComponent = $Health
@onready var _hurt_shape: CollisionShape2D = $Hurtbox/Shape
@onready var _noise: NoiseEmitter = $NoiseEmitter


func _ready() -> void:
	_health.max_health = tuning().number("window.health")
	_health.died.connect(func(_info: DamageInfo) -> void: smash())
	interactable.hold_seconds = tuning().number("window.smash_seconds")
	super()


func smash() -> void:
	if is_smashed:
		return
	is_smashed = true
	_noise.emit_noise(&"noise.world.glass")
	_refresh()
	world_events().window_smashed.emit(self)


func save_state() -> Dictionary:
	return {"smashed": is_smashed}


func load_state(state: Dictionary) -> void:
	is_smashed = state["smashed"] as bool
	if not is_smashed:
		_health.revive(_health.max_health)
	_refresh()


func _on_interacted(_actor: Node) -> void:
	smash()


func _refresh() -> void:
	if not is_node_ready():
		return
	interactable.enabled = not is_smashed
	_hurt_shape.set_deferred("disabled", is_smashed)
	show_sprite(&"sprite.world.window_smashed" if is_smashed else &"sprite.world.window")
