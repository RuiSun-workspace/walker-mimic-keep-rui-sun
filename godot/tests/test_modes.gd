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
	# Revision 31 (changed spec; Codex-written instruction, Rui's order): every earlier Endless pacing rule is gone:
	# endless_interval() (Revisions 4.4, 16.4, 18, 26), endless_event_count() / endless_spawn_count() (17.3, 18, 19.10, 21,
	# 26), endless_interval_scale() and its windows (22-27), endless_hp_factor() and the segmented mob factor (19.12, 26).
	# Their checks are replaced by the R31 rules below; the old checks are in this file at b06feab.
	var rate_ok := Tuning.endless_spawn_rate(0.0) == 15.0 and is_equal_approx(Tuning.endless_spawn_rate(60.0), 17.5)
	rate_ok = rate_ok and Tuning.endless_spawn_rate(120.0) == 20.0 and is_equal_approx(Tuning.endless_spawn_rate(135.0), 17.0)
	rate_ok = rate_ok and Tuning.endless_spawn_rate(150.0) == 14.0 and is_equal_approx(Tuning.endless_spawn_rate(165.0), 19.0)
	rate_ok = rate_ok and Tuning.endless_spawn_rate(180.0) == 24.0 and Tuning.endless_spawn_rate(240.0) == 30.0
	rate_ok = rate_ok and Tuning.endless_spawn_rate(300.0) == 46.0 and Tuning.endless_spawn_rate(360.0) == 80.0
	rate_ok = rate_ok and Tuning.endless_spawn_rate(420.0) == 110.0 and Tuning.endless_spawn_rate(480.0) == 134.0
	rate_ok = rate_ok and Tuning.endless_spawn_rate(540.0) == 155.0 and Tuning.endless_spawn_rate(600.0) == 175.0
	rate_ok = rate_ok and Tuning.endless_spawn_rate(660.0) == 222.0 and Tuning.endless_spawn_rate(720.0) == 285.0
	rate_ok = rate_ok and is_equal_approx(Tuning.endless_spawn_rate(780.0), 348.0) and is_equal_approx(Tuning.endless_spawn_rate(840.0), 411.0)
	_check("R31 endless_spawn_rate (enemies/min): 15 at 0 s, 17.5 at 60, 20 at 120, 17 at 135, 14 at 150, 19 at 165, 24 at 180, 30 / 46 / 80 / 110 / 134 / 155 / 175 / 222 / 285 at 4:00 ... 12:00, then +63 per minute (348 at 13:00, 411 at 14:00)",
			rate_ok)
	# The brief's table (display-rounded to 3 places): ordinary / slime factors at 2:30, 4:00, 5:00, 6:00, 7:30, 9:00,
	# 10:00, 12:00, 12:30.
	var at := [150.0, 240.0, 300.0, 360.0, 450.0, 540.0, 600.0, 720.0, 750.0]
	var want_o := [1.022, 1.160, 1.278, 1.412, 1.645, 1.915, 2.114, 2.562, 2.684]
	var want_s := [1.021, 1.144, 1.242, 1.348, 1.524, 1.719, 1.858, 2.162, 2.243]
	var hp_ok := Tuning.endless_mob_hp_factor(0.0) == 1.0 and Tuning.endless_mob_hp_factor(120.0) == 1.0
	hp_ok = hp_ok and Tuning.endless_mob_hp_factor(120.0, &"slime") == 1.0
	var got_o := []
	var got_s := []
	for i in at.size():
		var o := Tuning.endless_mob_hp_factor(at[i], &"iron")
		var sl := Tuning.endless_mob_hp_factor(at[i], &"slime")
		got_o.append(snappedf(o, 0.001))
		got_s.append(snappedf(sl, 0.001))
		hp_ok = hp_ok and absf(o - want_o[i]) <= 0.0005 + 1e-9 and absf(sl - want_s[i]) <= 0.0005 + 1e-9
		hp_ok = hp_ok and Tuning.endless_mob_hp_factor(at[i], &"scarecrow") == o and Tuning.endless_mob_hp_factor(at[i], &"shield") == o
	# zero slope at 120 s: (f(120 + h) - 1) / h -> 0
	var slope := (Tuning.endless_mob_hp_factor(120.0 + 1e-3) - 1.0) / 1e-3
	print("INFO R31 mob HP factors at %s: ordinary %s, slime %s; slope just after 120 s %.6f" % [str(at), str(got_o), str(got_s), slope])
	_check("R31 endless_mob_hp_factor: exactly 1.0 at 0 and 120 s; the brief's table within its rounding (ordinary 1.022 ... 2.684, slime 1.021 ... 2.243; straw, shield and iron the same); zero slope at 120 s",
			hp_ok and absf(slope) < 1e-4)
	var boss_ok := true
	var want_b := [1.15, 2.43, 4.07, 6.07, 8.43, 11.15]
	for n in range(1, 7):
		boss_ok = boss_ok and is_equal_approx(Tuning.boss_hp_multiplier(n), want_b[n - 1])
	_check("R31 boss_hp_multiplier(n) is 1.15 + 1.10 k + 0.18 k^2 (k = n - 1): 1.15, 2.43, 4.07, 6.07, 8.43, 11.15", boss_ok)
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
	# Revision 31 (changed spec; was "every gap is endless_interval(t), x3 after a slime pack"): the first group at 1 s, then
	# the per-enemy rate replayed tick by tick with the brief's rule (_replay()).
	var rp := _replay(events, 100.0)
	_check("R31 Endless: first group at 1 s; every later group comes on the first tick its enemies are owed (rate x delta / 60 per tick, a straw / shield / iron group costing 1 and a slime pack 3), none early or missed (%s)" % rp[1],
			absf(events[0][0] - 1.0) <= HALF_TICK and rp[0])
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


