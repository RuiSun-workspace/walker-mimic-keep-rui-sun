extends SceneTree
## Exercise 3 check: the steering force and its two limits. Runs scenes/turn_scene.tscn through the
## real physics loop and only reads the agent: it starts moving right at MAX_SPEED, its target is to
## its left. Needs exercises 1-3 (seek points it at the target; with one agent, separation is zero and
## combine gives seek): it passes with the starter's coordinator.
##   GODOT_PROJECT=teach/solution ./scripts/run-test.sh check_ex3_steer.gd 60
##
## Every tick: speed <= MAX_SPEED, and the velocity changes by at most MAX_FORCE x delta (2 px/s at
## 60 Hz). The tick on which the agent stops on its target is left out of the second limit: stopping
## (velocity set to zero on arrival) is the movement rule in agent.gd, not steering.
## And the agent turns around and stops on its target within TURN_LIMIT_S.
##
## Frame model: the scene is added at a physics_frame resume, before that tick's node step, so the
## next resume shows tick 1's result. The scenes have no random input; SEED fixes the global RNG anyway.

const SCENE := preload("res://scenes/turn_scene.tscn")
const TURN := preload("res://scenes/turn_scene.gd")

const SEED := 7270
const TOL := 1e-3                      # px/s
const TURN_LIMIT_S := 6.0              # s; straight 180 px at 45 px/s is 4.0 s, plus slowing and turning
const LIMITS_HINT := "Subtract current velocity, apply max_force * delta, then cap final speed."

var passed := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(SEED)
	await _turn()
	print("RESULT check_ex3_steer: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _check(name: String, ok: bool, detail: String, hint: String = "") -> void:
	if ok:
		passed += 1
		print("PASS %s  (%s)" % [name, detail])
	else:
		failed += 1
		print("FAIL %s  (%s)" % [name, detail])
		if hint != "":
			print("     FAIL: %s" % hint)


func _turn() -> void:
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	var max_change := SteeringConfig.MAX_FORCE * dt
	var limit_ticks := ceili(TURN_LIMIT_S / dt - 1e-6)
	await physics_frame
	var scene: Node = SCENE.instantiate()
	root.add_child(scene)
	var agent: Agent
	for c in scene.get_node("Agents").get_children():
		agent = c as Agent
	var prev_v := TURN.START_VELOCITY
	var max_speed := 0.0
	var max_speed_tick := -1
	var max_dv := 0.0
	var max_dv_tick := -1
	var finite := true
	var leftmost_x := agent.position.x
	var rightmost_x := agent.position.x
	var ticks := 0
	while ticks < limit_ticks and not agent.arrived:
		await physics_frame
		ticks += 1
		var v := agent.velocity
		finite = finite and v.is_finite() and agent.position.is_finite()
		if not finite:
			break
		if v.length() > max_speed:
			max_speed = v.length()
			max_speed_tick = ticks
		if not agent.arrived:                      # the stopping tick is the movement rule, not steering
			var dv := (v - prev_v).length()
			if dv > max_dv:
				max_dv = dv
				max_dv_tick = ticks
		prev_v = v
		leftmost_x = minf(leftmost_x, agent.position.x)
		rightmost_x = maxf(rightmost_x, agent.position.x)
	var limits_msg := ("speed reached %.1f px/s and velocity changed %.1f px/s in one tick (tick %d); limits "
			+ "are %.0f and %.0f. %s") % [max_speed, max_dv, max_dv_tick, SteeringConfig.MAX_SPEED, max_change,
			LIMITS_HINT]
	_check("speed never exceeds %.0f px/s" % SteeringConfig.MAX_SPEED,
			finite and max_speed <= SteeringConfig.MAX_SPEED + TOL,
			"highest %.4f px/s at tick %d; all finite: %s" % [max_speed, max_speed_tick, finite], limits_msg)
	_check("velocity changes by at most %.0f px/s per tick (max_force %.0f px/s^2 x delta)" % [
			max_change, SteeringConfig.MAX_FORCE],
			finite and max_dv <= max_change + TOL,
			"largest change %.4f px/s at tick %d" % [max_dv, max_dv_tick], limits_msg)
	var reached := finite and agent.arrived and agent.position == TURN.TARGET
	var hint := ("the agent did not stop on its target %.0f px to its left within %.1f s (it got as far left "
			+ "as x %.1f; target x %.1f; velocity now %s). It must slow down, turn around and come back: "
			+ "every tick steer should move the velocity a little toward the desired velocity.") % [
			TURN.START.x - TURN.TARGET.x, TURN_LIMIT_S, leftmost_x, TURN.TARGET.x, str(agent.velocity)]
	if finite and agent.velocity == TURN.START_VELOCITY:
		hint += " The velocity never changed: steer may be returning the current velocity."
	_check("turns around and reaches its target within %.1f s" % TURN_LIMIT_S, reached,
			"%s after %.2f s; went right to x %.2f before turning" % [
			"arrived" if reached else "not arrived", ticks * dt, rightmost_x], hint)
	scene.queue_free()
	await process_frame
