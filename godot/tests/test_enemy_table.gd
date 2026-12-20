extends SceneTree
## A10 run 2: the full damage table (3 elements x 4 enemies, the wooden shield before and after it falls)
## and the status timing of the new types (CHANGE-BRIEF.md §2.3, §2.4, O1-O4, Revisions 1 and 2).
## Statuses change only through the enemy's public hit() (the call an arrow makes). Reads only
## enemy_type(), hp, the status queries (is_burning/is_chilled/is_frozen/is_freeze_immune/
## is_shield_standing/is_shield_burning), the time-left variables (burn_time_left, chill_time_left,
## freeze_time_left, freeze_immune_left, shield_durability), base_speed(), signals, main's gate_hp, and
## (for the burning_ended/died order) the A6 BurningEmbers emitters. Each table cell starts from a new
## enemy and applies all its hits between two physics ticks, so no timer runs in between. The straw row
## is test_elements.gd's and is not repeated here, except as the fallen-shield row.
## Fixture: archer disabled (no arrows), spawning off, hits by enemy.hit(10, element).
## A10 run 8b (changed spec, Revision 15.1): the shield's "5 s of accumulated burning" is now durability 40,
## chipped 0.5 x 10 = 5 by every arrow and 8 per second by burning; the shield cells and timing below are
## rewritten to that rule (old and new expected values are listed in HANDOFF.md).
##   ./scripts/run-test.sh test_enemy_table.gd 30   (also 60 and 144)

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
	print("INFO physics tick %.17f s; fixture: archer disabled (no arrows), spawning off, hits by Enemy.hit(%.0f, element)" % [
		tick, Tuning.ARROW_DAMAGE])
	print("INFO numbers: physical %.0f; reaction +%.0f (Revision 1.1); shield physical factor 0 while standing, durability %.0f, chip %.1f x damage, burning %.0f/s;" % [
		Tuning.ARROW_DAMAGE, Tuning.FIRE_ON_CHILL_DAMAGE, Tuning.SHIELD_DURABILITY, Tuning.SHIELD_CHIP_FACTOR, Tuning.SHIELD_BURN_DPS])
	print("INFO   iron HP %.0f, armour x%.1f (10 -> 2, reaction 15 -> 3), conduction +%.0f; slime HP %.0f, conduction +%.0f, freeze %.0f s, immunity %.0f s" % [
		Tuning.IRON_HP, Tuning.IRON_PHYSICAL_FACTOR, Tuning.IRON_CONDUCTION, Tuning.SLIME_HP, Tuning.SLIME_CONDUCTION,
		Tuning.FREEZE_DURATION, Tuning.FREEZE_IMMUNITY])

	await _types()
	await _shield_row()
	await _shield_fallen_row()
	await _iron_row()
	await _slime_row()
	await _shield_timing()
	await _slime_timing()
	await _gate_damage()
	await _paused_timers()
	await _restart_clears()
	await _burn_death_order()

	print("RESULT test_enemy_table: %d passed, %d failed" % [passed, failed])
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


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _spawn(type: StringName, at: Vector2 = SPAWN) -> Scarecrow:
	var s := game.spawn_scarecrow(at, type)
	await physics_frame
	return s


## Every observable status of an enemy, as one dictionary.
func _snap(s: Scarecrow) -> Dictionary:
	return {
		"hp": s.hp, "burning": s.is_burning(), "burn_left": s.burn_time_left,
		"chilled": s.is_chilled(), "chill_left": s.chill_time_left,
		"frozen": s.is_frozen(), "freeze_left": float(s.get("freeze_time_left")) if s.get("freeze_time_left") != null else 0.0,
		"immune": s.is_freeze_immune(),
		"shield": s.is_shield_standing(), "shield_burning": s.is_shield_burning(),
		"durability": float(s.get("shield_durability")) if s.get("shield_durability") != null else 0.0,
		"dead": s.is_dead(),
	}


