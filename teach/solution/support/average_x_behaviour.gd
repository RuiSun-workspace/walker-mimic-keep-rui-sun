class_name AverageXBehaviour
extends AgentBehaviour
## TEST-ONLY behaviour for exercise 4 (order_scene): move sideways toward the average x of all the
## other agents. It uses none of steering.gd, so the exercise 4 check does not depend on exercises 1-3.

const GAIN := 1.0                      # 1/s: velocity x = GAIN x (average x - own x)


func decide(i: int, snap: Snapshot, _delta: float) -> Vector2:
	var n := snap.positions.size()
	if n < 2:
		return Vector2.ZERO
	var sum := 0.0
	for j in n:
		if j != i:
			sum += snap.positions[j].x
	var average_x := sum / float(n - 1)
	return Vector2((average_x - snap.positions[i].x) * GAIN, 0.0).limit_length(SteeringConfig.MAX_SPEED)
