extends SceneTree
## Exercise 4 check: decide, then move. Runs scenes/order_scene.tscn through the real physics loop and
## only reads the agents. The scene uses the test-only AverageXBehaviour, not seek or separation, so
## this check depends on exercise 4 only.
##   GODOT_PROJECT=teach/solution ./scripts/run-test.sh check_ex4_order.gd 60
##
##   - ROW, run twice: in spawn order, and with the agents' child order reversed. Matched by spawn index,
##     the positions are exactly equal on every tick for COMPARE_TICKS ticks.
##   - ROW: the agents really moved (every agent at least MIN_MOVE_PX by the end).
##   - PAIR, two agents 20 px apart: after the first decision their speeds are exactly equal.
##
## Frame model: the scene is added at a physics_frame resume, before that tick's node step, so the
## next resume shows tick 1's result. The scenes have no random input; SEED fixes the global RNG anyway.

const SCENE := preload("res://scenes/order_scene.tscn")
const ORDER := preload("res://scenes/order_scene.gd")

const SEED := 7270
const COMPARE_TICKS := 120
const MIN_MOVE_PX := 1.0
const FIRST_DECISION_TICKS := 5
const ORDER_HINT := "An agent may be reading a neighbour that already moved this tick—snapshot first, then apply."

var passed := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(SEED)
	var forward: Array = await _record(false)
	var reversed: Array = await _record(true)
	_compare(forward, reversed)
	_moved(forward)
	await _pair()
	print("RESULT check_ex4_order: %d passed, %d failed" % [passed, failed])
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


func _start(layout: int, reverse: bool) -> Node:
	await physics_frame
	var scene: Node = SCENE.instantiate()
	scene.set("layout", layout)
	scene.set("reverse_child_order", reverse)
	root.add_child(scene)
	return scene


## The scene's agents, in spawn order.
func _agents(scene: Node) -> Array[Agent]:
	var out: Array[Agent] = []
	for c in scene.get_node("Agents").get_children():
		if c is Agent:
			out.append(c)
	out.sort_custom(func(a: Agent, b: Agent) -> bool: return a.spawn_index < b.spawn_index)
	return out


## Positions by spawn index: element 0 is the layout, element t is after tick t.
func _record(reverse: bool) -> Array:
	var scene: Node = await _start(ORDER.Layout.ROW, reverse)
	var agents := _agents(scene)
	var first_child: Agent = scene.get_node("Agents").get_child(0)
	print("INFO ROW %s: %d agents, first child is spawn #%d" % [
		"reversed child order" if reverse else "spawn order", agents.size(), first_child.spawn_index])
	var frames: Array = [_positions(agents)]
	for t in COMPARE_TICKS:
		await physics_frame
		frames.append(_positions(agents))
	scene.queue_free()
	await process_frame
	return frames


func _positions(agents: Array[Agent]) -> PackedVector2Array:
	var out := PackedVector2Array()
	for a in agents:
		out.append(a.position)
	return out


func _compare(forward: Array, reversed: Array) -> void:
	var bad_tick := -1
	var bad_spawn := -1
	var bad_px := 0.0
	for t in range(1, forward.size()):
		var f: PackedVector2Array = forward[t]
		var r: PackedVector2Array = reversed[t]
		for i in f.size():
			if f[i] != r[i]:
				bad_tick = t
				bad_spawn = i
				bad_px = f[i].distance_to(r[i])
				break
		if bad_tick >= 0:
			break
	_check("reversed child order gives exactly the same positions on every tick (%d ticks, matched by spawn index)"
			% COMPARE_TICKS, bad_tick < 0,
			"identical" if bad_tick < 0 else "first difference: spawn #%d at tick %d, %.6f px" % [
			bad_spawn, bad_tick, bad_px],
			"spawn #%d differs by %.2f px at tick %d after child order was reversed. %s" % [
			bad_spawn, bad_px, bad_tick, ORDER_HINT])


func _moved(forward: Array) -> void:
	var first: PackedVector2Array = forward[0]
	var last: PackedVector2Array = forward[forward.size() - 1]
	var least := INF
	var most := 0.0
	for i in first.size():
		var d := first[i].distance_to(last[i])
		least = minf(least, d)
		most = maxf(most, d)
	_check("the agents really moved (each at least %.0f px in %d ticks)" % [MIN_MOVE_PX, COMPARE_TICKS],
			least >= MIN_MOVE_PX, "least %.2f px, most %.2f px" % [least, most],
			("an agent moved only %.2f px in %d ticks. Every agent must get its new velocity and then be "
			+ "moved (Agent.apply_move) on every tick.") % [least, COMPARE_TICKS])


func _pair() -> void:
	var scene: Node = await _start(ORDER.Layout.PAIR, false)
	var agents := _agents(scene)
	var tick := -1
	for t in FIRST_DECISION_TICKS:
		await physics_frame
		if agents[0].velocity != Vector2.ZERO or agents[1].velocity != Vector2.ZERO:
			tick = t + 1
			break
	var a := agents[0].velocity.length()
	var b := agents[1].velocity.length()
	_check("pair 20 px apart: speeds exactly equal after the first decision", tick > 0 and a == b,
			"%s: %.9f and %.9f px/s" % [
			"after tick %d" % tick if tick > 0 else "no velocity after %d ticks" % FIRST_DECISION_TICKS, a, b],
			("two agents 20 px apart got speeds %.4f and %.4f px/s (difference %.4f); they are mirror images, "
			+ "so the speeds must be exactly equal. %s") % [a, b, absf(a - b), ORDER_HINT])
	scene.queue_free()
	await process_frame
