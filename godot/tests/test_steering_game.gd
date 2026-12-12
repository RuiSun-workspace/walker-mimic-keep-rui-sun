extends SceneTree
## A9 steering in the game, S1 (CHANGE-BRIEF.md §4.1 R7, R9, R10; §4.3). Runs the real main scene with
## the real spawner, game.rng.seed set right after reset() (tools/balance_sim.gd:30), and the archer
## driven only by A/D key events through Input.parse_input_event (the balance_sim "chase" choice, as
## test_pins_a9.gd:229-243). Writes: spawning_enabled and rng.seed (setup, as test_pins_a9.gd:400-403),
## and World/CrowdSteering.enabled (the test-only switch, R10's "steering off" run). Everything else is
## read. No Steering or CrowdSteering function is called; Game.spawn_interval() is read (as test_rules.gd:100).
##   ./scripts/run-test.sh test_steering_game.gd 60
##
## Frame model (as test_pins_a9.gd:10-14): each run is set up at a SceneTree.physics_frame resume, before
## the nodes' step of that tick; tick t is the t-th nodes' step after the setup, and the resume after it
## shows its result. A scarecrow that enters the tree during step t is recorded as spawned at tick t.
##
## R11 (added in Step D): F3 is sent only as key events through Input.parse_input_event. The test reads
## World/SteeringDebug.visible and compares positions with the view on against run A. A headless run
## draws nothing (the renderer is a dummy, evidence/a7-probes/probe_headless.log), so this test CANNOT
## see the drawing: whether the lines show the decision is a human check with F3 on.

const MAIN := preload("res://game/main.tscn")

# ---- run design (chosen, not measured) ------------------------------------------------------------
const SEED := 7                        # as test_pins_a9.gd:36 (F_SEED)
const DEADZONE := 8.0                  # px; as tools/balance_sim.gd:56-59 and test_pins_a9.gd:37
const X_EPS := 1e-3                    # px; spawn x pinned to 4 decimals
const GAP_EPS := 1e-3                  # px; pack members are float32 positions
const R10_WINDOW_S := 1.0              # CHANGE-BRIEF.md R10
const R10_MIN_PAIR := 40.0             # px, CHANGE-BRIEF.md R10

# ---- INVARIANT pinned by test_pins_a9.gd:45-48 (measured on baseline 2026-12-12) ----------------
# Spawn events before PACK_START with seed 7: [tick, x, scarecrows added].
const SPAWNS_BEFORE_PACK_START := [
	[60, 560.5481, 1], [240, 880.2012, 1], [416, 1104.4673, 1], [589, 837.8662, 1], [759, 988.3707, 1],
	[926, 936.5927, 1], [1091, 115.7193, 1], [1252, 287.9043, 1], [1412, 1060.9705, 1],
	[1568, 503.1537, 1], [1722, 107.2866, 1]]


## Reads the delta the engine hands to _physics_process; writes nothing in the game.
class TickProbe extends Node:
	var delta := 0.0
	func _physics_process(d: float) -> void:
		delta = d


var game: Game
var steering: Node
var tick := 0.0
var passed := 0
var failed := 0

var f := 0
var recording := false
var events: Array = []                 # per spawn event: {tick, n, xs, ys, idx, elapsed, interval}
var held_key := KEY_NONE


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = MAIN.instantiate() as Game
	game.spawning_enabled = false
	root.add_child(game)
	steering = game.get_node("World/CrowdSteering")
	var probe := TickProbe.new()
	root.add_child(probe)
	game.enemies.child_entered_tree.connect(_on_enemy_added)
	await process_frame
	for i in 3:
		await physics_frame
	tick = probe.delta
	print("INFO tick %.17f s; seed %d; PACK_START %.1f s, every %d-th event, %d members %.0f px apart, next wait x%.1f" % [
		tick, SEED, Tuning.PACK_START, Tuning.PACK_EVERY, Tuning.PACK_SIZE, Tuning.PACK_GAP, Tuning.PACK_TIMER_SCALE])

	var a: Dictionary = await _play("run A (steering on)", true)
	var b: Dictionary = await _play("run B (steering on, same seed and input)", true)
	var c: Dictionary = await _play("run C (steering off, same seed and input)", false)

	_r7(a, b)
	_r9(a)
	_r10(a, true)
	_r10(c, false)
	await _r11(a)
	print("RESULT test_steering_game: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS %s  (%s)" % [name, detail])
	else:
		failed += 1
		print("FAIL %s  (%s)" % [name, detail])


# ---- one seeded run ------------------------------------------------------------------------------