## The untouched state of a type (fallen = a wooden shield whose shield has already fallen).
func _base(type: StringName, fallen := false) -> Dictionary:
	var hp := {&"shield": Tuning.SCARECROW_HP, &"iron": Tuning.IRON_HP, &"slime": Tuning.SLIME_HP}[type] as float
	var standing := type == &"shield" and not fallen
	return {"hp": hp, "burning": false, "burn_left": 0.0, "chilled": false, "chill_left": 0.0, "frozen": false,
		"freeze_left": 0.0, "immune": false, "shield": standing, "shield_burning": false,
		"durability": Tuning.SHIELD_DURABILITY if standing else 0.0, "dead": false}


func _same(a: Dictionary, b: Dictionary) -> bool:
	for k in b:
		if typeof(b[k]) == TYPE_FLOAT:
			if absf(float(a[k]) - float(b[k])) >= EPS:
				return false
		elif a[k] != b[k]:
			return false
	return true


func _diff(a: Dictionary, b: Dictionary) -> String:
	var out := PackedStringArray()
	for k in b:
		var bad: bool = absf(float(a[k]) - float(b[k])) >= EPS if typeof(b[k]) == TYPE_FLOAT else a[k] != b[k]
		if bad:
			out.append("%s=%s (want %s)" % [k, a[k], b[k]])
	return ", ".join(out)


## Applies `hits` to the enemy `s` between two ticks and compares every status with base + `changes`.
func _apply_and_check(s: Scarecrow, type_label: String, start: Dictionary, hits: Array, changes: Dictionary, rule: String) -> void:
	for e in hits:
		s.hit(Tuning.ARROW_DAMAGE, e)
	var want := start.duplicate()
	for k in changes:
		want[k] = changes[k]
	var got := _snap(s)
	var desc := PackedStringArray()
	for k in changes:
		desc.append("%s %s" % [k, str(changes[k])])
	if desc.is_empty():
		desc.append("every status as before the hits (hp %.0f)" % float(start.hp))
	_check("%s [%s]: %s  (%s)" % [type_label, " then ".join(hits), ", ".join(desc), rule], _same(got, want), _diff(got, want))
	_check("%s [%s]: never burning and chilled at once, never frozen and chilled at once" % [type_label, " then ".join(hits)],
		not (got.burning and got.chilled) and not (got.frozen and got.chilled), str(got))


func _cell(type: StringName, hits: Array, changes: Dictionary, rule: String) -> void:
	await _fresh()
	var s := await _spawn(type)
	await _apply_and_check(s, String(type), _base(type), hits, changes, rule)


# ---- 0. types -------------------------------------------------------------------------------------

func _types() -> void:
	await _fresh()
	var got := PackedStringArray()
	var ok := true
	var want := {&"scarecrow": [Tuning.SCARECROW_HP, Tuning.SCARECROW_SPEED], &"shield": [Tuning.SCARECROW_HP, Tuning.SHIELD_SPEED],
		&"iron": [Tuning.IRON_HP, Tuning.IRON_SPEED], &"slime": [Tuning.SLIME_HP, Tuning.SLIME_SPEED]}
	for t in want:
		var s := await _spawn(t, Vector2(200 + 250 * got.size(), 100))
		got.append("%s: type %s hp %.0f base_speed %.0f" % [t, s.enemy_type(), s.hp, s.base_speed()])
		ok = ok and s.enemy_type() == t and s.hp == want[t][0] and s.base_speed() == want[t][1]
	_check("each spawned type reports its enemy_type(), HP and speed (§2.4): " + "; ".join(got), ok)


# ---- 1. the damage table, cell by cell ---------------------------------------------------------------

