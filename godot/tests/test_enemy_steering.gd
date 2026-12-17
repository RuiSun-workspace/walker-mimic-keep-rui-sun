extends SceneTree
## A10 run 2: A9 steering with the new enemy types (CHANGE-BRIEF.md §3, Revisions 1.3, 2.1, 2.5).
## World/CrowdSteering stays the only writer of velocity; enemies are moved only by their own script.
## Every limit is stated as a bound or as a time derived from the rules and printed, never as the
## frame on which something first happens (§4), except the one frame Revision 2.1 names: the tick on
## which a slime's freeze takes effect is the only tick where |velocity change| may exceed the force
## limit (its velocity goes straight to 0).
## Reads only position, velocity, at_wall, enemy_type(), base_speed(), speed_cap(), steer_radius(),
## is_chilled(), is_frozen(); statuses are applied by Enemy.hit(10, element).
## Fixture: archer disabled (no arrows), spawning off; enemies placed with Game.spawn_scarecrow(at, type).
##   ./scripts/run-test.sh test_enemy_steering.gd 30   (also 60 and 144)

const MAIN := preload("res://game/main.tscn")
const DEBUG := preload("res://game/steering_debug.gd")
const EPS := 1e-3

var passed := 0
var failed := 0
var game: Game
var tick := 0.0
var limit := 0.0          # STEER_MAX_FORCE x tick: the largest velocity change per tick


class TickProbe extends Node:
	var delta := 0.0
	func _physics_process(d: float) -> void:
		delta = d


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
	limit = Tuning.STEER_MAX_FORCE * tick
	print("INFO tick %.17f s; force limit %.0f px/s^2 = %.4f px/s per tick; fixture: archer disabled, spawning off" % [
		tick, Tuning.STEER_MAX_FORCE, limit])

	_brake_zones()
	_radius_identity()
	await _lone_walks()
	await _chill_settle(&"shield", Vector2(640, 100))
	await _chill_settle(&"iron", Vector2(640, 100))
	await _chill_settle(&"slime", Vector2(640, -900))
	await _freeze_lone()
	await _freeze_in_pack()
	await _slime_edges(-1.0)
	await _slime_edges(1.0)
	await _mixed_crowd()
	await _debug_scale()

	print("RESULT test_enemy_steering: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS %s" % name)
	else:
		failed += 1
		print("FAIL %s  %s" % [name, detail])


func _fresh() -> void:
	paused = false
	game.spawning_enabled = false
	game.gate_damage_enabled = true
	game.reset()
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	await process_frame
	await physics_frame


# ---- 1. pure parts -------------------------------------------------------------------------------

func _brake_zones() -> void:
	var z45 := Tuning.brake_zone(Tuning.SCARECROW_SPEED)
	print("INFO brake_zone(v) = %.0f + 2 v^2 / (2 x %.0f): iron 20 -> %.4f, shield 40 -> %.4f, straw 45 -> %.4f, slime 130 -> %.4f px" % [
		Tuning.STEER_EDGE_MARGIN, Tuning.STEER_MAX_FORCE, Tuning.brake_zone(Tuning.IRON_SPEED),
		Tuning.brake_zone(Tuning.SHIELD_SPEED), z45, Tuning.brake_zone(Tuning.SLIME_SPEED)])
	_check("brake_zone(45) == STEER_BRAKE_ZONE exactly (%.17f), so the straw scarecrow's zone is the A9 one" % z45,
		z45 == Tuning.STEER_BRAKE_ZONE, "%.17f vs %.17f" % [z45, Tuning.STEER_BRAKE_ZONE])
	_check("the slime's zone is 28 + 130^2 / 120 = %.4f px (+-1e-9)" % (28.0 + 130.0 * 130.0 / 120.0),
		absf(Tuning.brake_zone(Tuning.SLIME_SPEED) - (28.0 + 130.0 * 130.0 / 120.0)) < 1e-9)


