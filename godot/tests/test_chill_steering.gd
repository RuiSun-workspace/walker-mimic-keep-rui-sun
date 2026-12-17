extends SceneTree
## A10 run 1: Chilled through the A9 steering (CHANGE-BRIEF.md §3, Revision 1.3). The chill halves the
## enemy's max speed; World/CrowdSteering stays the only writer of velocity, and the A9 force limit
## (STEER_MAX_FORCE x tick per tick) brings the speed down to 22.5 and back up to 45, with no exception.
## Stated as bounds, never as the frame on which a speed is first reached (§4):
##   every tick:   |velocity| <= 45 + eps and |velocity change| <= MAX_FORCE x tick + eps
##   chilled:      speed never rises and never goes below 22.5 - eps
##   chilled, from 0.25 s after the hit until the chill ends: speed = 22.5 +- eps
##   unchilled again: speed = 45 +- eps from 0.25 s after the chill ends
## Reads only position, velocity, is_chilled(); the chill is applied by Scarecrow.hit(10, &"ice").
##   ./scripts/run-test.sh test_chill_steering.gd 30   (also 60 and 144)

const MAIN := preload("res://game/main.tscn")
const EPS := 1e-3
const SETTLE := 0.25            # s; the ramp 45 -> 22.5 at 2 px/s per tick takes 0.2 s
const LONE := Vector2(640, 100)
const PAIR_A := Vector2(620, 100)
const PAIR_B := Vector2(660, 100)

var passed := 0
var failed := 0
var game: Game
var tick := 0.0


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
	var chilled_cap := Tuning.SCARECROW_SPEED * Tuning.CHILL_SPEED_FACTOR
	print("INFO tick %.17f s; cap %.1f, chilled cap %.2f, force limit %.4f px/s per tick; fixture: archer disabled, spawning off" % [
		tick, Tuning.SCARECROW_SPEED, chilled_cap, Tuning.STEER_MAX_FORCE * tick])
	await _lone()
	await _pair()
	print("RESULT test_chill_steering: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS %s" % name)
	else:
		failed += 1
		print("FAIL %s  %s" % [name, detail])


func _fresh() -> void:
	game.spawning_enabled = false
	game.reset()
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	await process_frame
	await physics_frame


## Watches every scarecrow in `crows` for `n` ticks. Returns per tick: [t since hit, chilled flags,
## velocities]. Also counts limit violations into rec.
func _record(crows: Array, n: int, t0: float, rec: Dictionary) -> Array:
	var out := []
	var prev := []
	for s in crows:
		prev.append((s as Scarecrow).velocity)
	for k in n:
		await physics_frame
		var row := {"t": t0 + (k + 1) * tick, "ch": [], "v": []}
		for i in crows.size():
			var s: Scarecrow = crows[i]
			var v := s.velocity
			if not (v.is_finite() and s.position.is_finite()):
				rec.nonfinite += 1
			if v.length() > Tuning.SCARECROW_SPEED + EPS:
				rec.over += 1
			var dv: float = (v - (prev[i] as Vector2)).length()
			rec.max_dv = maxf(rec.max_dv, dv)
			if dv > Tuning.STEER_MAX_FORCE * tick + EPS:
				rec.force_bad += 1
			prev[i] = v
			row.ch.append(s.is_chilled())
			row.v.append(v)
		out.append(row)
	return out