func _shield_row() -> void:
	print("---- wooden shield, shield standing (40 HP, physical x0, reaction x0; durability 40, each arrow chips 5) ----")
	var D1 := Tuning.SHIELD_DURABILITY - Tuning.SHIELD_CHIP_FACTOR * Tuning.ARROW_DAMAGE          # 35 after one arrow
	var D2 := Tuning.SHIELD_DURABILITY - 2.0 * Tuning.SHIELD_CHIP_FACTOR * Tuning.ARROW_DAMAGE    # 30 after two
	var C := Tuning.CHILL_DURATION
	await _cell(&"shield", [&"fire"], {"shield_burning": true, "durability": D1}, "fire ignites the shield, never the body; 0 damage; chips 5")
	await _cell(&"shield", [&"lightning"], {"durability": D1}, "no element effect, 0 damage; chips 5")
	await _cell(&"shield", [&"ice"], {"chilled": true, "chill_left": C, "durability": D1}, "chills, 0 damage; chips 5")
	await _cell(&"shield", [&"ice", &"fire"], {"durability": D2}, "O2 trap: reaction blocked (0), chill used up (O1), nothing lit; the Melt arrow chips too (Revision 15.1)")
	await _cell(&"shield", [&"ice", &"lightning"], {"chilled": true, "chill_left": C, "durability": D2}, "lightning leaves the chill")
	await _cell(&"shield", [&"ice", &"ice"], {"chilled": true, "chill_left": C, "durability": D2}, "re-hit refreshes, no stacking")
	await _cell(&"shield", [&"fire", &"fire"], {"shield_burning": true, "durability": D2}, "fire on a burning shield changes nothing but the chip (Revision 2.5, 15.1)")
	await _cell(&"shield", [&"fire", &"lightning"], {"shield_burning": true, "durability": D2}, "lightning leaves the shield burning")
	await _cell(&"shield", [&"fire", &"ice"], {"shield_burning": false, "durability": D2, "chilled": true, "chill_left": C},
		"ice puts the shield out, durability lost stays lost, then chills")


## Seconds a shield chipped by one arrow (35 left) burns before it falls: 35 / 8 = 4.375 s (Revision 15.1).
func _burn_after_one_arrow() -> float:
	return (Tuning.SHIELD_DURABILITY - Tuning.SHIELD_CHIP_FACTOR * Tuning.ARROW_DAMAGE) / Tuning.SHIELD_BURN_DPS


## A wooden shield whose shield has fallen: one fire hit (chip 5), then burning until it falls (4.375 s).
func _fallen_shield() -> Scarecrow:
	await _fresh()
	var s := await _spawn(&"shield")
	s.hit(Tuning.ARROW_DAMAGE, &"fire")
	var n := 0
	while s.is_shield_standing() and n < roundi(_burn_after_one_arrow() / tick) + 30:
		await physics_frame
		n += 1
	return s


func _shield_fallen_row() -> void:
	print("---- wooden shield after the shield fell (an ordinary 40 HP scarecrow: the straw row) ----")
	var B := Tuning.BURN_DURATION
	var C := Tuning.CHILL_DURATION
	# Revision 22 (changed spec): the four fire-first rows lose 6 more (the ignition damage); they were 30, 20, 20, 20.
	var cells := [
		[[&"fire"], {"hp": 24.0, "burning": true, "burn_left": B}, "§2.2 + Burning + ignition 6"],
		[[&"lightning"], {"hp": 30.0}, "no conduction"],
		[[&"ice"], {"hp": 30.0, "chilled": true, "chill_left": C}, "chills"],
		[[&"ice", &"fire"], {"hp": 5.0}, "40 - 10 - (10 + 15) = 5, chill used up, no Burning"],
		[[&"ice", &"lightning"], {"hp": 20.0, "chilled": true, "chill_left": C}, "lightning leaves the chill"],
		[[&"ice", &"ice"], {"hp": 20.0, "chilled": true, "chill_left": C}, "refresh, no stacking"],
		[[&"fire", &"fire"], {"hp": 14.0, "burning": true, "burn_left": B}, "burn refresh (no second ignition)"],
		[[&"fire", &"lightning"], {"hp": 14.0, "burning": true, "burn_left": B}, "lightning leaves the burn"],
		[[&"fire", &"ice"], {"hp": 14.0, "chilled": true, "chill_left": C}, "ice puts the burn out, then chills"],
	]
	for c in cells:
		var s := await _fallen_shield()
		var start := _base(&"shield", true)
		_check("shield fell after one fire hit + %.3f s of burning, at full HP, body not burning, speed %.0f (Revision 2.5, 15.1, §2.4)" % [
			_burn_after_one_arrow(), Tuning.SCARECROW_SPEED],
			_same(_snap(s), start) and s.base_speed() == Tuning.SCARECROW_SPEED, _diff(_snap(s), start))
		await _apply_and_check(s, "shield(fallen)", start, c[0], c[1], c[2])


