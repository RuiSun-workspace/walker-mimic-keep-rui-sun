extends SceneTree
## The challenge check (optional, not one of the four exercises): the wall. Runs scenes/wall_scene.tscn
## through the real physics loop and only reads the agents. Needs exercises 1-3 and the challenge.
##   GODOT_PROJECT=teach/solution ./scripts/run-test.sh check_challenge_wall.gd 60
##
##   - the agents standing at the wall never move;
##   - a walker never moves up, and every position stays finite;
##   - every walker reaches the wall within WALL_BY_S;
##   - each walker lands at least MIN_ASIDE_PX to the side of the stander it was dropped on.
##
## Frame model: the scene is added at a physics_frame resume, before that tick's node step, so the
## next resume shows tick 1's result. The scenes have no random input; SEED fixes the global RNG anyway.

const SCENE := preload("res://scenes/wall_scene.tscn")
const WALL := preload("res://scenes/wall_scene.gd")

const SEED := 7270
const WALL_BY_S := 15.0                # s; straight down from DROP_Y to the wall is 10 s at 45 px/s
const MIN_ASIDE_PX := 35.0

var passed := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(SEED)
	await _wall()
	print("RESULT check_challenge_wall: %d passed, %d failed" % [passed, failed])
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


func _wall() -> void:
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	var limit_ticks := ceili(WALL_BY_S / dt - 1e-6)
	await physics_frame
	var scene: Node = SCENE.instantiate()
	root.add_child(scene)
	var agents: Array[Agent] = []
	for c in scene.get_node("Agents").get_children():
		if c is Agent:
			agents.append(c)
	agents.sort_custom(func(a: Agent, b: Agent) -> bool: return a.spawn_index < b.spawn_index)
	var n_standers: int = WALL.STANDER_XS.size()
	var standers := agents.slice(0, n_standers)
	var walkers := agents.slice(n_standers)
	var stander_start := PackedVector2Array()
	for s in standers:
		stander_start.append(s.position)
	var prev_y := PackedFloat64Array()
	for w in walkers:
		prev_y.append(w.position.y)
	var stander_moved := 0.0
	var went_up := 0.0
	var went_up_spawn := -1
	var finite := true
	var landed_tick := PackedInt32Array()
	landed_tick.resize(walkers.size())
	landed_tick.fill(-1)
	var ticks := 0
	while ticks < limit_ticks:
		await physics_frame
		ticks += 1
		for i in standers.size():
			stander_moved = maxf(stander_moved, standers[i].position.distance_to(stander_start[i]))
		var all_landed := true
		for i in walkers.size():
			var w: Agent = walkers[i]
			finite = finite and w.position.is_finite()
			if prev_y[i] - w.position.y > went_up:
				went_up = prev_y[i] - w.position.y
				went_up_spawn = w.spawn_index
			prev_y[i] = w.position.y
			if w.at_wall and landed_tick[i] < 0:
				landed_tick[i] = ticks
			all_landed = all_landed and w.at_wall
		if all_landed:
			break
	_check("agents standing at the wall never move", stander_moved == 0.0,
			"largest move %.4f px" % stander_moved)
	_check("no walker ever moves up; all positions finite", went_up <= 0.0 and finite,
			"largest upward step %.6f px (spawn #%d); finite: %s" % [went_up, went_up_spawn, finite])
	var stuck := []
	for i in walkers.size():
		var w: Agent = walkers[i]
		var below_x: float = WALL.STANDER_XS[WALL.DROP_ON[i]]
		var label := "walker spawn #%d, dropped on the stander at x %.0f" % [w.spawn_index, below_x]
		var landed := landed_tick[i] >= 0
		_check("%s: reaches the wall within %.0f s" % [label, WALL_BY_S], landed,
				"at the wall after %.2f s" % (landed_tick[i] * dt) if landed else
				"still at y %.2f, %.2f px above the wall, after %.0f s" % [
				w.position.y, SteeringConfig.WALL_Y - w.position.y, WALL_BY_S],
				("walker #%d stopped %.1f px above the wall, over the agent standing at x %.0f. Turn on F3 in "
				+ "wall_scene and look at the push it gets from the agent below it, and at its seek.") % [
				w.spawn_index, SteeringConfig.WALL_Y - w.position.y, below_x])
		if landed:
			var aside := absf(w.position.x - below_x)
			_check("%s: lands at least %.0f px to the side" % [label, MIN_ASIDE_PX], aside >= MIN_ASIDE_PX,
					"landed at x %.2f, %.2f px aside" % [w.position.x, aside],
					"walker #%d landed only %.1f px from the agent it was dropped on." % [w.spawn_index, aside])
		else:
			stuck.append(w.spawn_index)
	if not stuck.is_empty():
		print("INFO walkers that never landed are not checked for their landing distance: %s" % str(stuck))
	scene.queue_free()
	await process_frame
