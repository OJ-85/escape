class_name MeleeEvents
extends RefCounted
## What happens between two blows, for the interface and for sounds. The domain `melee`.

@warning_ignore_start("unused_signal")
## An attack was swallowed for lack of stamina.
signal refused(entity: Node)
## A guard went up just in time.
signal parried(entity: Node, attacker: Node)
