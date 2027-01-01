class_name HideoutTrap
extends HideoutFitting
## A trap on the ground. Everything that tells one trap from another is in its definition.
## Traps know their owner: only the infected set them off.

var uses_left: int = 0

var _coil: HideoutIndicators
var _cooldown: float = 0.0

@onready var _trigger: Area2D = $Trigger


func _ready() -> void:
	super()
	uses_left = def.uses
	LevelBody.follow(self, _apply_level)
	_refresh()


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	# Saves from before traps drew power only when they go off still hold a steady load.
	home().power.disconnect_load(load_id())
	if _coil != null:
		_coil.feed(delta, _cooldown <= 0. and is_ready())
	if _cooldown > 0.0 or not is_ready():
		return
	for body: Node2D in _trigger.get_overlapping_bodies():
		if _is_prey(body):
			go_off(body)
			return


## Whether it would act on the next infected.
func is_ready() -> bool:
	if def.uses > 0 and uses_left <= 0:
		return false
	return def.load_w <= 0.0 or home().power.can_pulse(def.load_w)


func go_off(victim: Node2D) -> void:
	_cooldown = def.cooldown_s
	if def.uses > 0:
		uses_left -= 1
	home().power.pulse(def.load_w, def.cooldown_s)
	var level: Layers.Level = LevelBody.level_of(self)
	Services.audio.play_at(def.sound, global_position, level)
	if def.effect != &"":
		Events.fx.effect_requested.emit(def.effect, global_position, level, {})
	var victims: Array[Node2D] = [victim]
	if def.burst_m > 0.0:
		victims = _prey_within(Units.m(def.burst_m))
	for prey: Node2D in victims:
		_harm(prey)
	if _coil != null:
		_coil.arc = .24
	_refresh(true)


## Makes a used trap ready again, for its material.
func rearm(actor: Node) -> bool:
	var inventory: InventoryComponent = InventoryComponent.of(actor)
	if inventory == null or not inventory.spend(def.rearm_item, def.rearm_count):
		var item: ItemDef = Content.items.get_def(def.rearm_item) as ItemDef
		var needs: Dictionary = {"count": def.rearm_count, "item": Localization.text(item.name_key)}
		Events.ui.toast_requested.emit(&"hideout.trap.needs", needs)
		return false
	uses_left = def.uses
	Services.audio.play_at(&"sfx.trap.rearm", global_position, LevelBody.level_of(self))
	_refresh()
	return true


func can_be_wrecked() -> bool:
	return uses_left > 0


## Set off by whoever walked over it, and has to be made ready again.
func wreck() -> void:
	uses_left = 0
	_refresh()


func save_state() -> Dictionary:
	var state: Dictionary = super()
	state["uses"] = uses_left
	return state


func load_state(state: Dictionary) -> void:
	super(state)
	uses_left = int(state["uses"] as float)
	_refresh()


func _on_interacted(actor: Node) -> void:
	if uses_left < def.uses:
		rearm(actor)
	else:
		take_down(actor)


func _harm(prey: Node2D) -> void:
	# Without a source, so that the infected does not take the trap for an enemy.
	var damage: float = def.damage * Content.tuning(&"hideout").number("trap.damage")
	var info: DamageInfo = DamageInfo.create(damage, def.damage_type, null, Groups.PLAYER)
	info.level = LevelBody.level_of(self)
	info.position = prey.global_position
	info.direction = global_position.direction_to(prey.global_position)
	HealthComponent.of(prey).apply_damage(info)
	var body: CombatBody = CombatBody.of(prey)
	if body != null and def.stagger_s > 0.0 and not HealthComponent.of(prey).is_dead():
		body.stagger(def.stagger_s)


func _prey_within(reach: float) -> Array[Node2D]:
	var result: Array[Node2D] = []
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var other: Node2D = node as Node2D
		if _is_prey(other) and other.global_position.distance_to(global_position) <= reach:
			result.append(other)
	return result


func _is_prey(body: Node2D) -> bool:
	return (
		body.is_in_group(Groups.INFECTED)
		and LevelBody.level_of(body) == LevelBody.level_of(self)
		and not HealthComponent.of(body).is_dead()
	)


func _refresh(spring: bool = false) -> void:
	if not is_node_ready():
		return
	# Respawn starts with the scene's default trap and then restores its type.
	if def.load_w > 0. and _coil == null:
		_coil = HideoutIndicators.new(HideoutIndicators.Kind.COIL)
		add_child(_coil)
	elif def.load_w <= 0. and _coil != null:
		_coil.free()
		_coil = null
	var is_spent: bool = def.uses > 0 and uses_left <= 0
	_show(def.sprite_spent if is_spent else def.sprite)
	var is_used: bool = uses_left < def.uses
	HideoutTrapLook.refresh(_visual, def_id, is_used, spring)
	_interactable.prompt_key = &"hideout.trap.rearm" if is_used else &"hideout.place.take_down"
	var time: String = "rearm_seconds" if is_used else "take_down_seconds"
	_interactable.hold_seconds = Content.tuning(&"hideout").number("place." + time)
	# Shared between instances of the scene, so each gets its own.
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = Units.m(def.trigger_m)
	($Trigger/Shape as CollisionShape2D).shape = circle


func _apply_level(level: Layers.Level) -> void:
	_trigger.collision_mask = Layers.bit(Layers.Category.NPC, level)
