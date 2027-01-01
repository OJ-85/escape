class_name TorchLight
extends WorldLight
## The player's torch. Plugged into the `player` slot and switched with the `torch` action.

signal switched(is_on: bool)

## The warm light of an ordinary torch.
const COLOUR: Color = Color(1.0, 0.95, 0.84)

## Whether there is a torch to switch on. Whatever owns the torch as an item decides.
var available: bool = true:
	set(value):
		available = value or _is_lent
		if not available:
			switch(false)

## Asked just before the torch goes on, if set. Returns whether it may, such as with a full battery.
var may_light: Callable = Callable()

var _is_lent: bool = false
var _glow: PointLight2D = PointLight2D.new()


static func of(entity: Node) -> TorchLight:
	for light: Node in entity.find_children("*", "PointLight2D", true, false):
		if light is TorchLight:
			return light as TorchLight
	return null


func _ready() -> void:
	var tuning: TuningTable = Content.tuning(&"senses")
	radius_m = tuning.number("torch.radius_m")
	cone_degrees = tuning.number("torch.cone_degrees")
	edge_degrees = tuning.number("torch.edge_degrees")
	brightness = tuning.number("torch.brightness")
	carrier_exposure = tuning.number("torch.carrier_exposure")
	carrier = Components.entity_of(self)
	position.x = Units.m(tuning.number("torch.offset_m"))
	color = COLOUR
	# Use the measured glass only for the cone it was rendered for.
	if is_equal_approx(cone_degrees, 64.) and is_equal_approx(edge_degrees, 18.):
		fixture = &"sprite.fx.light_cone"
	enabled = false
	super()
	_add_glow(tuning)
	if DisplayServer.get_name() != "headless":
		add_child(TorchShaft.new())


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"torch"):
		switch(not enabled)


## Creatures also cast shadows in this beam, see CreatureShadows.
func _apply_level(level: Layers.Level) -> void:
	super(level)
	shadow_item_cull_mask |= CreatureShadows.LIGHT_BIT


func switch(on: bool) -> void:
	if on == enabled:
		return
	if on and not _is_lent and may_light.is_valid() and not may_light.call() as bool:
		return
	if on and not available:
		return
	enabled = on
	_glow.enabled = on
	switched.emit(on)


## Light without an item or a battery, for sandboxes, pictures and the console.
func lend(on: bool = true) -> void:
	_is_lent = on
	if on:
		available = true
	switch(on)


func set_colour(colour: Color) -> void:
	color = colour
	_glow.color = colour


## Light that spills back on the carrier. Only for the picture: `carrier_exposure` is its
## counterpart in the rules.
func _add_glow(tuning: TuningTable) -> void:
	_glow.texture = LightShape.texture(PI, 0.0)
	_glow.texture_scale = Units.m(tuning.number("torch.glow_m")) * 2.0 / LightShape.TEXTURE_SIZE
	_glow.height = HEIGHT
	_glow.energy = tuning.number("torch.glow")
	_glow.color = color
	_glow.position.x = -position.x
	_glow.enabled = enabled
	add_child(_glow)
	LevelBody.follow(
		self,
		func(level: Layers.Level) -> void: _glow.range_item_cull_mask = Layers.light_bit(level)
	)