func _lone() -> void:
	print("---- lone scarecrow at %s, ice hit after 0.5 s of walking ----" % str(LONE))
	await _fresh()
	var s := game.spawn_scarecrow(LONE)
	var rec := {"nonfinite": 0, "over": 0, "force_bad": 0, "max_dv": 0.0}
	var before := await _record([s], roundi(0.5 / tick), -0.5, rec)
	var a9 := true
	for row in before:
		a9 = a9 and row.v[0] == Vector2(0.0, Tuning.SCARECROW_SPEED)
	_check("unchilled lone scarecrow keeps velocity (0, 45) exactly, as in A9", a9)
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	var rows := await _record([s], roundi((Tuning.CHILL_DURATION + 1.0) / tick), 0.0, rec)
	var cap := Tuning.SCARECROW_SPEED * Tuning.CHILL_SPEED_FACTOR
	var end_t := -1.0
	var rose := 0
	var low := 0
	var not_settled := 0
	var not_back := 0
	var x_moved := 0
	var reach_t := -1.0
	var prev_speed := Tuning.SCARECROW_SPEED
	for row in rows:
		var v: Vector2 = row.v[0]
		var sp := v.length()
		if v.x != 0.0:
			x_moved += 1
		if row.ch[0]:
			if sp > prev_speed + EPS:
				rose += 1
			if sp < cap - EPS:
				low += 1
			if row.t >= SETTLE and absf(sp - cap) > EPS:
				not_settled += 1
			if reach_t < 0.0 and absf(sp - cap) <= EPS:
				reach_t = row.t
		else:
			if end_t < 0.0:
				end_t = row.t
			if row.t >= end_t + SETTLE and absf(sp - Tuning.SCARECROW_SPEED) > EPS:
				not_back += 1
		prev_speed = sp
	print("INFO lone: speed reached %.2f at %.4f s after the hit (informational); chill ended at %.4f s; max |dv| %.6f per tick" % [
		cap, reach_t, end_t, rec.max_dv])
	var speeds := PackedStringArray()
	for k in 14:
		speeds.append("%.2f" % (rows[k].v[0] as Vector2).length())
	print("INFO lone: speed on the first 14 ticks after the hit: %s" % ", ".join(speeds))
	_check("while chilled the speed never rises", rose == 0, "%d rising ticks" % rose)
	_check("while chilled the speed never drops below %.2f" % cap, low == 0, "%d ticks below" % low)
	_check("from %.2f s after the hit until the chill ends the speed is %.2f (+-%s)" % [SETTLE, cap, str(EPS)],
		not_settled == 0, "%d ticks off" % not_settled)
	_check("the chill ends %.0f s after the hit (+-2 ticks)" % Tuning.CHILL_DURATION,
		end_t > 0.0 and absf(end_t - Tuning.CHILL_DURATION) <= 2.0 * tick + 1e-6, "ended at %.4f" % end_t)
	_check("from %.2f s after the chill ends the speed is back to %.0f (+-%s)" % [SETTLE, Tuning.SCARECROW_SPEED, str(EPS)],
		not_back == 0, "%d ticks off" % not_back)
	_check("every tick: speed <= %.0f and |velocity change| <= %.4f px/s (A9 force limit, no exception)" % [
		Tuning.SCARECROW_SPEED, Tuning.STEER_MAX_FORCE * tick], rec.over == 0 and rec.force_bad == 0,
		"over=%d force_bad=%d max_dv=%.6f" % [rec.over, rec.force_bad, rec.max_dv])
	_check("the lone scarecrow walks straight down throughout (velocity.x 0, position finite)",
		x_moved == 0 and rec.nonfinite == 0, "x_moved=%d nonfinite=%d" % [x_moved, rec.nonfinite])


func _pair() -> void:
	print("---- pair %s and %s (40 px apart, inside STEER_RADIUS), only A chilled ----" % [str(PAIR_A), str(PAIR_B)])
	await _fresh()
	var a := game.spawn_scarecrow(PAIR_A)
	var b := game.spawn_scarecrow(PAIR_B)
	var rec := {"nonfinite": 0, "over": 0, "force_bad": 0, "max_dv": 0.0}
	await _record([a, b], roundi(0.5 / tick), -0.5, rec)
	a.hit(Tuning.ARROW_DAMAGE, &"ice")
	var rows := await _record([a, b], roundi(Tuning.CHILL_DURATION / tick) - 2, 0.0, rec)
	var cap := Tuning.SCARECROW_SPEED * Tuning.CHILL_SPEED_FACTOR
	var a_over := 0
	var a_max := 0.0
	var b_max := 0.0
	var b_chilled := 0
	for row in rows:
		if row.ch[1]:
			b_chilled += 1
		if row.t >= 2.0 * SETTLE:
			var sa := (row.v[0] as Vector2).length()
			a_max = maxf(a_max, sa)
			b_max = maxf(b_max, (row.v[1] as Vector2).length())
			if sa > cap + EPS:
				a_over += 1
	print("INFO pair: from %.2f s after the hit, A's top speed %.4f, B's top speed %.4f; max |dv| %.6f" % [
		2.0 * SETTLE, a_max, b_max, rec.max_dv])
	_check("pair: from %.2f s after the hit the chilled one stays within its chilled cap %.2f" % [2.0 * SETTLE, cap],
		a_over == 0 and b_chilled == 0, "a_over=%d b_chilled=%d a_max=%.4f" % [a_over, b_chilled, a_max])
	_check("pair: every tick both speeds <= %.0f and |velocity change| <= %.4f, all finite" % [
		Tuning.SCARECROW_SPEED, Tuning.STEER_MAX_FORCE * tick],
		rec.over == 0 and rec.force_bad == 0 and rec.nonfinite == 0,
		"over=%d force_bad=%d nonfinite=%d max_dv=%.6f" % [rec.over, rec.force_bad, rec.nonfinite, rec.max_dv])
