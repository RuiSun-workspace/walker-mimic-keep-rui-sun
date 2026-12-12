extends SceneTree
## A9 steering scenarios: R3 on S2 (previews/crowd_preview.tscn) and R5 on S3
## (previews/wall_arrival_preview.tscn), CHANGE-BRIEF.md §4.1, §4.3. Each preview runs as it does
## for a human: the preview places its layout with Game.spawn_scarecrow() in its _ready, and the
## physics loop does the rest. The test checks the scarecrows it finds against the preview's own
## layout consts, then only reads. Its one write is game.gate_damage_enabled = true for R5's gate
## window (the gate must be measured on the real damage path). No Steering or CrowdSteering call.
##   ./scripts/run-test.sh test_steering_scenarios.gd 60
##
## Frame model (as test_pins_a9.gd:10-14): the preview is added at a SceneTree.physics_frame resume,
## which comes before the nodes' physics step of that tick, so that step is tick 1, and the resume
## after it shows tick 1's result.

const CROWD_SCENE := preload("res://previews/crowd_preview.tscn")
const CROWD := preload("res://previews/crowd_preview.gd")
const WALL_SCENE := preload("res://previews/wall_arrival_preview.tscn")
const WALL := preload("res://previews/wall_arrival_preview.gd")

# ---- the rules' numbers (CHANGE-BRIEF.md §4.1) -------------------------------------------------
const R3_FROM_S := 3.0                 # spacing holds from this time on
const R3_MIN_PAIR := 40.0              # px between any two walking scarecrows
const R3_WALL_BY_S := 16.0             # every scarecrow at the wall by then
const R5_MIN_ASIDE := 35.0             # px from the stander a walker was dropped on
# ---- test design (chosen, not measured) --------------------------------------------------------
const CAP_TICKS := 3000                # give up on a walk after this many ticks
const WALL_HOLD_TICKS := 60            # S3: ticks watched with everyone at the wall, gate damage off
const GATE_TICKS := 30                 # S3: gate window; 8 at the wall x 5 HP/s x 0.5 s = 20 HP < 100
const HP_EPS := 1e-9                   # gate_hp is a float64 (test_pins_a9.gd:39)
const POS_EPS := 1e-3                  # px; layout check only


## Reads the delta the engine hands to _physics_process; writes nothing in the game.
class TickProbe extends Node:
	var delta := 0.0
	func _physics_process(d: float) -> void:
		delta = d


var tick := 0.0
var passed := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var probe := TickProbe.new()
	root.add_child(probe)
	for i in 3:
		await physics_frame
	tick = probe.delta
	print("INFO tick %.17f s" % tick)
	await _r3()
	await _r3_mirror()
	await _r5()
	print("RESULT test_steering_scenarios: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS %s  (%s)" % [name, detail])
	else:
		failed += 1
		print("FAIL %s  (%s)" % [name, detail])


## Live scarecrows under the preview's game, in spawn order.
func _crows(game: Game) -> Array[Scarecrow]:
	var out: Array[Scarecrow] = []
	for c in game.enemies.get_children():
		var s := c as Scarecrow
		if s != null and not s.is_dead() and not s.is_queued_for_deletion():
			out.append(s)
	out.sort_custom(func(a: Scarecrow, b: Scarecrow) -> bool: return a.spawn_index < b.spawn_index)
	return out


func _start(scene: PackedScene) -> Node:
	await physics_frame
	var preview := scene.instantiate()
	root.add_child(preview)
	return preview


func _stop(preview: Node) -> void:
	preview.queue_free()
	await process_frame


# ---- R3: S2, a crowd fans out ---------------------------------------------------------------------

