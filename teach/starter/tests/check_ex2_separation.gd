extends SceneTree
## Exercise 2 check: separation, and combining it with seek by weight. Runs scenes/pair_scene.tscn
## (three layouts) and scenes/crowd_scene.tscn through the real physics loop and only reads the agents.
## Needs exercises 1 and 2: it passes with the starter's steer and coordinator. Only the last case
## (a seeker with a neighbour) uses exercise 1.
##   GODOT_PROJECT=teach/solution ./scripts/run-test.sh check_ex2_separation.gd 60
##
##   PAIR       - two agents 20 px apart, no target: after the first decision the left one moves left,
##                the right one right, equal in size within 10 %.
##   SAME_POINT - two agents on one point: at least SAME_POINT_MIN_PX apart after SAME_POINT_TICKS,
##                every position finite on every tick.
##   crowd      - twelve agents 10 px apart, no target: from CROWD_FROM_S to CROWD_UNTIL_S, no two are
##                closer than CROWD_MIN_PX.
##   SEEKER_AND_NEIGHBOUR - an agent with a target straight below and a neighbour to its right: after
##                its first decision it moves down and to the left at once.
##
## Frame model: the scene is added at a physics_frame resume, before that tick's node step, so the
## next resume shows tick 1's result. The scenes have no random input; SEED fixes the global RNG anyway.

const PAIR_SCENE := preload("res://scenes/pair_scene.tscn")
const PAIR := preload("res://scenes/pair_scene.gd")
const CROWD_SCENE := preload("res://scenes/crowd_scene.tscn")
const CROWD := preload("res://scenes/crowd_scene.gd")

const SEED := 7270
const FIRST_DECISION_TICKS := 5        # look this many ticks for the first non-zero velocity
const PAIR_EQUAL_TOL := 0.10           # 10 %
const SAME_POINT_TICKS := 60
const SAME_POINT_MIN_PX := 10.0
const CROWD_FROM_S := 3.0
const CROWD_UNTIL_S := 5.0
const CROWD_MIN_PX := 40.0
const SEPARATION_HINT := ("Separation may be zero or pointing toward the neighbour—check "
		+ "self_position - neighbour_position and the zero-distance tie-break.")

var passed := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(SEED)
	await _pair()
	await _same_point()
	await _crowd()
	await _seeker()
	print("RESULT check_ex2_separation: %d passed, %d failed" % [passed, failed])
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


func _start(packed: PackedScene, layout: int = -1) -> Node:
	await physics_frame
	var scene: Node = packed.instantiate()
	if layout >= 0:
		scene.set("layout", layout)
	root.add_child(scene)
	return scene


func _stop(scene: Node) -> void:
	scene.queue_free()
	await process_frame


## The scene's agents, in spawn order.
func _agents(scene: Node) -> Array[Agent]:
	var out: Array[Agent] = []
	for c in scene.get_node("Agents").get_children():
		if c is Agent:
			out.append(c)
	out.sort_custom(func(a: Agent, b: Agent) -> bool: return a.spawn_index < b.spawn_index)
	return out


## Waits for the first tick on which any agent's velocity is not zero; returns how many ticks it took,
## or -1 if none moved within FIRST_DECISION_TICKS.
func _first_decision(agents: Array[Agent]) -> int:
	for t in FIRST_DECISION_TICKS:
		await physics_frame
		for a in agents:
			if a.velocity != Vector2.ZERO:
				return t + 1
	return -1


func _pair() -> void:
	var scene: Node = await _start(PAIR_SCENE, PAIR.Layout.PAIR)
	var agents := _agents(scene)
	var left := agents[0]
	var right := agents[1]
	var tick: int = await _first_decision(agents)
	var lx := left.velocity.x
	var rx := right.velocity.x
	var bigger := maxf(absf(lx), absf(rx))
	var apart := lx < 0.0 and rx > 0.0
	var equal := bigger > 0.0 and absf(absf(lx) - absf(rx)) <= PAIR_EQUAL_TOL * bigger
	var where := "after tick %d" % tick if tick > 0 else "no velocity after %d ticks" % FIRST_DECISION_TICKS
	_check("pair 20 px apart: pushed apart sideways (left velocity.x < 0, right > 0)", apart,
			"%s: left %s, right %s" % [where, str(left.velocity), str(right.velocity)],
			("after the first decision the left agent's velocity.x is %.3f and the right one's %.3f; expected "
			+ "the left < 0 and the right > 0. %s") % [lx, rx, SEPARATION_HINT])
	_check("pair 20 px apart: the two sideways speeds are equal within %.0f %%" % (PAIR_EQUAL_TOL * 100.0),
			equal, "|left.x| %.4f, |right.x| %.4f" % [absf(lx), absf(rx)],
			("the two sideways speeds are %.3f and %.3f px/s; expected the same size within %.0f %%. Both "
			+ "agents are the same distance apart, so each should get the same push, in opposite directions.")
			% [absf(lx), absf(rx), PAIR_EQUAL_TOL * 100.0])
	await _stop(scene)