## Plays one whole run of S1 and returns {name, frames, events, end_tick, state, kills}. frames[t] is a
## Dictionary spawn_index -> position of every live scarecrow at the resume after tick t.
func _play(name: String, steering_on: bool) -> Dictionary:
	print("---- %s ----" % name)
	game.spawning_enabled = false
	game.reset()
	await process_frame
	await physics_frame
	game.reset()
	game.rng.seed = SEED
	steering.enabled = steering_on
	game.spawning_enabled = true
	events = []
	f = 0
	recording = true
	var frames: Array = [{}]
	var cap := ceili((Tuning.SURVIVE_TIME + 1.0) / tick)
	var debug_view: Node2D = game.get_node("World/SteeringDebug")
	var view_on_ticks := 0                  # R11: ticks with the debug view visible (read only)
	while game.state == Game.State.PLAYING and f < cap:
		_chase()
		await physics_frame
		f += 1
		if debug_view.visible:
			view_on_ticks += 1
		var rec := {}
		for c in game.enemies.get_children():
			var s := c as Scarecrow
			if s != null and not s.is_dead() and not s.is_queued_for_deletion():
				rec[s.spawn_index] = s.position
		frames.append(rec)
	recording = false
	_hold_key(KEY_NONE)
	var state_name: String = Game.State.keys()[game.state]
	var spawned := 0
	for e: Dictionary in events:
		spawned += e.xs.size()
	print("MEASURED %s: ended at tick %d, %s, gate %.6f, kills %d; %d spawn events, %d scarecrows" % [
		name, f, state_name, game.gate_hp, game.kills, events.size(), spawned])
	var out := {"name": name, "frames": frames, "events": events.duplicate(true), "end_tick": f,
		"state": state_name, "kills": game.kills, "view_on_ticks": view_on_ticks}
	game.spawning_enabled = false
	steering.enabled = true
	return out


func _on_enemy_added(n: Node) -> void:
	if not recording:
		return
	var s := n as Scarecrow
	var t := f + 1                          # added during the nodes' step of tick f + 1
	if events.is_empty() or int(events.back().tick) != t:
		events.append({"tick": t, "n": events.size() + 1, "xs": [], "ys": [], "idx": [],
			"elapsed": game.elapsed, "interval": game.spawn_interval()})
	var e: Dictionary = events.back()
	e.xs.append(s.position.x)
	e.ys.append(s.position.y)
	e.idx.append(s.spawn_index)


# ---- input (as test_pins_a9.gd:209-243) ----------------------------------------------------------

func _send_key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _hold_key(want: Key) -> void:
	if want == held_key:
		return
	if held_key != KEY_NONE:
		_send_key(held_key, false)
	if want != KEY_NONE:
		_send_key(want, true)
	held_key = want


## Holds A or D toward the scarecrow nearest the wall (tools/balance_sim.gd:46-59).
func _chase() -> void:
	var best: Scarecrow = null
	for e in get_nodes_in_group("enemies"):
		var s := e as Scarecrow
		if s and (best == null or s.position.y > best.position.y):
			best = s
	var want := KEY_NONE
	if best != null:
		var dx := best.position.x - game.archer.position.x
		if dx > DEADZONE:
			want = KEY_D
		elif dx < -DEADZONE:
			want = KEY_A
	_hold_key(want)


# ---- R7: determinism -----------------------------------------------------------------------------

func _r7(a: Dictionary, b: Dictionary) -> void:
	print("---- R7 ----")
	var fa: Array = a.frames
	var fb: Array = b.frames
	var first := ""
	var diffs := 0
	var compared := 0
	for t in mini(fa.size(), fb.size()):
		var da: Dictionary = fa[t]
		var db: Dictionary = fb[t]
		compared += da.size()
		var same := da.size() == db.size()
		if same:
			for k in da:
				if not db.has(k) or db[k] != da[k]:
					same = false
					break
		if not same:
			diffs += 1
			if first == "":
				first = "tick %d: run A %d scarecrows, run B %d" % [t, da.size(), db.size()]
				for k in da:
					if not db.has(k):
						first += "; #%d missing in B" % k
						break
					if db[k] != da[k]:
						first += "; #%d A %s B %s" % [k, str(da[k]), str(db[k])]
						break
	print("MEASURED R7: run A %d ticks (%s, kills %d), run B %d ticks (%s, kills %d); %d scarecrow-ticks compared; %d ticks differ" % [
		a.end_tick, a.state, a.kills, b.end_tick, b.state, b.kills, compared, diffs])
	_check("R7 two seeded runs with the same scripted input end on the same tick in the same state",
		a.end_tick == b.end_tick and a.state == b.state and a.kills == b.kills,
		"A tick %d %s kills %d, B tick %d %s kills %d" % [a.end_tick, a.state, a.kills, b.end_tick, b.state, b.kills])
	_check("R7 identical scarecrow positions on every tick, matched by spawn index, to the end of the run",
		diffs == 0 and fa.size() == fb.size(), "%d ticks differ; first: %s" % [diffs, first if first != "" else "none"])


