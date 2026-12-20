extends SceneTree
## A10 run 4: the modes on Main (CHANGE-BRIEF.md §2.5, §11, Revision 4). Reads only main's mode, state,
## elapsed, gate_hp and kills, each spawned enemy's enemy_type() and position (recorded when it enters
## World/Enemies), and the HUD's Status and Banner label text. Writes only setup values the earlier tests
## also write (spawning_enabled, gate_damage_enabled, rng.seed after a reset, the archer's process_mode)
## and calls start_mode(). Expected spawn tables are written out here from the brief's numbers, with
## their own RandomNumberGenerator, not taken from main.gd.
## Player fixture (printed): the archer is disabled (never fires) except in the Endless info runs, where
## tests/encounter_bot.gd plays "chase, fire only".
##   ./scripts/run-test.sh test_modes.gd 60 600   (also 30 and 144)

const MAIN := preload("res://game/main.tscn")
const Bot := preload("res://tests/encounter_bot.gd")
const TICK := 1.0 / 60.0
const HALF_TICK := 0.5 / 60.0

var passed := 0
var failed := 0
var game: Game
var spawns: Array = []       # [elapsed, type, x] per enemy, in spawn order


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = MAIN.instantiate() as Game
	root.add_child(game)
	await process_frame
	game.enemies.child_entered_tree.connect(func(n: Node) -> void:
		var s := n as Scarecrow
		if s:
			spawns.append([game.elapsed, s.enemy_type(), s.position.x]))
	print("FIXTURE archer disabled (never moves or fires) unless stated; gate damage off unless stated")

	_check("main.tscn with no mode set is PROTOTYPE, with the 90 s limit",
			game.mode == Game.Mode.PROTOTYPE and game.has_time_limit() and game.spawn_table.is_empty())
	await _prototype_unchanged()
	await _encounter_1()
	await _encounter_2()
	await _endless()
	await _endless_count()
	await _endless_bot_info()
	game.start_mode(Game.Mode.PROTOTYPE)
	_check("start_mode(PROTOTYPE) returns to the prototype wave", game.mode == Game.Mode.PROTOTYPE
			and game.state == Game.State.PLAYING and game.elapsed == 0.0 and game.has_time_limit())
	await _previews()

	print("RESULT test_modes: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS %s" % name)
	else:
		failed += 1
		print("FAIL %s  %s" % [name, detail])


func _key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


## Runs physics ticks until the run ends or `seconds` of elapsed time have passed.
func _until(seconds: float) -> void:
	while game.state == Game.State.PLAYING and game.elapsed < seconds - HALF_TICK:
		await physics_frame


func _start(m: Game.Mode, archer_on: bool = false) -> void:
	game.spawning_enabled = true
	game.gate_damage_enabled = false
	game.start_mode(m)
	game.archer.process_mode = Node.PROCESS_MODE_INHERIT if archer_on else Node.PROCESS_MODE_DISABLED
	spawns.clear()


func _status() -> String:
	return (game.get_node("HUD/Status") as Label).text


func _banner() -> String:
	return (game.get_node("HUD/Banner") as Label).text


## [[time, type, x], ...] -> one string per spawn, for exact comparison and printing.
func _fmt(list: Array) -> Array[String]:
	var out: Array[String] = []
	for e: Array in list:
		out.append("%.4f %s %.6f" % [e[0], e[1], e[2]])
	return out


## Compares the recorded spawns with the expected [time, type, x] list: same count, same types and x
## exactly (same rng draws), each time within half a tick of the table's time. An enemy's position is a
## Vector2, which stores single-precision floats, so the expected x is rounded the same way first.
func _compare(label: String, expected: Array) -> void:
	var ok := spawns.size() == expected.size()
	var first_bad := -1
	if ok:
		for i in expected.size():
			var got: Array = spawns[i]
			var want: Array = expected[i]
			if absf(got[0] - want[0]) > HALF_TICK or got[1] != want[1] or got[2] != Vector2(want[2], 0.0).x:
				ok = false
				first_bad = i
				break
	_check("%s: %d spawns, each at its table time (+-half a tick), type and rng x" % [label, expected.size()], ok,
			"got %d spawns; first mismatch #%d got %s want %s" % [spawns.size(), first_bad,
			str(spawns[first_bad]) if first_bad >= 0 else "-", str(expected[first_bad]) if first_bad >= 0 else "-"])