func _radius_identity() -> void:
	# Fixed crowds: a tight cluster, a row, coincident points and wall-standers.
	var sets := [
		[Vector2(600, 200), Vector2(630, 210), Vector2(615, 240), Vector2(700, 200), Vector2(600, 200)],
		[Vector2(100, 500), Vector2(140, 520), Vector2(180, 530), Vector2(220, 530), Vector2(130, 470)],
		[Vector2(640, 300), Vector2(640, 300), Vector2(640, 300), Vector2(660, 290)],
	]
	var walls_sets := [[0, 0, 0, 0, 0], [0, 0, 1, 1, 0], [0, 1, 0, 0]]
	var same := 0
	var total := 0
	for k in sets.size():
		var pos := PackedVector2Array(sets[k])
		var n := pos.size()
		var idx := PackedInt32Array()
		var walls := PackedByteArray()
		var radii := PackedFloat64Array()
		for i in n:
			idx.append(i)
			walls.append(walls_sets[k][i])
			radii.append(Tuning.STEER_RADIUS)
		for i in n:
			total += 1
			if Steering.separation_radii(i, pos, idx, walls, radii) == Steering.separation(i, pos, idx, walls, Tuning.STEER_RADIUS):
				same += 1
	_check("separation_radii with every radius 56 == separation(..., 56) exactly (%d of %d agents in 3 crowds)" % [same, total],
		same == total)
	var p2 := PackedVector2Array([Vector2(0, 0), Vector2(60, 0)])
	var r2 := PackedFloat64Array([56.0, 72.0])
	var push := Steering.separation_radii(0, p2, PackedInt32Array([0, 1]), PackedByteArray([0, 0]), r2)
	_check("a pair with radii 56 and 72 acts within their mean 64: 60 px apart gives push (-(64-60)/64, 0) = (%.6f, 0)" % (-4.0 / 64.0),
		absf(push.x + 4.0 / 64.0) < 1e-12 and push.y == 0.0, str(push))


# ---- 2. lone walks --------------------------------------------------------------------------------

func _lone_walks() -> void:
	print("---- lone enemy of each type, unchilled: velocity (0, its own speed) exactly, x unchanged ----")
	var starts := {&"scarecrow": Vector2(640, -40), &"shield": Vector2(640, -40), &"iron": Vector2(640, 400),
		&"slime": Vector2(60, -40)}
	for t in starts:
		await _fresh()
		var s := game.spawn_scarecrow(starts[t], t)
		var top := s.base_speed()
		var bad := 0
		var x0 := s.position.x
		var n := 0
		var arrived := -1
		while n < roundi(6.0 / tick):
			await physics_frame
			n += 1
			if s.at_wall:
				if arrived < 0:
					arrived = n
				break
			if s.velocity != Vector2(0.0, top) or s.position.x != x0:
				bad += 1
		_check("lone %s from %s: velocity exactly (0, %.0f) and x unchanged on every walking tick" % [t, starts[t], top],
			bad == 0, "%d ticks off" % bad)
		if t == &"slime":
			var dist: float = Tuning.SCARECROW_STOP_Y - (starts[t] as Vector2).y
			var exact: float = dist / (top * tick)
			print("INFO slime arrival: %.0f px at %.0f px/s = %.4f s = %.4f ticks; at_wall became true after %d ticks" % [
				dist, top, dist / top, exact, arrived])
			_check("lone slime spawned inside its own brake zone (x 60 < %.1f) reaches the wall after %.2f ticks (ceil, +-1)" % [
				Tuning.brake_zone(top), exact], arrived > 0 and absi(arrived - ceili(exact)) <= 1, "arrived %d" % arrived)


# ---- 3. chill per type ------------------------------------------------------------------------------

