class_name RegionEvents
extends RefCounted
## Events of the regions: `Events.domain(&"regions") as RegionEvents`.

@warning_ignore_start("unused_signal")
## A region is open and the player stands in it.
signal region_entered(region_id: StringName)
## A story gate has opened a crossing for good.
signal crossing_opened(crossing_id: StringName)
