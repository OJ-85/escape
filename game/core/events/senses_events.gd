class_name SensesEvents
extends RefCounted
## What can be seen and heard.

@warning_ignore_start("unused_signal")
## Emit through NoiseEmitter, not directly.
signal noise_emitted(noise: NoiseEvent)
## A character became aware of the player.
signal player_noticed(by: Node)
signal player_lost(by: Node)