func _iron_row() -> void:
	print("---- iron (120 HP, physical x0.2, conduction +20, never burns) ----")
	var C := Tuning.CHILL_DURATION
	await _cell(&"iron", [&"fire"], {"hp": 118.0}, "10 x 0.2 = 2, never ignites")
	await _cell(&"iron", [&"lightning"], {"hp": 98.0}, "2 + 20 conduction = 22")
	await _cell(&"iron", [&"ice"], {"hp": 118.0, "chilled": true, "chill_left": C}, "2, chills")
	await _cell(&"iron", [&"ice", &"fire"], {"hp": 113.0}, "2 + (10 + 15) x 0.2 = 2 + 5: the pair is 7 (Revision 1.1), chill used up")
	await _cell(&"iron", [&"ice", &"lightning"], {"hp": 96.0, "chilled": true, "chill_left": C}, "2 + 22, still chilled")
	await _cell(&"iron", [&"ice", &"ice"], {"hp": 116.0, "chilled": true, "chill_left": C}, "refresh, no stacking")
	await _cell(&"iron", [&"fire", &"fire"], {"hp": 116.0}, "2 + 2, never burns")
	await _cell(&"iron", [&"fire", &"lightning"], {"hp": 96.0}, "2 + 22")
	await _cell(&"iron", [&"fire", &"ice"], {"hp": 116.0, "chilled": true, "chill_left": C}, "2 + 2, chilled")
	await _cell(&"iron", [&"lightning", &"lightning"], {"hp": 76.0}, "22 + 22, no chaining")


func _slime_row() -> void:
	print("---- water slime (50 HP, physical x1, conduction +10, never burns, freezes) ----")
	var F := Tuning.FREEZE_DURATION
	await _cell(&"slime", [&"fire"], {"hp": 40.0}, "10, never ignites")
	await _cell(&"slime", [&"lightning"], {"hp": 30.0}, "10 + 10 conduction")
	await _cell(&"slime", [&"ice"], {"hp": 40.0, "frozen": true, "freeze_left": F}, "freezes for 3 s, not chilled (O3)")
	await _cell(&"slime", [&"ice", &"fire"], {"hp": 30.0, "frozen": true, "freeze_left": F}, "fire on frozen = 10 and nothing else (O3)")
	await _cell(&"slime", [&"ice", &"lightning"], {"hp": 20.0, "frozen": true, "freeze_left": F}, "10 + 10, still frozen")
	await _cell(&"slime", [&"ice", &"ice"], {"hp": 30.0, "frozen": true, "freeze_left": F}, "10; ice on frozen does not refresh (Revision 2.2, timed below)")
	await _cell(&"slime", [&"fire", &"fire"], {"hp": 30.0}, "10 + 10")
	await _cell(&"slime", [&"fire", &"lightning"], {"hp": 20.0}, "10 + 20")
	await _cell(&"slime", [&"fire", &"ice"], {"hp": 30.0, "frozen": true, "freeze_left": F}, "10 + 10, frozen")
	await _cell(&"slime", [&"lightning", &"lightning"], {"hp": 10.0}, "20 + 20, no chaining")


# ---- 2. timing --------------------------------------------------------------------------------------

## Ticks until cond(s) turns false (max_ticks if never).
func _ticks_while(s: Scarecrow, cond: Callable, max_ticks: int) -> int:
	var n := 0
	while cond.call(s) and n < max_ticks:
		await physics_frame
		n += 1
	return n


