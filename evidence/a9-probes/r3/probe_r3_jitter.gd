extends SceneTree
## Diagnosis: S2's crowd on the game's steering, with the layout's x origin nudged by small amounts.
## Each scarecrow x jittered by up to 0.5 px (seed 0 = exact layout).
## radius above the wall), the closest x gap between two scarecrows at the wall at the end, and the
## landing tick.
const MAIN := preload("res://game/main.tscn")
const NUDGES := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]  # seeds; 0 = no jitter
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
	game.gate_damage_enabled = false
	var band_y := Tuning.SCARECROW_STOP_Y - Tuning.STEER_RADIUS
	for nudge in NUDGES:
		game.reset()
		var jr := RandomNumberGenerator.new()
		jr.seed = nudge
		await physics_frame
		for row in 3:
			for col in 4:
				game.spawn_scarecrow(Vector2(625.0 + col * 10.0 + (jr.randf_range(-0.5, 0.5) if nudge > 0 else 0.0), -10.0 + row * 10.0))
		var min_all := INF
		var min_band := INF
		var tick := 0
		while tick < 3600:
			await physics_frame
			tick += 1
			var cs := _crows()
			var all_wall := true
			for s in cs:
				if not s.at_wall:
					all_wall = false
			if tick >= 180:
				for i in cs.size():
					for j in range(i + 1, cs.size()):
						if cs[i].at_wall or cs[j].at_wall:
							continue
						var d := cs[i].position.distance_to(cs[j].position)
						min_all = minf(min_all, d)
						if cs[i].position.y < band_y and cs[j].position.y < band_y:
							min_band = minf(min_band, d)
			if all_wall:
				break
		var xs: Array[float] = []
		for s in _crows():
			xs.append(s.position.x)
		xs.sort()
		var gap := INF
		for i in range(1, xs.size()):
			gap = minf(gap, xs[i] - xs[i - 1])
		print("jitter seed %2d (x +-0.5 px each): landed tick %d; closest walking pair %.2f px anywhere, %.2f px above y %.0f; closest x gap at the wall %.2f px" % [
			nudge, tick, min_all, min_band, band_y, gap])
	quit(0)
