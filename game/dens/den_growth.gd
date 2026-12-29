class_name DenGrowth
extends DenThing
## A `den_growth` marker: Pale growth on the floor that gives bloom. At night there is more.
## A `den_heart` marker is the large one that holds the den together, and beats loud enough to
## be found in the dark. Cutting it breaks the den.

const GROUP: StringName = &"den_growths"

@export var is_heart: bool = false

var is_cut: bool = false

var _voice: int = AudioService.NO_VOICE
var _beat: float = 0.0
var _tuning: TuningTable = Content.tuning(&"dens")

@onready var _interactable: Interactable = $Interactable
@onready var _noise: NoiseEmitter = $NoiseEmitter


func _ready() -> void:
	add_to_group(GROUP)
	_interactable.prompt_key = &"dens.cut_heart" if is_heart else &"dens.harvest"
	_interactable.hold_seconds = _tuning.number("%s.hold_seconds" % _kind())
	_interactable.interacted.connect(cut)
	lie_flat()
	_refresh()


func _process(delta: float) -> void:
	if not is_heart or is_cut:
		return
	_beat = fposmod(_beat + delta / _tuning.number("heart.beat_seconds"), 1.0)
	scale = Vector2.ONE * (1.0 + 0.05 * exp(-_beat * 6.0))


func cut(actor: Node) -> void:
	if is_cut:
		return
	is_cut = true
	var count: int = _tuning.integer("%s.bloom" % _kind())
	if GameClock.is_night() and not is_heart:
		count += _tuning.integer("growth.more_at_night")
	var inventory: InventoryComponent = InventoryComponent.of(actor)
	var bloom: ItemStack = ItemStack.create(&"item.bloom", count)
	var over: int = inventory.pick_up(bloom) if inventory != null else count
	var level: Layers.Level = LevelBody.level_of(self)
	if over > 0:
		var rest: ItemStack = ItemStack.create(&"item.bloom", over)
		ItemPickup.spawn(WorldRoot.current(get_tree()), rest, global_position, level)
	Services.audio.play_at(&"sfx.dens.cut", global_position, level)
	_refresh()
	# First, so that the sound of the knife does not wake those that are about to die.
	if is_heart:
		den().break_den()
	_noise.emit_noise(&"noise.dens.cut")


func save_state() -> Dictionary:
	return {"cut": is_cut}


func load_state(state: Dictionary) -> void:
	is_cut = state["cut"] as bool
	_refresh()


func _refresh() -> void:
	_interactable.enabled = not is_cut
	if is_heart:
		show_sprite(&"sprite.dens.heart_cut" if is_cut else &"sprite.dens.heart")
	else:
		show_sprite(&"sprite.world.den_bloom_picked" if is_cut else &"sprite.world.den_bloom")
	if is_heart and not is_cut and _voice == AudioService.NO_VOICE:
		_voice = Services.audio.play_on(&"sfx.dens.heart", self)
	elif is_cut and _voice != AudioService.NO_VOICE:
		Services.audio.stop(_voice, 0.5)
		_voice = AudioService.NO_VOICE


func _kind() -> String:
	return "heart" if is_heart else "growth"
