class_name Snapshot
extends RefCounted
## The state of every agent at one moment, as parallel arrays (one entry per agent, same order as the
## array of agents it was taken from). A behaviour decides from the Snapshot it is given.

var positions := PackedVector2Array()
var velocities := PackedVector2Array()
var spawn_indices := PackedInt32Array()
var at_wall := PackedByteArray()       # 1 = standing at the wall
var goals := PackedInt32Array()        # Agent.Goal
var targets := PackedVector2Array()    # used when the goal is POINT


## Copies the state of `agents` as it is now.
static func take(agents: Array[Agent]) -> Snapshot:
	var s := Snapshot.new()
	var n := agents.size()
	s.positions.resize(n)
	s.velocities.resize(n)
	s.spawn_indices.resize(n)
	s.at_wall.resize(n)
	s.goals.resize(n)
	s.targets.resize(n)
	for i in n:
		var a := agents[i]
		s.positions[i] = a.position
		s.velocities[i] = a.velocity
		s.spawn_indices[i] = a.spawn_index
		s.at_wall[i] = 1 if a.at_wall else 0
		s.goals[i] = a.goal
		s.targets[i] = a.target
	return s
