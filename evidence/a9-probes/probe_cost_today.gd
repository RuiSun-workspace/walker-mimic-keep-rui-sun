extends SceneTree
## A9 phase-0 probe: CPU frame time of TODAY's scarecrows (straight walk, no AI), the "before" price
## the A9 cost script will compare against. Method as the assignment asks (A6 cost-script pattern):
## each case in a fresh scene, 60 warm-up frames, then 300 timed frames; the whole script is run in
## three fresh processes at --fixed-fps 60. Headless = dummy renderer, uncapped main loop, so a frame
## costs only CPU work.
##   empty - a bare Node2D: the script's own floor.
##   n8    - main.tscn, spawning off, archer disabled, 8 scarecrows walking (peak alive seen in
##           probe_agent_count with a playing stand-in).
##   n41   - the same with 41 scarecrows (every spawn of one 90 s wave alive: the upper bound).
## Scarecrows start at y -40..280, so in 360 frames (6 s x 45 px/s = 270 px) none reaches the wall
## (y 530) and the gate is never attacked: all of them do the same work every frame.
##   godot --headless --fixed-fps 60 --path godot --script <abs path to this file>
## Changes no game file.

const MAIN := preload("res://game/main.tscn")
const WARMUP_FRAMES := 60
const TIMED_FRAMES := 300
const CASES := {"empty": 0, "n8": 8, "n41": 41}

var results := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("probe_cost_today: Godot %s, display '%s', physics ticks/s %d, cpu '%s', threads %d" % [
		Engine.get_version_info()["string"], DisplayServer.get_name(), Engine.physics_ticks_per_second,
		OS.get_processor_name(), OS.get_processor_count()])
	for c in CASES:
		await _measure(c, CASES[c])
	print("")
	print("case   agents  frame us: mean   median      p95      max | minus empty | per agent us")
	var base: float = _mean(results["empty"])
	for c in CASES:
		var f: Array[float] = results[c]
		var n: int = CASES[c]
		var extra := _mean(f) - base
		print("%-6s %6d %16.1f %8.1f %8.1f %8.0f | %11.1f | %s" % [
			c, n, _mean(f), _pct(f, 0.5), _pct(f, 0.95), f.max(), extra,
			("%.2f" % (extra / n)) if n > 0 else "-"])
	quit(0)


func _measure(c: String, n: int) -> void:
	var node: Node
	if n == 0:
		node = Node2D.new()
		root.add_child(node)
	else:
		var game := MAIN.instantiate() as Game
		game.spawning_enabled = false
		root.add_child(game)
		(game.get_node("World/Archer") as Node).process_mode = Node.PROCESS_MODE_DISABLED
		for i in n:
			var x := 60.0 + float(i % 11) * 116.0          # 11 columns across 60..1220
			var y := -40.0 + float(i / 11) * 80.0           # rows at -40, 40, 120, 200 (<= 280)
			game.spawn_scarecrow(Vector2(x, y))
		node = game
	await process_frame
	for i in WARMUP_FRAMES:
		await process_frame
	var frame_us: Array[float] = []
	var t0 := Time.get_ticks_usec()
	for i in TIMED_FRAMES:
		await process_frame
		var t1 := Time.get_ticks_usec()
		frame_us.append(float(t1 - t0))
		t0 = t1
	if n > 0:
		var alive := (node as Game).get_node("World/Enemies").get_child_count()
		print("%s: %d scarecrows alive after timing (expected %d)" % [c, alive, n])
	results[c] = frame_us
	node.queue_free()
	for i in 5:
		await process_frame


func _mean(a: Array[float]) -> float:
	var s := 0.0
	for v in a:
		s += v
	return s / maxf(a.size(), 1)


func _pct(a: Array[float], p: float) -> float:
	var b := a.duplicate()
	b.sort()
	return b[mini(int(p * b.size()), b.size() - 1)]
