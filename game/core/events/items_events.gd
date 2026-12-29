class_name ItemEvents
extends RefCounted
## Inventory and equipment.

@warning_ignore_start("unused_signal")
signal picked_up(entity: Node, stack: ItemStack)
signal dropped(entity: Node, stack: ItemStack)
signal used(entity: Node, stack: ItemStack)
## The stack is null when the slot was emptied.
signal equipped(entity: Node, slot: StringName, stack: ItemStack)
signal container_opened(entity: Node, container: Node)
signal crafted(entity: Node, stack: ItemStack)
