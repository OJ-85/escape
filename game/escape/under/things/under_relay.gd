class_name UnderRelay
extends UnderThing
## An `under_relay section=<name>` marker: a hand crank that gives the lamps of its section some
## of their current back. It can be heard.

var section: StringName = &""

var _noise: NoiseEmitter = null


func map_setup(from: MapMarker) -> void:
	super(from)
	section = StringName(marker.text("section"))


func _ready() -> void:
	show_sprite(&"sprite.world.breaker_box")
	_noise = add_noise()
	var hold: float = Content.tuning(&"under").number("lamps.crank_seconds")
	var spot: Interactable = add_interactable(&"under.use.relay", hold, 0.8, Vector2.ZERO)
	spot.interacted.connect(func(_actor: Node) -> void: turn())


func turn() -> void:
	system().turn_relay(section)
	Services.audio.play_at(&"sfx.under.crank", global_position, level())
	Events.fx.effect_requested.emit(&"fx.sparks", global_position, level(), {})
	_noise.emit_noise(&"noise.under.crank")