func _prototype_unchanged() -> void:
	game.spawning_enabled = false
	game.reset()
	game.rng.seed = 7
	game.gate_damage_enabled = false
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	spawns.clear()
	game.spawning_enabled = true
	await _until(20.0)
	var ref := RandomNumberGenerator.new()
	ref.seed = 7
	var ok := spawns.size() >= 6 and absf(spawns[0][0] - 1.0) <= HALF_TICK
	for e: Array in spawns:
		ok = ok and e[1] == &"scarecrow" and e[2] == Vector2(ref.randf_range(60.0, Tuning.VIEW.x - 60.0), 0.0).x
	_check("PROTOTYPE, seed 7: first spawn at 1 s; every spawn in 20 s is a straw scarecrow at today's rng x (%d spawns)" % spawns.size(), ok)
	await process_frame
	# Revision 21 (changed spec): the count is labelled "Kills" (was "Burned down"); every element's kills count.
	_check("PROTOTYPE status line is today's format", _status().begins_with("Gate ") and _status().contains("Time ")
			and _status().contains(" / 1:30") and _status().contains("Kills"), _status())


func _encounter_1() -> void:
	_start(Game.Mode.ENCOUNTER_1)
	# Revision 4.1 with Revision 9 (Rui's playtests: every 3 s too many, every 6 s too few): scarecrows at
	# 1, 6, ..., 86 s (18); slime packs at 10, 30, 50, 70 s; seed 1; on a shared tick the scarecrow first.
	var table: Array = []
	for k in 18:
		table.append([1.0 + 5.0 * k, 0, &"scarecrow"])
	for t: float in [10.0, 30.0, 50.0, 70.0]:
		table.append([t, 1, &"slime"])
	table.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var ref := RandomNumberGenerator.new()
	ref.seed = 1
	var expected: Array = []
	for e: Array in table:
		if e[2] == &"scarecrow":
			expected.append([e[0], &"scarecrow", ref.randf_range(60.0, 1220.0)])
		else:
			var cx := ref.randf_range(80.0, 1200.0)
			for k in 3:
				expected.append([e[0], &"slime", cx - 20.0 + 20.0 * k])
	await process_frame
	_check("Encounter 1 status line names the mode", _status().begins_with("Encounter 1     Gate ") and _status().contains(" / 1:30"), _status())
	await _until(91.0)
	_compare("Encounter 1 (built-in seed 1)", expected)
	print("INFO Encounter 1 spawns: %s" % ", ".join(_fmt(spawns)))
	_check("Encounter 1 is won at 90 s (+-1 tick)", game.state == Game.State.WON and absf(game.elapsed - 90.0) <= TICK,
			"state %d elapsed %.4f" % [game.state, game.elapsed])
	await process_frame
	_check("Encounter 1 win banner names the mode and the gate", _banner().begins_with("Encounter 1 cleared, gate 100 / 100"), _banner())
	var first := _fmt(spawns)
	_key(KEY_R, true)
	_key(KEY_R, false)
	spawns.clear()
	_check("R restarts in Encounter 1", game.state == Game.State.PLAYING and game.mode == Game.Mode.ENCOUNTER_1 and game.elapsed == 0.0)
	await _until(31.0)
	_check("after R the encounter replays the same spawns (first 31 s, %d spawns)" % spawns.size(),
			spawns.size() == 13 and _fmt(spawns) == first.slice(0, spawns.size()), "%s" % [_fmt(spawns)])


