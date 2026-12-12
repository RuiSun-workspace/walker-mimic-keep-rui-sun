class_name Scenario
extends Node2D
## Base of every scene: the greybox background, the wall line (when the scene has one), a title, and
## spawn() with spawn indices in spawn order. Each scene places its layout (its consts) in _place().
## Scene tree: <root: Scenario> / Coordinator, Agents, Debug. The root's _physics_process runs before
## the Coordinator's in each tick.

const WALL_COLOR := Color(0.85, 0.75, 0.55)
const TEXT_COLOR := Color(0.85, 0.85, 0.85)

@export var title := ""
@export var show_wall := false
## Spawn the layout, then reverse the agents' child order (spawn indices unchanged). Set it before
## the scene enters the tree.
@export var reverse_child_order := false

var _next_spawn := 0

@onready var agents_root: Node2D = $Agents
@onready var coordinator: Coordinator = $Coordinator


func _ready() -> void:
	_place()
	if reverse_child_order:
		for c in agents_root.get_children():
			agents_root.move_child(c, 0)
	queue_redraw()


## Override: place the scene's layout with spawn().
func _place() -> void:
	pass


## Adds one agent under Agents and gives it the next spawn index. Scenes call it only while placing.
func spawn(pos: Vector2, goal: Agent.Goal = Agent.Goal.NONE, target := Vector2.ZERO,
		velocity := Vector2.ZERO) -> Agent:
	var a := Agent.new()
	a.position = pos
	a.goal = goal
	a.target = target
	a.velocity = velocity
	a.spawn_index = _next_spawn
	_next_spawn += 1
	agents_root.add_child(a)
	return a


func _draw() -> void:
	if show_wall:
		draw_line(Vector2(0.0, SteeringConfig.WALL_Y), Vector2(SteeringConfig.VIEW.x, SteeringConfig.WALL_Y),
				WALL_COLOR, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(16.0, 28.0), title + "    (F3: debug view)",
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, TEXT_COLOR)


## A small cross, for scenes that mark their targets.
func draw_cross(p: Vector2, color: Color) -> void:
	draw_line(p + Vector2(-6.0, -6.0), p + Vector2(6.0, 6.0), color, 2.0)
	draw_line(p + Vector2(-6.0, 6.0), p + Vector2(6.0, -6.0), color, 2.0)
