extends SceneTree
## A9 phase-0 probe: how many scarecrows are alive at once in today's game (before any AI change).
## Plays whole runs of the real main.tscn headlessly, seeded, three stand-in players:
##   idle    - the archer never moves (it still auto-fires);
##   chase   - holds move_left/move_right toward the scarecrow nearest the wall (as tools/balance_sim.gd);
##   nofire  - archer disabled AND the gate refilled every tick: nothing dies, nothing ends the run
##             early, so every spawn of the 90 s wave is alive at the end. This is the upper bound
##             the brief's agent budget has to cover. Refilling gate_hp is a probe-only write.
## Per seed it prints the peak alive count, the peak count standing at the wall, and total spawns.
##   godot --headless --fixed-fps 60 --path godot --script <abs path to this file>
## Changes no game file.

const MAIN := preload("res://game/main.tscn")
const SEEDS := [1, 2, 3, 4, 5, 6, 7, 8]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("probe_agent_count: Godot %s, physics ticks/s %d" % [
		Engine.get_version_info()["string"], Engine.physics_ticks_per_second])
	var game := MAIN.instantiate() as Game
	root.add_child(game)
	await process_frame
	var archer := game.get_node("World/Archer") as Node
	var overall := {}
	for player in ["idle", "chase", "nofire"]:
		var peak_all := 0
		for s in SEEDS:
			archer.process_mode = Node.PROCESS_MODE_DISABLED if player == "nofire" else Node.PROCESS_MODE_INHERIT
			game.reset()
			game.rng.seed = s
			var peak := 0
			var peak_wall := 0
			var spawned := 0
			var seen := {}
			while game.state == Game.State.PLAYING:
				if player == "chase":
					_steer(game)
				if player == "nofire":
					game.gate_hp = Tuning.GATE_HP
				await physics_frame
				var alive := 0
				var wall := 0
				for e in get_nodes_in_group("enemies"):
					var sc := e as Scarecrow
					if sc == null:
						continue
					alive += 1
					if sc.at_wall:
						wall += 1
					if not seen.has(sc.get_instance_id()):
						seen[sc.get_instance_id()] = true
						spawned += 1
				peak = maxi(peak, alive)
				peak_wall = maxi(peak_wall, wall)
			_release()
			var result := "WON" if game.state == Game.State.WON else "LOST@%.1fs" % game.elapsed
			print("%-6s seed %d  %-9s peak_alive %2d  peak_at_wall %2d  spawned %2d" % [
				player, s, result, peak, peak_wall, spawned])
			peak_all = maxi(peak_all, peak)
			await process_frame
		overall[player] = peak_all
	print("PEAK alive over all seeds: idle %d, chase %d, nofire (upper bound) %d" % [
		overall["idle"], overall["chase"], overall["nofire"]])
	archer.process_mode = Node.PROCESS_MODE_INHERIT
	quit(0)


func _steer(game: Game) -> void:
	var best: Scarecrow = null
	for e in get_nodes_in_group("enemies"):
		var s := e as Scarecrow
		if s and (best == null or s.position.y > best.position.y):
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
