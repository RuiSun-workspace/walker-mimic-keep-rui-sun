extends Scenario
## Exercise 1, seek: one agent and targets in different directions, set one after another. When the
## agent stops on a target, this scene gives it the next one (before the Coordinator runs that tick).

const START := Vector2(640, 400)
const TARGETS := [Vector2(520, 280), Vector2(760, 280)]   # up-left of START, then right

## true = the agent is placed on its own target (START) and given no other. Set it before the scene
## enters the tree.
@export var start_on_target := false

var target_index := 0
var agent: Agent


func _place() -> void:
	agent = spawn(START, Agent.Goal.POINT, START if start_on_target else TARGETS[0])


func _physics_process(_delta: float) -> void:
	if start_on_target:
		return
	if agent.arrived and target_index + 1 < TARGETS.size():
		target_index += 1
		agent.set_target(TARGETS[target_index])


func _draw() -> void:
	super()
	for t: Vector2 in TARGETS:
		draw_cross(t, WALL_COLOR)
