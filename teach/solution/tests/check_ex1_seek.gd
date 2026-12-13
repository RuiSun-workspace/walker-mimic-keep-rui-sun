extends SceneTree
## Exercise 1 check: seek. Runs scenes/seek_scene.tscn through the real physics loop and only reads
## the agent. Needs exercise 1 only: it passes with the starter's combine, steer and coordinator.
##   GODOT_PROJECT=teach/solution ./scripts/run-test.sh check_ex1_seek.gd 60
##
## For each target in seek_scene.TARGETS (set one after another by the scene):
##   - on the first tick, the agent moves toward the target;
##   - after 60 ticks it is closer to the target than where it started;
##   - its speed never exceeds MAX_SPEED;
##   - it stops on the target within (distance / MAX_SPEED + REACH_SLACK_S) seconds.
## Then, placed on its own target: its velocity stays zero and its position stays finite.
##
## Frame model: the scene is added at a physics_frame resume, before that tick's node step, so the
## next resume shows tick 1's result. The scenes have no random input; SEED fixes the global RNG anyway.

const SCENE := preload("res://scenes/seek_scene.tscn")
const SEEK := preload("res://scenes/seek_scene.gd")

const SEED := 7270
const SPEED_TOL := 1e-3                # px/s
const DIRECTION_COS := 0.99            # the first step must be within ~8 degrees of the target direction
const AWAY_TICKS := 60
const REACH_SLACK_S := 1.0             # s on top of distance / MAX_SPEED
const ON_TARGET_TICKS := 60

var passed := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(SEED)
	await _targets()
	await _on_target()
	print("RESULT check_ex1_seek: %d passed, %d failed" % [passed, failed])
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


func _tick_seconds() -> float:
	return 1.0 / float(Engine.physics_ticks_per_second)


func _targets() -> void:
	var dt := _tick_seconds()
	await physics_frame
	var scene: Node = SCENE.instantiate()
	root.add_child(scene)
	var agent: Agent = scene.agent
	var targets: Array = SEEK.TARGETS
	for k in targets.size():
		var target: Vector2 = targets[k]
		var from: Vector2 = SEEK.START if k == 0 else targets[k - 1]
		var label := "target %d %s from %s" % [k + 1, str(target), str(from)]
		var distance := from.distance_to(target)
		var allowed_s := distance / SteeringConfig.MAX_SPEED + REACH_SLACK_S
		var allowed_ticks := ceili(allowed_s / dt)

		# The first tick on this target.
		await physics_frame
		var ticks := 1
		var max_speed := agent.velocity.length()
		var finite := agent.position.is_finite()
		var step := agent.position - from
		var to_target := target - from
		var cos_angle := step.normalized().dot(to_target.normalized()) if step != Vector2.ZERO else 0.0
		var first_ok := step != Vector2.ZERO and step.is_finite() and cos_angle >= DIRECTION_COS
		var first_hint := ""
		if step == Vector2.ZERO:
			first_hint = ("agent did not move on the first tick; expected movement toward the target %s. "
					+ "seek may still return Vector2.ZERO.") % str(target)
		elif not step.is_finite():
			first_hint = "the agent's position is not a number after the first tick; seek may divide by a zero length."
		elif not first_ok:
			first_hint = ("agent moved away from the target on the first tick (its step %s points %.0f degrees "
					+ "off the direction to the target); expected movement toward the target. Check whether "
					+ "seek uses target - position instead of position - target.") % [
					str(step), rad_to_deg(acos(clampf(cos_angle, -1.0, 1.0)))]
		_check("%s: moves toward the target from the first tick" % label, first_ok,
				"first step %s, cos to the target direction %.4f, need >= %.2f" % [str(step), cos_angle, DIRECTION_COS],
				first_hint)

		# Run until it stops on the target, or the time runs out.
		var distance_at_away := -1.0
		while not agent.arrived and ticks < allowed_ticks:
			await physics_frame
			ticks += 1
			max_speed = maxf(max_speed, agent.velocity.length())
			finite = finite and agent.position.is_finite()
			if ticks == AWAY_TICKS:
				distance_at_away = agent.position.distance_to(target)
		if distance_at_away < 0.0:          # arrived before AWAY_TICKS
			distance_at_away = agent.position.distance_to(target)
		var away_hint := ("agent moved away from the target after %d ticks (%.1f px away, started %.1f px "
				+ "away); expected movement toward the target. Check whether seek uses target - position "
				+ "instead of position - target.") % [AWAY_TICKS, distance_at_away, distance]
		if distance_at_away == distance:
			away_hint = ("agent has not moved after %d ticks (still %.1f px from the target); expected "
					+ "movement toward the target. seek may still return Vector2.ZERO.") % [AWAY_TICKS, distance]
		_check("%s: closer to the target after %d ticks" % [label, AWAY_TICKS],
				distance_at_away < distance,
				"%.2f px from the target, started %.2f px away" % [distance_at_away, distance], away_hint)
		_check("%s: speed never exceeds %.0f px/s" % [label, SteeringConfig.MAX_SPEED],
				max_speed <= SteeringConfig.MAX_SPEED + SPEED_TOL and finite,
				"highest speed %.4f px/s; positions finite: %s" % [max_speed, finite],
				("speed reached %.2f px/s; the limit is %.0f px/s. seek's desired velocity must have length "
				+ "max_speed: a direction (length 1) times max_speed, not the raw distance to the target.")
				% [max_speed, SteeringConfig.MAX_SPEED])
		var reached := agent.arrived and agent.position == target
		_check("%s: reaches the target within %.2f s" % [label, allowed_s], reached,
				"%s after %.2f s, %.2f px from the target" % [
				"arrived" if reached else "not arrived", ticks * dt, agent.position.distance_to(target)],
				("agent did not reach the target %s within %.2f s (%.1f px left). It should travel straight "
				+ "there at %.0f px/s.") % [str(target), allowed_s, agent.position.distance_to(target),
				SteeringConfig.MAX_SPEED])
		if not reached:
			# Tryout A (2026-12-12): the old INFO line only stated the consequence and did not help find the cause.
			print(("INFO %s was not reached, so the later targets were not tested (the scene hands out the next "
					+ "target only on arrival). This is not a separate problem: fix the first FAIL above, then run "
					+ "the check again.") % label)
			break
	scene.queue_free()
	await process_frame


func _on_target() -> void:
	await physics_frame
	var scene: Node = SCENE.instantiate()
	scene.set("start_on_target", true)
	root.add_child(scene)
	var agent: Agent = scene.agent
	var max_speed := 0.0
	var finite := true
	var max_drift := 0.0
	for t in ON_TARGET_TICKS:
		await physics_frame
		var v := agent.velocity
		finite = finite and v.is_finite() and agent.position.is_finite()
		max_speed = maxf(max_speed, v.length()) if v.is_finite() else INF
		max_drift = maxf(max_drift, agent.position.distance_to(SEEK.START)) if agent.position.is_finite() else INF
	_check("placed on its target: velocity stays zero and the position stays finite",
			finite and max_speed == 0.0 and max_drift == 0.0,
			"over %d ticks: highest speed %s px/s, largest drift %s px, all finite: %s" % [
			ON_TARGET_TICKS, str(max_speed), str(max_drift), finite],
			("an agent placed on its target got velocity %s and position %s; expected zero velocity and "
			+ "finite coordinates. When target - position is (0, 0) there is no direction: dividing by its "
			+ "length gives NaN.") % [str(agent.velocity), str(agent.position)])
	scene.queue_free()
	await process_frame
