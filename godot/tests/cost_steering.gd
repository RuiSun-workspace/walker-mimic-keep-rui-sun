extends SceneTree
## A9 cost script: the CPU price of the steering (CHANGE-BRIEF.md §4.4). Method as the A6 cost script
## (tests/cost_effects.gd) and the phase-0 probe (evidence/a9-probes/probe_cost_today.gd): each case in a
## fresh scene, 60 warm-up frames, then 300 timed frames, timing one whole main-loop iteration with
## Time.get_ticks_usec() between successive process_frame signals. Run in three fresh processes:
##   ./scripts/run-test.sh cost_steering.gd 60 300      (copy the log to evidence/a9-cost/run<N>.log)
## Headless = dummy renderer: drawing is not priced; the debug view is hidden in every case.
##
## Cases, all in one process:
##   empty  - a bare Node2D: the script's own floor.
##   For N = 8 (peak alive in play) and N = 41 (one whole wave alive, the upper bound), two layouts:
##     spread - the probe's layout: 11 columns 116 px apart, rows 80 px apart. No two scarecrows are
##              within STEER_RADIUS, so no separation term is added, but the O(n^2) loop still runs.
##     dense  - a compact block, PACK_GAP-like 20 px apart: every scarecrow starts within STEER_RADIUS of
##              others, so separation terms are computed and added. The script prints how many still
##              have a neighbour within STEER_RADIUS after timing (the block spreads while it walks).
##   each run twice with the same spawn points: CrowdSteering.enabled = false ("off"), then true ("on").
## Every game case: main.tscn, spawning off, the archer not processing, gate_damage_enabled = false,
## SteeringDebug hidden (checked). Spawn y <= 60 and 360 frames x 45 px/s = 270 px, so no scarecrow
## reaches the wall (y 530) in either case; the script prints alive and at-wall counts after timing.
## Price = (mean frame on - mean frame off) / N, per scarecrow per frame. Budget (§4.4): <= 10 us at N 41.
## Writes only its own runtime instances and the switches named above. Calls no Steering/CrowdSteering
## function.

const MAIN := preload("res://game/main.tscn")
const WARMUP_FRAMES := 60
const TIMED_FRAMES := 300
const COUNTS := [8, 41]
const LAYOUTS := ["spread", "dense"]
const BUDGET_US := 10.0            # CHANGE-BRIEF.md §4.4, per scarecrow per frame at 41
const BUDGET_N := 41
const DENSE_GAP := 20.0            # px between neighbours in the dense block
const DENSE_TOP := -40.0           # y of the dense block's first row

var results := {}                  # key -> {frame_us, alive, at_wall, crowded_start, crowded_end}
var order: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("cost_steering: Godot %s, display '%s', physics ticks/s %d, cpu '%s', threads %d" % [
		Engine.get_version_info()["string"], DisplayServer.get_name(), Engine.physics_ticks_per_second,
		OS.get_processor_name(), OS.get_processor_count()])
	print("warm-up %d frames, %d timed frames per case; STEER_RADIUS %.0f px" % [WARMUP_FRAMES, TIMED_FRAMES,
		Tuning.STEER_RADIUS])
	await _measure("empty", 0, "", false)
	for n: int in COUNTS:
		for layout: String in LAYOUTS:
			for on: bool in [false, true]:
				var ok: bool = await _measure("%s n%d %s" % [layout, n, "on" if on else "off"], n, layout, on)
				if not ok:
					print("ABORT: SteeringDebug was visible in a game case; the price must be measured with it hidden")
					quit(1)
					return
	var over := _report()
	quit(1 if over else 0)