## Runs S2 with the jittered layout (mirror = false) or the exact mirror layout (S2-mirror), and
## returns the measurements both sections assert on.
func _crowd_run(label: String, mirror: bool) -> Dictionary:
	await physics_frame
	var preview := CROWD_SCENE.instantiate()
	preview.set("mirror", mirror)                     # chosen before it enters the tree
	root.add_child(preview)
	var game: Game = preview.get_node("Main")
	var crows := _crows(game)
	var layout := CROWD.layout(mirror)
	var layout_ok := crows.size() == layout.size()
	var jitter_max := 0.0
	var block := CROWD.layout(true)
	for i in mini(crows.size(), layout.size()):
		layout_ok = layout_ok and crows[i].position.distance_to(layout[i]) <= POS_EPS
		jitter_max = maxf(jitter_max, absf(layout[i].x - block[i].x))
	_check("%s setup: the preview placed its %d-scarecrow layout (ORIGIN %s, %dx%d, %.0f px; %s)" % [
		label, layout.size(), str(CROWD.ORIGIN), CROWD.COLS, CROWD.ROWS, CROWD.GAP,
		"exact mirror" if mirror else "x jitter seed %d, up to %.1f px" % [CROWD.JITTER_SEED, CROWD.JITTER]],
		layout_ok, "found %d scarecrows; largest x offset from the block %.6f px" % [crows.size(), jitter_max])

	var from_tick := ceili(R3_FROM_S / tick - 1e-6)
	var high_y := Tuning.SCARECROW_STOP_Y - Tuning.STEER_RADIUS
	var prev_y := {}
	for s in crows:
		prev_y[s.spawn_index] = s.position.y
	var m := {"wall_f": -1, "min_pair": INF, "min_detail": "", "min_high": INF, "high_detail": "",
		"up": 0, "up_detail": "", "finite": true, "gate_ok": true, "f": 0, "n": crows.size()}
	var f := 0
	while f < CAP_TICKS:
		await physics_frame
		f += 1
		var walking: Array[Scarecrow] = []
		var all_wall := true
		for s in crows:
			if not (s.position.is_finite() and s.velocity.is_finite()):
				m.finite = false
			if s.position.y < prev_y[s.spawn_index]:
				m.up += 1
				if m.up_detail.length() < 400:
					m.up_detail += "[f=%d #%d %.6f -> %.6f] " % [f, s.spawn_index, prev_y[s.spawn_index], s.position.y]
			prev_y[s.spawn_index] = s.position.y
			if s.at_wall:
				continue
			all_wall = false
			walking.append(s)
		m.gate_ok = m.gate_ok and game.gate_hp == Tuning.GATE_HP and game.state == Game.State.PLAYING
		if f >= from_tick:
			for i in walking.size():
				for j in range(i + 1, walking.size()):
					var a := walking[i]
					var b := walking[j]
					var d := a.position.distance_to(b.position)
					if d < m.min_pair:
						m.min_pair = d
						m.min_detail = "#%d and #%d at tick %d, y %.3f and %.3f" % [a.spawn_index, b.spawn_index, f,
							a.position.y, b.position.y]
					if a.position.y < high_y and b.position.y < high_y and d < m.min_high:
						m.min_high = d
						m.high_detail = "#%d and #%d at tick %d, y %.3f and %.3f" % [a.spawn_index, b.spawn_index, f,
							a.position.y, b.position.y]
		if all_wall:
			m.wall_f = f
			break
	m.f = f
	m.gate_hp = game.gate_hp
	m.state = Game.State.keys()[game.state]
	await _stop(preview)
	return m


func _r3() -> void:
	print("---- R3, S2 crowd_preview.tscn (jittered layout, CHANGE-BRIEF.md Revision 2) ----")
	var m: Dictionary = await _crowd_run("R3", false)
	var wall_s: float = m.wall_f * tick
	print("MEASURED R3: all %d at the wall at tick %d (%.3f s); closest walking pair from %.0f s on %.6f px (%s); %d upward steps" % [
		m.n, m.wall_f, wall_s, R3_FROM_S, m.min_pair, m.min_detail, m.up])
	_check("R3 from %.0f s on, no two walking scarecrows are under %.0f px apart" % [R3_FROM_S, R3_MIN_PAIR],
		m.min_pair >= R3_MIN_PAIR, "closest %.6f px, %s" % [m.min_pair, m.min_detail])
	_check("R3 every scarecrow reaches the wall within %.0f s" % R3_WALL_BY_S,
		m.wall_f > 0 and wall_s <= R3_WALL_BY_S + 1e-9, "all at the wall at %.3f s (tick %d)" % [wall_s, m.wall_f])
	_check("R3 no scarecrow's y ever decreases", m.up == 0, "%d upward steps %s" % [m.up, m.up_detail])
	_check("R3 every position and velocity stays finite", m.finite, "checked every tick to tick %d" % m.f)
	_check("R3 setup: with gate damage off the gate stays at %.1f and the run keeps playing" % Tuning.GATE_HP,
		m.gate_ok, "gate %.6f, state %s" % [m.gate_hp, m.state])