func _chill_settle(type: StringName, at: Vector2) -> void:
	await _fresh()
	var s := game.spawn_scarecrow(at, type)
	for i in roundi(0.5 / tick):
		await physics_frame
	var top := s.base_speed()
	if type == &"slime":
		# Only a freeze-immune slime can be chilled (O4): freeze it, wait out the freeze, then wait the
		# thaw ramp 0 -> 130 (130 / 120 = 1.0833 s) plus 3 ticks; the 2 s immunity still has ~0.9 s left.
		s.hit(Tuning.ARROW_DAMAGE, &"ice")
		while s.is_frozen():
			await physics_frame
		for i in ceili(top / Tuning.STEER_MAX_FORCE / tick) + 3:
			await physics_frame
		print("INFO slime fixture: frozen, thawed, back to %.4f px/s, immune %s before the chilling ice hit" % [
			s.velocity.length(), s.is_freeze_immune()])
	var cap := top * Tuning.CHILL_SPEED_FACTOR
	var settle := (top - cap) / Tuning.STEER_MAX_FORCE
	print("INFO %s: chilled cap %.0f x %.1f = %.1f; settle time (%.0f - %.1f) / %.0f = %.4f s (%.2f ticks); the same back up after the chill" % [
		type, top, Tuning.CHILL_SPEED_FACTOR, cap, top, cap, Tuning.STEER_MAX_FORCE, settle, settle / tick])
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	var prev := s.velocity
	var prev_speed := prev.length()
	var t := 0.0
	var end_t := -1.0
	var over := 0
	var dv_bad := 0
	var rose := 0
	var off_chilled := 0
	var off_back := 0
	var max_dv := 0.0
	var below := 0
	while t < Tuning.CHILL_DURATION + 2.0 * settle + 0.5 and not s.at_wall:
		await physics_frame
		t += tick
		var v := s.velocity
		var sp := v.length()
		var dv := (v - prev).length()
		max_dv = maxf(max_dv, dv)
		if dv > limit + EPS:
			dv_bad += 1
		if sp > top + EPS:
			over += 1
		if s.is_chilled():
			if sp > prev_speed + EPS:
				rose += 1
			if sp < cap - EPS:
				below += 1
			if t >= settle + 2.0 * tick and absf(sp - cap) > EPS:
				off_chilled += 1
		else:
			if end_t < 0.0:
				end_t = t
			if t >= end_t + settle + 2.0 * tick and absf(sp - top) > EPS:
				off_back += 1
		prev = v
		prev_speed = sp
	_check("%s chilled: speed never rises and never drops below %.1f; from %.4f s (settle + 2 ticks) to the chill's end it is %.1f +-%s" % [
		type, cap, settle + 2.0 * tick, cap, str(EPS)], rose == 0 and below == 0 and off_chilled == 0 and not s.at_wall,
		"rose=%d below=%d off=%d at_wall=%s" % [rose, below, off_chilled, s.at_wall])
	_check("%s after the chill (ended %.4f s after the hit): back to %.0f from %.4f s later" % [type, end_t, top, settle + 2.0 * tick],
		end_t > 0.0 and off_back == 0, "off=%d end=%.4f" % [off_back, end_t])
	_check("%s: every tick speed <= %.0f and |velocity change| <= %.4f (force limit, no exception for a chill; max %.6f)" % [
		type, top, limit, max_dv], over == 0 and dv_bad == 0, "over=%d dv_bad=%d" % [over, dv_bad])


# ---- 4. freezing --------------------------------------------------------------------------------------

func _freeze_lone() -> void:
	print("---- lone slime frozen while walking (Revision 2.1) ----")
	await _fresh()
	var s := game.spawn_scarecrow(Vector2(640, -700), &"slime")
	for i in roundi(0.5 / tick):
		await physics_frame
	var top := s.base_speed()
	var ramp := top / Tuning.STEER_MAX_FORCE
	print("INFO slime thaw ramp: 0 -> %.0f at %.0f px/s^2 = %.4f s (%.2f ticks)" % [top, Tuning.STEER_MAX_FORCE, ramp, ramp / tick])
	var v_before := s.velocity
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	var p_hit := s.position
	var prev := v_before
	var k := 0
	var exceptions: Array[int] = []
	var first_v := Vector2.INF
	var moved := 0
	var nonzero := 0
	while s.is_frozen():
		await physics_frame
		k += 1
		if k == 1:
			first_v = s.velocity
		if (s.velocity - prev).length() > limit + EPS:
			exceptions.append(k)
		if s.position != p_hit:
			moved += 1
		if s.velocity != Vector2.ZERO:
			nonzero += 1
		prev = s.velocity
	print("INFO frozen for %d ticks; velocity before the hit %s, on the freeze tick %s" % [k, v_before, first_v])
	_check("the tick after the ice hit is the freeze tick: velocity (0, 0) at once (|dv| %.1f, the one exception)" % (v_before - first_v).length(),
		first_v == Vector2.ZERO and exceptions == [1], "first=%s exceptions=%s" % [first_v, exceptions])
	_check("while frozen: position exactly unchanged (moved 0 px) and velocity (0, 0) on every tick",
		moved == 0 and nonzero == 0, "moved=%d nonzero=%d" % [moved, nonzero])
	var t := 0.0
	var dv_bad := 0
	var off := 0
	while t < ramp + 0.5:
		await physics_frame
		t += tick
		if (s.velocity - prev).length() > limit + EPS:
			dv_bad += 1
		if t >= ramp + 2.0 * tick and absf(s.velocity.length() - top) > EPS:
			off += 1
		prev = s.velocity
	_check("after the thaw it speeds up through the force limit (|dv| <= %.4f every tick) and is at %.0f from %.4f s (ramp + 2 ticks)" % [
		limit, top, ramp + 2.0 * tick], dv_bad == 0 and off == 0, "dv_bad=%d off=%d" % [dv_bad, off])


