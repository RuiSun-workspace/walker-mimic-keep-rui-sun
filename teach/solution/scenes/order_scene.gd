extends Scenario
## Exercise 4, decide then move. The agents use the TEST-ONLY AverageXBehaviour (move toward the
## other agents' average x), not seek or separation, so this scene does not depend on exercises 1-3.
## `layout` picks one; `reverse_child_order` (Scenario) runs the same layout in reversed child order.
##   ROW  - eight agents at uneven x.
##   PAIR - two agents 20 px apart.

enum Layout { ROW, PAIR }

const ROW_POINTS := [
	Vector2(300, 330), Vector2(360, 390), Vector2(470, 330), Vector2(520, 390),
	Vector2(700, 330), Vector2(790, 390), Vector2(860, 330), Vector2(980, 390),
]
const PAIR_POINTS := [Vector2(630, 360), Vector2(650, 360)]

@export var layout: Layout = Layout.ROW


func _place() -> void:
	coordinator.behaviour = AverageXBehaviour.new()
	var points: Array = ROW_POINTS if layout == Layout.ROW else PAIR_POINTS
	for p: Vector2 in points:
		spawn(p)
