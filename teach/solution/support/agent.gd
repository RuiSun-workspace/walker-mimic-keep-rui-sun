class_name Agent
extends Node2D
## One agent, drawn as a circle. It holds its state; it does not decide and does not move on its own.
## The Coordinator writes `velocity` and calls apply_move() once per physics tick.

## What the agent is trying to reach.
##   NONE  - nothing: only separation moves it.
##   POINT - `target`; it stops on it once the target is within one step.
##   WALL  - the wall line straight below it (y = SteeringConfig.WALL_Y), as the game's scarecrows do;
##           it stops at the line and becomes `at_wall`.
enum Goal { NONE, POINT, WALL }

const BODY_RADIUS := 12.0
const MOVING_COLOR := Color(0.78, 0.82, 0.9)
const STOPPED_COLOR := Color(0.45, 0.75, 0.45)
const WALL_COLOR := Color(0.55, 0.55, 0.6)

var velocity := Vector2.ZERO           # px/s
var spawn_index := -1                  # set once when the scene spawns it; the tie-break
var goal: Goal = Goal.NONE
var target := Vector2.ZERO             # used when goal is POINT
var at_wall := false                   # a WALL agent standing on the wall line
var arrived := false                   # a POINT agent standing on its target


func _ready() -> void:
	at_wall = goal == Goal.WALL and position.y >= SteeringConfig.WALL_Y


## Gives the agent a new point target; it starts moving again.
func set_target(p: Vector2) -> void:
	goal = Goal.POINT
	target = p
	arrived = false
	queue_redraw()


## False once it has stopped (at the wall, or on its point target).
func is_moving() -> bool:
	return not at_wall and not arrived


## The movement method: one step of `velocity`, then the stopping rules. Called by the Coordinator.
func apply_move(delta: float) -> void:
	match goal:
		Goal.POINT:
			if position.distance_to(target) <= velocity.length() * delta:
				position = target
				velocity = Vector2.ZERO
				arrived = true
				queue_redraw()
			else:
				position += velocity * delta
		Goal.WALL:
			position.x += velocity.x * delta
			position.y = minf(position.y + velocity.y * delta, SteeringConfig.WALL_Y)
			if position.y >= SteeringConfig.WALL_Y:
				velocity = Vector2.ZERO
				at_wall = true
				queue_redraw()
		_:
			position += velocity * delta


func _draw() -> void:
	var color := MOVING_COLOR
	if at_wall:
		color = WALL_COLOR
	elif arrived:
		color = STOPPED_COLOR
	draw_circle(Vector2.ZERO, BODY_RADIUS, color)