## S2-mirror (CHANGE-BRIEF.md Revision 2): the exact mirror-symmetric block, kept as a named KNOWN
## LIMIT. Its closest walking pair is printed, not asserted against 40 px: an exactly mirrored pair
## funnels together within one STEER_RADIUS of the wall. What still holds is asserted.
func _r3_mirror() -> void:
	print("---- S2-mirror, KNOWN LIMIT: the exact mirror-symmetric block (CHANGE-BRIEF.md Revision 2) ----")
	var m: Dictionary = await _crowd_run("S2-mirror", true)
	var wall_s: float = m.wall_f * tick
	var high_y := Tuning.SCARECROW_STOP_Y - Tuning.STEER_RADIUS
	print("MEASURED S2-mirror (known limit, not asserted): closest walking pair from %.0f s on %.6f px (%s)" % [
		R3_FROM_S, m.min_pair, m.min_detail])
	print("MEASURED S2-mirror: closest walking pair from %.0f s on with both above y %.0f: %.6f px (%s); all at the wall at tick %d (%.3f s); %d upward steps" % [
		R3_FROM_S, high_y, m.min_high, m.high_detail, m.wall_f, wall_s, m.up])
	_check("S2-mirror every scarecrow reaches the wall within %.0f s" % R3_WALL_BY_S,
		m.wall_f > 0 and wall_s <= R3_WALL_BY_S + 1e-9, "all at the wall at %.3f s (tick %d)" % [wall_s, m.wall_f])
	_check("S2-mirror no scarecrow's y ever decreases, and every position and velocity stays finite",
		m.up == 0 and m.finite, "%d upward steps %s; finite %s" % [m.up, m.up_detail, m.finite])
	_check("S2-mirror from %.0f s on, two walking scarecrows both above y %.0f (STOP_Y - STEER_RADIUS) are >= %.0f px apart" % [
		R3_FROM_S, high_y, R3_MIN_PAIR], m.min_high >= R3_MIN_PAIR,
		"closest %.6f px, %s" % [m.min_high, m.high_detail])
	_check("S2-mirror setup: with gate damage off the gate stays at %.1f and the run keeps playing" % Tuning.GATE_HP,
		m.gate_ok, "gate %.6f, state %s" % [m.gate_hp, m.state])


# ---- R5: S3, the wall ----------------------------------------------------------------------------