func _encounter_2() -> void:
	_start(Game.Mode.ENCOUNTER_2)
	# Revision 4.2: group (shield, iron, shield) at 1, 26, 51, 76 s, iron x in [460, 820], shields +-400;
	# one slime pack at 45 s; no plain scarecrows; seed 2.
	var ref := RandomNumberGenerator.new()
	ref.seed = 2
	var expected: Array = []
	for t: float in [1.0, 26.0, 45.0, 51.0, 76.0]:
		if t == 45.0:
			var cx := ref.randf_range(80.0, 1200.0)
			for k in 3:
				expected.append([t, &"slime", cx - 20.0 + 20.0 * k])
		else:
			# Revision 21 (changed spec): the iron comes ENC2_IRON_WARN (1.5) s after the shields, in the field
			# (was: shield, iron, shield on the group's tick). The x is still drawn once per group, in this order.
			var ix := ref.randf_range(460.0, 820.0)
			expected.append([t, &"shield", ix - 400.0])
			expected.append([t, &"shield", ix + 400.0])
			expected.append([t + Tuning.ENC2_IRON_WARN, &"iron", ix])
	await _until(91.0)
	_compare("Encounter 2 (built-in seed 2)", expected)
	print("INFO Encounter 2 spawns: %s" % ", ".join(_fmt(spawns)))
	var straw := spawns.filter(func(e: Array) -> bool: return e[1] == &"scarecrow")
	_check("Encounter 2 has no plain scarecrow", straw.is_empty())
	_check("Encounter 2 is won at 90 s (+-1 tick)", game.state == Game.State.WON and absf(game.elapsed - 90.0) <= TICK,
			"state %d elapsed %.4f" % [game.state, game.elapsed])


