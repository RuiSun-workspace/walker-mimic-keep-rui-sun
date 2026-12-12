extends Scenario
## The challenge, the wall: a row of agents standing at the wall line, and walkers dropped straight
## above some of them, walking down to the wall as the game's scarecrows do. Standers are spawned
## first, so each walker is the later spawn.

const STANDER_XS := [400.0, 520.0, 640.0, 760.0, 880.0]   # 120 px apart
const DROP_ON := [1, 2, 3]             # indices into STANDER_XS: a walker starts above each of these
const DROP_Y := 80.0                   # where a walker starts
const WALKER_VELOCITY := Vector2(0.0, SteeringConfig.MAX_SPEED)   # already walking down at full speed


func _place() -> void:
	for x: float in STANDER_XS:
		spawn(Vector2(x, SteeringConfig.WALL_Y), Agent.Goal.WALL)
	for i: int in DROP_ON:
		spawn(Vector2(STANDER_XS[i], DROP_Y), Agent.Goal.WALL, Vector2.ZERO, WALKER_VELOCITY)
