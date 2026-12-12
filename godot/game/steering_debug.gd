extends Node2D
## A9 steering debug view (CHANGE-BRIEF.md §4.0 "World/SteeringDebug", R11). The last child of World
## in main.tscn, hidden by default, PROCESS_MODE_ALWAYS so F3 still works while the tree is paused or
## after game over disables World (evidence/a9-probes/summary.md §8). F3 (`toggle_ai_debug`) flips
## `visible`; that is the only input it handles and the only property it writes (its own).
## READ ONLY: it never writes a scarecrow, CrowdSteering, Main or any other node's state. It draws on
## the render clock (queue_redraw() in _process) from what the physics tick last decided.
##
## What it draws, per live scarecrow (colours, for the README and the film):
##   CYAN line         - the velocity, as a 1-second line: where the scarecrow will be in 1 s.
##   ORANGE line       - the separation push from CrowdSteering.last_push, scaled to velocity units
##                       as combine() scales it (push x STEER_SEP_WEIGHT x SCARECROW_SPEED), as a
##                       1-second line. Only walking scarecrows have one.
##   WHITE circle      - the separation radius STEER_RADIUS around a walking scarecrow.
##   GREY circle       - the same radius around a scarecrow standing at the wall (it pushes only
##                       sideways and no longer moves, so no velocity line is drawn for it).

const VELOCITY_COLOR := Color(0.25, 0.9, 1.0, 0.95)    # cyan
const PUSH_COLOR := Color(1.0, 0.55, 0.1, 0.95)        # orange
const RADIUS_COLOR := Color(1.0, 1.0, 1.0, 0.45)       # white, translucent
const WALL_RADIUS_COLOR := Color(0.6, 0.6, 0.6, 0.35)  # grey, translucent
const LINE_WIDTH := 2.0
const CIRCLE_POINTS := 48

@onready var _enemies: Node2D = $"../Enemies"
@onready var _steering: Node = $"../CrowdSteering"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_ai_debug", false):     # pressed, not echo
		visible = not visible
		queue_redraw()


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var pushes: Dictionary = _steering.last_push
	var xform := _enemies.global_transform               # velocity and push live in Enemies' space
	for c in _enemies.get_children():
		var s := c as Scarecrow
		if s == null or s.is_dead() or s.is_queued_for_deletion():
			continue
		var g := s.global_position
		var p := to_local(g)
		if s.at_wall:
			draw_arc(p, Tuning.STEER_RADIUS, 0.0, TAU, CIRCLE_POINTS, WALL_RADIUS_COLOR, 1.0, true)
			continue
		draw_arc(p, Tuning.STEER_RADIUS, 0.0, TAU, CIRCLE_POINTS, RADIUS_COLOR, 1.0, true)
		draw_line(p, to_local(g + xform.basis_xform(s.velocity)), VELOCITY_COLOR, LINE_WIDTH, true)
		var id := s.get_instance_id()
		if pushes.has(id):
			var push: Vector2 = pushes[id] * (Tuning.STEER_SEP_WEIGHT * Tuning.SCARECROW_SPEED)
			draw_line(p, to_local(g + xform.basis_xform(push)), PUSH_COLOR, LINE_WIDTH, true)
