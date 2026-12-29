class_name UiSafeArea
extends RefCounted
## The parts of the screen that something else covers during play, such as the touch buttons of
## the browser version. The display keeps clear of them.

const MARGIN: float = 40.0

## Share of the height that is covered along the top.
static var top: float = 0.0
## Share of the width and the height that is covered in the lower right corner.
static var corner: Vector2 = Vector2.ZERO


static func cover(at_top: float, lower_right: Vector2) -> void:
	top = at_top
	corner = lower_right


## What is free within a control that covers the screen, with a margin around it. The corner is
## left out, because only what stands there has to move.
static func inside(screen: Control) -> Rect2:
	var from: Vector2 = Vector2(0.0, screen.size.y * top)
	return Rect2(from, screen.size - from).grow(-MARGIN)
