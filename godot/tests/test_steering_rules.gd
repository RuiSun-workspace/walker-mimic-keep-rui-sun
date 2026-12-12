extends SceneTree
## A9 steering rules R1, R2, R4, R6, R8 (CHANGE-BRIEF.md §4.1, §4.3). Runs the real main scene.
## Scarecrows are placed only with Game.spawn_scarecrow(); the physics loop does the rest. No test here
## calls Steering or CrowdSteering. Writes: spawning_enabled = false and the archer's process_mode
## (setup, as test_pins_a9.gd:186-192), and, for R6 only, the order of World/Enemies' children
## (move_child), which is what R6 is about. Everything else is read.
##   ./scripts/run-test.sh test_steering_rules.gd 30     (and 60, 144; R1 is the rule that needs all three)
##
## Frame model (as test_pins_a9.gd:10-14): the script resumes on SceneTree.physics_frame, emitted
## before the nodes' physics step of that tick. Spawns made at such a resume are seen by that step:
## tick t is the t-th nodes' step after the setup, and the resume after it shows its result.
## Per-tick amounts are derived from the delta the engine hands a node; nothing assumes 60.

const MAIN := preload("res://game/main.tscn")

# ---- scenario design (chosen, not measured) ----------------------------------------------------
const R1_SPAWN := Vector2(200, 100)                  # as test_pins_a9.gd:26
const R1_WALL_TICK_BEFORE_A9 := 574                  # test_pins_a9.gd:43, measured on baseline 2026-12-12
const R2_LEFT := Vector2(630, 100)                   # 20 px apart, as test_pins_a9.gd:27-28
const R2_RIGHT := Vector2(650, 100)
const R2_POINT := Vector2(400, 100)                  # both here, as test_pins_a9.gd:29
# S2, the crowd: 12 scarecrows in a 4 x 3 block 10 px apart (evidence/a9-probes/proto/probe_steering_proto.gd:51-53).
const CROWD_ORIGIN := Vector2(625, -10)
const CROWD_COLS := 4
const CROWD_ROWS := 3
const CROWD_GAP := 10.0
const R6_PAIR := Vector2(1000, -10)                  # a coincident pair added, so the tie-break runs in R6
# R6 window: 10 s. From y -10 a scarecrow needs 12 s to reach the wall, so no gate damage can end the
# run inside it; the wall phase of S2 is R3's (test_steering_scenarios.gd, with the gate switch).
const R6_TICKS := 600
const R8_LEFT_ORIGIN := Vector2(40, -10)             # columns x 40..70, against the left edge
const R8_RIGHT_ORIGIN := Vector2(1210, -10)          # columns x 1210..1240, the mirror
# R8 from speed (added in Step B): the crowds above start inside the brake zone (Revision 1,
# STEER_BRAKE_ZONE 44.875 px), so they never brake from speed. These start just outside it, so
# separation drives the outer column toward the edge and the zone has to brake it.
const R8_BRAKE_LEFT_ORIGIN := Vector2(50, -10)       # columns x 50..80
const R8_BRAKE_RIGHT_ORIGIN := Vector2(1200, -10)    # columns x 1200..1230, the mirror
const R8_BRAKE_MIN_OUTWARD := 20.0                   # px/s; proves the case braked from speed
const WALK_CAP_TICKS := 3000
const STEP_EPS := 1e-4                               # px; position is float32 (ulp 6.1e-5 near 530)
const LIMIT_EPS := 1e-3                              # px/s; R4's tolerance (CHANGE-BRIEF.md R4)


## Reads the delta the engine hands to _physics_process; writes nothing in the game.
class TickProbe extends Node:
	var delta := 0.0
	func _physics_process(d: float) -> void:
		delta = d


var game: Game
var tick := 0.0
var passed := 0
var failed := 0
var scen := ""
var f := 0

