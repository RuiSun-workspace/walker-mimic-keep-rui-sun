extends SceneTree
## A9 design probe (scratch worktree, throw-away prototype; see proto.diff): numbers for brief rules
## R5 (a walker dropped onto a scarecrow standing at the wall) and R10 (how fast a pack fans out).
## Archer disabled, spawning off, gate refilled; scarecrows placed with Game.spawn_scarecrow().
##   land dx=D  - one scarecrow standing at (640, 530), one walker spawned at (640 + D, -40):
##                final |x gap| at the wall, landing time, upward ticks.
##   pack       - 3 scarecrows 20 px apart at y -40 (as the pack spawner places them), alone:
##                first time every pair is >= 28 / 40 / 44 px apart, and the closest pair at 3 s.
##   godot --headless --fixed-fps 60 --path godot --script <abs path>

const MAIN := preload("res://game/main.tscn")
var game: Game


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("probe_landing_and_packs: R=%s MODE=%s" % [OS.get_environment("A9_R"), OS.get_environment("A9_MODE")])
	game = MAIN.instantiate() as Game
	root.add_child(game)
	await process_frame
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	for dx in [0.0, 5.0, 10.0, 20.0, 30.0, 40.0]:
		await _land(dx)
	await _pack()
	quit(0)


func _fresh() -> void:
	game.spawning_enabled = false
	game.reset()
	await physics_frame


func _land(dx: float) -> void:
	await _fresh()
	var stand := game.spawn_scarecrow(Vector2(640.0, Tuning.SCARECROW_STOP_Y))
	var walker := game.spawn_scarecrow(Vector2(640.0 + dx, -40.0))
	var up := 0
	var prev_y := walker.position.y
	var t := 0
	while not walker.at_wall and t < 3600:
		game.gate_hp = Tuning.GATE_HP
		await physics_frame
		t += 1
		if walker.position.y < prev_y - 1e-6:
			up += 1
		prev_y = walker.position.y
	print("land dx=%4.1f: landed %s at tick %d (%.2f s; alone %.2f s); final gap %.1f px; stander moved %.3f px; upward ticks %d" % [
		dx, str(walker.at_wall), t, t / 60.0, (Tuning.SCARECROW_STOP_Y + 40.0) / Tuning.SCARECROW_SPEED,
		absf(walker.position.x - stand.position.x), absf(stand.position.x - 640.0), up])


func _pack() -> void:
	await _fresh()
	var p: Array[Scarecrow] = []
	for k in 3:
		p.append(game.spawn_scarecrow(Vector2(620.0 + k * 20.0, -40.0)))
	var firsts := {28.0: -1, 40.0: -1, 44.0: -1}
	var at3 := 0.0
	for t in range(1, 601):
		await physics_frame
		var m := INF
		for i in 3:
			for j in range(i + 1, 3):
				m = minf(m, p[i].position.distance_to(p[j].position))
		for th in firsts:
			if firsts[th] < 0 and m >= th:
				firsts[th] = t
		if t == 180:
			at3 = m
	print("pack: all pairs >= 28 px at tick %d, >= 40 px at tick %d, >= 44 px at tick %d; closest pair at 3 s %.1f px; x at 10 s %.0f / %.0f / %.0f" % [
		firsts[28.0], firsts[40.0], firsts[44.0], at3, p[0].position.x, p[1].position.x, p[2].position.x])