# ---- R9: pack spawns -----------------------------------------------------------------------------

func _r9(a: Dictionary) -> void:
	print("---- R9 (run A) ----")
	var evs: Array = a.events
	var before: Array = []
	var after: Array = []
	for e: Dictionary in evs:
		if e.elapsed < Tuning.PACK_START:
			before.append(e)
		else:
			after.append(e)

	# Before PACK_START: today's events exactly.
	var b_ok := before.size() == SPAWNS_BEFORE_PACK_START.size()
	var b_detail := "measured %d events, pinned %d; " % [before.size(), SPAWNS_BEFORE_PACK_START.size()]
	for i in mini(before.size(), SPAWNS_BEFORE_PACK_START.size()):
		var e: Dictionary = before[i]
		var p: Array = SPAWNS_BEFORE_PACK_START[i]
		if int(e.tick) != int(p[0]) or e.xs.size() != int(p[2]) or absf(float(e.xs[0]) - float(p[1])) > X_EPS:
			b_ok = false
			b_detail += "#%d got [%d, %.4f, %d] pinned [%d, %.4f, %d]; " % [i, e.tick, e.xs[0], e.xs.size(),
				p[0], p[1], p[2]]
	_check("R9 before %.0f s: every spawn event (tick, x, one scarecrow) equals today's %d (test_pins_a9.gd:45-48)" % [
		Tuning.PACK_START, SPAWNS_BEFORE_PACK_START.size()], b_ok, b_detail + "all equal" if b_ok else b_detail)

	# From PACK_START on: which events are packs.
	var want_packs := PackedInt32Array()
	var got_packs := PackedInt32Array()
	for e: Dictionary in after:
		if int(e.n) % Tuning.PACK_EVERY == 0:
			want_packs.append(e.n)
		if e.xs.size() > 1:
			got_packs.append(e.n)
	var singles_ok := true
	for e: Dictionary in evs:
		if not (int(e.n) in want_packs) and e.xs.size() != 1:
			singles_ok = false
	print("MEASURED R9: %d events from %.0f s on (numbers %d..%d); packs at event numbers %s" % [after.size(),
		Tuning.PACK_START, after[0].n if after.size() > 0 else -1, after.back().n if after.size() > 0 else -1,
		str(got_packs)])
	_check("R9 from %.0f s on, exactly the events numbered a multiple of %d (counted from the start of the run) are packs" % [
		Tuning.PACK_START, Tuning.PACK_EVERY], want_packs.size() > 0 and got_packs == want_packs and singles_ok,
		"expected %s, got %s; every other event one scarecrow: %s" % [str(want_packs), str(got_packs), singles_ok])

	# Each pack's shape.
	var shape_bad := ""
	var x_lo := INF
	var x_hi := -INF
	for e: Dictionary in after:
		if e.xs.size() <= 1:
			continue
		var xs: Array = e.xs.duplicate()
		xs.sort()
		var ok: bool = e.xs.size() == Tuning.PACK_SIZE
		for k in xs.size():
			ok = ok and float(e.ys[k]) == -40.0
			x_lo = minf(x_lo, xs[k])
			x_hi = maxf(x_hi, xs[k])
			if k > 0:
				ok = ok and absf(float(xs[k]) - float(xs[k - 1]) - Tuning.PACK_GAP) <= GAP_EPS
		if not ok:
			shape_bad += "[event %d tick %d xs %s ys %s] " % [e.n, e.tick, str(e.xs), str(e.ys)]
	print("MEASURED R9: pack member x range %.4f..%.4f" % [x_lo, x_hi])
	_check("R9 every pack is %d scarecrows %.0f px apart (+-%s) at y -40" % [Tuning.PACK_SIZE, Tuning.PACK_GAP,
		str(GAP_EPS)], got_packs.size() > 0 and shape_bad == "", shape_bad if shape_bad != "" else "%d packs" % got_packs.size())
	_check("R9 every pack member spawns inside the single-spawn x range [60, %.0f]" % (Tuning.VIEW.x - 60.0),
		got_packs.size() > 0 and x_lo >= 60.0 and x_hi <= Tuning.VIEW.x - 60.0, "members x %.4f..%.4f" % [x_lo, x_hi])

	# The wait after each event: PACK_TIMER_SCALE intervals after a pack, one interval otherwise.
	var pack_waits := ""
	var pack_bad := 0
	var pack_n := 0
	var single_bad := 0
	var single_n := 0
	var worst_single := 0.0
	for i in range(evs.size() - 1):
		var e: Dictionary = evs[i]
		var wait: float = (int(evs[i + 1].tick) - int(e.tick)) * tick
		var is_pack: bool = e.xs.size() > 1
		var expect: float = e.interval * (Tuning.PACK_TIMER_SCALE if is_pack else 1.0)
		var err := absf(wait - expect)
		if is_pack:
			pack_n += 1
			pack_waits += "[event %d: %.4f s, expected %.4f] " % [e.n, wait, expect]
			if err > tick + 1e-9:
				pack_bad += 1
		elif e.elapsed >= Tuning.PACK_START:
			single_n += 1
			worst_single = maxf(worst_single, err)
			if err > tick + 1e-9:
				single_bad += 1
	print("MEASURED R9: waits after packs %s" % pack_waits)
	_check("R9 after every pack the next spawn waits %.0f intervals (+-1 tick)" % Tuning.PACK_TIMER_SCALE,
		pack_n > 0 and pack_bad == 0, "%d of %d off; %s" % [pack_bad, pack_n, pack_waits])
	_check("R9 after every single spawn from %.0f s on the next spawn waits one interval (+-1 tick)" % Tuning.PACK_START,
		single_n > 0 and single_bad == 0, "%d of %d off; largest error %.6f s" % [single_bad, single_n, worst_single])