func _same_point() -> void:
	var scene: Node = await _start(PAIR_SCENE, PAIR.Layout.SAME_POINT)
	var agents := _agents(scene)
	var finite := true
	var first_bad := -1
	for t in SAME_POINT_TICKS:
		await physics_frame
		for a in agents:
			if not a.position.is_finite() and first_bad < 0:
				first_bad = t + 1
			finite = finite and a.position.is_finite()
	var gap := agents[0].position.distance_to(agents[1].position)
	_check("two agents on the same point: every position stays finite", finite,
			"positions %s, %s" % [str(agents[0].position), str(agents[1].position)],
			("an agent's position became NaN or infinite at tick %d. Two agents on the same point are 0 px "
			+ "apart: dividing by that distance gives NaN. %s") % [first_bad, SEPARATION_HINT])
	_check("two agents on the same point: at least %.0f px apart after %d ticks" % [SAME_POINT_MIN_PX, SAME_POINT_TICKS],
			finite and gap >= SAME_POINT_MIN_PX, "%.2f px apart" % gap,
			("two agents that start on the same point are still %.2f px apart after %d ticks; expected at "
			+ "least %.0f px. Their difference is (0, 0), which has no direction (normalising it gives "
			+ "(0, 0)), so the push between them is zero unless they are told apart. %s")
			% [gap, SAME_POINT_TICKS, SAME_POINT_MIN_PX, SEPARATION_HINT])
	await _stop(scene)


func _crowd() -> void:
	var dt := _tick_seconds()
	var scene: Node = await _start(CROWD_SCENE)
	var agents := _agents(scene)
	var from_tick := ceili(CROWD_FROM_S / dt - 1e-6)
	var until_tick := ceili(CROWD_UNTIL_S / dt - 1e-6)
	var closest := INF
	var closest_tick := -1
	var closest_pair := Vector2i(-1, -1)
	var finite := true
	for t in range(1, until_tick + 1):
		await physics_frame
		if t < from_tick:
			continue
		for i in agents.size():
			finite = finite and agents[i].position.is_finite()
			for j in range(i + 1, agents.size()):
				var d := agents[i].position.distance_to(agents[j].position)
				if not (d >= closest):       # also catches NaN
					closest = d
					closest_tick = t
					closest_pair = Vector2i(agents[i].spawn_index, agents[j].spawn_index)
	_check("crowd of %d, %.0f px apart: no pair closer than %.0f px from %.1f s to %.1f s" % [
			agents.size(), CROWD.GAP, CROWD_MIN_PX, CROWD_FROM_S, CROWD_UNTIL_S],
			finite and closest >= CROWD_MIN_PX,
			"closest pair %.2f px (spawn #%d and #%d at tick %d); all finite: %s" % [
			closest, closest_pair.x, closest_pair.y, closest_tick, finite],
			"closest pair is still %.1f px after %d ticks; expected at least %.0f px. %s" % [
			closest, closest_tick, CROWD_MIN_PX, SEPARATION_HINT])
	await _stop(scene)


func _seeker() -> void:
	var scene: Node = await _start(PAIR_SCENE, PAIR.Layout.SEEKER_AND_NEIGHBOUR)
	var agents := _agents(scene)
	var seeker := agents[0]                # spawned first; NEIGHBOUR_AT is to its right
	var tick: int = await _first_decision(agents)
	var v := seeker.velocity
	var where := "after tick %d" % tick if tick > 0 else "no velocity after %d ticks" % FIRST_DECISION_TICKS
	var hint := ("the agent with a target straight below and a neighbour %.0f px to its right has velocity "
			+ "%s; expected down (y > 0) and away from the neighbour (x < 0) at once: seek plus weighted "
			+ "separation.") % [PAIR.NEIGHBOUR_AT.x - PAIR.SEEKER_START.x, str(v)]
	if v.y <= 0.0:
		hint += " If the agent does not move down at all, finish exercise 1 first."
	elif v.x >= 0.0:
		hint += " It moves down but not sideways: combine may still ignore separation."
	_check("seeker with a neighbour beside it: moves down and sideways at once", v.y > 0.0 and v.x < 0.0,
			"%s: velocity %s" % [where, str(v)], hint)
	await _stop(scene)
