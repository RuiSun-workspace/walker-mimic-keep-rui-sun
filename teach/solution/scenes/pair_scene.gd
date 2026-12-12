extends Scenario
## Exercise 2, small cases. `layout` picks one; set it before the scene enters the tree.
##   PAIR                 - two agents 20 px apart side by side, no target.
##   SAME_POINT           - two agents on exactly the same point, no target.
##   SEEKER_AND_NEIGHBOUR - an agent with a point target straight below it, and a neighbour beside it
##                          with no target. Needs exercise 1 (seek) as well as exercise 2.

enum Layout { PAIR, SAME_POINT, SEEKER_AND_NEIGHBOUR }

const PAIR_POINTS := [Vector2(630, 360), Vector2(650, 360)]
const SAME_POINT_AT := Vector2(640, 360)
const SEEKER_START := Vector2(625, 200)
const SEEKER_TARGET := Vector2(625, 500)   # straight below SEEKER_START
const NEIGHBOUR_AT := Vector2(655, 200)    # 30 px to the seeker's right

@export var layout: Layout = Layout.PAIR


func _place() -> void:
	match layout:
		Layout.PAIR:
			for p: Vector2 in PAIR_POINTS:
				spawn(p)
		Layout.SAME_POINT:
			spawn(SAME_POINT_AT)
			spawn(SAME_POINT_AT)
		Layout.SEEKER_AND_NEIGHBOUR:
			spawn(SEEKER_START, Agent.Goal.POINT, SEEKER_TARGET)
			spawn(NEIGHBOUR_AT)


func _draw() -> void:
	super()
	if layout == Layout.SEEKER_AND_NEIGHBOUR:
		draw_cross(SEEKER_TARGET, WALL_COLOR)