# ---- R10: packs fan out in play ------------------------------------------------------------------

func _r10(run: Dictionary, steering_on: bool) -> void:
	print("---- R10 %s ----" % run.name)
	var frames: Array = run.frames
	var window := roundi(R10_WINDOW_S / tick)
	var measured := 0
	var skipped := 0
	var bad := 0
	var detail := ""
	var worst_first := 0                   # steering on: latest tick (after spawn) all pairs reached 40 px
	var off_min := INF
	var off_max := -INF
	for e: Dictionary in run.events:
		if e.idx.size() <= 1:
			continue
		var t0: int = e.tick
		var alive := t0 + window < frames.size()
		if alive:
			for t in range(t0, t0 + window + 1):
				for k in e.idx:
					if not (frames[t] as Dictionary).has(k):
						alive = false
		if not alive:
			skipped += 1
			continue
		measured += 1
		var first_all := -1
		var min_at_end := INF
		for t in range(t0, t0 + window + 1):
			var fr: Dictionary = frames[t]
			var min_pair := INF
			var adj_min := INF
			var adj_max := -INF
			for i in e.idx.size():
				for j in range(i + 1, e.idx.size()):
					var d: float = (fr[e.idx[i]] as Vector2).distance_to(fr[e.idx[j]])
					min_pair = minf(min_pair, d)
					if j == i + 1:
						adj_min = minf(adj_min, d)
						adj_max = maxf(adj_max, d)
			if first_all < 0 and min_pair >= R10_MIN_PAIR:
				first_all = t - t0
			if t == t0 + window:
				min_at_end = min_pair
			off_min = minf(off_min, adj_min)
			off_max = maxf(off_max, adj_max)
		if steering_on:
			worst_first = maxi(worst_first, first_all if first_all >= 0 else 1 << 30)
			detail += "[event %d: all pairs >= %.0f px from tick +%d; closest at +%d %.3f px] " % [e.n, R10_MIN_PAIR,
				first_all, window, min_at_end]
			if first_all < 0:
				bad += 1
		else:
			detail += "[event %d: closest at +%d %.3f px] " % [e.n, window, min_at_end]
	print("MEASURED R10 %s: %d packs measured, %d skipped (a member died or the run ended within %.1f s); %s" % [
		run.name, measured, skipped, R10_WINDOW_S, detail])
	_check("R10 %s: at least one pack measured (all members alive for the whole %.1f s)" % [run.name, R10_WINDOW_S],
		measured > 0, "%d measured, %d skipped" % [measured, skipped])
	if steering_on:
		_check("R10 %s: within %.1f s of spawning, every pair in every measured pack is >= %.0f px apart" % [
			run.name, R10_WINDOW_S, R10_MIN_PAIR], measured > 0 and bad == 0,
			"%d of %d packs never reached it; slowest reached it at tick +%d of %d" % [bad, measured, worst_first, window])
	else:
		_check("R10 %s: neighbours in every measured pack stay %.0f px apart for the whole %.1f s (+-%s)" % [
			run.name, Tuning.PACK_GAP, R10_WINDOW_S, str(GAP_EPS)],
			measured > 0 and absf(off_min - Tuning.PACK_GAP) <= GAP_EPS and absf(off_max - Tuning.PACK_GAP) <= GAP_EPS,
			"neighbour distance %.6f..%.6f px" % [off_min, off_max])