func _shield_timing() -> void:
	print("---- shield (Revision 15.1): durability 40, each arrow chips 5, burning 8/s; ice keeps what is lost ----")
	var chip := Tuning.SHIELD_CHIP_FACTOR * Tuning.ARROW_DAMAGE
	var per_tick := Tuning.SHIELD_BURN_DPS * tick
	await _fresh()
	var s := await _spawn(&"shield")
	var want := roundi(_burn_after_one_arrow() / tick)
	s.hit(Tuning.ARROW_DAMAGE, &"fire")
	var n := await _ticks_while(s, func(e: Scarecrow) -> bool: return e.is_shield_standing(), want + 60)
	_check("one fire hit (chip 5): the shield falls after %.3f s of burning (%d ticks +-1); burning never stops by itself" % [
		_burn_after_one_arrow(), want], absi(n - want) <= 1, "fell after %d ticks" % n)

	await _fresh()
	s = await _spawn(&"shield")
	var fell := {"n": 0}
	s.connect("shield_fell", func() -> void: fell.n += 1)
	s.hit(Tuning.ARROW_DAMAGE, &"fire")
	var d0: float = s.get("shield_durability")
	await _ticks(roundi(1.0 / tick))
	var d1: float = s.get("shield_durability")
	_check("burning removes %.0f durability per second: %.4f -> %.4f over 1 s (+-1 tick)" % [Tuning.SHIELD_BURN_DPS, d0, d1],
		d0 == Tuning.SHIELD_DURABILITY - chip and absf((d0 - d1) - Tuning.SHIELD_BURN_DPS) <= per_tick + 1e-6, str(_snap(s)))
	await _ticks(roundi(1.0 / tick))
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	var left: float = s.get("shield_durability")
	var want_left := Tuning.SHIELD_DURABILITY - chip - 2.0 * Tuning.SHIELD_BURN_DPS - chip     # 40 - 5 - 16 - 5 = 14
	_check("ice after 2 s of burning: shield out, durability %.4f (%.0f +- one tick of burning), chilled" % [left, want_left],
		not s.is_shield_burning() and absf(left - want_left) <= per_tick + 1e-6 and s.is_chilled(), str(_snap(s)))
	await _ticks(roundi(1.0 / tick))
	_check("1 s later the put-out shield still has exactly %.4f and stands (durability lost stays lost, no burning)" % left,
		float(s.get("shield_durability")) == left and s.is_shield_standing() and not s.is_shield_burning(), str(_snap(s)))
	s.hit(Tuning.ARROW_DAMAGE, &"fire")            # still chilled from the ice 1 s ago: the O2 trap
	_check("fire on the chilled, put-out shield: chill used up, shield NOT relit (O2), the Melt arrow chips 5 (%.4f -> %.4f)" % [left, left - chip],
		not s.is_chilled() and not s.is_shield_burning() and float(s.get("shield_durability")) == left - chip, str(_snap(s)))
	var left2 := left - chip
	s.hit(Tuning.ARROW_DAMAGE, &"fire")
	var want2 := roundi((left2 - chip) / Tuning.SHIELD_BURN_DPS / tick)
	n = await _ticks_while(s, func(e: Scarecrow) -> bool: return e.is_shield_standing(), want2 + 60)
	_check("the next fire hit chips %.4f -> %.4f and relights: the shield falls %d ticks later (+-1)" % [left2, left2 - chip, want2],
		absi(n - want2) <= 1 and fell.n == 1, "fell after %d ticks, shield_fell x%d" % [n, fell.n])
	_check("when the shield falls: hp 40, body not burning, base_speed %.0f, shield_durability 0 (Revision 2.5)" % Tuning.SCARECROW_SPEED,
		s.hp == Tuning.SCARECROW_HP and not s.is_burning() and s.base_speed() == Tuning.SCARECROW_SPEED
		and float(s.get("shield_durability")) == 0.0, str(_snap(s)))

	print("---- shield (Revision 15.1, 15.4): arrows alone break it; the breaking arrow spends its element on the shield ----")
	var need := ceili(Tuning.SHIELD_DURABILITY / chip)                 # 8
	await _fresh()
	s = await _spawn(&"shield")
	for k in need - 1:
		s.hit(Tuning.ARROW_DAMAGE, &"lightning")
	var before: float = s.get("shield_durability")
	_check("%d lightning arrows leave the shield standing at %.0f, the body untouched (hp 40)" % [need - 1, Tuning.SHIELD_DURABILITY - (need - 1) * chip],
		s.is_shield_standing() and before == Tuning.SHIELD_DURABILITY - (need - 1) * chip and s.hp == Tuning.SCARECROW_HP, str(_snap(s)))
	s.hit(Tuning.ARROW_DAMAGE, &"lightning")
	_check("the %dth arrow breaks it: shield down, durability 0, hp 40, base_speed %.0f, not burning" % [need, Tuning.SCARECROW_SPEED],
		not s.is_shield_standing() and float(s.get("shield_durability")) == 0.0 and s.hp == Tuning.SCARECROW_HP
		and s.base_speed() == Tuning.SCARECROW_SPEED and not s.is_burning(), str(_snap(s)))
	s.hit(Tuning.ARROW_DAMAGE, &"lightning")
	_check("after it falls an arrow hits the body like straw (40 -> 30)", s.hp == Tuning.SCARECROW_HP - Tuning.ARROW_DAMAGE, str(_snap(s)))

	await _fresh()
	s = await _spawn(&"shield")
	for k in need - 1:
		s.hit(Tuning.ARROW_DAMAGE, &"lightning")
	s.hit(Tuning.ARROW_DAMAGE, &"fire")
	_check("a fire arrow that breaks the shield: shield down, the body not lit, the shield not burning, hp 40 (Revision 15.4)",
		not s.is_shield_standing() and not s.is_burning() and not s.is_shield_burning() and s.hp == Tuning.SCARECROW_HP, str(_snap(s)))

	await _fresh()
	s = await _spawn(&"shield")
	for k in need - 1:
		s.hit(Tuning.ARROW_DAMAGE, &"lightning")
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	_check("an ice arrow that breaks the shield: shield down, hp 40, and its chill stays on the enemy (%.0f s) (Revision 15.4)" % Tuning.CHILL_DURATION,
		not s.is_shield_standing() and s.hp == Tuning.SCARECROW_HP and s.is_chilled()
		and absf(s.chill_time_left - Tuning.CHILL_DURATION) < EPS, str(_snap(s)))


