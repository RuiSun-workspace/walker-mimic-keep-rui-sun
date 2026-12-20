extends SceneTree
## A10 run 1: the scarecrow row of the damage table and status timing (CHANGE-BRIEF.md §2.2, §2.3,
## O1, O2, Revision 1). Statuses change only through Scarecrow's public methods (hit(), the call an
## arrow makes). Reads only hp, is_burning()/burn_time_left, is_chilled()/chill_time_left, the
## burning_started/burning_ended signals and main's state. Each table cell starts from a new 40 HP
## scarecrow and applies all its hits between two physics ticks, so no burn tick falls in between.
##   ./scripts/run-test.sh test_elements.gd 30   (also 60 and 144)

const MAIN := preload("res://game/main.tscn")
const EPS := 1e-4
const SPAWN := Vector2(640, 100)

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
	print("INFO physics tick %.17f s; fixture: archer disabled (no arrows), spawning off, hits by Scarecrow.hit(%.0f, element)" % [
		tick, Tuning.ARROW_DAMAGE])

	await _table()
	await _chill_duration()
	await _chill_refresh()
	await _reaction_ends_chill()
	await _ice_extinguishes()
	await _chill_paused()
	await _restart_clears()

	print("RESULT test_elements: %d passed, %d failed" % [passed, failed])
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
	game.reset()
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	await process_frame
	await physics_frame


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _state(s: Scarecrow) -> String:
	return "hp=%.4f burning=%s burn_left=%.4f chilled=%s chill_left=%.4f" % [
		s.hp, s.is_burning(), s.burn_time_left, s.is_chilled(), s.chill_time_left]


# ---- 1. the scarecrow row, cell by cell ---------------------------------------------------------

## hits, then expected [hp, burning, burn_time_left, chilled, chill_time_left, burning_started, burning_ended]
func _cell(hits: Array, want: Array, rule: String) -> void:
	await _fresh()
	var s := game.spawn_scarecrow(SPAWN)
	await physics_frame
	var rec := {"started": 0, "ended": 0}
	s.burning_started.connect(func() -> void: rec.started += 1)
	s.burning_ended.connect(func() -> void: rec.ended += 1)
	for e in hits:
		s.hit(Tuning.ARROW_DAMAGE, e)
	var label := " then ".join(hits)
	var ok: bool = absf(s.hp - want[0]) < EPS and s.is_burning() == want[1] \
			and absf(s.burn_time_left - want[2]) < EPS and s.is_chilled() == want[3] \
			and absf(s.chill_time_left - want[4]) < EPS and rec.started == want[5] and rec.ended == want[6] \
			and not s.is_dead()
	_check("table [%s]: hp %.0f, burning %s (%.0f s), chilled %s (%.0f s), burning_started x%d, burning_ended x%d  (%s)" % [
		label, want[0], want[1], want[2], want[3], want[4], want[5], want[6], rule], ok,
		"%s started=%d ended=%d" % [_state(s), rec.started, rec.ended])
	_check("table [%s]: never burning and chilled at once (Revision 1.2)" % label,
		not (s.is_burning() and s.is_chilled()), _state(s))


func _table() -> void:
	var B := Tuning.BURN_DURATION
	var C := Tuning.CHILL_DURATION
	var hp := Tuning.SCARECROW_HP
	var d := Tuning.ARROW_DAMAGE
	var r := Tuning.FIRE_ON_CHILL_DAMAGE
	# Revision 22 (changed spec): a fire hit that sets the body burning also deals IGNITE_DAMAGE (6) at once; a refresh
	# and the reaction do not. The four fire-first rows below were hp - d (or - 2d) before.
	var ig := Tuning.IGNITE_DAMAGE
	print("INFO scarecrow row: HP %.0f, physical %.0f per arrow, reaction +%.0f, chill %.0f s x %.2f, burn %.0f dps x %.0f s" % [
		hp, d, r, C, Tuning.CHILL_SPEED_FACTOR, Tuning.BURN_DPS, B])
	await _cell([&"fire"], [hp - d - ig, true, B, false, 0.0, 1, 0], "§2.2 + Burning + ignition 6 (Revision 22)")
	await _cell([&"lightning"], [hp - d, false, 0.0, false, 0.0, 0, 0], "§2.3: the scarecrow does not conduct")
	await _cell([&"ice"], [hp - d, false, 0.0, true, C, 0, 0], "§2.3 Chilled")
	await _cell([&"ice", &"fire"], [hp - d - (d + r), false, 0.0, false, 0.0, 0, 0],
		"fire on chilled = 10 + 15, ends the chill (O1), no Burning; Revision 1.1")
	await _cell([&"ice", &"lightning"], [hp - 2.0 * d, false, 0.0, true, C, 0, 0], "lightning leaves the chill")
	await _cell([&"ice", &"ice"], [hp - 2.0 * d, false, 0.0, true, C, 0, 0], "re-hit refreshes, no stacking")
	await _cell([&"fire", &"fire"], [hp - 2.0 * d - ig, true, B, false, 0.0, 1, 0], "existing burn refresh (no second ignition)")
	await _cell([&"fire", &"lightning"], [hp - 2.0 * d - ig, true, B, false, 0.0, 1, 0], "lightning leaves the burn")
	await _cell([&"fire", &"ice"], [hp - 2.0 * d - ig, false, 0.0, true, C, 1, 1],
		"ice puts the burn out, then chills; Revision 1.2")
	# A second fire after the reaction is an ordinary fire hit on an unchilled scarecrow.
	await _fresh()
	var s := game.spawn_scarecrow(SPAWN)
	await physics_frame
	s.hit(d, &"ice")
	s.hit(d, &"fire")
	s.hit(d, &"fire")
	_check("table [ice then fire then fire]: the reaction is used up, the next fire hit is plain physical and kills (5 - 10)",
		s.is_dead(), _state(s))


