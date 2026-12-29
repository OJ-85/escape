class_name AirFlightSandbox
extends Node
## The flight of the Air route on its own. It starts again when it is over.

var layer: AirFlightLayer = null


func _ready() -> void:
	Rng.seed_run(1)
	GameFlow.force(GameFlow.State.PLAYING)
	_open()


func _open() -> void:
	layer = AirFlightLayer.new()
	layer.landed.connect(_on_landed)
	add_child(layer)


func _on_landed() -> void:
	layer.queue_free()
	_open()


## Goes straight to `metres` along the way, and then flies on for `seconds`.
func golden_setup(params: Dictionary) -> void:
	UiGallery.stretch(get_viewport())
	layer.show_now()
	var flight: AirFlight = layer.flight
	flight.at = Vector2(params.get("metres", 0.0) as float, params.get("side", 0.0) as float)
	flight.exposure = params.get("exposure", 0.0) as float
	for _step: int in roundi((params.get("seconds", 0.0) as float) * 60.0):
		flight.advance(1.0 / 60.0, Vector2.ZERO)
	if params.get("flare", false):
		flight.burn_flare()