func _slime_timing() -> void:
	print("---- slime: freeze 3 s, immunity 2 s, ice on frozen does not refresh, O3, O4 ----")
	await _fresh()
	var s := await _spawn(&"slime", Vector2(640, -700))     # high up, so it is still walking after 5 s
	var wf := roundi(Tuning.FREEZE_DURATION / tick)
	var wi := roundi(Tuning.FREEZE_IMMUNITY / tick)
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	var n := await _ticks_while(s, func(e: Scarecrow) -> bool: return e.is_frozen(), wf + 60)
	_check("Frozen lasts %.0f s (%d ticks +-1)" % [Tuning.FREEZE_DURATION, wf], absi(n - wf) <= 1, "%d ticks" % n)
	_check("at the thaw it is immune and not chilled", s.is_freeze_immune() and not s.is_chilled(), str(_snap(s)))
	var m := await _ticks_while(s, func(e: Scarecrow) -> bool: return e.is_freeze_immune(), wi + 60)
	_check("freeze immunity lasts %.0f s after the thaw (%d ticks +-1)" % [Tuning.FREEZE_IMMUNITY, wi], absi(m - wi) <= 1, "%d ticks" % m)
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	_check("after the immunity an ice hit freezes it again", s.is_frozen() and not s.is_chilled(), str(_snap(s)))

	# Ice on a frozen slime: 10 physical, freeze keeps its remaining time (Revision 2.2).
	await _fresh()
	s = await _spawn(&"slime", Vector2(640, -700))
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	await _ticks(roundi(1.0 / tick))
	var before: float = s.get("freeze_time_left")
	var hp0 := s.hp
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	_check("ice on a slime frozen 1 s ago: 10 damage, freeze_time_left stays %.4f (not refreshed, Revision 2.2)" % before,
		absf(s.hp - (hp0 - 10.0)) < EPS and float(s.get("freeze_time_left")) == before and s.is_frozen(), str(_snap(s)))
	n = await _ticks_while(s, func(e: Scarecrow) -> bool: return e.is_frozen(), wf + 60)
	var want := roundi(before / tick)
	_check("so the freeze still ends %.0f s after the FIRST ice hit (%d more ticks +-1)" % [Tuning.FREEZE_DURATION, want],
		absi(n - want) <= 1, "%d ticks" % n)

	# O4 and Revision 2.5: ice during immunity chills; fire on that chilled slime is +15 and ends the chill.
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	_check("O4: ice during the immunity chills (3 s) instead of freezing",
		s.is_chilled() and not s.is_frozen() and absf(s.chill_time_left - Tuning.CHILL_DURATION) < EPS, str(_snap(s)))
	var hp1 := s.hp
	s.hit(Tuning.ARROW_DAMAGE, &"fire")
	_check("fire on the chilled slime: 10 + 15 = 25, chill over, no Burning (Revision 2.5)",
		absf(s.hp - (hp1 - 25.0)) < EPS and not s.is_chilled() and not s.is_burning(), str(_snap(s)))

	# O3: a chill that outlasts the immunity ends when the next ice hit freezes.
	await _fresh()
	s = await _spawn(&"slime", Vector2(640, -900))
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	await _ticks_while(s, func(e: Scarecrow) -> bool: return e.is_frozen(), wf + 60)
	s.hit(Tuning.ARROW_DAMAGE, &"ice")             # chilled for 3 s, immune for ~2 s
	await _ticks_while(s, func(e: Scarecrow) -> bool: return e.is_freeze_immune(), wi + 60)
	var still := s.is_chilled()
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	_check("O3: chilled when the immunity ends (%s), the next ice hit freezes and ends the chill" % still,
		still and s.is_frozen() and not s.is_chilled() and s.chill_time_left == 0.0, str(_snap(s)))