## A10 run 8c (Revision 17.3): Endless to 462 s, seed 3, archer disabled, gate damage off; every enemy is hit for 1000
## (no element) each tick so the field stays small (a standing shield falls on the first hit and dies on the next).
## Revision 31 (changed spec; was "each event brings endless_event_count(t, n) members"): every natural group is one type
## (one non-slime, or a pack of PACK_SIZE slimes), the groups follow the per-enemy rate (_replay()), bosses and summons
## are not paid for, and every enemy enters with hp == max_hp() == base x its R31 factor.
func _endless_count() -> void:
	_start(Game.Mode.ENDLESS)
	game.rng.seed = 3
	print("FIXTURE Endless count: rng.seed 3 after start_mode, archer disabled, gate damage off, every enemy hit for 1000 (no element) each tick, to 462 s")
	var entered: Array = []       # [elapsed, type, full hp]
	var others := {"bosses": 0, "summoned": 0}
	var base_hp := {&"scarecrow": Tuning.SCARECROW_HP, &"shield": Tuning.SCARECROW_HP, &"iron": Tuning.IRON_HP,
		&"slime": Tuning.SLIME_HP, &"straw_giant": Tuning.GIANT_HP, &"iron_colossus": Tuning.COLOSSUS_HP,
		&"slime_mother": Tuning.MOTHER_HP}
	var growth := {"ok": true, "n": 0, "bad": [], "max_factor": 1.0, "bosses": 0}
	var rec := func(n: Node) -> void:
		var s := n as Scarecrow
		if s == null:
			return
		# Revision 31 (changed spec): a boss is base x boss_hp_multiplier(n) only; every other enemy, summons included, is
		# base x endless_mob_hp_factor(elapsed, its type) (was the Revision 26 factors).
		var f := 1.0 if s.is_boss() else Tuning.endless_mob_hp_factor(game.elapsed, s.enemy_type())
		var want: float = base_hp[s.enemy_type()] * f
		if s.is_boss():
			growth["bosses"] += 1
			want *= Tuning.boss_hp_multiplier(growth["bosses"])
		growth["n"] += 1
		growth["max_factor"] = maxf(growth["max_factor"], f)
		if s.hp != s.max_hp() or absf(s.max_hp() - want) > 1e-9 * want:
			growth["ok"] = false
			(growth["bad"] as Array).append("%s at %.3f: hp %.6f max %.6f want %.6f" % [s.enemy_type(), game.elapsed, s.hp, s.max_hp(), want])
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
	# Groups: one non-slime, or PACK_SIZE slimes on one tick (consecutive in spawn order).
	var events: Array = []        # [t, type]
	var full_hp := true
	var one_type := true
	var i := 0
	while i < entered.size():
		var e: Array = entered[i]
		full_hp = full_hp and e[2]
		if e[1] == &"slime":
			for k in range(1, Tuning.PACK_SIZE):
				var m: Array = entered[i + k] if i + k < entered.size() else [INF, &""]
				one_type = one_type and m[1] == &"slime" and absf(float(m[0]) - float(e[0])) <= HALF_TICK
				full_hp = full_hp and (m.size() > 2 and m[2])
			i += Tuning.PACK_SIZE
		else:
			i += 1
		events.append([e[0], e[1]])
	var rp := _replay(events, 462.0)
	var natural := 0
	for ev: Array in events:
		natural += Tuning.PACK_SIZE if ev[1] == &"slime" else 1
	print("INFO Endless count, seed 3: %d groups, %d natural enemies in 462 s; not counted: %s; replay %s" % [events.size(), natural, str(others), rp[1]])
	# The bosses here die on their first tick (every enemy is hit for 1000), so they summon nothing; summons are kept out of
	# the replay the same way (Main._spawn() with summoned = true never touches spawn_owed; test_bosses spawns them).
	_check("R31 Endless: every natural group is one type (a non-slime alone, or a whole pack of 3 slimes on one tick); the 3 bosses came and were not paid for; the groups follow the per-enemy rate to 462 s",
			one_type and rp[0] and int(others["bosses"]) >= 3, str(rp[1]))
	print("INFO Endless HP growth: %d enemies checked (%d bosses), largest factor %.4f" % [growth["n"], growth["bosses"], growth["max_factor"]])
	_check("R31 Endless: every enemy entered with hp == max_hp() == base x its factor at spawn (ordinary enemies and summons endless_mob_hp_factor of their own type; the n-th boss boss_hp_multiplier(n) only); factors above 1 seen",
			full_hp and growth["ok"] and growth["max_factor"] > 1.0, str(growth["bad"]).left(500))