# R4 watcher: every live scarecrow, every tick, every scenario.
var lim_prev := {}                 # instance id -> velocity at the previous resume
var lim := {}                      # scenario -> {checks, speed_bad, force_bad, max_speed, max_dv, detail}
var lim_order: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = MAIN.instantiate() as Game
	game.spawning_enabled = false
	root.add_child(game)
	var probe := TickProbe.new()
	root.add_child(probe)
	await process_frame
	for i in 3:
		await physics_frame
	tick = probe.delta
	print("INFO tick %.17f s; SCARECROW_SPEED x tick = %.9f px; STEER_MAX_FORCE x tick = %.9f px/s" % [
		tick, Tuning.SCARECROW_SPEED * tick, Tuning.STEER_MAX_FORCE * tick])
	_check("setup: World/CrowdSteering is World's first child",
		game.world.get_child(0).name == &"CrowdSteering", "first child %s" % game.world.get_child(0).name)

	await _r1()
	await _r2_side_by_side()
	await _r2_same_point()
	await _r6()
	await _r8("R8 left", R8_LEFT_ORIGIN)
	await _r8("R8 right", R8_RIGHT_ORIGIN)
	await _r8_brake("R8 brake left", R8_BRAKE_LEFT_ORIGIN, -1.0)
	await _r8_brake("R8 brake right", R8_BRAKE_RIGHT_ORIGIN, 1.0)
	_r4_report()

	print("RESULT test_steering_rules: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


# ---- checks -------------------------------------------------------------------------------------

func _check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS %s" % name)
	else:
		failed += 1
		print("FAIL %s  %s" % [name, detail])


# ---- stepping and setup -------------------------------------------------------------------------

func _fresh() -> void:
	game.spawning_enabled = false
	game.reset()
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	await process_frame
	await physics_frame
	lim_prev.clear()


func _begin(name: String) -> void:
	scen = name
	f = 0
	print("---- %s ----" % name)
	if not lim.has(name):
		lim[name] = {"checks": 0, "speed_bad": 0, "force_bad": 0, "max_speed": 0.0, "max_dv": 0.0, "detail": ""}
		lim_order.append(name)


func _spawn(at: Vector2) -> Scarecrow:
	var s := game.spawn_scarecrow(at)
	lim_prev[s.get_instance_id()] = s.velocity
	return s


func _step() -> void:
	await physics_frame
	f += 1
	_watch_limits()


func _live() -> Array[Scarecrow]:
	var out: Array[Scarecrow] = []
	for c in game.enemies.get_children():
		var s := c as Scarecrow
		if s != null and not s.is_dead() and not s.is_queued_for_deletion():
			out.append(s)
	return out


## R4: speed <= SCARECROW_SPEED and |velocity change| <= STEER_MAX_FORCE x tick, every scarecrow, every tick.
func _watch_limits() -> void:
	var rec: Dictionary = lim[scen]
	var max_dv := Tuning.STEER_MAX_FORCE * tick
	for s in _live():
		var id := s.get_instance_id()
		var v := s.velocity
		var speed := v.length()
		rec.checks += 1
		rec.max_speed = maxf(rec.max_speed, speed)
		if speed > Tuning.SCARECROW_SPEED + LIMIT_EPS:
			rec.speed_bad += 1
			if rec.detail.length() < 600:
				rec.detail += "[f=%d #%d speed %.6f] " % [f, s.spawn_index, speed]
		if lim_prev.has(id):
			var pv: Vector2 = lim_prev[id]
			var dv := (v - pv).length()
			rec.max_dv = maxf(rec.max_dv, dv)
			if dv > max_dv + LIMIT_EPS:
				rec.force_bad += 1
				if rec.detail.length() < 600:
					rec.detail += "[f=%d #%d dv %.6f from %s to %s] " % [f, s.spawn_index, dv, str(lim_prev[id]), str(v)]
		lim_prev[id] = v


func _r4_report() -> void:
	print("---- R4 (every tick of every scenario above) ----")
	var limit := Tuning.STEER_MAX_FORCE * tick
	for name in lim_order:
		var rec: Dictionary = lim[name]
		print("MEASURED R4 %s: %d scarecrow-ticks, max speed %.9f px/s, max velocity change %.9f px/s per tick" % [
			name, rec.checks, rec.max_speed, rec.max_dv])
		_check("R4 %s: speed <= %.0f px/s and velocity change <= %.6f px/s per tick on every tick (+-%s)" % [
			name, Tuning.SCARECROW_SPEED, limit, str(LIMIT_EPS)],
			rec.checks > 0 and rec.speed_bad == 0 and rec.force_bad == 0,
			"%d speed and %d change violations: %s" % [rec.speed_bad, rec.force_bad, rec.detail])


# ---- R1: lone identity --------------------------------------------------------------------------

func _r1() -> void:
	await _fresh()
	_begin("R1 lone")
	var s := _spawn(R1_SPAWN)
	var expect_step := Tuning.SCARECROW_SPEED * tick
	var x_bad := 0
	var v_bad := 0
	var step_bad := 0
	var detail := ""
	var wall_tick := -1
	var last_step := 0.0
	var prev_y := s.position.y
	while wall_tick < 0 and f < WALK_CAP_TICKS:
		await _step()
		var dy := s.position.y - prev_y
		prev_y = s.position.y
		if s.position.x != R1_SPAWN.x:
			x_bad += 1
			detail += "[f=%d x=%.6f] " % [f, s.position.x]
		if s.velocity != Vector2(0.0, Tuning.SCARECROW_SPEED):
			v_bad += 1
			detail += "[f=%d v=%s] " % [f, str(s.velocity)]
		if s.at_wall:
			wall_tick = f
			last_step = dy
		elif absf(dy - expect_step) > STEP_EPS:
			step_bad += 1
			detail += "[f=%d dy=%.6f] " % [f, dy]
	print("MEASURED R1: wall at tick %d, y %.6f, x %.6f, last step %.6f" % [wall_tick, s.position.y, s.position.x, last_step])
	_check("R1 a lone scarecrow keeps x %.0f and velocity (0, %.0f) on every tick until the wall" % [
		R1_SPAWN.x, Tuning.SCARECROW_SPEED], wall_tick > 0 and x_bad == 0 and v_bad == 0, detail)
	_check("R1 y grows by SCARECROW_SPEED x tick (%.6f px) on every tick before the wall" % expect_step,
		wall_tick > 1 and step_bad == 0, detail)
	_check("R1 reaches y %.0f on tick %d, the same tick as before A9" % [Tuning.SCARECROW_STOP_Y, R1_WALL_TICK_BEFORE_A9],
		wall_tick == R1_WALL_TICK_BEFORE_A9 and s.position.y == Tuning.SCARECROW_STOP_Y,
		"measured tick %d y %.6f" % [wall_tick, s.position.y])


# ---- R2: separation within one tick -------------------------------------------------------------

func _r2_side_by_side() -> void:
	await _fresh()
	_begin("R2 side by side")
	var a := _spawn(R2_LEFT)
	var b := _spawn(R2_RIGHT)
	await _step()
	var va := a.velocity
	var vb := b.velocity
	print("MEASURED R2 side by side after tick 1: left v %s, right v %s" % [str(va), str(vb)])
	_check("R2 20 px apart, tick 1: left velocity.x < 0 and right velocity.x > 0", va.x < 0.0 and vb.x > 0.0,
		"left %s right %s. Separation may be zero or pointing toward the neighbour." % [str(va), str(vb)])
	_check("R2 20 px apart, tick 1: the two sideways velocities are equal in size (and their y equal)",
		absf(va.x) == absf(vb.x) and va.y == vb.y, "left %s right %s" % [str(va), str(vb)])
	await _until_landed([a, b])
	print("MEASURED R2 side by side: at the wall x %.6f and %.6f, gap %.6f px" % [a.position.x, b.position.x,
		b.position.x - a.position.x])


func _r2_same_point() -> void:
	await _fresh()
	_begin("R2 same point")
	var a := _spawn(R2_POINT)          # spawned first
	var b := _spawn(R2_POINT)          # spawned later: pushed right
	await _step()
	var va := a.velocity
	var vb := b.velocity
	print("MEASURED R2 same point after tick 1: earlier v %s, later v %s; x %.6f and %.6f" % [
		str(va), str(vb), a.position.x, b.position.x])
	_check("R2 same point, tick 1: the later spawn moves right and the earlier left",
		vb.x > 0.0 and va.x < 0.0 and b.position.x > a.position.x,
		"earlier %s later %s. Check the zero-distance tie-break (spawn order)." % [str(va), str(vb)])
	var finite := a.position.is_finite() and b.position.is_finite() and va.is_finite() and vb.is_finite()
	var apart := true
	var detail := ""
	while not (a.at_wall and b.at_wall) and f < WALK_CAP_TICKS:
		await _step()
		if not (a.position.is_finite() and b.position.is_finite() and a.velocity.is_finite() and b.velocity.is_finite()):
			finite = false
			detail += "[f=%d %s %s] " % [f, str(a.position), str(b.position)]
		if a.position.distance_to(b.position) <= 0.0:
			apart = false
			detail += "[f=%d together] " % f
	print("MEASURED R2 same point: both at the wall by tick %d, x %.6f and %.6f, gap %.6f px" % [
		f, a.position.x, b.position.x, b.position.x - a.position.x])
	_check("R2 same point: every position and velocity stays finite", finite, detail)
	_check("R2 same point: they stay apart on every tick after tick 1 and both reach the wall",
		apart and a.at_wall and b.at_wall, detail)


func _until_landed(crows: Array) -> void:
	while f < WALK_CAP_TICKS:
		var all := true
		for s: Scarecrow in crows:
			all = all and s.at_wall
		if all:
			return
		await _step()


# ---- R6: decide, then move -----------------------------------------------------------------------

func _crowd_spawn(origin: Vector2) -> Array[Scarecrow]:
	var out: Array[Scarecrow] = []
	for row in CROWD_ROWS:
		for col in CROWD_COLS:
			out.append(_spawn(origin + Vector2(col * CROWD_GAP, row * CROWD_GAP)))
	return out


## S2 plus a coincident pair; returns one PackedVector2Array per tick, indexed by spawn index.
func _r6_run(reversed: bool) -> Array:
	await _fresh()
	_begin("R6 S2 %s" % ("reversed order" if reversed else "spawn order"))
	var crows := _crowd_spawn(CROWD_ORIGIN)
	crows.append(_spawn(R6_PAIR))
	crows.append(_spawn(R6_PAIR))
	if reversed:
		for c in game.enemies.get_children():
			game.enemies.move_child(c, 0)
	var order := PackedStringArray()
	for c in game.enemies.get_children():
		order.append(str((c as Scarecrow).spawn_index))
	print("INFO child order by spawn index: %s" % ", ".join(order))
	var n := crows.size()
	var seen := {}
	for s in crows:
		seen[s.spawn_index] = true
	_check("R6 setup (%s): spawn indices are 0..%d, one each" % [scen, n - 1],
		seen.size() == n and seen.has(0) and seen.has(n - 1))
	var frames: Array = []
	var start := PackedVector2Array()
	start.resize(n)
	for s in crows:
		start[s.spawn_index] = s.position
	frames.append(start)
	for t in R6_TICKS:
		await _step()
		var rec := PackedVector2Array()
		rec.resize(n)
		for s in crows:
			rec[s.spawn_index] = s.position
		frames.append(rec)
	var landed := 0
	for s in crows:
		if s.at_wall:
			landed += 1
	print("INFO %s: %d ticks, %d of %d at the wall at the end, state %s" % [scen, R6_TICKS, landed, n,
		Game.State.keys()[game.state]])
	return frames


func _r6() -> void:
	var fwd: Array = await _r6_run(false)
	var rev: Array = await _r6_run(true)
	var first_diff := ""
	var worst := 0.0
	for t in mini(fwd.size(), rev.size()):
		var a: PackedVector2Array = fwd[t]
		var b: PackedVector2Array = rev[t]
		for i in a.size():
			if a[i] != b[i]:
				var d := a[i].distance_to(b[i])
				worst = maxf(worst, d)
				if first_diff == "":
					first_diff = "spawn #%d differs by %.6f px at tick %d after child order was reversed" % [i, d, t]
	var last: PackedVector2Array = fwd[fwd.size() - 1]
	var first: PackedVector2Array = fwd[0]
	var moved_x := 0.0
	for i in last.size():
		moved_x = maxf(moved_x, absf(last[i].x - first[i].x))
	print("MEASURED R6: %d ticks compared, largest difference %.9f px; largest sideways move %.6f px" % [
		fwd.size() - 1, worst, moved_x])
	_check("R6 S2 in spawn order and in reversed child order: identical positions on every tick, by spawn index",
		fwd.size() == rev.size() and first_diff == "",
		first_diff + ". An agent may be reading a neighbour that already moved this tick, or ties break by child index.")
	_check("R6 the crowd really fanned out sideways (some scarecrow moved > 1 px in x)", moved_x > 1.0,
		"largest x move %.6f" % moved_x)


# ---- R8: edges -----------------------------------------------------------------------------------

func _r8(name: String, origin: Vector2) -> void:
	await _fresh()
	_begin(name)
	var crows := _crowd_spawn(origin)
	var lo := Tuning.STEER_EDGE_MARGIN
	var hi := Tuning.VIEW.x - Tuning.STEER_EDGE_MARGIN
	var min_x := INF
	var max_x := -INF
	var bad := 0
	var detail := ""
	while f < WALK_CAP_TICKS and game.state == Game.State.PLAYING:
		var all := true
		for s in crows:
			all = all and s.at_wall
		if all:
			break
		await _step()
		for s in crows:
			min_x = minf(min_x, s.position.x)
			max_x = maxf(max_x, s.position.x)
			if s.position.x < lo or s.position.x > hi:
				bad += 1
				if detail.length() < 600:
					detail += "[f=%d #%d x=%.6f] " % [f, s.spawn_index, s.position.x]
	var landed := 0
	for s in crows:
		if s.at_wall:
			landed += 1
	print("MEASURED %s: x range %.6f..%.6f over %d ticks; %d of %d at the wall; state %s" % [name, min_x, max_x, f,
		landed, crows.size(), Game.State.keys()[game.state]])
	_check("%s: every scarecrow's x stays within [%.0f, %.0f] on every tick" % [name, lo, hi], bad == 0 and f > 0, detail)


## R8 from speed (Step B): a crowd just outside the brake zone, driven toward the edge by separation.
## `side` is -1 for the left edge, +1 for the right. Gate damage is off for this section only, so the
## run lasts until every scarecrow stands at the wall; it is switched back on at the end.
func _r8_brake(name: String, origin: Vector2, side: float) -> void:
	await _fresh()
	game.gate_damage_enabled = false
	_begin(name)
	var crows := _crowd_spawn(origin)
	var lo := Tuning.STEER_EDGE_MARGIN
	var hi := Tuning.VIEW.x - Tuning.STEER_EDGE_MARGIN
	var zone := Tuning.STEER_BRAKE_ZONE
	var dv_limit := Tuning.STEER_MAX_FORCE * tick
	var prev_v := {}
	for s in crows:
		prev_v[s.spawn_index] = s.velocity
	var min_x := INF
	var max_x := -INF
	var x_bad := 0
	var dv_bad := 0
	var max_dv := 0.0
	var max_out := 0.0
	var out_detail := ""
	var detail := ""
	while f < WALK_CAP_TICKS:
		var all := true
		for s in crows:
			all = all and s.at_wall
		if all:
			break
		await _step()
		for s in crows:
			var p := s.position
			var v := s.velocity
			min_x = minf(min_x, p.x)
			max_x = maxf(max_x, p.x)
			if p.x < lo or p.x > hi:
				x_bad += 1
				if detail.length() < 600:
					detail += "[f=%d #%d x=%.6f] " % [f, s.spawn_index, p.x]
			var pv: Vector2 = prev_v[s.spawn_index]
			var dv := (v - pv).length()
			prev_v[s.spawn_index] = v
			max_dv = maxf(max_dv, dv)
			if dv > dv_limit + LIMIT_EPS:
				dv_bad += 1
				if detail.length() < 600:
					detail += "[f=%d #%d dv %.6f] " % [f, s.spawn_index, dv]
			var in_zone := p.x < zone if side < 0.0 else p.x > Tuning.VIEW.x - zone
			var outward := v.x * side
			if in_zone and outward > max_out:
				max_out = outward
				out_detail = "#%d at tick %d, x %.6f" % [s.spawn_index, f, p.x]
	var landed := 0
	for s in crows:
		if s.at_wall:
			landed += 1
	game.gate_damage_enabled = true
	print("MEASURED %s: x range %.6f..%.6f over %d ticks; %d of %d at the wall; largest velocity change %.9f px/s per tick; largest outward x speed inside the %.3f px zone %.6f px/s (%s)" % [
		name, min_x, max_x, f, landed, crows.size(), max_dv, zone, max_out, out_detail])
	_check("%s: every scarecrow's x stays within [%.0f, %.0f] on every tick" % [name, lo, hi],
		x_bad == 0 and f > 0, detail)
	_check("%s: velocity change <= %.6f px/s per tick on every tick (+-%s)" % [name, dv_limit, str(LIMIT_EPS)],
		dv_bad == 0 and f > 0, "largest %.9f; %s" % [max_dv, detail])
	_check("%s: some scarecrow entered the brake zone moving outward faster than %.0f px/s (not vacuous)" % [
		name, R8_BRAKE_MIN_OUTWARD], max_out > R8_BRAKE_MIN_OUTWARD, "largest %.6f px/s (%s)" % [max_out, out_detail])
	_check("%s: every scarecrow reaches the wall" % name, landed == crows.size(), "%d of %d" % [landed, crows.size()])
