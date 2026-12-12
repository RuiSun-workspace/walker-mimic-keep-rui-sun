class_name Steering
## Steering behaviours (C. Reynolds, "Steering Behaviors For Autonomous Characters", GDC 1999).
## Pure functions: no state, no randomness, no scene access. The coordinator calls them once per
## moving agent per physics tick, from a snapshot taken before any agent moves.
## Exercises 1-3 are the four functions in this file.


## Exercise 1. Desired velocity toward `target` at `max_speed`. Zero when already on the target
## (Vector2.ZERO.normalized() is silently (0, 0), and dividing by a zero length gives NaN).
static func seek(position: Vector2, target: Vector2, max_speed: float) -> Vector2:
	var to_target := target - position
	if to_target == Vector2.ZERO:
		return Vector2.ZERO
	return to_target.normalized() * max_speed


## Exercise 2. Separation push for agent `me` from every other agent closer than `radius`: the sum
## of away x (radius - d) / radius, so each term is at most 1 and grows as the neighbour gets closer.
## - moving neighbour: `away` is the 2-D unit vector from the neighbour to `me`;
## - neighbour standing at the wall (at_wall[j] != 0): only the sideways part, (+-1, 0), so it never
##   pushes `me` upward (the challenge: pure 2-D separation strands agents above the wall);
## - no direction to take (same point, or straight above a wall-stander): the later spawn is pushed
##   right, the earlier left. Spawn order, not child order, so the result is order-independent.
## The arrays are parallel, one entry per agent, `me` included (skipped).
static func separation(me: int, positions: PackedVector2Array, spawn_indices: PackedInt32Array,
		at_wall: PackedByteArray, radius: float) -> Vector2:
	var push := Vector2.ZERO
	var p := positions[me]
	for j in positions.size():
		if j == me:
			continue
		var d := p - positions[j]
		var dist := d.length()
		if dist >= radius:
			continue
		var tie := Vector2(1.0 if _later(me, j, spawn_indices) else -1.0, 0.0)
		var away: Vector2
		if at_wall[j] != 0:
			away = Vector2(signf(d.x), 0.0) if d.x != 0.0 else tie
		else:
			away = d / dist if dist > 0.0 else tie
		push += away * ((radius - dist) / radius)
	return push


## Exercise 2. Weighted sum: seek (weight 1) plus separation scaled to velocity units
## (weight x max_speed), truncated to max_speed.
static func combine(seek_velocity: Vector2, separation_push: Vector2, weight: float, max_speed: float) -> Vector2:
	return (seek_velocity + separation_push * (weight * max_speed)).limit_length(max_speed)


## Exercise 3. One tick of steering: force = desired - velocity, truncated to max_force x delta; the
## new velocity is truncated to max_speed.
static func steer(velocity: Vector2, desired: Vector2, max_force: float, max_speed: float, delta: float) -> Vector2:
	var force := (desired - velocity).limit_length(max_force * delta)
	return (velocity + force).limit_length(max_speed)


static func _later(a: int, b: int, spawn_indices: PackedInt32Array) -> bool:
	if spawn_indices[a] != spawn_indices[b]:
		return spawn_indices[a] > spawn_indices[b]
	return a > b    # only for agents never given a spawn index (both -1)
