class_name SteeringBehaviour
extends AgentBehaviour
## The default behaviour: seek the agent's goal, separate from its neighbours, combine the two, steer.
## Every step is a function in steering.gd.


func decide(i: int, snap: Snapshot, delta: float) -> Vector2:
	var p := snap.positions[i]
	var seek_velocity := Vector2.ZERO
	match snap.goals[i]:
		Agent.Goal.POINT:
			seek_velocity = Steering.seek(p, snap.targets[i], SteeringConfig.MAX_SPEED)
		Agent.Goal.WALL:
			seek_velocity = Steering.seek(p, Vector2(p.x, SteeringConfig.WALL_Y), SteeringConfig.MAX_SPEED)
	var push := Steering.separation(i, snap.positions, snap.spawn_indices, snap.at_wall, SteeringConfig.RADIUS)
	var desired := Steering.combine(seek_velocity, push, SteeringConfig.SEP_WEIGHT, SteeringConfig.MAX_SPEED)
	var v := Steering.steer(snap.velocities[i], desired, SteeringConfig.MAX_FORCE, SteeringConfig.MAX_SPEED, delta)
	if snap.goals[i] == Agent.Goal.WALL:
		v.y = maxf(v.y, 0.0)               # an agent walking to the wall never walks back up
	last_push[snap.spawn_indices[i]] = push
	return v
