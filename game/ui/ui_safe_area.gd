class_name UiSafeArea
extends RefCounted
## The parts of the screen that something else covers during play, such as the touch buttons of
## the browser version. The display keeps clear of them.

const MARGIN: float = 40.0

## Share of the height that is covered along the top.
static var top: float = 0.0
## Share of the width and the height that is covered in the lower right corner.
static var corner: Vector2 = Vector2.ZERO
## The same in the lower left corner.
static var left_corner: Vector2 = Vector2.ZERO


static func cover(at_top: float, lower_right: Vector2, lower_left: Vector2 = Vector2.ZERO) -> void:
	top = at_top
	corner = lower_right
	left_corner = lower_left


## Moves something at the bottom of a screen of this size clear of both corners: to the left if
## there is room, or else up.
static func clear_of_corners(box: Rect2, screen: Vector2) -> Rect2:
	var right: Rect2 = Rect2(screen * (Vector2.ONE - corner), screen * corner)
	var left: Rect2 = Rect2(0.0, screen.y * (1.0 - left_corner.y), 0.0, 0.0)
	left.size = screen * left_corner
	if box.intersects(right):
		box.position.x = maxf(right.position.x - box.size.x, MARGIN)
	for covered: Rect2 in [left, right]:
		if box.intersects(covered):
			box.position.y = covered.position.y - box.size.y
	return box


## What is free within a control that covers the screen, with a margin around it. The corner is
## left out, because only what stands there has to move.
static func inside(screen: Control) -> Rect2:
	var from: Vector2 = Vector2(0.0, screen.size.y * top)
	return Rect2(from, screen.size - from).grow(-MARGIN)
