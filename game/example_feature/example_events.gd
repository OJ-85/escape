class_name ExampleEvents
extends RefCounted
## Events of the example feature: `Events.domain(&"example") as ExampleEvents`.

@warning_ignore_start("unused_signal")
signal beacon_switched(beacon: ExampleBeacon, lit: bool)
