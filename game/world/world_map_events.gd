class_name WorldMapEvents
extends RefCounted
## Events of the map: `Events.domain(&"world_map") as WorldMapEvents`.

@warning_ignore_start("unused_signal")
## A chunk is complete. Read `chunk.markers` for spawns, lights and other markers.
signal chunk_loaded(chunk: MapChunk)
## A chunk is about to leave. Its things still exist.
signal chunk_unloading(chunk: MapChunk)
## Someone tried a locked door. Whoever knows about keys may call `door.unlock()` right away.
signal unlock_requested(door: MapDoor, actor: Node)
signal door_broken(door: MapDoor)
signal window_smashed(window: MapWindow)
signal link_used(actor: Node, from: Layers.Level, to: Layers.Level)
