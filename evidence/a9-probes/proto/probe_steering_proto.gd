extends SceneTree
## A9 design probe, run ONLY in a scratch worktree that holds the throw-away prototype
## (game/steering_proto.gd + 3 lines in scarecrow.gd/main.gd, shown in proto.diff). It measures whether
## the proposed design (seek straight down + separation, decide-then-move) does its job and what it
## does to the game, before the brief fixes any number. Parameters come from env A9_R / A9_WSEP /
## A9_FORCE; A9_R=0 is today's behaviour (prototype off).
##   crowd - 12 scarecrows spawned 10 px apart in a 4x3 cluster at x 625..655, y -10..10; archer
##           disabled, spawning off. Until all stand at the wall (or 60 s): the smallest distance
##           between two walking scarecrows after the first 3 s, when all are at the wall, the smallest
##           x gap between two at the wall, ticks where a walking scarecrow moved up, the widest spread.
##   wave  - seeds 1-8, the real spawner, archer disabled, gate refilled (probe-only), 90 s: at the
##           end, pairs at the wall closer than 28 px in x (half a sprite: heavy overlap), smallest gap.
##   chase - seeds 1-8 with the chase stand-in (as balance_sim): wins, to see the balance moved.
##   godot --headless --fixed-fps 60 --path godot --script <abs path>

const MAIN := preload("res://game/main.tscn")
const SEEDS := [1, 2, 3, 4, 5, 6, 7, 8]
var game: Game


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("probe_steering_proto: R=%s WSEP=%s FORCE=%s" % [OS.get_environment("A9_R"),
		OS.get_environment("A9_WSEP"), OS.get_environment("A9_FORCE")])
	game = MAIN.instantiate() as Game
	root.add_child(game)
	await process_frame
	await _crowd()
	await _wave()
	await _chase()
	quit(0)


func _crows() -> Array[Scarecrow]:
	var out: Array[Scarecrow] = []
	for c in game.enemies.get_children():
		var s := c as Scarecrow
		if s and not s.is_queued_for_deletion():
			out.append(s)
	return out


func _crowd() -> void:
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	game.spawning_enabled = false
	game.reset()
	await physics_frame
	for row in 3:
		for col in 4:
			game.spawn_scarecrow(Vector2(625.0 + col * 10.0, -10.0 + row * 10.0))
	var min_walk := INF
	var up_ticks := 0
	var tick := 0
	var all_wall_tick := -1
	var prev := {}
	while tick < 3600:
		game.gate_hp = Tuning.GATE_HP
		await physics_frame
		tick += 1
		var cs := _crows()
		var all_wall := true
		for s in cs:
			var id := s.get_instance_id()
			if prev.has(id) and not s.at_wall and s.position.y < prev[id] - 1e-6:
				up_ticks += 1
			prev[id] = s.position.y
			if not s.at_wall:
				all_wall = false
		if tick > 180:
			for i in cs.size():
				for j in range(i + 1, cs.size()):
					if not cs[i].at_wall and not cs[j].at_wall:
						min_walk = minf(min_walk, cs[i].position.distance_to(cs[j].position))
		if all_wall:
			all_wall_tick = tick
			break
	var xs: Array[float] = []
	for s in _crows():
		xs.append(s.position.x)
	xs.sort()
	var min_gap := INF
	for i in range(1, xs.size()):
		min_gap = minf(min_gap, xs[i] - xs[i - 1])
	var stuck := 0
	for s in _crows():
		if not s.at_wall:
			stuck += 1
	print("crowd: all at wall at tick %s (%.2f s; alone a scarecrow from y 10 needs %.2f s); still walking %d" % [
		str(all_wall_tick), all_wall_tick / 60.0, (Tuning.SCARECROW_STOP_Y - 10.0) / Tuning.SCARECROW_SPEED, stuck])
	print("crowd: min distance between walking scarecrows after 3 s %.1f px; min x gap at the wall %.1f px; spread x %.0f..%.0f; upward ticks %d" % [
		min_walk, min_gap, xs[0], xs[-1], up_ticks])


func _wave() -> void:
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	var lines: PackedStringArray = []
	for sd in SEEDS:
		game.reset()
		game.rng.seed = sd
		game.spawning_enabled = true
		while game.state == Game.State.PLAYING:
			game.gate_hp = Tuning.GATE_HP
			await physics_frame
		var xs: Array[float] = []
		for s in _crows():
			if s.at_wall:
				xs.append(s.position.x)
		xs.sort()
		var close := 0
		var stacked := 0
		var min_gap := INF
		for i in range(1, xs.size()):
			var g := xs[i] - xs[i - 1]
			min_gap = minf(min_gap, g)
			if g < 28.0:
				close += 1
			if g < 10.0:
				stacked += 1
		lines.append("s%d: %d at wall, %d<28, %d<10, min %.1f" % [sd, xs.size(), close, stacked, min_gap])
		await process_frame
	print("wave: " + " | ".join(lines))


func _chase() -> void:
	game.archer.process_mode = Node.PROCESS_MODE_INHERIT
	var wins := 0
	var res: PackedStringArray = []
	var min_walk := INF
	var close_ticks := 0
	var ticks := 0
	for sd in SEEDS:
		game.reset()
		game.rng.seed = sd
		game.spawning_enabled = true
		while game.state == Game.State.PLAYING:
			_steer()
			await physics_frame
			ticks += 1
			var w: Array[Scarecrow] = []
			for s in _crows():
				if not s.at_wall and s.position.y > 0.0:
					w.append(s)
			var any_close := false
			for i in w.size():
				for j in range(i + 1, w.size()):
					var dd := w[i].position.distance_to(w[j].position)
					min_walk = minf(min_walk, dd)
					if dd < 28.0:
						any_close = true
			if any_close:
				close_ticks += 1
		_release()
		if game.state == Game.State.WON:
			wins += 1
			res.append("%d" % ceili(game.gate_hp))
		else:
			res.append("lost@%ds" % int(game.elapsed))
		await process_frame
	print("chase: wins %d/8, gate: %s; walking on screen: min pair distance %.1f px, ticks with a pair < 28 px %d of %d" % [wins, ", ".join(res), min_walk, close_ticks, ticks])


func _steer() -> void:
	var best: Scarecrow = null
	for s in _crows():
		if best == null or s.position.y > best.position.y:
			best = s
	_release()
	if best == null:
		return
	var dx := best.position.x - game.archer.position.x
	if dx > 8.0:
		Input.action_press("move_right")
	elif dx < -8.0:
		Input.action_press("move_left")


func _release() -> void:
	Input.action_release("move_left")
	Input.action_release("move_right")
