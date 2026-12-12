extends SceneTree
## Diagnosis: the prototype probe's _crowd() procedure, unchanged, on the game's own steering.
const MAIN := preload("res://game/main.tscn")
var game: Game

func _initialize() -> void:
	_run.call_deferred()

func _crows() -> Array[Scarecrow]:
	var out: Array[Scarecrow] = []
	for c in game.enemies.get_children():
		var s := c as Scarecrow
		if s and not s.is_queued_for_deletion():
			out.append(s)
	return out

func _run() -> void:
	game = MAIN.instantiate() as Game
	root.add_child(game)
	await process_frame
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	game.spawning_enabled = false
	game.reset()
	await physics_frame
	for row in 3:
		for col in 4:
			game.spawn_scarecrow(Vector2(625.0 + col * 10.0, -10.0 + row * 10.0))
	var min_walk := INF
	var where := ""
	var tick := 0
	var last_landing := -1
	while tick < 3600:
		game.gate_hp = Tuning.GATE_HP
		await physics_frame
		tick += 1
		var cs := _crows()
		var all_wall := true
		for s in cs:
			if not s.at_wall:
				all_wall = false
		if tick > 180:
			for i in cs.size():
				for j in range(i + 1, cs.size()):
					if not cs[i].at_wall and not cs[j].at_wall:
						var d := cs[i].position.distance_to(cs[j].position)
						if d < min_walk:
							min_walk = d
							where = "#%d %s v%s and #%d %s v%s at tick %d" % [cs[i].spawn_index, cs[i].position, cs[i].velocity, cs[j].spawn_index, cs[j].position, cs[j].velocity, tick]
		if tick in [600, 700, 780, 820, 840, 849]:
			var line := "tick %d:" % tick
			for s in cs:
				line += " #%d(%.1f,%.1f%s)" % [s.spawn_index, s.position.x, s.position.y, "W" if s.at_wall else ""]
			print(line)
		if all_wall:
			last_landing = tick
			break
	print("all at wall tick %d; min walking distance after 3 s %.3f px: %s" % [last_landing, min_walk, where])
	quit(0)