func _gate_loss(ticks: int) -> float:
	var g0 := game.gate_hp
	await _ticks(ticks)
	return g0 - game.gate_hp


func _gate_damage() -> void:
	print("---- gate damage per type; a frozen slime deals none, a chilled enemy deals its normal amount ----")
	var want := {&"scarecrow": Tuning.SCARECROW_GATE_DPS, &"shield": Tuning.SHIELD_GATE_DPS,
		&"iron": Tuning.IRON_GATE_DPS, &"slime": Tuning.SLIME_GATE_DPS}
	for t in want:
		await _fresh()
		var s := await _spawn(t, Vector2(640, Tuning.SCARECROW_STOP_Y))
		var loss := await _gate_loss(roundi(1.0 / tick))
		_check("%s at the wall: gate loss over 1 s = %.0f (+-0.01) (§2.4)" % [t, want[t]], absf(loss - want[t]) < 0.01,
			"loss %.6f at_wall %s" % [loss, s.at_wall])
		if t == &"slime":
			s.hit(Tuning.ARROW_DAMAGE, &"ice")
			loss = await _gate_loss(roundi(2.0 / tick))
			_check("frozen slime at the wall: gate loss over 2 s of its freeze = 0 exactly (Revision 2.3)", loss == 0.0,
				"loss %.6f frozen %s" % [loss, s.is_frozen()])
		else:
			s.hit(Tuning.ARROW_DAMAGE, &"ice")
			loss = await _gate_loss(roundi(1.0 / tick))
			_check("chilled %s at the wall: gate loss over 1 s still %.0f (+-0.01) (Revision 2.3)" % [t, want[t]],
				absf(loss - want[t]) < 0.01 and s.is_chilled(), "loss %.6f chilled %s" % [loss, s.is_chilled()])


func _paused_timers() -> void:
	print("---- freeze, immunity and shield timers stop while paused (§10.5 #3) ----")
	await _fresh()
	var a := await _spawn(&"slime", Vector2(300, -700))
	var b := await _spawn(&"shield", Vector2(900, 100))
	var c := await _spawn(&"slime", Vector2(600, -700))
	b.hit(Tuning.ARROW_DAMAGE, &"fire")
	c.hit(Tuning.ARROW_DAMAGE, &"ice")
	# c: wait out its freeze so it is immune when we pause; a is frozen 0.5 s before the pause
	await _ticks_while(c, func(e: Scarecrow) -> bool: return e.is_frozen(), roundi(3.0 / tick) + 60)
	a.hit(Tuning.ARROW_DAMAGE, &"ice")
	await _ticks(roundi(0.5 / tick))
	paused = true
	var fa: float = a.get("freeze_time_left")
	var sb: float = b.get("shield_durability")
	var ic: float = c.get("freeze_immune_left")
	var pa := a.position
	await _ticks(60)
	_check("over 60 paused ticks: freeze_time_left %.4f, shield_durability %.4f, freeze_immune_left %.4f unchanged, frozen slime unmoved" % [
		fa, sb, ic], float(a.get("freeze_time_left")) == fa and float(b.get("shield_durability")) == sb
		and float(c.get("freeze_immune_left")) == ic and a.position == pa,
		"%s / %s / %s" % [a.get("freeze_time_left"), b.get("shield_durability"), c.get("freeze_immune_left")])
	paused = false
	await _ticks(30)
	_check("after unpause they count down again", float(b.get("shield_durability")) < sb
		and (float(c.get("freeze_immune_left")) < ic or not c.is_freeze_immune()), str(_snap(b)))


