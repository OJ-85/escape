class_name SignalFeed
extends Node2D
## Where the feed line meets the mast on the roof, a `signal_feed` on the map. When its breaker
## trips, somebody has to climb up and push it back in.

@onready var _interactable: Interactable = $Interactable
@onready var _pilot: WorldLight = $Pilot


func _ready() -> void:
	var picture: Sprite2D = Assets.sprite(&"sprite.world.breaker_box")
	picture.light_mask = Layers.light_bit(LevelBody.level_of(self))
	add_child(picture)
	move_child(picture, 0)
	_interactable.hold_seconds = Content.tuning(&"signal").number("feed.reset_seconds")
	_interactable.condition = func(_actor: Node) -> bool: return is_tripped()
	_interactable.interacted.connect(_on_interacted)


func _process(_delta: float) -> void:
	_pilot.enabled = is_tripped()


func is_tripped() -> bool:
	var system: SignalSystem = SignalSystem.current(get_tree())
	return system != null and system.is_siege() and not system.broadcast.is_feed_up


func _on_interacted(_actor: Node) -> void:
	SignalSystem.current(get_tree()).broadcast.reset_feed()
	Services.audio.play_at(&"sfx.signal.breaker", global_position, LevelBody.level_of(self))
	Events.ui.toast_requested.emit(&"signal.toast.feed_up", {})