func _endless() -> void:
	# Revision 16.4 (changed spec): was 3.0 at 0 s, 2.0 at 90 s, 1.0 at 180 s, 0.6 from 216 s.
	# Revision 18 (changed spec; was 4.0 / 3.0 / 2.0 / 1.0 at 0 / 100 / 200 / 300 s, 0.45 from 355 s, Revision 16.4).
	# Revision 26 (changed spec, Codex for Rui): unchanged before 330 s; from 330 s linear through (330, 1.25), (360, 1.1),
	# (390, 1.0), (720, 0.45), then 0.45 (was 1.0 at 360 s and 0.45 from 426 s: 426 s is now 0.94, 480 s 0.85).
	_check("endless_interval: 4.0 at 0 s, 3.0 at 120 s, 2.0 at 240 s, 1.25 at 329.99 and 330 s; 1.175 at 345, 1.1 at 360, 1.0 at 390, 0.94 at 426, 0.85 at 480, 0.725 at 555, 0.45 at 720 and 800 s (Revision 26)",
			is_equal_approx(Tuning.endless_interval(0.0), 4.0) and is_equal_approx(Tuning.endless_interval(120.0), 3.0)
			and is_equal_approx(Tuning.endless_interval(240.0), 2.0) and absf(Tuning.endless_interval(329.99) - 1.25) < 1e-3
			and is_equal_approx(Tuning.endless_interval(330.0), 1.25) and is_equal_approx(Tuning.endless_interval(345.0), 1.175)
			and is_equal_approx(Tuning.endless_interval(360.0), 1.1) and is_equal_approx(Tuning.endless_interval(390.0), 1.0)
			and is_equal_approx(Tuning.endless_interval(426.0), 0.94) and is_equal_approx(Tuning.endless_interval(480.0), 0.85)
			and is_equal_approx(Tuning.endless_interval(555.0), 0.725) and is_equal_approx(Tuning.endless_interval(720.0), 0.45)
			and is_equal_approx(Tuning.endless_interval(800.0), 0.45))
	# Revision 17.3 (changed spec): was "endless_hp_factor: 1.0 up to 210 s, 1.2 at 270 s, 1.6 at 390 s" (Revision
	# 16.4); the HP growth is removed and replaced by more enemies per spawn event.
	# Revision 18 (changed spec; was 2 from 150 s, +1 every 90 s, Revision 17.3).
	# A10 run 8d (Revision 19.10, changed spec; was 1 at 0 and 329.98 s, 2 at 330 and 449.98 s, 3 at 450 s, 4 at 570 s).
	# Revision 21 (new check).
	_check("endless_event_count: 1 for odd and 2 for even events in 270-300 s; endless_spawn_count(t) at 269.98 and 300 s (Revision 21)",
			Tuning.endless_event_count(270.0, 7) == 1 and Tuning.endless_event_count(270.0, 8) == 2
			and Tuning.endless_event_count(299.9, 9) == 1 and Tuning.endless_event_count(269.98, 8) == 1
			and Tuning.endless_event_count(300.0, 9) == 2 and Tuning.endless_event_count(300.0, 10) == 2)
	# Revision 26 (new check, Codex for Rui): the alternating windows 420-480 s (2 + n % 2) and 570-630 s (3 + n % 2).
	_check("endless_event_count: 2 for odd and even events at 300 and 419.98 s; 3 / 2 for odd / even in 420-480 s; 3 at 480 and 569.98 s; 4 / 3 for odd / even in 570-630 s; 4 at 630 s (Revision 26)",
			Tuning.endless_event_count(300.0, 11) == 2 and Tuning.endless_event_count(419.98, 11) == 2 and Tuning.endless_event_count(419.98, 12) == 2
			and Tuning.endless_event_count(420.0, 11) == 3 and Tuning.endless_event_count(420.0, 12) == 2
			and Tuning.endless_event_count(479.98, 13) == 3 and Tuning.endless_event_count(479.98, 14) == 2
			and Tuning.endless_event_count(480.0, 13) == 3 and Tuning.endless_event_count(480.0, 14) == 3
			and Tuning.endless_event_count(569.98, 15) == 3 and Tuning.endless_event_count(570.0, 15) == 4
			and Tuning.endless_event_count(570.0, 16) == 3 and Tuning.endless_event_count(629.98, 17) == 4
			and Tuning.endless_event_count(629.98, 18) == 3 and Tuning.endless_event_count(630.0, 17) == 4
			and Tuning.endless_event_count(630.0, 18) == 4)
	# Revision 26 (changed spec; was 2 at 270 and 389.98 s, 3 at 390 s, 4 at 510 s, Revision 19.10).
	_check("endless_spawn_count: 1 at 0 and 269.98 s, 2 at 270 and 479.98 s, 3 at 480 and 629.98 s, 4 at 630 and 749.98 s, 5 at 750 s (Revision 26)",
			Tuning.endless_spawn_count(0.0) == 1 and Tuning.endless_spawn_count(269.98) == 1
			and Tuning.endless_spawn_count(270.0) == 2 and Tuning.endless_spawn_count(479.98) == 2
			and Tuning.endless_spawn_count(480.0) == 3 and Tuning.endless_spawn_count(629.98) == 3
			and Tuning.endless_spawn_count(630.0) == 4 and Tuning.endless_spawn_count(749.98) == 4
			and Tuning.endless_spawn_count(750.0) == 5)
	# A10 run 8d (Revision 19.10, 19.12; new check). Revision 26: endless_hp_factor() is now the bosses' time factor only;
	# its values are unchanged.
	_check("endless_hp_factor (bosses): exactly 1.0 at 0 and 120 s, 1.25 at 180 s, 1.25^4 at 360 s, 1.25^0.5 at 150 s (Revision 19.12)",
			Tuning.endless_hp_factor(0.0) == 1.0 and Tuning.endless_hp_factor(120.0) == 1.0
			and is_equal_approx(Tuning.endless_hp_factor(180.0), 1.25) and is_equal_approx(Tuning.endless_hp_factor(360.0), pow(1.25, 4.0))
			and is_equal_approx(Tuning.endless_hp_factor(150.0), sqrt(1.25)))
	# Revision 26 (new check, Codex for Rui): ordinary enemies and summons: x1 to 120 s, x1.25/min to 180 s, x1.18/min to
	# 600 s, then x1.25/min, continuous at 180 and 600 s.
	var m600 := 1.25 * pow(1.18, 7.0)
	_check("endless_mob_hp_factor: exactly 1.0 at 0 and 120 s; 1.25^0.5 at 150, 1.25 at 180, 1.25 x 1.18^3 at 360, 1.25 x 1.18^7 at 600, that x 1.25 at 660 s; continuous at 180 and 600 s (Revision 26)",
			Tuning.endless_mob_hp_factor(0.0) == 1.0 and Tuning.endless_mob_hp_factor(120.0) == 1.0
			and is_equal_approx(Tuning.endless_mob_hp_factor(150.0), sqrt(1.25)) and is_equal_approx(Tuning.endless_mob_hp_factor(180.0), 1.25)
			and is_equal_approx(Tuning.endless_mob_hp_factor(360.0), 1.25 * pow(1.18, 3.0))
			and is_equal_approx(Tuning.endless_mob_hp_factor(600.0), m600) and is_equal_approx(Tuning.endless_mob_hp_factor(660.0), m600 * 1.25)
			and absf(Tuning.endless_mob_hp_factor(180.0 - 1e-6) - Tuning.endless_mob_hp_factor(180.0 + 1e-6)) < 1e-6
			and absf(Tuning.endless_mob_hp_factor(600.0 - 1e-6) - Tuning.endless_mob_hp_factor(600.0 + 1e-6)) < 1e-6)
	# Revision 26 (new check): the slow-down factors: the Revision 23/24 windows, the 1.3 -> 1.0 ramp over [315, 345) and
	# x1.1 in [590, 650); the largest applies (first boss x1.5 included).
	# Revision 27 (changed spec, Codex for Rui): [590, 650) is x1.40 (was 1.1) and [420, 590) x1.12 is new.
	_check("endless_interval_scale: 1.3 at 300 s, 1.3 at 315, 1.15 at 330, 1.0 at 345, 400 and 419.9; 1.12 at 420 and 589.9; 1.4 at 590 and 649.9, 1.0 at 650; 1.5 at 330 s while the first boss lives (Revision 26, 27)",
			is_equal_approx(Tuning.endless_interval_scale(300.0, false), 1.3) and is_equal_approx(Tuning.endless_interval_scale(315.0, false), 1.3)
			and is_equal_approx(Tuning.endless_interval_scale(330.0, false), 1.15) and Tuning.endless_interval_scale(345.0, false) == 1.0
			and Tuning.endless_interval_scale(400.0, false) == 1.0 and Tuning.endless_interval_scale(419.9, false) == 1.0
			and is_equal_approx(Tuning.endless_interval_scale(420.0, false), 1.12) and is_equal_approx(Tuning.endless_interval_scale(589.9, false), 1.12)
			and is_equal_approx(Tuning.endless_interval_scale(590.0, false), 1.4)
			and is_equal_approx(Tuning.endless_interval_scale(649.9, false), 1.4) and Tuning.endless_interval_scale(650.0, false) == 1.0
			and Tuning.endless_interval_scale(330.0, true) == 1.5)
	_start(Game.Mode.ENDLESS)
	game.rng.seed = 3
	print("FIXTURE Endless: rng.seed 3 after start_mode, archer disabled, gate damage off until 100 s, then on")
	_check("Endless has no time limit", not game.has_time_limit())
	await _until(100.0)
	_check("Endless is still running after 90 s (100 s)", game.state == Game.State.PLAYING and game.elapsed >= 100.0 - TICK,
			"state %d elapsed %.3f" % [game.state, game.elapsed])
	await process_frame
	_check("Endless status line says Survived", _status().begins_with("Endless     Gate ") and _status().contains("Survived 1:"), _status())
	# Group spawns into events: a slime pack is three spawns on one tick.
	var events: Array = []        # [time, type]
	for e: Array in spawns:
		if events.is_empty() or absf(events[-1][0] - e[0]) > HALF_TICK or e[1] != &"slime" or events[-1][1] != &"slime":
			events.append([e[0], e[1]])
	var first_seen := {}
	for e: Array in events:
		if not first_seen.has(e[1]):
			first_seen[e[1]] = e[0]
	print("INFO Endless seed 3: %d events, %d enemies in 100 s; first of each type %s" % [events.size(), spawns.size(), first_seen])
	# Revision 16.4 (changed spec): was "all four types appear by 100 s" (unlocks 20, 45, 70 s). The slime now
	# unlocks at 110 s, after this 100 s window: the three earlier types appear, none before its unlock, no slime.
	var unlock_ok := first_seen.size() == 3 and not first_seen.has(&"slime")
	for k: StringName in [&"scarecrow", &"shield", &"iron"]:
		unlock_ok = unlock_ok and first_seen.has(k) and first_seen[k] >= float(Tuning.ENDLESS_UNLOCK[k]) - HALF_TICK
	_check("Endless: straw, shield and iron appear by 100 s, none before its unlock (shield 30, iron 90 s), and no slime before its 110 s unlock (Revision 16.4)",
			unlock_ok, str(first_seen))
	var gaps_ok := absf(events[0][0] - 1.0) <= HALF_TICK
	var worst := 0.0
	for i in range(1, events.size()):
		var prev: Array = events[i - 1]
		var want: float = Tuning.endless_interval(prev[0]) * (Tuning.PACK_TIMER_SCALE if prev[1] == &"slime" else 1.0)
		var err := absf((events[i][0] - prev[0]) - want)
		worst = maxf(worst, err)
	gaps_ok = gaps_ok and worst < TICK + 1e-6
	_check("Endless: first event at 1 s; every gap is endless_interval(t) (x3 after a slime pack) within one tick (worst %.5f s)" % worst, gaps_ok)
	game.gate_damage_enabled = true
	await _until(1000.0)
	var at_end := game.elapsed
	_check("Endless ends only when the gate falls: LOST, gate 0, mode still ENDLESS (after %.4f s)" % at_end,
			game.state == Game.State.LOST and game.gate_hp == 0.0 and game.mode == Game.Mode.ENDLESS and at_end > 100.0)
	await _ticks(60)
	await process_frame
	_check("after the loss, elapsed (the time survived) stays %.4f s" % at_end, game.elapsed == at_end, "%.4f" % game.elapsed)
	_check("Endless loss banner gives the time survived", _banner().begins_with("The gate fell after %s" % _clock(at_end)), _banner())
	_key(KEY_R, true)
	_key(KEY_R, false)
	_check("R restarts Endless", game.state == Game.State.PLAYING and game.mode == Game.Mode.ENDLESS and game.elapsed == 0.0)