## Spawn points for N scarecrows in the given layout.
func _points(n: int, layout: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	if layout == "spread":
		for i in n:
			out.append(Vector2(60.0 + float(i % 11) * 116.0, -40.0 + float(i / 11) * 80.0))
	else:
		var cols := ceili(sqrt(float(n)))
		var left := 640.0 - (cols - 1) * DENSE_GAP / 2.0
		for i in n:
			out.append(Vector2(left + float(i % cols) * DENSE_GAP, DENSE_TOP + float(i / cols) * DENSE_GAP))
	return out


## How many of the given positions have another within STEER_RADIUS.
func _crowded(ps: PackedVector2Array) -> int:
	var k := 0
	for i in ps.size():
		for j in ps.size():
			if i != j and ps[i].distance_to(ps[j]) < Tuning.STEER_RADIUS:
				k += 1
				break
	return k


func _measure(key: String, n: int, layout: String, steering_on: bool) -> bool:
	var node: Node
	var game: Game = null
	var crows: Array[Scarecrow] = []
	var crowded_start := 0
	if n == 0:
		node = Node2D.new()
		root.add_child(node)
	else:
		game = MAIN.instantiate() as Game
		game.spawning_enabled = false
		game.gate_damage_enabled = false
		root.add_child(game)
		(game.get_node("World/Archer") as Node).process_mode = Node.PROCESS_MODE_DISABLED
		game.get_node("World/CrowdSteering").enabled = steering_on
		var debug_view := game.get_node("World/SteeringDebug") as Node2D
		print("INFO %s: SteeringDebug hidden %s" % [key, not debug_view.visible])
		if debug_view.visible:
			game.queue_free()
			return false
		var ps := _points(n, layout)
		crowded_start = _crowded(ps)
		for p in ps:
			crows.append(game.spawn_scarecrow(p))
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
	var r := {"frame_us": frame_us, "n": n, "alive": 0, "at_wall": 0, "crowded_start": crowded_start,
		"crowded_end": 0}
	if n > 0:
		var end_ps := PackedVector2Array()
		for s in crows:
			if is_instance_valid(s) and not s.is_dead():
				r.alive += 1
				end_ps.append(s.position)
				if s.at_wall:
					r.at_wall += 1
		r.crowded_end = _crowded(end_ps)
		print("INFO %s: %d alive, %d at the wall after timing; with a neighbour within %.0f px: %d at spawn, %d after timing" % [
			key, r.alive, r.at_wall, Tuning.STEER_RADIUS, r.crowded_start, r.crowded_end])
	results[key] = r
	order.append(key)
	node.queue_free()
	for i in 5:
		await process_frame
	return true


func _mean(a: Array[float]) -> float:
	var s := 0.0
	for v in a:
		s += v
	return s / maxf(a.size(), 1)


func _pct(a: Array[float], p: float) -> float:
	var b := a.duplicate()
	b.sort()
	return b[mini(int(p * b.size()), b.size() - 1)]


## Prints the table and the budget line; returns true if the budget is exceeded.
func _report() -> bool:
	var base := _mean(results["empty"].frame_us)
	print("")
	print("case               N | frame us: mean   median      p95      max | minus empty | steering price us/scarecrow/frame (on - off) / N")
	for key in order:
		var r: Dictionary = results[key]
		var f: Array[float] = r.frame_us
		var price := "-"
		if key.ends_with(" on"):
			var off: Dictionary = results[key.trim_suffix(" on") + " off"]
			price = "%.2f (median-based %.2f)" % [(_mean(f) - _mean(off.frame_us)) / r.n,
				(_pct(f, 0.5) - _pct(off.frame_us, 0.5)) / r.n]
		print("%-17s %3d | %14.1f %8.1f %8.1f %8.0f | %11.1f | %s" % [key, r.n, _mean(f), _pct(f, 0.5),
			_pct(f, 0.95), f.max(), _mean(f) - base, price])
	print("")
	var worst := -INF
	var worst_key := ""
	for layout: String in LAYOUTS:
		var on: Dictionary = results["%s n%d on" % [layout, BUDGET_N]]
		var off: Dictionary = results["%s n%d off" % [layout, BUDGET_N]]
		var p := (_mean(on.frame_us) - _mean(off.frame_us)) / BUDGET_N
		print("MEASURED price at N %d, %s: %.2f us per scarecrow per frame (%.1f us per frame in total, %.2f %% of a 16.7 ms frame)" % [
			BUDGET_N, layout, p, p * BUDGET_N, p * BUDGET_N / 16666.7 * 100.0])
		if p > worst:
			worst = p
			worst_key = layout
	var over := worst > BUDGET_US
	print("%s budget: the worst steering price at N %d (%s) is %.2f us per scarecrow per frame; budget %.1f us (CHANGE-BRIEF.md §4.4)" % [
		"FAIL" if over else "PASS", BUDGET_N, worst_key, worst, BUDGET_US])
	return over
