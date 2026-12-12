extends SceneTree
## A9 Step 2 pins (CHANGE-BRIEF.md §4.1): what the scarecrows and the spawner do NOW, before any
## steering exists. Runs the real main scene. Scarecrows are placed only with Game.spawn_scarecrow();
## the archer moves only by keyboard events (Input.parse_input_event, A/D); everything else is read.
## The only writes are the setup writes the earlier tests make: spawning_enabled, game.rng.seed right
## after reset(), and the archer's process_mode (test_rules.gd:60-62, :93). No scarecrow variable is
## assigned and no scarecrow method is called.
##   ./scripts/run-test.sh test_pins_a9.gd 30     (and 60, 144)
##
## Frame model (as test_pins_a7.gd:8-16). The script resumes on SceneTree.physics_frame, which is
## emitted before the nodes' physics step of that tick. Setup (spawns, keys) is done at such a resume,
## so the nodes act on it in the same step: tick t of a scenario is the t-th nodes' step after its
## setup, and the resume after it shows its result. Every per-tick amount is derived from the tick
## length, read from the delta the engine hands a node; nothing assumes 60.
##
## CHANGES = numbers CHANGE-BRIEF.md changes on purpose (R2, R3, R5, R9, R10); re-pinned in their own
## commit after the change. INVARIANT = must survive the change (R1, R5, R9, §4.2).
## Measured at --fixed-fps 30, 60 and 144: every number below was the same at all three rates
## (the tick is 1/60 s at each; the archer's AnimationTree runs on the physics clock, archer.tscn:194),
## so there is one set.

const MAIN := preload("res://game/main.tscn")
const PACK_START := 30.0          # s; CHANGE-BRIEF.md §4.0 (not in tuning.gd until the change)

# ---- scenario design (chosen, not measured) ----------------------------------------------------
const A_SPAWN := Vector2(200, 100)
const B_LEFT := Vector2(630, 100)                  # 20 px apart in x, same y
const B_RIGHT := Vector2(650, 100)
const C_POINT := Vector2(400, 100)                 # both scarecrows here
const D_STANDING := Vector2(640, Tuning.SCARECROW_STOP_Y)
const D_WALKER := Vector2(640, -40)                # spawned one tick after D_STANDING
const E_WALL_XS := [300.0, 640.0, 980.0]
const E_TICKS := 120                               # ticks of gate damage watched in (e)
const WALL_HOLD_TICKS := 30                        # ticks watched after the last walker lands in (a)-(d)
const WALK_CAP_TICKS := 3000                       # give up on a walk after this many ticks
const F_SEED := 7
const F_DEADZONE := 8.0                            # px; as tools/balance_sim.gd:56-59
const STEP_EPS := 1e-4                             # px; position is float32 (ulp 6.1e-5 near 530)
const HP_EPS := 1e-9                               # gate_hp is a float64
const X_EPS := 1e-3                                # px; spawn x is pinned to 4 decimals

# ---- INVARIANT: measured on baseline 2026-12-12 ------------------------------------------------
const A_WALL_TICK := 574           # measured on baseline 2026-12-12: 430 px at 0.75 px/tick, last step 0.25
# measured on baseline 2026-12-12: (f) spawn events before PACK_START, [tick, x, scarecrows added]
const F_SPAWNS_BEFORE := [
	[60, 560.5481, 1], [240, 880.2012, 1], [416, 1104.4673, 1], [589, 837.8662, 1], [759, 988.3707, 1],
	[926, 936.5927, 1], [1091, 115.7193, 1], [1252, 287.9043, 1], [1412, 1060.9705, 1],
	[1568, 503.1537, 1], [1722, 107.2866, 1]]