## A10 run 8c (Revision 17.3): Endless to 462 s (Revision 18; was 252 s), seed 3, archer disabled, gate damage off; every enemy is hit
## for 1000 (no element) each tick so the field stays small (a standing shield falls on the first hit and dies
## on the next). Each spawn event (the enemies that enter on one tick) must bring endless_spawn_count(t)
## members: non-slimes plus slime packs of PACK_SIZE. Every enemy enters with its full max_hp() (no HP growth).
func _endless_count() -> void:
	_start(Game.Mode.ENDLESS)
	game.rng.seed = 3
	print("FIXTURE Endless count: rng.seed 3 after start_mode, archer disabled, gate damage off, every enemy hit for 1000 (no element) each tick, to 462 s")
	var entered: Array = []       # [elapsed, type, full hp]
	var others := {"bosses": 0, "summoned": 0}
	# A10 run 8d (Revision 19.10, 19.12): every enemy, bosses and summons included, must enter with
	# hp == max_hp() == its base HP x (the n-th boss's 1.6^(n-1)) x endless_hp_factor(elapsed at its spawn).
	var base_hp := {&"scarecrow": Tuning.SCARECROW_HP, &"shield": Tuning.SCARECROW_HP, &"iron": Tuning.IRON_HP,
		&"slime": Tuning.SLIME_HP, &"straw_giant": Tuning.GIANT_HP, &"iron_colossus": Tuning.COLOSSUS_HP,
		&"slime_mother": Tuning.MOTHER_HP}
	var growth := {"ok": true, "n": 0, "bad": [], "max_factor": 1.0, "bosses": 0}
	var rec := func(n: Node) -> void:
		var s := n as Scarecrow
		if s == null:
			return
		# Revision 26 (changed spec): bosses keep endless_hp_factor() and get boss_hp_multiplier(n) (1.6^(n-1) x the ordinal
		# multiplier); every other enemy, summons included, gets endless_mob_hp_factor() (was endless_hp_factor() for all).
		var f := Tuning.endless_hp_factor(game.elapsed) if s.is_boss() else Tuning.endless_mob_hp_factor(game.elapsed)
		var want: float = base_hp[s.enemy_type()] * f
		if s.is_boss():
			growth["bosses"] += 1
			want *= Tuning.boss_hp_multiplier(growth["bosses"])
		growth["n"] += 1
		growth["max_factor"] = maxf(growth["max_factor"], f)
		if s.hp != s.max_hp() or absf(s.max_hp() - want) > 1e-9 * want:
			growth["ok"] = false
			(growth["bad"] as Array).append("%s at %.3f: hp %.6f max %.6f want %.6f" % [s.enemy_type(), game.elapsed, s.hp, s.max_hp(), want])
		# A10 run 8c Phase B: bosses (from 150 s) and what they summon are not spawn-event members; counted apart.
		if s.is_boss() or s.summoned:
			others["bosses" if s.is_boss() else "summoned"] += 1
			return
		entered.append([game.elapsed, s.enemy_type(), s.hp == s.max_hp()])
	game.enemies.child_entered_tree.connect(rec)
	while game.state == Game.State.PLAYING and game.elapsed < 462.0 - HALF_TICK:
		await physics_frame
		for e in game.enemies.get_children():
			var s := e as Scarecrow
			if s and not s.is_dead() and not s.is_queued_for_deletion():
				s.hit(1000.0, &"none")
	game.enemies.child_entered_tree.disconnect(rec)
	# Group by tick: entries whose elapsed is the same (one spawn event happens on one tick).
	var events: Array = []        # [t, non-slime count, slime count]
	var full_hp := true
	for e: Array in entered:
		full_hp = full_hp and e[2]
		if events.is_empty() or absf(events[-1][0] - e[0]) > HALF_TICK:
			events.append([e[0], 0, 0])
		if e[1] == &"slime":
			events[-1][2] += 1
		else:
			events[-1][1] += 1
	var ok := not events.is_empty()
	var by_count := {}
	var bad: Array = []
	# Revision 21 (changed spec): event n brings endless_event_count(t, n) members (1 and 2 alternate in 270-300 s;
	# elsewhere endless_spawn_count(t), as before).
	for i in events.size():
		var ev: Array = events[i]
		var want := Tuning.endless_event_count(ev[0], i + 1)
		var members: int = ev[1] + ev[2] / Tuning.PACK_SIZE
		by_count[want] = int(by_count.get(want, 0)) + 1
		if ev[2] % Tuning.PACK_SIZE != 0 or members != want:
			ok = false
			bad.append("%.3f: %d + %d slimes, want %d" % [ev[0], ev[1], ev[2], want])
	print("INFO Endless count, seed 3: %d events, %d enemies in 462 s; events by count %s; not counted: %s" % [events.size(), entered.size(), str(by_count), str(others)])
	_check("Endless (Revision 17.3, 21): every spawn event brings endless_event_count(t, n) members (slimes in whole packs); events with 1, 2 and 3 members all happened",
			ok and by_count.has(1) and by_count.has(2) and by_count.has(3), str(bad))
	# A10 run 8d (Revision 19.10, 19.12; changed spec): was "every enemy entered with its full max_hp(), also after 210 s
	# (no HP growth)". HP growth is back, compounding, for bosses and summons too.
	print("INFO Endless HP growth: %d enemies checked (%d bosses), largest factor %.4f" % [growth["n"], growth["bosses"], growth["max_factor"]])
	_check("Endless (Revision 19.12, 26): every enemy entered with hp == max_hp() == base x its factor at spawn (ordinary and summons endless_mob_hp_factor; the n-th boss endless_hp_factor x boss_hp_multiplier(n)); factors above 1 seen",
			full_hp and growth["ok"] and growth["max_factor"] > 1.0, str(growth["bad"]).left(500))


