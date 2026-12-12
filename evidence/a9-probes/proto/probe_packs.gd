extends SceneTree
## A9 design probe for pack spawns, run ONLY in the scratch worktree with the throw-away prototype
## (steering_proto.gd + pack spawner in main.gd, shown in proto.diff). Rui chose pack spawns on
## 2026-12-12; this measures what they do to difficulty and to crowding before the brief fixes numbers.
## Env: A9_R / A9_MODE (steering; A9_R=0 = off), A9_PACK_SIZE (1 = no packs), A9_PACK_START,
## A9_PACK_EVERY, A9_PACK_GAP, A9_PACK_MULT (spawn timer x this after a pack).
## For stand-ins idle / chase (as tools/balance_sim.gd) and nofire (archer off, gate refilled), seeds 1-8:
##   wins, peak alive, and for walking on-screen scarecrows the smallest pair distance and the share
##   of ticks with some pair closer than 28 px (half a sprite: two threats read as one).
##   godot --headless --fixed-fps 60 --path godot --script <abs path>

const MAIN := preload("res://game/main.tscn")
const SEEDS := [1, 2, 3, 4, 5, 6, 7, 8]
var game: Game


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var keys := ["A9_R", "A9_MODE", "A9_PACK_SIZE", "A9_PACK_START", "A9_PACK_EVERY", "A9_PACK_GAP", "A9_PACK_MULT"]
	var cfg: PackedStringArray = []
	for k in keys:
		cfg.append("%s=%s" % [k.trim_prefix("A9_"), OS.get_environment(k)])
	print("probe_packs: " + " ".join(cfg))
	game = MAIN.instantiate() as Game
	root.add_child(game)
	await process_frame
	for player in ["idle", "chase", "nofire"]:
		await _play(player)
	quit(0)


func _crows() -> Array[Scarecrow]:
	var out: Array[Scarecrow] = []
	for c in game.enemies.get_children():
		var s := c as Scarecrow
		if s and not s.is_queued_for_deletion():
			out.append(s)
	return out


func _play(player: String) -> void:
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED if player == "nofire" else Node.PROCESS_MODE_INHERIT
	var wins := 0
	var peak := 0
	var min_walk := INF
	var close_ticks := 0
	var ticks := 0
	var res: PackedStringArray = []
	for sd in SEEDS:
		game.reset()
		game.rng.seed = sd
		game.spawning_enabled = true
		while game.state == Game.State.PLAYING:
			if player == "chase":
				_steer()
			if player == "nofire":
				game.gate_hp = Tuning.GATE_HP
			await physics_frame
			ticks += 1
			var cs := _crows()
			peak = maxi(peak, cs.size())
			var w: Array[Scarecrow] = []
			for s in cs:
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
	print("%-6s wins %d/8 [%s]; peak alive %d; walking on screen: min pair %.1f px, ticks with a pair < 28 px %d of %d (%.1f %%)" % [
		player, wins, ", ".join(res), peak, min_walk, close_ticks, ticks, 100.0 * close_ticks / maxf(ticks, 1)])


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
