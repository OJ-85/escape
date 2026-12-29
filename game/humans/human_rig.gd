class_name HumanRig
extends ArtRig
## The player's rig in other clothes, with the postures of people who fight.


func dress(traits: HumanTraits) -> void:
	wear(traits.look)
	hold(&"hand_r", traits.holds)


## The posture that fits what the person is doing.
func show_mood(human: Human) -> void:
	match human.state:
		Human.State.SURRENDER:
			release()
			set_stance(&"surrender")
		Human.State.FIGHT when human.gun != null:
			set_stance(&"aim")
		_:
			set_stance(&"")