static func _clock(seconds: float) -> String:
	var s := int(seconds)
	return "%d:%02d" % [s / 60, s % 60]


## The temporary launch scenes (Rui plays the modes with these until run 6's title screen).
func _previews() -> void:
	game.queue_free()
	await process_frame
	var cases := {"res://previews/play_encounter_1.tscn": Game.Mode.ENCOUNTER_1,
		"res://previews/play_encounter_2.tscn": Game.Mode.ENCOUNTER_2,
		"res://previews/play_endless.tscn": Game.Mode.ENDLESS}
	for path: String in cases:
		var p: Node = (load(path) as PackedScene).instantiate()
		root.add_child(p)
		await process_frame
		var g := p.get_node("Main") as Game
		_check("%s starts Main in mode %d, PLAYING" % [path, cases[path]], g.mode == cases[path] and g.state == Game.State.PLAYING)
		p.queue_free()
		await process_frame


## Information only: how long the "chase, fire only" bot lasts in Endless (gate damage on, cap 600 s).
func _endless_bot_info() -> void:
	var times: Array[String] = []
	for seed in [1, 2, 3]:
		_start(Game.Mode.ENDLESS, true)
		game.gate_damage_enabled = true
		game.rng.seed = seed
		var bot = Bot.new(game, self, &"chase", &"fire")
		while game.state == Game.State.PLAYING and game.elapsed < 600.0:
			bot.step()
			await physics_frame
		bot.release()
		times.append("seed %d: %s at %.2f s, kills %d" % [seed, "LOST" if game.state == Game.State.LOST else "still running", game.elapsed, game.kills])
		await process_frame
	print("INFO Endless, chase + fire only bot (gate damage on): %s" % "; ".join(times))