# ---- 2. timing ----------------------------------------------------------------------------------

## Ticks from now until is_chilled() is false (max_ticks if never).
func _ticks_until_unchilled(s: Scarecrow, max_ticks: int) -> int:
	var n := 0
	while s.is_chilled() and n < max_ticks:
		await physics_frame
		n += 1
	return n


func _chill_duration() -> void:
	await _fresh()
	var s := game.spawn_scarecrow(SPAWN)
	await physics_frame
	var hp0 := s.hp
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	var want := roundi(Tuning.CHILL_DURATION / tick)
	var n := await _ticks_until_unchilled(s, want + 60)
	_check("Chilled lasts %.0f s of physics time (%d ticks +-1)" % [Tuning.CHILL_DURATION, want],
		absi(n - want) <= 1, "ended after %d ticks" % n)
	_check("the chill deals no damage of its own and ends at chill_time_left 0",
		absf(s.hp - (hp0 - Tuning.ARROW_DAMAGE)) < EPS and s.chill_time_left == 0.0, _state(s))


func _chill_refresh() -> void:
	await _fresh()
	var s := game.spawn_scarecrow(SPAWN)
	await physics_frame
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	await _ticks(roundi(2.0 / tick))
	var mid := s.chill_time_left
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	_check("an ice re-hit at 2 s sets chill_time_left back to %.0f s (was %.4f)" % [Tuning.CHILL_DURATION, mid],
		absf(s.chill_time_left - Tuning.CHILL_DURATION) < EPS and absf(mid - 1.0) < 2.0 * tick, _state(s))
	var want := roundi(Tuning.CHILL_DURATION / tick)
	var n := await _ticks_until_unchilled(s, want + 60)
	_check("after the re-hit the chill ends %.0f s later, at 5 s from the first hit (+-1 tick)" % Tuning.CHILL_DURATION,
		absi(n - want) <= 1, "ended %d ticks after the re-hit" % n)


func _reaction_ends_chill() -> void:
	await _fresh()
	var s := game.spawn_scarecrow(SPAWN)
	await physics_frame
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	await _ticks(roundi(1.0 / tick))
	s.hit(Tuning.ARROW_DAMAGE, &"fire")
	var hp1 := s.hp
	_check("fire on a chilled scarecrow 1 s into the chill: hp 40 - 10 - (10 + 15) = 5, chill over, not burning",
		absf(hp1 - 5.0) < EPS and not s.is_chilled() and not s.is_burning(), _state(s))
	await _ticks(roundi(1.0 / tick))
	_check("no burn damage follows the reaction (hp still 5 one second later)", absf(s.hp - hp1) < EPS, _state(s))


func _ice_extinguishes() -> void:
	await _fresh()
	var s := game.spawn_scarecrow(SPAWN)
	await physics_frame
	var rec := {"ended": 0}
	s.burning_ended.connect(func() -> void: rec.ended += 1)
	s.hit(Tuning.ARROW_DAMAGE, &"fire")
	await _ticks(roundi(1.0 / tick))
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	var hp1 := s.hp
	_check("ice 1 s into a burn: burn_time_left 0, burning_ended once, chilled %.0f s" % Tuning.CHILL_DURATION,
		s.burn_time_left == 0.0 and rec.ended == 1 and s.is_chilled()
		and absf(s.chill_time_left - Tuning.CHILL_DURATION) < EPS, "%s ended=%d" % [_state(s), rec.ended])
	var both := 0
	for i in roundi(Tuning.CHILL_DURATION / tick) + 10:
		await physics_frame
		if s.is_burning() and s.is_chilled():
			both += 1
	_check("through the whole chill: no burn damage (hp %.1f), never burning and chilled, burning_ended still once" % hp1,
		absf(s.hp - hp1) < EPS and both == 0 and rec.ended == 1, "%s both=%d ended=%d" % [_state(s), both, rec.ended])


func _chill_paused() -> void:
	await _fresh()
	var s := game.spawn_scarecrow(SPAWN)
	await physics_frame
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	await _ticks(roundi(1.0 / tick))
	paused = true
	var left := s.chill_time_left
	await _ticks(60)
	_check("chill_time_left is frozen over 60 paused ticks (§10.5 #3)", s.chill_time_left == left,
		"%.6f -> %.6f" % [left, s.chill_time_left])
	paused = false
	await _ticks(30)
	_check("the chill counts down again after unpause", s.chill_time_left < left and s.is_chilled(), _state(s))


func _restart_clears() -> void:
	await _fresh()
	var s := game.spawn_scarecrow(SPAWN)
	await physics_frame
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	game.reset()
	await process_frame
	await physics_frame
	var t := game.spawn_scarecrow(SPAWN)
	await physics_frame
	_check("after reset() the chilled scarecrow is gone and a new one starts unchilled at full HP",
		game.enemies.get_child_count() == 1 and not t.is_chilled() and t.chill_time_left == 0.0
		and t.hp == Tuning.SCARECROW_HP, "children=%d %s" % [game.enemies.get_child_count(), _state(t)])