func _freeze_in_pack() -> void:
	print("---- a frozen slime inside a pack of three (CHANGE-BRIEF.md §3 item 3, Revision 2.5) ----")
	await _fresh()
	var crows: Array[Scarecrow] = []
	for k in 3:
		crows.append(game.spawn_scarecrow(Vector2(600 + 20 * k, -400), &"slime"))
	for i in roundi(0.3 / tick):
		await physics_frame
	var mid := crows[1]
	mid.hit(Tuning.ARROW_DAMAGE, &"ice")
	var p_mid := mid.position
	var prev: Array[Vector2] = []
	for s in crows:
		prev.append(s.velocity)
	var moved_mid := 0
	var dv_bad := 0
	var over := 0
	var x_bad := 0
	var min_d := INF
	var first := true
	while mid.is_frozen():
		await physics_frame
		for i in 3:
			var s := crows[i]
			var dv := (s.velocity - prev[i]).length()
			var exempt := first and i == 1          # the frozen slime's freeze tick (Revision 2.1)
			if dv > limit + EPS and not exempt:
				dv_bad += 1
			if s.velocity.length() > s.base_speed() + EPS:
				over += 1
			if s.position.x < Tuning.STEER_EDGE_MARGIN or s.position.x > Tuning.VIEW.x - Tuning.STEER_EDGE_MARGIN:
				x_bad += 1
			if i != 1:
				min_d = minf(min_d, s.position.distance_to(mid.position))
			prev[i] = s.velocity
		first = false
		if mid.position != p_mid:
			moved_mid += 1
	print("INFO pack: frozen slime at %s; the others ended at y %.1f and %.1f; closest approach to it %.2f px" % [
		p_mid, crows[0].position.y, crows[2].position.y, min_d])
	_check("the frozen slime moves 0 px during its whole freeze, though its neighbours push (expected 0, §6)",
		moved_mid == 0, "moved on %d ticks" % moved_mid)
	_check("the two moving slimes pass it (both end below it)", crows[0].position.y > p_mid.y and crows[2].position.y > p_mid.y,
		"%.1f %.1f vs %.1f" % [crows[0].position.y, crows[2].position.y, p_mid.y])
	_check("pack: every tick |dv| <= %.4f except the frozen slime's freeze tick; speeds <= own top; x in [28, 1252]" % limit,
		dv_bad == 0 and over == 0 and x_bad == 0, "dv_bad=%d over=%d x_bad=%d" % [dv_bad, over, x_bad])


# ---- 5. edges ---------------------------------------------------------------------------------------------

