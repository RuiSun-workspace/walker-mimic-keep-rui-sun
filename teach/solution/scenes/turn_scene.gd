extends Scenario
## Exercise 3, the steering force: one agent already moving right at full speed, with its target to its
## left. It has to slow down, turn around and come back.

const START := Vector2(700, 360)
const START_VELOCITY := Vector2(SteeringConfig.MAX_SPEED, 0.0)   # 45 px/s to the right
const TARGET := Vector2(520, 360)                                # 180 px to the left of START


func _place() -> void:
	spawn(START, Agent.Goal.POINT, TARGET, START_VELOCITY)


func _draw() -> void:
	super()
	draw_cross(TARGET, WALL_COLOR)
