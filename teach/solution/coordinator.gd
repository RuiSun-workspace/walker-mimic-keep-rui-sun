class_name Coordinator
extends Node
## Exercise 4: decide, then move. Once per physics tick this node
##   1. takes one snapshot of every agent (sorted by spawn index, so float sums do not depend on
##      child order),
##   2. decides every moving agent's new velocity from that snapshot only,
##   3. writes every new velocity and moves every agent.
## No agent moves before every agent has decided, so the result does not depend on child order.
## The decision itself is the `behaviour`'s; the movement is Agent.apply_move().

## What decides a velocity. The default is the steering one (seek + separation, combined, steered).
var behaviour: AgentBehaviour = SteeringBehaviour.new()

@onready var _agents_root: Node = $"../Agents"


func _physics_process(delta: float) -> void:
	var agents := _agents()
	agents.sort_custom(func(a: Agent, b: Agent) -> bool: return a.spawn_index < b.spawn_index)
	var n := agents.size()

	# 1. Snapshot.
	var snap := Snapshot.take(agents)

	# 2. Decide every new velocity from the snapshot only.
	var moving := PackedByteArray()
	var new_vel := PackedVector2Array()
	moving.resize(n)
	new_vel.resize(n)
	for i in n:
		if agents[i].is_moving():
			moving[i] = 1
			new_vel[i] = behaviour.decide(i, snap, delta)

	# 3. Write them all and move them all.
	for i in n:
		if moving[i] != 0:
			agents[i].velocity = new_vel[i]
			agents[i].apply_move(delta)


## Every agent under Agents, in child order.
func _agents() -> Array[Agent]:
	var out: Array[Agent] = []
	for c in _agents_root.get_children():
		var a := c as Agent
		if a != null:
			out.append(a)
	return out
