extends Node2D
## The debug view. Hidden by default; F3 (input action `toggle_ai_debug`) shows and hides it.
## READ ONLY: it never writes an agent, the Coordinator or the behaviour. It draws on the render clock
## (queue_redraw() in _process) from what the last physics tick decided.
##
## Per agent:
##   CYAN line    - the velocity, as a 1-second line: where the agent will be in 1 s.
##   ORANGE line  - the separation push of the last decision, drawn at max-speed scale: a push of
##                  length 1 draws as MAX_SPEED px. Only moving agents have one.
##   WHITE circle - the separation radius around a moving agent.
##   GREY circle  - the same radius around an agent standing at the wall.
## Agents, Debug and the scene root share one coordinate space (all at the origin).

const VELOCITY_COLOR := Color(0.25, 0.9, 1.0, 0.95)    # cyan
const PUSH_COLOR := Color(1.0, 0.55, 0.1, 0.95)        # orange
const RADIUS_COLOR := Color(1.0, 1.0, 1.0, 0.45)       # white, translucent
const WALL_RADIUS_COLOR := Color(0.6, 0.6, 0.6, 0.35)  # grey, translucent
const LINE_WIDTH := 2.0
const CIRCLE_POINTS := 48

@onready var _agents_root: Node2D = $"../Agents"
@onready var _coordinator: Coordinator = $"../Coordinator"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_ai_debug", false):     # pressed, not echo
		visible = not visible
		queue_redraw()


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var pushes: Dictionary = _coordinator.behaviour.last_push
	for c in _agents_root.get_children():
		var a := c as Agent
		if a == null:
			continue
		var p := to_local(a.global_position)
		if a.at_wall:
			draw_arc(p, SteeringConfig.RADIUS, 0.0, TAU, CIRCLE_POINTS, WALL_RADIUS_COLOR, 1.0, true)
			continue
		draw_arc(p, SteeringConfig.RADIUS, 0.0, TAU, CIRCLE_POINTS, RADIUS_COLOR, 1.0, true)
		if not a.is_moving():
			continue
		draw_line(p, p + a.velocity, VELOCITY_COLOR, LINE_WIDTH, true)
		if pushes.has(a.spawn_index):
			var push: Vector2 = pushes[a.spawn_index] * SteeringConfig.MAX_SPEED
			draw_line(p, p + push, PUSH_COLOR, LINE_WIDTH, true)
