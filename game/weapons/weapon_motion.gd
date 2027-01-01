class_name WeaponMotion
extends Node
## A visual follower of WeaponHands. No timers here can fire a shot or grant ammunition.

const LONG: Array[StringName] = [&"shotgun", &"rifle", &"crossbow"]

var _hands: WeaponHands
var _rig: ArtRig
var _kind: StringName
var _part: WeaponMechanism
var _mods: WeaponMods
var _held: Sprite2D
var _elapsed: float = 0.0
var _firing: bool = false
var _pump: bool = false
var _loading: float = 0.0
var _voice: int = AudioService.NO_VOICE
var _sound: StringName
var _cue: float
var _ready_to_throw: bool = false
var _released: float = 0.0


func _init(hands: WeaponHands, player: Node2D) -> void:
	_hands = hands
	_rig = player.get_node_or_null("Visual") as ArtRig
	# Specialised grips follow PlayerLook's general stance.
	process_priority = 1
	Events.combat.attack_started.connect(_club)
	_hands.fired.connect(_fire)


func equip() -> void:
	_lower_item()
	finish_loading()
	_firing = false
	_kind = &""
	if is_instance_valid(_part):
		_part.move(0)
		_part.queue_free()
	_part = null
	if is_instance_valid(_mods):
		_mods.hide()
		_mods.queue_free()
	_mods = null
	if is_instance_valid(_held):
		_held.hide()
		_held.queue_free()
	_held = null
	if _rig == null:
		return
	if _hands.weapon != null and _hands.weapon.def.is_gun():
		_kind = StringName(String(_hands.weapon.def.id).trim_prefix("weapon.").trim_suffix("_gun"))
	elif _hands.throwable != null:
		_held = Assets.sprite(_hands.throwable.picture)
		_held.scale *= _hands.throwable.picture_scale
		_held.name = "ReadyThrowable"
		_held.visible = _released <= 0
		_rig.socket(&"hand_r").add_child(_held)


func _process(delta: float) -> void:
	if _rig == null:
		return
	_released = maxf(0, _released - delta)
	if _held != null:
		_held.visible = _released == 0
		if not _hands.is_aiming:
			_lower_item()
		elif _held.visible and not _ready_to_throw and _can_gesture():
			_ready_to_throw = true
			_rig.play(&"throw_ready")
	if _hands.weapon == null:
		return
	if not is_instance_valid(_mods):
		# The hand is populated by the equipment event after this listener runs.
		var sprite := StringName(
			String(_hands.weapon.stack.item_id).replace("item.", "sprite.weapons.")
		)
		for child: Node in _rig.socket(&"hand_r").get_children():
			if (
				child is Sprite2D
				and not child.is_queued_for_deletion()
				and (child as Sprite2D).texture == Assets.texture(sprite)
			):
				if _kind != &"":
					_part = WeaponMechanism.new(child as Sprite2D, _kind)
				_mods = WeaponMods.new(child as Sprite2D, _part)
				_mods.follow(_hands)
				break
	if _kind == &"":
		return
	if (_hands.is_aiming or _loading > 0) and _kind in LONG:
		_rig.set_stance(&"aim_long")
	if _loading > 0 or _firing:
		_elapsed += delta
	if _firing and _kind == &"shotgun" and not _pump and _elapsed >= .48:
		_pump = true
		if _can_gesture():
			_rig.play(&"pump_shotgun")
	if _firing and _elapsed >= _hands.weapon.def.fire_seconds:
		_firing = false
	if is_instance_valid(_part):
		_part.move(_travel())


func _travel() -> float:
	if _loading > 0:
		var share := clampf(_elapsed / _loading, 0, 1)
		if _hands.is_jammed:
			return pulse(share, .14, .33, .51) + pulse(share, .51, .68, .84)
		match _kind:
			&"crossbow":
				return 1 - smoothstep(.35, .68, share)
			&"flare":
				return pulse(share, .04, .5, .9)
			_:
				return pulse(share, .67, .82, .97)
	return _shot_travel()


func _shot_travel() -> float:
	if _kind == &"crossbow" and _hands.weapon.loaded() == 0:
		return 1.0
	if not _firing:
		return 0
	match _kind:
		&"shotgun":
			return pulse(_elapsed, .48, .6, .77)
		&"rifle":
			return pulse(_elapsed, .16, .36, .53)
		&"pistol":
			return pulse(_elapsed, 0, .053, .138)
	return 0


static func pulse(time: float, start: float, peak: float, end: float) -> float:
	return smoothstep(start, peak, time) - smoothstep(peak, end, time)


func _fire() -> void:
	if _kind == &"":
		return
	_elapsed = 0
	_pump = false
	_firing = true
	_rig.play(StringName("fire_" + String(_kind)))


func _club(actor: Node, move: StringName) -> void:
	if _kind == &"" or actor != _rig.get_parent():
		return
	if (
		move
		in [
			MeleeMoveset.LIGHT,
			MeleeMoveset.LIGHT_FINISHER,
			MeleeMoveset.HEAVY,
			MeleeMoveset.CHARGED
		]
	):
		var moves := MeleeAttacker.of(actor).moveset
		_firing = false
		_rig.swing(
			&"gun_club", moves.number(move, "windup_seconds"), moves.seconds_after_blow(move)
		)


func _lower_item() -> void:
	if _ready_to_throw and _can_gesture():
		_rig.release()
	_ready_to_throw = false


func release_item(thrown: WeaponThrown) -> void:
	if _held == null:
		return
	_held.hide()
	_ready_to_throw = false
	_released = .45
	_rig.set_stance(&"")
	_rig.play(&"throw")
	_rig.advance(0)
	if thrown != null:
		thrown.show_launch_from(_held.global_position)


func load_round(seconds: float, sound: StringName) -> void:
	_firing = false
	_loading = seconds
	_elapsed = 0
	_sound = sound
	var audio := Assets.sound(sound)
	# The shotgun recording contains several shells. Use the first isolated click per shell.
	_cue = .18 if _kind == &"shotgun" else audio.get_length() if audio != null else seconds
	if _rig != null:
		var clip := &"clear_jam" if _hands.is_jammed else StringName("reload_" + String(_kind))
		_rig.play(clip, seconds)
	sync_sound(seconds)


func sync_sound(left: float) -> void:
	if _sound != &"" and left <= _cue:
		_voice = Services.audio.play_on(_sound, _hands)
		_sound = &""


func finish_loading() -> void:
	if _loading == 0:
		return
	_loading = 0
	_sound = &""
	Services.audio.stop(_voice)
	_voice = AudioService.NO_VOICE
	if _can_gesture():
		_rig.release()


func _can_gesture() -> bool:
	return (
		_rig != null
		and not CombatBody.of(_hands).is_staggered()
		and not MeleeAttacker.of(_hands).is_busy()
		and not HealthComponent.of(_hands).is_dead()
	)
