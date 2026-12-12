class_name Coordinator
extends Node
## Exercise 4 - decide, then move. Once per physics tick this node gives every moving agent a new
## velocity and moves it. The decision itself is the `behaviour`'s; the movement is
## Agent.apply_move().
## Starter version: a one-pass loop that decides and moves each agent in turn, in child order.
## Rewrite _physics_process so that every agent's new velocity comes from the same state of the world,
## and the result does not depend on the agents' child order.

## What decides a velocity. The default is the steering one (seek + separation, combined, steered).
var behaviour: AgentBehaviour = SteeringBehaviour.new()

@onready var _agents_root: Node = $"../Agents"


func _physics_process(delta: float) -> void:
	var agents := _agents()
	for i in agents.size():
		if not agents[i].is_moving():
			continue
		var snap := Snapshot.take(agents)          # the world as it is right now
		agents[i].velocity = behaviour.decide(i, snap, delta)
		agents[i].apply_move(delta)


## Every agent under Agents, in child order.
func _agents() -> Array[Agent]:
	var out: Array[Agent] = []
	for c in _agents_root.get_children():
		var a := c as Agent
		if a != null:
			out.append(a)
	return out
