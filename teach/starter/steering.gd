class_name Steering
## Steering behaviours (C. Reynolds, "Steering Behaviors For Autonomous Characters", GDC 1999).
## Pure functions: no state, no randomness, no scene access. The coordinator calls them once per
## moving agent per physics tick.
## Exercises 1-3 are the four functions in this file. Each one below is a starter version that runs
## but does not do the job yet. Keep every signature as it is.


## Exercise 1 - seek. Write the desired velocity of an agent at `position` that wants to reach
## `target`, never faster than `max_speed`. Also handle an agent that is already on its target.
## Starter version: no desired velocity at all.
static func seek(position: Vector2, target: Vector2, max_speed: float) -> Vector2:
	return Vector2.ZERO


## Exercise 2 - separation. Write the push that keeps agent `me` away from every other agent closer
## than `radius`: away from each neighbour, stronger the closer it is. Two agents on exactly the same
## point must still separate; `spawn_indices` is there to tell them apart.
## The arrays are parallel, one entry per agent, `me` included. `at_wall` (1 = standing at the wall)
## is for the tutorial's challenge; exercise 2 does not need it.
## Starter version: no push at all.
static func separation(me: int, positions: PackedVector2Array, spawn_indices: PackedInt32Array,
		at_wall: PackedByteArray, radius: float) -> Vector2:
	return Vector2.ZERO


## Exercise 2 - combine. Write the desired velocity made from `seek_velocity` and `separation_push`,
## with separation weighted by `weight`, never faster than `max_speed`.
## Starter version: seek alone; separation is ignored.
static func combine(seek_velocity: Vector2, separation_push: Vector2, weight: float, max_speed: float) -> Vector2:
	return seek_velocity


## Exercise 3 - steer. Write the agent's velocity after one physics tick of `delta` seconds, turning
## from `velocity` toward `desired`, within `max_force` (px/s^2) and `max_speed` (px/s).
## Starter version: the velocity jumps to `desired` at once, with no limits.
static func steer(velocity: Vector2, desired: Vector2, max_force: float, max_speed: float, delta: float) -> Vector2:
	return desired