func _restart_clears() -> void:
	await _fresh()
	var a := await _spawn(&"slime")
	var b := await _spawn(&"shield", Vector2(900, 100))
	a.hit(Tuning.ARROW_DAMAGE, &"ice")
	b.hit(Tuning.ARROW_DAMAGE, &"fire")
	game.reset()
	await process_frame
	await physics_frame
	var t := await _spawn(&"slime")
	var u := await _spawn(&"shield", Vector2(900, 100))
	_check("after reset() the frozen slime and burning shield are gone; new ones start with no status",
		not is_instance_valid(a) and not is_instance_valid(b) and game.enemies.get_child_count() == 2
		and _same(_snap(t), _base(&"slime")) and _same(_snap(u), _base(&"shield")),
		"children=%d %s %s" % [game.enemies.get_child_count(), _snap(t), _snap(u)])


# ---- 3. run 1's loose end: burning_ended before died ---------------------------------------------

func _burn_death_order() -> void:
	print("---- burning_ended before died (HANDOFF run 1 loose end) ----")
	await _fresh()
	var s := await _spawn(&"scarecrow")
	var order := []
	s.burning_ended.connect(func() -> void: order.append("burning_ended"))
	s.died.connect(func() -> void: order.append("died"))
	s.hit(Tuning.ARROW_DAMAGE, &"fire")
	s.hit(Tuning.ARROW_DAMAGE, &"lightning")
	s.hit(Tuning.ARROW_DAMAGE, &"lightning")
	s.hit(Tuning.ARROW_DAMAGE, &"ice")             # 40 - 4 x 10 = 0 while burning
	_check("an ice arrow that kills a burning scarecrow emits burning_ended then died, once each",
		order == ["burning_ended", "died"], str(order))
	await process_frame
	var embers := _effects_embers()
	_check("its embers end detached under World/Effects with Embers and Smoke not emitting (A6 B4)",
		embers.size() == 1 and not _emitting(embers[0]), "found %d" % embers.size())

	await _fresh()
	s = await _spawn(&"scarecrow")
	order.clear()
	s.burning_ended.connect(func() -> void: order.append("burning_ended"))
	s.died.connect(func() -> void: order.append("died"))
	s.hit(Tuning.ARROW_DAMAGE, &"fire")
	s.hit(Tuning.ARROW_DAMAGE, &"lightning")
	s.hit(Tuning.ARROW_DAMAGE, &"lightning")       # 10 HP left, 4 s of 4 dps: dies at 2.5 s, before the burn ends
	var n := 0
	while is_instance_valid(s) and not s.is_dead() and n < roundi(4.0 / tick) + 10:
		await physics_frame
		n += 1
	await process_frame
	var em := _effects_embers()
	_check("a burn tick that kills emits died once and no burning_ended (the burn had time left); embers off, detached",
		order == ["died"] and em.size() == 1 and not _emitting(em[0]), "%s embers=%d" % [str(order), em.size()])


func _effects_embers() -> Array:
	var out := []
	for c in game.get_node("World/Effects").get_children():
		if c.name.begins_with("BurningEmbers") and not c.is_queued_for_deletion():
			out.append(c)
	return out


func _emitting(n: Node) -> bool:
	return (n.get_node("Embers") as GPUParticles2D).emitting or (n.get_node("Smoke") as GPUParticles2D).emitting