# ---- CHANGES: measured on baseline 2026-12-12 --------------------------------------------------
const B_WALL_GAP := 20.0           # measured on baseline 2026-12-12: x gap when both stand at the wall
const C_WALL_GAP := 0.0            # measured on baseline 2026-12-12
const D_LAND_X := 640.0            # measured on baseline 2026-12-12: the walker lands on the standing one
# measured on baseline 2026-12-12: (f) spawn events from PACK_START on, [tick, x, scarecrows added]
const F_SPAWNS_AFTER := [
	[1873, 487.2622, 1], [2022, 567.9755, 1], [2168, 731.8849, 1], [2312, 671.3198, 1],
	[2454, 1024.5717, 1], [2593, 644.8488, 1], [2730, 1171.1466, 1], [2864, 776.1727, 1],
	[2996, 689.0020, 1], [3126, 524.1180, 1], [3254, 503.9114, 1], [3380, 844.6903, 1],
	[3504, 436.3215, 1], [3625, 1158.2363, 1], [3745, 1002.2548, 1], [3862, 88.9865, 1],
	[3978, 773.8058, 1], [4092, 1129.9153, 1], [4204, 178.3256, 1], [4314, 435.4268, 1],
	[4422, 742.8502, 1], [4528, 160.3681, 1], [4632, 78.5288, 1], [4735, 613.5623, 1],
	[4836, 462.4601, 1], [4936, 998.5999, 1], [5034, 111.8747, 1], [5130, 416.4284, 1],
	[5224, 429.0088, 1], [5317, 309.1609, 1]]
const F_END_TICK := 5401           # measured on baseline 2026-12-12 (elapsed 90.016667 s)
const F_END_STATE := "WON"         # measured on baseline 2026-12-12
const F_END_GATE_HP := 100.0       # measured on baseline 2026-12-12
const F_END_KILLS := 36            # measured on baseline 2026-12-12


## Reads the delta the engine hands to _physics_process; it writes nothing in the game.
class TickProbe extends Node:
	var delta := 0.0
	func _physics_process(d: float) -> void:
		delta = d


var game: Game
var tick := 0.0                    # s per physics tick, measured
var changes: Array[String] = []
var invariant: Array[String] = []
var passed := 0
var failed := 0

var scen := ""
var f := 0                         # ticks completed since the scenario's setup
var spawn_events: Array = []       # (f) [tick, x, count]
var held_key := KEY_NONE