## Revision 31: replays the brief's per-enemy rule over `events` ([t, type] per natural group, in order) to `until` s:
## the first group at events[0]; from the next tick, owed -= endless_spawn_rate(t) x TICK / 60 per tick (t the tick's
## elapsed); a group is due on a tick when owed <= 0 after that tick's subtraction; each group adds its size (PACK_SIZE
## for a slime pack, else 1). Fails on a group that came when not due (or not on a tick) and on a due tick with no group.
## Tolerance 1e-9 on owed. Returns [ok, detail].
func _replay(events: Array, until: float) -> Array:
	if events.is_empty():
		return [false, "no groups"]
	var t0: float = events[0][0]
	var owed := float(Tuning.PACK_SIZE if events[0][1] == &"slime" else 1)
	var next := 1
	var k := 0
	var groups := 1
	while true:
		k += 1
		var t := t0 + k * TICK
		if t > until - HALF_TICK:
			break
		owed -= Tuning.endless_spawn_rate(t) * TICK / 60.0
		while next < events.size() and absf(float(events[next][0]) - t) <= HALF_TICK:
			if owed > 1e-9:
				return [false, "group %d at %.4f s came with %.6f still owed" % [next, t, owed]]
			owed += float(Tuning.PACK_SIZE if events[next][1] == &"slime" else 1)
			next += 1
			groups += 1
		if next < events.size() and float(events[next][0]) < t - HALF_TICK:
			return [false, "group %d at %.4f s is off the tick grid" % [next, float(events[next][0])]]
		if owed <= -1e-9:
			return [false, "due at %.4f s (owed %.6f) but no group" % [t, owed]]
	return [next == events.size(), "%d groups replayed, %d recorded" % [groups, events.size()]]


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
