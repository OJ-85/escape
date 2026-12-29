class_name HumanTorch
extends WorldLight
## A torch that somebody carries and switches on by themselves when it is dark. It lights
## whoever stands in its beam, which is what gives the player away, and its carrier too.

var _until_check: float = 0.0
var _tuning: TuningTable = Content.tuning(&"humans")


func _ready() -> void:
	radius_m = _tuning.number("torch.radius_m")
	cone_degrees = _tuning.number("torch.cone_degrees")
	brightness = _tuning.number("torch.brightness")
	carrier_exposure = _tuning.number("torch.carrier_exposure")
	carrier = Components.entity_of(self)
	position.x = Units.m(_tuning.number("torch.offset_m"))
	color = Color(0.9, 0.95, 1.0)
	enabled = false
	super()


func _physics_process(delta: float) -> void:
	_until_check -= delta
	if _until_check > 0.0:
		return
	_until_check = _tuning.number("torch.check_seconds")
	var lighting: LightingSystem = LightingSystem.current(get_tree())
	var health: HealthComponent = HealthComponent.of(self)
	var around: float = lighting.ambient_exposure(global_position, LevelBody.level_of(self))
	enabled = around < _tuning.number("torch.on_below") and not health.is_dead()