# ---- R11: the debug view (added in Step D) ---------------------------------------------------------

## One F3 key press and release through Input.parse_input_event, then one rendered frame.
func _press_f3() -> void:
	_send_key(KEY_F3, true)
	_send_key(KEY_F3, false)
	await process_frame


func _r11(a: Dictionary) -> void:
	print("---- R11 ----")
	var debug_view: Node2D = game.get_node("World/SteeringDebug")
	_check("R11 setup: World/SteeringDebug is World's last child, hidden, PROCESS_MODE_ALWAYS",
		game.world.get_child(game.world.get_child_count() - 1) == debug_view and not debug_view.visible
		and debug_view.process_mode == Node.PROCESS_MODE_ALWAYS,
		"last child %s, visible %s, process_mode %d" % [game.world.get_child(game.world.get_child_count() - 1).name,
		debug_view.visible, debug_view.process_mode])

	# After a run has ended: World is DISABLED (main.gd _end), the view still toggles.
	var ended: String = Game.State.keys()[game.state]
	var world_off := game.world.process_mode == Node.PROCESS_MODE_DISABLED
	await _press_f3()
	var after_1 := debug_view.visible
	await _press_f3()
	var after_2 := debug_view.visible
	print("MEASURED R11 after the run ended (state %s, World DISABLED %s): F3 -> visible %s, F3 -> visible %s" % [
		ended, world_off, after_1, after_2])
	_check("R11 after the run ended (World DISABLED): one F3 shows the view, a second hides it",
		game.state != Game.State.PLAYING and world_off and after_1 and not after_2,
		"state %s, World DISABLED %s, visible %s then %s" % [ended, world_off, after_1, after_2])

	# In play: one F3 shows it, a second hides it.
	game.spawning_enabled = false
	game.reset()
	await process_frame
	var playing := game.state == Game.State.PLAYING and game.world.process_mode != Node.PROCESS_MODE_DISABLED
	await _press_f3()
	var play_1 := debug_view.visible
	await _press_f3()
	var play_2 := debug_view.visible
	print("MEASURED R11 in play (state PLAYING %s): F3 -> visible %s, F3 -> visible %s" % [playing, play_1, play_2])
	_check("R11 in play: one F3 press flips SteeringDebug.visible to true, a second flips it back",
		playing and play_1 and not play_2, "playing %s, visible %s then %s" % [playing, play_1, play_2])

	# Run D: run A's seed and scripted input, with the view shown from tick 0.
	await _press_f3()
	var on_at_start := debug_view.visible
	var d: Dictionary = await _play("run D (steering on, debug view on from tick 0, run A's seed and input)", true)
	var fa: Array = a.frames
	var fd: Array = d.frames
	var diffs := 0
	var first := ""
	for t in mini(fa.size(), fd.size()):
		var da: Dictionary = fa[t]
		var dd: Dictionary = fd[t]
		var same := da.size() == dd.size()
		if same:
			for k in da:
				if not dd.has(k) or dd[k] != da[k]:
					same = false
					break
		if not same:
			diffs += 1
			if first == "":
				first = "tick %d: run A %d scarecrows, run D %d" % [t, da.size(), dd.size()]
	print("MEASURED R11 run D: view on at start %s, visible on %d of %d ticks; ended at tick %d (%s, kills %d) vs run A %d (%s, kills %d); %d ticks differ" % [
		on_at_start, d.view_on_ticks, d.end_tick, d.end_tick, d.state, d.kills, a.end_tick, a.state, a.kills, diffs])
	_check("R11 run D: the view is visible from tick 0 on every tick of the run",
		on_at_start and d.view_on_ticks == d.end_tick, "on at start %s, visible on %d of %d ticks" % [on_at_start,
		d.view_on_ticks, d.end_tick])
	_check("R11 a seeded S1 run with the view on gives identical scarecrow positions on every tick to run A (view off), by spawn index",
		diffs == 0 and fa.size() == fd.size() and d.state == a.state and d.kills == a.kills,
		"%d ticks differ; first: %s; run A %d ticks, run D %d ticks" % [diffs, first if first != "" else "none",
		a.end_tick, d.end_tick])
	await _press_f3()                     # hide it again
