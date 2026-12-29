class_name MilitaryMine
extends Node2D
## A `mine` marker: a buried mine. Whoever steps on it hears it click and has a moment to get
## away. The Authority's own people know where their mines lie. With patience it can be disarmed.

enum State { BURIED, TRIGGERED, GONE }

const GROUP: StringName = &"military_mines"
const SCENE: String = "res://game/hazards/military/military_mine.tscn"

## While one blows up. They are built to survive each other, or one misstep would be the end.
static var _is_blasting: bool = false

var state: State = State.BURIED

var _fuse: float = 0.0
var _chance: float = 1.0
var _tuning: TuningTable = Content.tuning(&"military")

@onready var _trigger: Area2D = $Trigger
@onready var _interactable: Interactable = $Interactable
@onready var _saveable: Saveable = $Saveable


## One without a map.
static func create(save_id: StringName) -> MilitaryMine:
	var mine: MilitaryMine = (load(SCENE) as PackedScene).instantiate() as MilitaryMine
	(mine.get_node("Saveable") as Saveable).save_id = save_id
	return mine


func map_setup(marker: MapMarker) -> void:
	_chance = marker.props.get("chance", 1.0) as float


func _ready() -> void:
	# Decided by the seed, so that no two runs share a safe path.
	if Rng.fixed(&"mines", _saveable.save_id).randf() >= _chance:
		state = State.GONE
		queue_free()
		return
	add_to_group(GROUP)
	_interactable.hold_seconds = _tuning.number("mine.disarm_seconds")
	_interactable.condition = func(_actor: Node) -> bool: return state == State.BURIED
	_interactable.interacted.connect(disarm)
	($Hurtbox as Hurtbox).hurt.connect(_on_hurt)
	($Trigger/Shape as CollisionShape2D).shape = _circle(_tuning.number("mine.trigger_m"))
	LevelBody.follow(self, _apply_level)
	var picture: Sprite2D = Assets.sprite(&"sprite.buffer.mine")
	picture.light_mask = Layers.light_bit(level())
	add_child(picture)
	z_index = Layers.z_for(level()) - 12


func _physics_process(delta: float) -> void:
	if state == State.TRIGGERED:
		_fuse -= delta
		if _fuse <= 0.0:
			explode()
	elif state == State.BURIED:
		for body: Node2D in _trigger.get_overlapping_bodies():
			if sets_off(body):
				trigger(_tuning.number("mine.fuse_seconds"))
				return


func level() -> Layers.Level:
	return LevelBody.level_of(self)


## Whether somebody's weight sets it off. Drones fly, a jump goes over it, and nobody whom a
## story needs may be lost to a mine.
func sets_off(body: Node2D) -> bool:
	if body.is_in_group(Groups.PLAYER):
		var moves: TraversalComponent = TraversalComponent.of(body)
		return moves == null or not moves.is_moving()
	if body is Infected:
		return not HealthComponent.of(body).is_dead()
	return body is Human and (body as Human).team() != &"fca" and (body as Human).is_active()


func trigger(fuse_seconds: float) -> void:
	if state != State.BURIED:
		return
	state = State.TRIGGERED
	_fuse = fuse_seconds
	Services.audio.play_at(&"sfx.military.mine_click", global_position, level())


func explode() -> void:
	if state == State.GONE:
		return
	state = State.GONE
	_saveable.mark_destroyed()
	var blast: Dictionary = _tuning.table("mine.blast")
	Events.fx.effect_requested.emit(&"fx.weapons.explosion", global_position, level(), {})
	Events.fx.shake_requested.emit(0.7, 0.35)
	Services.audio.play_at(&"sfx.weapon.explosion", global_position, level())
	NoiseEmitter.of(self).emit_noise(&"noise.military.mine")
	_is_blasting = true
	WeaponBlast.hurt(
		self,
		global_position,
		level(),
		blast["radius_m"] as float,
		blast,
		blast["edge"] as float,
		null
	)
	_is_blasting = false
	MilitarySystem.note_blast(get_tree(), self)
	queue_free()


func disarm(actor: Node) -> void:
	if state != State.BURIED:
		return
	state = State.GONE
	_saveable.mark_destroyed()
	Services.audio.play_at(&"sfx.military.mine_disarmed", global_position, level())
	var parts: Dictionary = _tuning.table("mine.parts")
	for item: String in parts:
		var stack: ItemStack = ItemStack.create(StringName(item), int(parts[item] as float))
		var inventory: InventoryComponent = InventoryComponent.of(actor)
		var over: int = inventory.pick_up(stack) if inventory != null else stack.count
		if over > 0:
			var rest: ItemStack = ItemStack.create(StringName(item), over)
			ItemPickup.spawn(WorldRoot.current(get_tree()), rest, global_position, level())
	var system: MilitarySystem = MilitarySystem.current(get_tree())
	if system != null:
		system.mines_disarmed += 1
	queue_free()


## Nothing but whether it is still there, which the save knows by itself.
func save_state() -> Dictionary:
	return {}


func load_state(_state: Dictionary) -> void:
	pass


## A shot, a blow or a bomb.
func _on_hurt(_info: DamageInfo) -> void:
	if not _is_blasting:
		trigger(_tuning.number("mine.hit_seconds"))


func _apply_level(at: Layers.Level) -> void:
	_trigger.collision_mask = Layers.mask([Layers.Category.PLAYER, Layers.Category.NPC], at)


func _circle(radius_m: float) -> CircleShape2D:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = Units.m(radius_m)
	return circle
