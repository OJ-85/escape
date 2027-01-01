class_name HideoutGenerator
extends StaticBody2D
## A `generator` marker of a map. The machine that shows and works the power of its hideout,
## which goes on running in HideoutSystem when this node is unloaded.

const FUEL_ITEM: StringName = &"item.fuel"

var _hideout_id: StringName = &""
var _picture: Sprite2D
var _until_noise: float = 0.0
var _tuning: TuningTable = Content.tuning(&"hideout")

@onready var _switch: Interactable = $Switch
@onready var _gauge := HideoutIndicators.new(HideoutIndicators.Kind.ENGINE)
@onready var _tank: Interactable = $Tank
@onready var _noise: NoiseEmitter = $NoiseEmitter


func map_setup(marker: MapMarker) -> void:
	_hideout_id = HideoutArea.id_for(marker.location)


func _ready() -> void:
	_picture = Assets.sprite(&"sprite.world.generator")
	_picture.light_mask = Layers.light_bit(LevelBody.level_of(self))
	add_child(_picture)
	add_child(_gauge)
	_tank.hold_seconds = _tuning.number("generator.refuel_seconds")
	_tank.condition = _can_refuel
	_tank.interacted.connect(refuel)
	_switch.condition = func(_actor: Node) -> bool: return home().is_claimed
	_switch.interacted.connect(func(_actor: Node) -> void: switch())


func _physics_process(delta: float) -> void:
	var power: HideoutPower = home().power
	_switch.prompt_key = &"hideout.generator.stop" if power.is_on else &"hideout.generator.start"
	_gauge.engine(delta, power, _picture)
	_until_noise -= delta
	if power.is_powered() and _until_noise <= 0.0:
		_until_noise = _tuning.number("generator.noise_seconds")
		_noise.emit_noise(&"noise.generator")
		var level: Layers.Level = LevelBody.level_of(self)
		Services.audio.play_at(&"sfx.world.generator", global_position, level)


func home() -> HideoutState:
	return HideoutSystem.current(get_tree()).state_of(_hideout_id)


func switch() -> void:
	var power: HideoutPower = home().power
	if not power.is_on and power.fuel_l <= 0.0:
		Events.ui.toast_requested.emit(&"hideout.generator.empty", {})
		return
	power.switch(not power.is_on)
	var sound: StringName = &"sfx.hideout.generator_start"
	if not power.is_on:
		sound = &"sfx.hideout.generator_stop"
	Services.audio.play_at(sound, global_position, LevelBody.level_of(self))


## Pours in one can.
func refuel(actor: Node) -> void:
	if InventoryComponent.of(actor).spend(FUEL_ITEM, 1):
		home().power.add_fuel(_tuning.number("generator.can_l"))
		Services.audio.play_at(&"sfx.hideout.refuel", global_position, LevelBody.level_of(self))


## Only when a whole can fits, so that no fuel is wasted.
func _can_refuel(actor: Node) -> bool:
	var inventory: InventoryComponent = InventoryComponent.of(actor)
	var power: HideoutPower = home().power
	return (
		home().is_claimed
		and inventory != null
		and inventory.count_of(FUEL_ITEM) > 0
		and power.tank_l() - power.fuel_l >= _tuning.number("generator.can_l")
	)