var wall_prev := {}                # instance id -> position, for scarecrows at the wall
var wall_checked := 0
var wall_moves := 0
var wall_detail := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = MAIN.instantiate() as Game
	game.spawning_enabled = false
	root.add_child(game)
	var probe := TickProbe.new()
	root.add_child(probe)
	game.enemies.child_entered_tree.connect(_on_enemy_added)
	await process_frame
	for i in 3:
		await physics_frame
	tick = probe.delta
	print("INFO tick %.17f s (1 / physics_ticks_per_second = %.17f); SCARECROW_SPEED x tick = %.9f px" % [
		tick, 1.0 / Engine.physics_ticks_per_second, Tuning.SCARECROW_SPEED * tick])
	_inv("setup: the tick handed to nodes is 1 / physics_ticks_per_second",
		tick > 0.0 and is_equal_approx(tick, 1.0 / Engine.physics_ticks_per_second), "tick %.17f" % tick)

	await _scen_a()
	await _scen_pair("b", B_LEFT, B_RIGHT, B_WALL_GAP)
	await _scen_pair("c", C_POINT, C_POINT, C_WALL_GAP)
	await _scen_d()
	await _scen_e()
	await _scen_f()
	_inv("a scarecrow at the wall never moves (%d scarecrow-ticks in (a)-(f))" % wall_checked,
		wall_checked > 0 and wall_moves == 0, wall_detail)

	print("== CHANGES (changed on purpose: CHANGE-BRIEF.md R2, R3, R5, R9, R10; re-pinned after the change) ==")
	for line in changes:
		print(line)
	print("== INVARIANT (must survive the change: R1, R5, R9, §4.2) ==")
	for line in invariant:
		print(line)
	print("RESULT test_pins_a9: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


# ---- checks -------------------------------------------------------------------------------------

func _record(group: Array[String], name: String, ok: bool, detail: String) -> void:
	if ok:
		passed += 1
		group.append("PASS %s" % name)
	else:
		failed += 1
		group.append("FAIL %s  %s" % [name, detail])


func _chg(name: String, ok: bool, detail: String = "") -> void:
	_record(changes, name, ok, detail)


func _inv(name: String, ok: bool, detail: String = "") -> void:
	_record(invariant, name, ok, detail)


# ---- stepping and setup -------------------------------------------------------------------------

## One physics tick; then the wall watcher reads every live scarecrow.
func _step() -> void:
	await physics_frame
	f += 1
	_watch_wall()


func _watch_wall() -> void:
	var seen := {}
	for c in game.enemies.get_children():
		var s := c as Scarecrow
		if s == null or s.is_queued_for_deletion() or s.is_dead():
			continue
		var id := s.get_instance_id()
		seen[id] = true
		if wall_prev.has(id):
			wall_checked += 1
			if s.position != wall_prev[id]:
				wall_moves += 1
				wall_detail += "[%s f=%d %s -> %s] " % [scen, f, str(wall_prev[id]), str(s.position)]
		if s.at_wall:
			wall_prev[id] = s.position
		else:
			wall_prev.erase(id)
	for id in wall_prev.keys():
		if not seen.has(id):
			wall_prev.erase(id)


## Clean field, spawning off, archer on or off. Returns at a physics_frame resume, so the next nodes'
## step is tick 1 of whatever is set up next.
func _fresh(archer_on: bool) -> void:
	scen = ""
	game.spawning_enabled = false
	game.reset()
	game.archer.process_mode = Node.PROCESS_MODE_INHERIT if archer_on else Node.PROCESS_MODE_DISABLED
	await process_frame
	await physics_frame
	wall_prev.clear()


func _begin(name: String) -> void:
	scen = name
	f = 0
	print("---- scenario %s ----" % name)


func _hold(ticks: int) -> void:
	for i in ticks:
		await _step()


# ---- input --------------------------------------------------------------------------------------

func _send_key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


## Holds `want` (KEY_NONE = no key): releases the key held before, presses the new one.
func _hold_key(want: Key) -> void:
	if want == held_key:
		return
	if held_key != KEY_NONE:
		_send_key(held_key, false)
	if want != KEY_NONE:
		_send_key(want, true)
	held_key = want


## The balance_sim "chase" choice (tools/balance_sim.gd:46-59), sent as A/D key events.
func _chase() -> void:
	var best: Scarecrow = null
	for e in get_nodes_in_group("enemies"):
		var s := e as Scarecrow
		if s and (best == null or s.position.y > best.position.y):
			best = s
	var want := KEY_NONE
	if best != null:
		var dx := best.position.x - game.archer.position.x
		if dx > F_DEADZONE:
			want = KEY_D
		elif dx < -F_DEADZONE:
			want = KEY_A
	_hold_key(want)


# ---- listeners (read only) ----------------------------------------------------------------------

func _on_enemy_added(n: Node) -> void:
	if scen != "f":
		return
	var s := n as Scarecrow
	var t := f + 1                          # added during the nodes' step of tick f + 1
	if not spawn_events.is_empty() and int(spawn_events.back()[0]) == t:
		spawn_events.back()[2] += 1
	else:
		spawn_events.append([t, s.position.x, 1])


# ---- scenarios ----------------------------------------------------------------------------------

## (a) One scarecrow alone at (200, 100).
func _scen_a() -> void:
	await _fresh(false)
	_begin("a")
	var s := game.spawn_scarecrow(A_SPAWN)
	var expect_step := Tuning.SCARECROW_SPEED * tick
	var x_bad := 0
	var x_detail := ""
	var step_bad := 0
	var step_detail := ""
	var max_err := 0.0
	var wall_tick := -1
	var last_step := 0.0
	var prev_y := s.position.y
	while wall_tick < 0 and f < WALK_CAP_TICKS:
		await _step()
		var dy := s.position.y - prev_y
		prev_y = s.position.y
		if s.position.x != A_SPAWN.x:
			x_bad += 1
			x_detail += "[f=%d x=%.6f] " % [f, s.position.x]
		if s.at_wall:
			wall_tick = f
			last_step = dy
		else:
			var err := absf(dy - expect_step)
			max_err = maxf(max_err, err)
			if err > STEP_EPS:
				step_bad += 1
				step_detail += "[f=%d dy=%.6f] " % [f, dy]
	var y_wall := s.position.y
	await _hold(WALL_HOLD_TICKS)
	print("MEASURED a: wall at tick %d, y %.6f, last step %.6f, largest error of a step against %.6f before it %.9f, x %.6f" % [
		wall_tick, y_wall, last_step, expect_step, max_err, s.position.x])
	_inv("(a) x stays %.0f on every tick until the wall (%d ticks)" % [A_SPAWN.x, wall_tick],
		x_bad == 0 and wall_tick > 0, x_detail)
	_inv("(a) y grows by SCARECROW_SPEED x tick (%.6f px) on every tick before the wall (+-%s)" % [
		expect_step, str(STEP_EPS)], step_bad == 0 and wall_tick > 1, step_detail)
	_inv("(a) on the wall tick y = SCARECROW_STOP_Y exactly and the step is at most SCARECROW_SPEED x tick",
		y_wall == Tuning.SCARECROW_STOP_Y and last_step > 0.0 and last_step <= expect_step + STEP_EPS,
		"y %.6f step %.6f" % [y_wall, last_step])
	_inv("(a) reaches the wall on tick %d" % A_WALL_TICK, wall_tick == A_WALL_TICK, "measured %d" % wall_tick)


## (b)/(c) Two walking scarecrows spawned at p1 and p2.
func _scen_pair(name: String, p1: Vector2, p2: Vector2, gap_pin: float) -> void:
	await _fresh(false)
	_begin(name)
	var s1 := game.spawn_scarecrow(p1)
	var s2 := game.spawn_scarecrow(p2)
	var w1 := -1
	var w2 := -1
	var x_bad := 0
	var x_detail := ""
	var all_finite := true
	while (w1 < 0 or w2 < 0) and f < WALK_CAP_TICKS:
		await _step()
		all_finite = all_finite and s1.position.is_finite() and s2.position.is_finite()
		if s1.position.x != p1.x or s2.position.x != p2.x:
			x_bad += 1
			x_detail += "[f=%d x %.6f %.6f] " % [f, s1.position.x, s2.position.x]
		if w1 < 0 and s1.at_wall:
			w1 = f
		if w2 < 0 and s2.at_wall:
			w2 = f
	var gap := absf(s2.position.x - s1.position.x)
	var both := w1 > 0 and w2 > 0
	await _hold(WALL_HOLD_TICKS)
	print("MEASURED %s: wall at ticks %d and %d, x %.6f and %.6f, gap at the wall %.6f px, finite %s" % [
		name, w1, w2, s1.position.x, s2.position.x, gap, all_finite])
	_chg("(%s) x of both equals the spawn x (%.0f, %.0f) on every tick until both stand at the wall" % [
		name, p1.x, p2.x], both and x_bad == 0, x_detail)
	_chg("(%s) x gap when both stand at the wall = %.1f px" % [name, gap_pin],
		both and absf(gap - gap_pin) <= STEP_EPS, "measured %.6f (wall ticks %d %d)" % [gap, w1, w2])


## (d) One scarecrow standing at the wall at x 640; a walker dropped onto it one tick later.
func _scen_d() -> void:
	await _fresh(false)
	_begin("d")
	var st := game.spawn_scarecrow(D_STANDING)
	await _step()
	var wk := game.spawn_scarecrow(D_WALKER)
	var spawn_f := f
	var st_bad := 0
	var st_detail := ""
	var up := 0
	var prev_y := wk.position.y
	var land_f := -1
	while land_f < 0 and f < WALK_CAP_TICKS:
		await _step()
		if st.position != D_STANDING or not st.at_wall:
			st_bad += 1
			st_detail += "[f=%d %s wall=%s] " % [f, str(st.position), st.at_wall]
		if wk.position.y < prev_y:
			up += 1
		prev_y = wk.position.y
		if wk.at_wall:
			land_f = f
	var land := wk.position
	for i in WALL_HOLD_TICKS:
		await _step()
		if st.position != D_STANDING or not st.at_wall:
			st_bad += 1
			st_detail += "[f=%d %s wall=%s] " % [f, str(st.position), st.at_wall]
	print("MEASURED d: walker spawned after tick %d, lands at tick %d (%d ticks) at (%.6f, %.6f); standing one %s" % [
		spawn_f, land_f, land_f - spawn_f, land.x, land.y, str(st.position)])
	_inv("(d) the scarecrow standing at the wall never moves and stays at the wall (%d ticks)" % f,
		st_bad == 0, st_detail)
	_inv("(d) the walker's y never decreases", up == 0 and land_f > 0, "%d upward ticks" % up)
	_chg("(d) the walker lands at x %.1f" % D_LAND_X, land_f > 0 and absf(land.x - D_LAND_X) <= STEP_EPS,
		"measured %.6f (dx %.6f from the standing one)" % [land.x, land.x - D_STANDING.x])


## (e) Three scarecrows standing at the wall: gate HP per tick.
func _scen_e() -> void:
	await _fresh(false)
	_begin("e")
	for x: float in E_WALL_XS:
		game.spawn_scarecrow(Vector2(x, Tuning.SCARECROW_STOP_Y))
	var expect := E_WALL_XS.size() * Tuning.SCARECROW_GATE_DPS * tick
	var g0 := game.gate_hp
	var start := g0
	var bad := 0
	var detail := ""
	for i in E_TICKS:
		await _step()
		var drop := g0 - game.gate_hp
		g0 = game.gate_hp
		if absf(drop - expect) > HP_EPS:
			bad += 1
			detail += "[f=%d drop=%.12f] " % [f, drop]
	print("MEASURED e: gate %.9f -> %.9f in %d ticks; expected %.12f per tick" % [start, game.gate_hp, E_TICKS, expect])
	_inv("(e) gate HP falls by %d x SCARECROW_GATE_DPS x tick (%.6f) on every tick (%d ticks)" % [
		E_WALL_XS.size(), expect, E_TICKS], bad == 0 and game.state == Game.State.PLAYING, detail)


## (f) Seed 7, the real spawner, the archer active and driven by A/D toward the scarecrow nearest the wall.
func _scen_f() -> void:
	await _fresh(true)
	game.reset()
	game.rng.seed = F_SEED
	game.spawning_enabled = true
	_begin("f")
	spawn_events.clear()
	var cap := ceili((Tuning.SURVIVE_TIME + 1.0) / tick)
	while game.state == Game.State.PLAYING and f < cap:
		_chase()
		await _step()
	_hold_key(KEY_NONE)
	var end_f := f
	var state_name: String = Game.State.keys()[game.state]

	var before: Array = []
	var after: Array = []
	for e: Array in spawn_events:
		if e[0] * tick < PACK_START:
			before.append(e)
		else:
			after.append(e)
	var txt := PackedStringArray()
	for e: Array in spawn_events:
		txt.append("[%d, %.4f, %d]" % e)
	print("MEASURED f: %d spawn events (%d before %.0f s): %s" % [spawn_events.size(), before.size(), PACK_START,
		", ".join(txt)])
	print("MEASURED f: end at tick %d, state %s, gate %.9f, kills %d, elapsed %.9f" % [end_f, state_name,
		game.gate_hp, game.kills, game.elapsed])

	_inv("(f) every spawn event before %.0f s (tick, x, 1 scarecrow) equals the measured %d" % [
		PACK_START, F_SPAWNS_BEFORE.size()], _same_events(before, F_SPAWNS_BEFORE), _diff(before, F_SPAWNS_BEFORE))
	_chg("(f) every spawn event from %.0f s on (tick, x, count) equals the measured %d" % [
		PACK_START, F_SPAWNS_AFTER.size()], _same_events(after, F_SPAWNS_AFTER), _diff(after, F_SPAWNS_AFTER))
	_chg("(f) the run ends at tick %d, %s, gate %.1f, %d kills" % [F_END_TICK, F_END_STATE, F_END_GATE_HP,
		F_END_KILLS], end_f == F_END_TICK and state_name == F_END_STATE
		and absf(game.gate_hp - F_END_GATE_HP) <= HP_EPS and game.kills == F_END_KILLS,
		"measured tick %d %s gate %.9f kills %d" % [end_f, state_name, game.gate_hp, game.kills])


func _same_events(got: Array, pinned: Array) -> bool:
	if got.size() != pinned.size():
		return false
	for i in got.size():
		if int(got[i][0]) != int(pinned[i][0]) or int(got[i][2]) != int(pinned[i][2]) \
				or absf(float(got[i][1]) - float(pinned[i][1])) > X_EPS:
			return false
	return true


func _diff(got: Array, pinned: Array) -> String:
	var out := "measured %d events, pinned %d; " % [got.size(), pinned.size()]
	for i in maxi(got.size(), pinned.size()):
		var g: String = "-" if i >= got.size() else "[%d, %.4f, %d]" % got[i]
		var p: String = "-" if i >= pinned.size() else "[%d, %.4f, %d]" % pinned[i]
		if g != p:
			out += "#%d got %s pinned %s; " % [i, g, p]
	return out