func _slime_edges(side: float) -> void:
	var name := "left" if side < 0.0 else "right"
	await _fresh()
	game.gate_damage_enabled = false
	var xs := [60.0, 80.0, 100.0] if side < 0.0 else [1180.0, 1200.0, 1220.0]
	var crows: Array[Scarecrow] = []
	for x in xs:
		crows.append(game.spawn_scarecrow(Vector2(x, -40), &"slime"))
	var zone := Tuning.brake_zone(Tuning.SLIME_SPEED)
	var prev: Array[Vector2] = []
	for s in crows:
		prev.append(s.velocity)
	var x_bad := 0
	var dv_bad := 0
	var max_out := 0.0
	var min_x := INF
	var max_x := -INF
	var n := 0
	while n < roundi(8.0 / tick):
		var all := true
		for s in crows:
			all = all and s.at_wall
		if all:
			break
		await physics_frame
		n += 1
		for i in crows.size():
			var s := crows[i]
			min_x = minf(min_x, s.position.x)
			max_x = maxf(max_x, s.position.x)
			if s.position.x < Tuning.STEER_EDGE_MARGIN or s.position.x > Tuning.VIEW.x - Tuning.STEER_EDGE_MARGIN:
				x_bad += 1
			if (s.velocity - prev[i]).length() > limit + EPS:
				dv_bad += 1
			var in_zone := s.position.x < zone if side < 0.0 else s.position.x > Tuning.VIEW.x - zone
			if in_zone:
				max_out = maxf(max_out, s.velocity.x * side)
			prev[i] = s.velocity
	game.gate_damage_enabled = true
	print("MEASURED slime pack at the %s edge: x range %.4f..%.4f over %d ticks; largest outward velocity inside its %.2f px zone %.6f" % [
		name, min_x, max_x, n, zone, max_out])
	_check("slime pack at the %s edge: every slime's x stays in [28, 1252], |dv| <= %.4f every tick, all reach the wall" % [name, limit],
		x_bad == 0 and dv_bad == 0 and n < roundi(8.0 / tick), "x_bad=%d dv_bad=%d ticks=%d" % [x_bad, dv_bad, n])
	_check("slime pack at the %s edge: inside its own brake zone no slime ever moves outward (max %.6f px/s)" % [name, max_out],
		max_out <= 1e-9)


func _mixed_crowd() -> void:
	print("---- a mixed crowd: two straw, one shield, one iron, three slimes, close together ----")
	await _fresh()
	game.gate_damage_enabled = false
	var crows: Array[Scarecrow] = []
	var plan := [[&"scarecrow", Vector2(600, 300)], [&"scarecrow", Vector2(640, 300)], [&"shield", Vector2(620, 250)],
		[&"iron", Vector2(630, 340)], [&"slime", Vector2(600, 100)], [&"slime", Vector2(620, 100)], [&"slime", Vector2(640, 100)]]
	for p in plan:
		crows.append(game.spawn_scarecrow(p[1], p[0]))
	var prev: Array[Vector2] = []
	for s in crows:
		prev.append(s.velocity)
	var dv_bad := 0
	var over := 0
	var nonfinite := 0
	var x_bad := 0
	var min_d := INF
	for n in roundi(12.0 / tick):
		await physics_frame
		for i in crows.size():
			var s := crows[i]
			if not (s.velocity.is_finite() and s.position.is_finite()):
				nonfinite += 1
			if (s.velocity - prev[i]).length() > limit + EPS:
				dv_bad += 1
			if s.velocity.length() > s.base_speed() + EPS:
				over += 1
			if s.position.x < Tuning.STEER_EDGE_MARGIN or s.position.x > Tuning.VIEW.x - Tuning.STEER_EDGE_MARGIN:
				x_bad += 1
			for j in range(i + 1, crows.size()):
				min_d = minf(min_d, s.position.distance_to(crows[j].position))
			prev[i] = s.velocity
	game.gate_damage_enabled = true
	var walls := 0
	for s in crows:
		if s.at_wall:
			walls += 1
	print("MEASURED mixed crowd over 12 s: %d of %d at the wall; closest distance between two enemies %.3f px" % [
		walls, crows.size(), min_d])
	_check("mixed crowd: every tick finite, |dv| <= %.4f, each speed <= its own top, x in [28, 1252]" % limit,
		nonfinite == 0 and dv_bad == 0 and over == 0 and x_bad == 0,
		"nonfinite=%d dv_bad=%d over=%d x_bad=%d" % [nonfinite, dv_bad, over, x_bad])


func _debug_scale() -> void:
	await _fresh()
	var s := game.spawn_scarecrow(Vector2(640, 100))
	await physics_frame
	var plain := DEBUG.push_scale(s)
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	var chilled := DEBUG.push_scale(s)
	_check("F3 view scales the push by STEER_SEP_WEIGHT x speed_cap(): %.1f unchilled (A9: 2 x 45), %.1f chilled (2 x 22.5)" % [
		plain, chilled], plain == Tuning.STEER_SEP_WEIGHT * Tuning.SCARECROW_SPEED
		and chilled == Tuning.STEER_SEP_WEIGHT * Tuning.SCARECROW_SPEED * Tuning.CHILL_SPEED_FACTOR)