func _r5() -> void:
	print("---- R5, S3 wall_arrival_preview.tscn ----")
	var preview: Node = await _start(WALL_SCENE)
	var game: Game = preview.get_node("Main")
	var crows := _crows(game)
	var n_stand: int = WALL.STANDER_XS.size()
	var n_drop: int = WALL.DROP_ON.size()
	var layout_ok := crows.size() == n_stand + n_drop
	if layout_ok:
		for i in n_stand:
			layout_ok = layout_ok and crows[i].at_wall \
				and crows[i].position.distance_to(Vector2(WALL.STANDER_XS[i], Tuning.SCARECROW_STOP_Y)) <= POS_EPS
		for k in n_drop:
			var w := crows[n_stand + k]
			layout_ok = layout_ok and not w.at_wall \
				and w.position.distance_to(Vector2(WALL.STANDER_XS[WALL.DROP_ON[k]], WALL.DROP_Y)) <= POS_EPS
	_check("R5 setup: the preview placed %d standers at x %s and %d walkers over standers %s at y %.0f" % [
		n_stand, str(WALL.STANDER_XS), n_drop, str(WALL.DROP_ON), WALL.DROP_Y], layout_ok,
		"found %d scarecrows" % crows.size())
	if not layout_ok:
		await _stop(preview)
		return

	var walkers: Array[Scarecrow] = []
	for k in n_drop:
		walkers.append(crows[n_stand + k])
	var wall_pos := {}                 # spawn index -> position, once at the wall
	for s in crows:
		if s.at_wall:
			wall_pos[s.spawn_index] = s.position
	var moved := 0
	var moved_detail := ""
	var prev_y := {}
	for w in walkers:
		prev_y[w.spawn_index] = w.position.y
	var up := 0
	var up_detail := ""
	var land_f := {}
	var gate_ok := true
	var f := 0
	while f < CAP_TICKS and land_f.size() < n_drop:
		await physics_frame
		f += 1
		var r := _watch_wall(crows, wall_pos, f)
		moved += r[0]
		moved_detail += r[1]
		for w in walkers:
			if w.position.y < prev_y[w.spawn_index] or w.velocity.y < 0.0:
				up += 1
				if up_detail.length() < 400:
					up_detail += "[f=%d #%d y %.6f -> %.6f v %s] " % [f, w.spawn_index, prev_y[w.spawn_index],
						w.position.y, str(w.velocity)]
			prev_y[w.spawn_index] = w.position.y
			if w.at_wall and not land_f.has(w.spawn_index):
				land_f[w.spawn_index] = f
		gate_ok = gate_ok and game.gate_hp == Tuning.GATE_HP and game.state == Game.State.PLAYING
	for i in WALL_HOLD_TICKS:
		await physics_frame
		f += 1
		var r := _watch_wall(crows, wall_pos, f)
		moved += r[0]
		moved_detail += r[1]
		gate_ok = gate_ok and game.gate_hp == Tuning.GATE_HP and game.state == Game.State.PLAYING

	for k in n_drop:
		var w := walkers[k]
		var stander_x: float = WALL.STANDER_XS[WALL.DROP_ON[k]]
		var aside := w.position.x - stander_x
		var landed := land_f.has(w.spawn_index)
		print("MEASURED R5 walker #%d dropped on the stander at x %.0f: lands at tick %s at x %.6f, %.6f px aside" % [
			w.spawn_index, stander_x, str(land_f.get(w.spawn_index, -1)), w.position.x, aside])
		_check("R5 walker #%d reaches the wall at least %.0f px to the side of the stander at x %.0f" % [
			w.spawn_index, R5_MIN_ASIDE, stander_x], landed and absf(aside) >= R5_MIN_ASIDE,
			"%.6f px aside, landed %s" % [aside, landed])
	_check("R5 no dropped walker is ever pushed upward (y never decreases, velocity.y never < 0)", up == 0,
		"%d upward ticks %s" % [up, up_detail])
	_check("R5 setup: with gate damage off the gate stays at %.1f and the run keeps playing" % Tuning.GATE_HP,
		gate_ok, "gate %.6f, state %s" % [game.gate_hp, Game.State.keys()[game.state]])

	# Gate damage on the real path: switch it on at a resume, then read gate_hp after each tick.
	var at_wall := 0
	for s in crows:
		if s.at_wall:
			at_wall += 1
	var expect := at_wall * Tuning.SCARECROW_GATE_DPS * tick
	game.gate_damage_enabled = true
	var g0 := game.gate_hp
	var start := g0
	var bad := 0
	var worst := 0.0
	for i in GATE_TICKS:
		await physics_frame
		f += 1
		var r := _watch_wall(crows, wall_pos, f)
		moved += r[0]
		moved_detail += r[1]
		var drop := g0 - game.gate_hp
		g0 = game.gate_hp
		worst = maxf(worst, absf(drop - expect))
		if absf(drop - expect) > HP_EPS:
			bad += 1
	print("MEASURED R5 gate: %d at the wall, gate %.9f -> %.9f in %d ticks; expected %.12f per tick, largest error %.15f" % [
		at_wall, start, game.gate_hp, GATE_TICKS, expect, worst])
	_check("R5 with gate damage on, gate HP falls by (%d at the wall) x SCARECROW_GATE_DPS x tick = %.9f on every tick (%d ticks)" % [
		at_wall, expect, GATE_TICKS], bad == 0 and at_wall == crows.size() and game.state == Game.State.PLAYING,
		"%d ticks off by more than %s; largest error %.15f; state %s" % [bad, str(HP_EPS), worst,
		Game.State.keys()[game.state]])
	_check("R5 a scarecrow at the wall never moves again (%d ticks, standers and landed walkers)" % f,
		moved == 0, "%d moves %s" % [moved, moved_detail])
	await _stop(preview)


## Compares every scarecrow already at the wall with its position when it got there; records new ones.
## Returns [moves, detail].
func _watch_wall(crows: Array[Scarecrow], wall_pos: Dictionary, f: int) -> Array:
	var moves := 0
	var detail := ""
	for s in crows:
		if wall_pos.has(s.spawn_index):
			if s.position != wall_pos[s.spawn_index] or not s.at_wall:
				moves += 1
				if detail.length() < 400:
					detail += "[f=%d #%d %s -> %s] " % [f, s.spawn_index, str(wall_pos[s.spawn_index]), str(s.position)]
		elif s.at_wall:
			wall_pos[s.spawn_index] = s.position
	return [moves, detail]
