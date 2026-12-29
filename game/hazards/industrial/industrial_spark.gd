class_name IndustrialSpark
extends IndustrialThing
## A `power_spark circuit=<name>` marker: a torn cable that spits sparks while its circuit is
## fed, and sets off gas around it.

var circuit: StringName = &""

var _until_spark: float = 0.0


func map_setup(from: MapMarker) -> void:
	super(from)
	circuit = StringName(from.text("circuit"))


func _ready() -> void:
	show_sprite(&"sprite.stacks.cable_end", FLAT_Z)


func _physics_process(delta: float) -> void:
	if not plant.is_live(circuit):
		# The first one comes a moment after the switch.
		_until_spark = _tuning.number("power.spark_seconds")
		return
	_until_spark -= delta
	if _until_spark <= 0.0:
		_until_spark = _tuning.number("power.spark_seconds")
		Events.fx.effect_requested.emit(&"fx.sparks", global_position, level(), {})
		Services.audio.play_at(&"sfx.combat.hit_shock", global_position, level())
		IndustrialLeak.ignite_at(get_tree(), global_position, level())
