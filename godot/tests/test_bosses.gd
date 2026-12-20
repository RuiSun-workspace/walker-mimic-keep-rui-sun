extends SceneTree
## A10 run 8c: the three Endless bosses (CHANGE-BRIEF.md Revision 17.6, 17.8).
## Reads (§4 plus the boss queries): each enemy's position, velocity, enemy_type(), hp, max_hp(), is_boss(),
## boss_name(), summoned, steer_radius(), hit_radius(), pick_radius(), the status queries and time-left values;
## main's elapsed, kills, gate_hp, state, bosses_spawned, offers_made, next_card_kills, card_offer,
## offer_is_bonus, card_level(); HUD/BossBar rows() and row_name(); HUD/CardBar progress; the archer's
## marked_target.
## Writes only setup values earlier tests also write (menus_enabled before add_child, spawning_enabled,
## gate_damage_enabled, the archer's process_mode, rng.seed, card_rng.seed, and boss_rng.seed, which Revision
## 17.6 makes a test-set seed like card_rng's); calls start_mode(), spawn_scarecrow(), spawn_boss() and
## Scarecrow.hit() (public, as an arrow would). Bosses placed at y 530 are at the wall, where nothing moves them.
## Player fixture (printed): the archer is disabled except in B8 (mouse mark; the bot smoke run).
##   ./scripts/run-one.sh test_bosses.gd 60 600   (also 30 and 144)

const MAIN := preload("res://game/main.tscn")
const Bot := preload("res://tests/encounter_bot.gd")
const WALL_Y := Tuning.SCARECROW_STOP_Y
const TICK := 1.0 / 60.0
const HALF_TICK := 0.5 / 60.0
const FODDER := Vector2(20, 500)
const BASE_HP := {&"straw_giant": Tuning.GIANT_HP, &"iron_colossus": Tuning.COLOSSUS_HP, &"slime_mother": Tuning.MOTHER_HP}
const SPEED := {&"straw_giant": Tuning.GIANT_SPEED, &"iron_colossus": Tuning.COLOSSUS_SPEED, &"slime_mother": Tuning.MOTHER_SPEED}
const GATE := {&"straw_giant": Tuning.GIANT_GATE_DPS, &"iron_colossus": Tuning.COLOSSUS_GATE_DPS, &"slime_mother": Tuning.MOTHER_GATE_DPS}

var passed := 0
var failed := 0
var game: Game
var menus


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = MAIN.instantiate() as Game
	game.spawning_enabled = false
	game.gate_damage_enabled = false
	root.add_child(game)
	await _frames(2)
	print("FIXTURE archer disabled except in B8; enemies at y 530 stand at the wall; minions killed with hit(1000, none) where stated")
	_b1_pure()
	await _b1_live()
	await _b2()
	await _b3()
	await _b4()
	await _b5()
	await _b9_skills()
	await _b8()
	game.queue_free()
	await _frames(2)
	game = MAIN.instantiate() as Game
	game.menus_enabled = true
	game.spawning_enabled = false
	root.add_child(game)
	await _frames(2)
	menus = game.get_node("RunMenus")
	await _b6()
	await _b7()
	paused = false
	game.queue_free()
	await _frames(2)
	print("RESULT test_bosses: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


# ---- helpers ---------------------------------------------------------------------------------------------

func _check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS %s" % name)
	else:
		failed += 1
		print("FAIL %s  %s" % [name, detail])


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _until(seconds: float) -> void:
	while game.state == Game.State.PLAYING and game.elapsed < seconds - HALF_TICK:
		await physics_frame


static func _near(a: float, b: float, tol: float = 1e-6) -> bool:
	return absf(a - b) <= tol


func _key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _press(code: Key) -> void:
	_key(code, true)
	_key(code, false)
	await _frames(2)


func _fresh() -> void:
	paused = false
	game.start_mode(Game.Mode.ENDLESS)
	game.spawning_enabled = false
	game.gate_damage_enabled = false
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(2)


func _at(x: float, type: StringName, y: float = WALL_Y) -> Scarecrow:
	return game.spawn_scarecrow(Vector2(x, y), type)


## Summoned enemies entering World/Enemies, recorded as [elapsed, type, position, boss positions now].
func _record_summons(out: Array, bosses: Array) -> Callable:
	var rec := func(n: Node) -> void:
		var s := n as Scarecrow
		if s != null and s.summoned:
			var at := {}
			for b: Scarecrow in bosses:
				if is_instance_valid(b):
					at[b.enemy_type()] = b.position
			out.append([game.elapsed, s.enemy_type(), s.position, at])
	game.enemies.child_entered_tree.connect(rec)
	return rec


# ---- B1 scheduling -----------------------------------------------------------------------------------------

func _b1_pure() -> void:
	print("---- B1 draw_boss and boss_hp_scale ----")
	var r := RandomNumberGenerator.new()
	r.seed = 1
	var last: StringName = &""
	var seen := {}
	var repeat := false
	for i in 200:
		var k := Game.draw_boss(r, last)
		repeat = repeat or k == last
		seen[k] = true
		last = k
	_check("B1 200 seeded draws: never the same boss twice in a row; all three kinds appear", not repeat and seen.size() == 3, str(seen.keys()))
	_check("B1 the n-th boss has base HP x 1.6^(n-1): 1, 1.6, 2.56, 4.096",
			Tuning.boss_hp_scale(1) == 1.0 and _near(Tuning.boss_hp_scale(2), 1.6) and _near(Tuning.boss_hp_scale(3), 2.56)
			and _near(Tuning.boss_hp_scale(4), 4.096))
	# Revision 26 (new checks, Codex for Rui): the ordinal multiplier, the 4th held for later bosses, on top of 1.6^(n-1);
	# the boss time factor stays endless_hp_factor(). Revision 27 (changed spec): the 4th value is 0.60 (was 0.75).
	var m_ok := Tuning.boss_hp_multiplier(1) == 1.0 and _near(Tuning.boss_hp_multiplier(2), 1.6 * 1.04) \
			and _near(Tuning.boss_hp_multiplier(3), 2.56 * 0.70) and _near(Tuning.boss_hp_multiplier(4), 4.096 * 0.60) \
			and _near(Tuning.boss_hp_multiplier(5), pow(1.6, 4.0) * 0.60) and _near(Tuning.boss_hp_multiplier(7), pow(1.6, 6.0) * 0.60)
	_check("B1 Revision 27: boss_hp_multiplier(n) = 1.6^(n-1) x [1, 1.04, 0.70, 0.60][min(n, 4) - 1]: 1, 1.664, 1.792, 2.4576, then x 1.6 per boss with 0.60",
			m_ok)
	# Revision 26 (new check): on the schedule (boss n at 150 n s) the whole factor rises strictly from each boss to the next
	# (so also between any two of the same kind, which are never adjacent).
	var rising := true
	var trail: Array = []
	var prev_f := 0.0
	for n in range(1, 11):
		var f := Tuning.boss_hp_multiplier(n) * Tuning.endless_hp_factor(Tuning.BOSS_EVERY * n)
		trail.append(snappedf(f, 0.001))
		rising = rising and f > prev_f
		prev_f = f
	print("INFO Revision 26 boss factors at 150 n s, n = 1..10: %s" % str(trail))
	_check("B1 Revision 26: the boss HP factor (multiplier x endless_hp_factor(150 n)) rises strictly over bosses 1..10", rising, str(trail))


## Endless to 305 s (Revision 18; was 245 s), spawn rng seed 3, boss_rng seed `seed`; every non-boss enemy hit for 1000 each tick.
## Returns [bosses [t, type, x, hp, max], plain spawns "type x t", bosses alive at the end].
func _boss_run(seed: int) -> Array:
	paused = false
	game.spawning_enabled = true
	game.gate_damage_enabled = false
	game.start_mode(Game.Mode.ENDLESS)
	game.rng.seed = 3
	game.boss_rng.seed = seed
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	var bosses: Array = []
	var plain: Array = []
	var rec := func(n: Node) -> void:
		var s := n as Scarecrow
		if s == null:
			return
		if s.is_boss():
			bosses.append([game.elapsed, s.enemy_type(), s.position.x, s.hp, s.max_hp(), s])
		elif not s.summoned:
			plain.append("%s %.4f %.4f" % [s.enemy_type(), s.position.x, game.elapsed])
	game.enemies.child_entered_tree.connect(rec)
	while game.state == Game.State.PLAYING and game.elapsed < 305.0 - HALF_TICK:
		await physics_frame
		for e in game.enemies.get_children():
			var s := e as Scarecrow
			if s and not s.is_boss() and not s.is_dead() and not s.is_queued_for_deletion():
				s.hit(1000.0, &"none")
	game.enemies.child_entered_tree.disconnect(rec)
	var alive := 0
	for b: Array in bosses:
		alive += 1 if is_instance_valid(b[5]) and not (b[5] as Scarecrow).is_dead() else 0
	return [bosses, plain, alive]


func _b1_live() -> void:
	print("---- B1 Endless 305 s, spawn seed 3, boss_rng seed 5 (then seed 6), gate damage off, archer disabled ----")
	var a := await _boss_run(5)
	var ref := RandomNumberGenerator.new()
	ref.seed = 5
	var k1 := Game.draw_boss(ref, &"")
	var x1 := ref.randf_range(Tuning.BOSS_X_MIN, Tuning.BOSS_X_MAX)
	var k2 := Game.draw_boss(ref, k1)
	var x2 := ref.randf_range(Tuning.BOSS_X_MIN, Tuning.BOSS_X_MAX)
	var bs: Array = a[0]
	for b: Array in bs:
		print("INFO boss at %.4f s: %s x %.2f hp %.1f / %.1f" % [b[0], b[1], b[2], b[3], b[4]])
	var ok := bs.size() == 2
	if ok:
		ok = absf(bs[0][0] - 150.0) <= TICK and absf(bs[1][0] - 300.0) <= TICK and bs[0][0] >= 150.0 - TICK
	# Revision 18 (changed spec; was 120 s and 240 s in 245 s, Revision 17.6).
	_check("B1 exactly two bosses in 305 s, one at 150 s and one at 300 s (+-1 tick), none before 150 s (Revision 18)", ok)
	var kinds_ok: bool = bs.size() == 2 and bs[0][1] == k1 and bs[1][1] == k2 and absf(bs[0][2] - x1) < 1e-3 and absf(bs[1][2] - x2) < 1e-3
	_check("B1 their kinds and x are boss_rng's seeded draw (%s then %s), never the same twice" % [k1, k2], kinds_ok and k1 != k2)
	# A10 run 8d (Revision 19.10, 19.12; changed spec): was "the first enters with its base HP, the second with base
	# x 1.6". In Endless every enemy now also carries endless_hp_factor(t) of its spawn time (x1.25^0.5 at 150 s,
	# x1.25^3 at 300 s).
	# Revision 26 (changed spec, Codex for Rui): the second boss also carries the ordinal multiplier 1.04 (base x 1.6 x 1.04
	# x endless_hp_factor(300 s); was base x 1.6 x endless_hp_factor(300 s)). The first is unchanged (multiplier 1).
	var hp_ok: bool = false
	if bs.size() == 2:
		var w0: float = BASE_HP[bs[0][1]] * Tuning.endless_hp_factor(bs[0][0])
		var w1: float = BASE_HP[bs[1][1]] * 1.6 * 1.04 * Tuning.endless_hp_factor(bs[1][0])
		print("INFO B1 expected HP: %.4f (x %.6f) and %.4f (x 1.6 x 1.04 x %.6f)" % [w0, Tuning.endless_hp_factor(bs[0][0]), w1, Tuning.endless_hp_factor(bs[1][0])])
		hp_ok = _near(bs[0][3], w0, 1e-6) and _near(bs[0][4], w0, 1e-6) and _near(bs[1][3], w1, 1e-6) and _near(bs[1][4], w1, 1e-6)
	_check("B1 the first enters with base HP x endless_hp_factor(150 s), the second with base x 1.6 x 1.04 x endless_hp_factor(300 s) (Revision 26); both are alive together at 305 s (the first does not delay the second)",
			hp_ok and a[2] == 2)
	var b := await _boss_run(6)
	print("INFO seed 6 bosses: %s" % str((b[0] as Array).map(func(e: Array) -> String: return "%s@%.2f" % [e[1], e[0]])))
	_check("B1 the Endless spawn sequence (type, x, time of every non-boss, non-summoned enemy) is identical with boss_rng seeds 5 and 6 (%d spawns): bosses never touch the spawn rng" % (a[1] as Array).size(),
			(a[1] as Array).size() > 50 and a[1] == b[1])


# ---- B2 each boss alone -----------------------------------------------------------------------------------

func _b2() -> void:
	print("---- B2 each boss: the three elements on a fresh boss at the wall; radii; top speed; gate damage ----")
	await _fresh()
	var rows := {}
	for kind: StringName in Tuning.BOSS_KINDS:
		var f := _at(200, kind)
		var i := _at(640, kind)
		var l := _at(1080, kind)
		var h: float = BASE_HP[kind]
		var full := f.hp == h and f.max_hp() == h
		f.hit(10.0, &"fire")
		i.hit(10.0, &"ice")
		l.hit(10.0, &"lightning")
		rows[kind] = [h - f.hp, f.is_burning(), h - i.hp, i.is_chilled(), i.is_frozen(), float(i.get("freeze_time_left")) if "freeze_time_left" in i else 0.0, h - l.hp,
			f.is_boss(), f.boss_name(), f.steer_radius(), f.hit_radius(), f.pick_radius(), full]
		print("INFO %s: %s" % [kind, str(rows[kind])])
		for e in [f, i, l]:
			e.remove_from_group("enemies")
			e.queue_free()
		await _frames(2)
	var g: Array = rows[&"straw_giant"]
	var c: Array = rows[&"iron_colossus"]
	var m: Array = rows[&"slime_mother"]
	# Revision 22 (changed spec): the fire hit sets it burning, so it also deals the 6 ignition damage (fire 16, was 10).
	_check("B2 Straw Giant: fire 10 + ignition 6 and burning, ice 10 and chilled, lightning 10 (no element effect without High Voltage)",
			g[0] == 16.0 and g[1] and g[2] == 10.0 and g[3] and g[6] == 10.0)
	_check("B2 Iron Colossus: 10 % of physical (fire 1, never burning; ice 1 and chilled), lightning 1 + 40",
			_near(c[0], 1.0) and not c[1] and _near(c[2], 1.0) and c[3] and _near(c[6], 41.0))
	# A10 run 8d (Revision 19.9, changed spec): frozen for 0.8 s (was 1.5 s).
	_check("B2 Slime Mother: fire 10 and never burning; ice 10 and frozen for 0.8 s (not chilled); lightning 10 + 20",
			m[0] == 10.0 and not m[1] and m[2] == 10.0 and m[4] and not m[3] and m[5] == Tuning.MOTHER_FREEZE and m[6] == 30.0)
	var radii_ok := true
	for kind: StringName in Tuning.BOSS_KINDS:
		var r: Array = rows[kind]
		radii_ok = radii_ok and r[7] and r[12] and _near(r[9], 56.0 * 2.2, 1e-9) and _near(r[10], 26.0 * 2.2, 1e-9) and _near(r[11], 28.0 * 2.2, 1e-9)
	_check("B2 every boss: is_boss(), full base HP at spawn, names (%s, %s, %s), steering radius 123.2, arrow hit radius 57.2, mouse pick radius 61.6" % [g[8], c[8], m[8]],
			radii_ok and g[8] == "Straw Giant" and c[8] == "Iron Colossus" and m[8] == "Slime Mother")
	for kind: StringName in Tuning.BOSS_KINDS:
		await _fresh()
		var s := _at(640, kind, 100.0)
		var top := 0.0
		for t in 120:
			await physics_frame
			top = maxf(top, s.velocity.length())
		var walk := s.velocity.length()
		await _fresh()
		var w := _at(640, kind)
		game.gate_damage_enabled = true
		await _ticks(2)
		var g0 := game.gate_hp
		await _ticks(60)
		var lost := g0 - game.gate_hp
		print("INFO %s: top speed %.4f (now %.4f), gate loss in 60 ticks %.6f" % [kind, top, walk, lost])
		_check("B2 %s walks at %.0f px/s (never faster) and takes %.0f gate HP per second at the wall" % [kind, SPEED[kind], GATE[kind]],
				_near(top, SPEED[kind], 1e-3) and _near(walk, SPEED[kind], 1e-3) and _near(lost, GATE[kind], 1e-3))
		w.remove_from_group("enemies")
		w.queue_free()


# ---- B3 weaknesses and the paused summon timer ---------------------------------------------------------------

func _b3() -> void:
	print("---- B3 Straw Giant at the wall: lit at 7 s (summon due at 8 s) ----")
	# Each boss's summon timer starts when it enters (e0, printed); the expected times below are relative to it.
	await _fresh()
	var g := _at(640, &"straw_giant")
	var e0 := game.elapsed
	var sums: Array = []
	var rec := _record_summons(sums, [g])
	await _until(7.0)
	g.hit(0.0, &"fire")
	var h0 := g.hp
	await _ticks(60)
	var burn := h0 - g.hp
	await _until(11.0)
	var during := sums.size()
	await _until(12.5)
	game.enemies.child_entered_tree.disconnect(rec)
	var t_s: float = sums[0][0] if not sums.is_empty() else -1.0
	print("INFO Giant entered at %.4f s: burning took %.6f in 60 ticks; summons by 11 s %d; first summon at %.4f s" % [e0, burn, during, t_s])
	_check("B3 Straw Giant: while burning its burning deals 3 x 4 = 12 per second", _near(burn, 12.0, 1e-6))
	_check("B3 Straw Giant: no summon while burning (due 8 s after it entered, lit at 7 s for 4 s); the paused timer resumes and summons 12 s after it entered (+-2 ticks)",
			during == 0 and absf(t_s - (e0 + 12.0)) <= 2.0 * TICK)

	print("---- B3 Iron Colossus at the wall: chilled at 11 s (summon due 12 s after it entered) ----")
	await _fresh()
	var c := _at(640, &"iron_colossus")
	e0 = game.elapsed
	sums = []
	rec = _record_summons(sums, [c])
	await _until(11.0)
	c.hit(0.0, &"ice")
	var hc := c.hp
	c.hit(10.0, &"lightning")
	var chilled_l := hc - c.hp
	await _until(14.0)
	during = sums.size()
	await _until(15.5)
	game.enemies.child_entered_tree.disconnect(rec)
	t_s = sums[0][0] if not sums.is_empty() else -1.0
	print("INFO Colossus entered at %.4f s: chilled lightning %.4f; summons by 14 s %d; first summon at %.4f s" % [e0, chilled_l, during, t_s])
	_check("B3 Iron Colossus: a lightning arrow on it while chilled deals 1 + 80 (conduction doubled)", _near(chilled_l, 81.0))
	_check("B3 Iron Colossus: no summon while chilled (11-14 s); it summons 15 s after it entered (+-2 ticks)",
			during == 0 and absf(t_s - (e0 + 15.0)) <= 2.0 * TICK)

	print("---- B3 Slime Mother at the wall: frozen at 9 s (summon due 12 s after it entered), gate damage on from 9 s ----")
	await _fresh()
	var m := _at(640, &"slime_mother")
	e0 = game.elapsed
	sums = []
	rec = _record_summons(sums, [m])
	await _until(9.0)
	game.gate_damage_enabled = true
	m.hit(0.0, &"ice")
	var fz: float = m.get("freeze_time_left")
	var hm := m.hp
	m.hit(10.0, &"lightning")
	var frozen_l := hm - m.hp
	var g0 := game.gate_hp
	await _until(9.75)                        # A10 run 8d: she thaws 0.8 s after 9 s (was read until 10.4 s)
	var gate_frozen := g0 - game.gate_hp
	during = sums.size()
	var n := 0
	while m.is_frozen() and n < 600:
		await physics_frame
		n += 1
	var immune: float = m.get("freeze_immune_left")
	var g1 := game.gate_hp
	await _ticks(30)                          # before her slimes (due at 11.5 s) can reach the wall
	var gate_after := (g1 - game.gate_hp) * 2.0
	m.hit(0.0, &"ice")
	var immune_chill := m.is_chilled() and not m.is_frozen()
	await _until(13.9)
	game.enemies.child_entered_tree.disconnect(rec)
	t_s = sums[0][0] if not sums.is_empty() else -1.0
	print("INFO Mother entered at %.4f s: freeze %.4f s, frozen lightning %.4f, gate loss while frozen %.6f, immunity at thaw %.4f, gate loss per s after the thaw %.6f, chilled during immunity %s, first summon %.4f s" % [
		e0, fz, frozen_l, gate_frozen, immune, gate_after, immune_chill, t_s])
	# A10 run 8d (Revision 19.9, changed specs): freeze 0.8 s (was 1.5), immunity 5 s (was 4), so the summon due at
	# 12 s comes at 12.8 s (was 13.5); the frozen window read for gate damage is 9.0-9.75 s (was 9.0-10.4).
	print("INFO B3 Mother position at 9 s %s (its 8 s Leap moved it away from the archer's x)" % m.position)
	_check("B3 Slime Mother: an ice arrow freezes it for 0.8 s; frozen it takes double: lightning (10 + 20) x 2 = 60; it deals no gate damage while frozen",
			fz == Tuning.MOTHER_FREEZE and _near(frozen_l, 60.0) and gate_frozen == 0.0)
	_check("B3 Slime Mother: after the thaw it is immune for 5 s, and ice then chills it instead; thawed at the wall it deals 20 per second (Revision 19.9)",
			_near(immune, Tuning.MOTHER_IMMUNITY, 1e-9) and immune_chill and _near(gate_after, 20.0, 1e-3))
	_check("B3 Slime Mother: no summon while frozen (9-9.8 s); its summon due 12 s after it entered comes at 12.8 s (+-2 ticks) (Revision 19.9)",
			during == 0 and absf(t_s - (e0 + 12.0 + Tuning.MOTHER_FREEZE)) <= 2.0 * TICK)


# ---- B4 summons: who, where, how often ------------------------------------------------------------------------

func _b4() -> void:
	print("---- B4 Straw Giant at (250, 300), Iron Colossus at (640, 200), Slime Mother at (1030, 200), walking, to 24.2 s ----")
	await _fresh()
	var g := _at(250, &"straw_giant", 300.0)
	var c := _at(640, &"iron_colossus", 200.0)
	var m := _at(1030, &"slime_mother", 200.0)
	var e0 := game.elapsed
	print("INFO B4 bosses entered at %.4f s; expected summon times are relative to it" % e0)
	var sums: Array = []
	var rec := _record_summons(sums, [g, c, m])
	await _until(24.2)
	game.enemies.child_entered_tree.disconnect(rec)
	var by := {&"scarecrow": [], &"iron": [], &"slime": []}
	for s: Array in sums:
		(by[s[1]] as Array).append(s)
	print("INFO summons: straw %d, iron %d, slime %d" % [(by[&"scarecrow"] as Array).size(), (by[&"iron"] as Array).size(), (by[&"slime"] as Array).size()])
	# Straw Giant: 3 at 8 and 16 s (and 24 s): (x - 80, y), (x + 80, y), (x, y - 90) of the giant at that moment.
	var st: Array = by[&"scarecrow"]
	var g_ok := st.size() == 9
	for k in mini(st.size(), 9):
		var e: Array = st[k]
		var b: Vector2 = e[3][&"straw_giant"]
		var want: Vector2 = [Vector2(-80, 0), Vector2(80, 0), Vector2(0, -90)][k % 3]
		g_ok = g_ok and e[2] == Game.summon_position(b + want) and absf(e[0] - e0 - 8.0 * (k / 3 + 1)) <= 2.0 * TICK
	_check("B4 Straw Giant: 3 straw scarecrows every 8 s (8, 16, 24 s +-2 ticks) at (x-80, y), (x+80, y), (x, y-90) of the giant", g_ok)
	var ir: Array = by[&"iron"]
	var c_ok := ir.size() == 2
	for k in mini(ir.size(), 2):
		var e: Array = ir[k]
		var b: Vector2 = e[3][&"iron_colossus"]
		c_ok = c_ok and e[2] == Game.summon_position(b + Vector2(-90.0 if k == 0 else 90.0, 0)) and absf(e[0] - e0 - 12.0 * (k + 1)) <= 2.0 * TICK
	_check("B4 Iron Colossus: 1 iron every 12 s (12, 24 s), first at x - 90, then x + 90", c_ok)
	var sl: Array = by[&"slime"]
	var m_ok := sl.size() == 6
	for k in mini(sl.size(), 6):
		var e: Array = sl[k]
		var b: Vector2 = e[3][&"slime_mother"]
		m_ok = m_ok and e[2] == Game.summon_position(b + Vector2(-20.0 + 20.0 * (k % 3), -90.0)) and absf(e[0] - e0 - 12.0 * (k / 3 + 1)) <= 2.0 * TICK
	# Revision 18 (changed spec; was every 10 s, Revision 17.6).
	_check("B4 Slime Mother: a pack of 3 slimes every 12 s (12, 24 s), centred on it 90 px up, 20 px apart (y kept 20 px above the wall line)", m_ok)
	var flags := true
	for e in game.enemies.get_children():
		var s := e as Scarecrow
		if s:
			flags = flags and (s.summoned != s.is_boss())
	_check("B4 every summoned enemy has summoned = true and is not a boss; the bosses are not summoned", flags)


# ---- B5 the boss bar --------------------------------------------------------------------------------------

func _b5() -> void:
	print("---- B5 HUD/BossBar ----")
	await _fresh()
	var bar := game.get_node("HUD/BossBar")
	var hidden0: bool = not bar.visible
	var g := game.spawn_boss(&"straw_giant", Vector2(300, 200))
	await _frames(2)
	var shown: bool = bar.visible
	var r0: Array = bar.rows()
	var n0: String = bar.row_name(0)
	g.hit(10.0, &"lightning")
	await _frames(2)
	var n1: String = bar.row_name(0)
	var r1: Array = bar.rows()
	print("INFO bar rows %s / %s; names \"%s\" then \"%s\"" % [r0, r1, n0, n1])
	# Revision 18 (changed spec; the giant had 600 HP and the colossus 900, Revision 17.6).
	_check("B5 hidden with no boss; with the Straw Giant: one row, \"Boss: Straw Giant, 350 of 350 HP\", then 340 of 350 after a 10 hit (fill 340/350) (Revision 18)",
			hidden0 and shown and r0.size() == 1 and n0 == "Boss: Straw Giant, 350 of 350 HP" and n1 == "Boss: Straw Giant, 340 of 350 HP"
			and r1[0][1] == 340.0 and r1[0][2] == 350.0)
	game.spawn_boss(&"iron_colossus", Vector2(900, 200))
	await _frames(2)
	var r2: Array = bar.rows()
	# Revision 26 (changed spec): the second boss has 500 x 1.6 x 1.04 = 832 HP (was 800). The expected name is built from
	# that value with the bar's own format (ceili of HP, roundi of max), because 500 x (1.6 x 1.04) need not be exactly
	# 832.0 in floating point; the value itself is pinned to 832 within 1e-9.
	var w2: float = Tuning.COLOSSUS_HP * Tuning.boss_hp_multiplier(2)
	var name2 := "Boss: Iron Colossus, %d of %d HP" % [ceili(w2), roundi(w2)]
	print("INFO B5 second boss HP %.12f, expected name \"%s\"" % [w2, name2])
	_check("B5 a second boss adds a second row below (the second boss has 500 x 1.6 x 1.04 = 832 HP, Revision 26): \"%s\"" % bar.row_name(1),
			r2.size() == 2 and r2[0][0] == "Straw Giant" and r2[1][0] == "Iron Colossus" and bar.row_name(1) == name2
			and _near(w2, 832.0, 1e-9) and _near(r2[1][2], w2, 1e-9))
	game.start_mode(Game.Mode.ENDLESS)
	await _frames(3)
	_check("B5 after a restart the bar is hidden (no boss)", not bar.visible and (bar.rows() as Array).is_empty())


# ---- B9-B14 boss skills (A10 run 8d, CHANGE-BRIEF.md Revision 19.9, plan Q9-Q13) ------------------------------

func _cue(b: Scarecrow) -> Array:
	return b.get_node("SkillCue").cue_state()


## Waits (physics ticks) until cond() is true or `limit` s of elapsed pass; returns the elapsed time it became true, or -1.
func _wait_for(cond: Callable, limit: float) -> float:
	while game.state == Game.State.PLAYING and game.elapsed < limit - HALF_TICK:
		if cond.call():
			return game.elapsed
		await physics_frame
	return game.elapsed if cond.call() else -1.0


func _b9_skills() -> void:
	print("---- B9 Straw Giant's Stomp: Giant at the wall (300); straw A spawned at (700, 100) at 9 s; straw B at (900, -500) (above the screen) ----")
	await _fresh()
	var g := _at(300, &"straw_giant") as StrawGiant
	var e0 := game.elapsed
	var b := _at(900, &"scarecrow", -500.0)
	await _until(9.0)
	var a := _at(700, &"scarecrow", 100.0)
	var tw := await _wait_for(func() -> bool: return g.skill_state() == &"stomp_windup", 12.0)
	var windup_cue := _cue(g).has(&"stomp_windup")
	var th := await _wait_for(func() -> bool: return a.is_hasted(), 13.0)
	var b_hasted := b.is_hasted()
	var g_hasted := g.is_hasted()
	var top := 0.0
	var worst_step := 0.0
	var prev := a.velocity
	var th_end := -1.0
	while game.elapsed < th + 4.5 - HALF_TICK:
		await physics_frame
		top = maxf(top, a.velocity.length())
		worst_step = maxf(worst_step, (a.velocity - prev).length())
		prev = a.velocity
		if th_end < 0.0 and not a.is_hasted():
			th_end = game.elapsed
	var after := a.velocity.length()
	print("INFO B9 Giant entered %.4f s: wind-up %.4f s, A hasted %.4f s, haste ended %.4f s; A top %.4f, worst per-tick change %.4f, speed 1.5 s after %.4f; B (y %.1f) hasted %s, Giant hasted %s" % [
		e0, tw, th, th_end, top, worst_step, after, b.position.y, b_hasted, g_hasted])
	_check("B9 Stomp: the wind-up starts 10 s after the Giant entered (+-2 ticks; skill_state and the cue show it) and lands 0.8 s later: the straw on screen is hasted, the one above the screen and the Giant itself are not",
			absf(tw - (e0 + Tuning.GIANT_STOMP_EVERY)) <= 2.0 * TICK and windup_cue and absf(th - (tw + Tuning.GIANT_STOMP_WINDUP)) <= 2.0 * TICK
			and not b_hasted and not g_hasted)
	_check("B9 Stomp: a hasted straw speeds up to 45 x 1.5 = 67.5 through the force limit (never more than 2 px/s per tick), for 3 s, then slows back to 45",
			_near(top, Tuning.SCARECROW_SPEED * Tuning.HASTE_FACTOR, 1e-3) and worst_step <= Tuning.STEER_MAX_FORCE * TICK + 1e-6
			and absf(th_end - th - Tuning.HASTE_TIME) <= 2.0 * TICK and _near(after, Tuning.SCARECROW_SPEED, 1e-3))
	await _fresh()
	var g2 := _at(300, &"straw_giant") as StrawGiant
	var e2 := game.elapsed
	await _until(9.0)
	g2.hit(0.0, &"fire")
	var early := await _wait_for(func() -> bool: return g2.skill_state() == &"stomp_windup", 13.0)
	var tw2 := await _wait_for(func() -> bool: return g2.skill_state() == &"stomp_windup", 15.0)
	print("INFO B9 burning Giant: wind-up before 13 s %.4f, then at %.4f s (entered %.4f)" % [early, tw2, e2])
	_check("B9 Stomp: while the Giant burns (lit at 9 s for 4 s) the cooldown pauses: no wind-up before 13 s, and it comes at 14 s after entering (+-2 ticks)",
			early < 0.0 and absf(tw2 - (e2 + Tuning.GIANT_STOMP_EVERY + Tuning.BURN_DURATION)) <= 2.0 * TICK)

	print("---- B10 Straw Giant's Enrage: one walking from (640, 100) ----")
	await _fresh()
	var r := _at(640, &"straw_giant", 100.0) as StrawGiant
	await _ticks(60)
	var mh := r.max_hp()
	r.hit(mh * Tuning.GIANT_ENRAGE_HP, &"none")
	var at_half := r.is_enraged()
	r.hit(1.0, &"none")
	var below := r.is_enraged()
	var rtop := 0.0
	for t in 120:
		await physics_frame
		rtop = maxf(rtop, r.velocity.length())
	await _frames(1)
	print("INFO B10 Giant: enraged at exactly 50 %% %s, below %s; top speed %.4f; cue %s" % [at_half, below, rtop, str(_cue(r))])
	_check("B10 Enrage: not enraged at exactly 50 % HP, enraged once below it (latched); its speed rises to 15 x 2 = 30 through the force limit; the cue tints it",
			not at_half and below and r.is_enraged() and _near(rtop, Tuning.GIANT_SPEED * Tuning.GIANT_ENRAGE_SPEED, 1e-3) and _cue(r).has(&"enraged"))

	print("---- B11 Iron Colossus's Bulwark: one at the wall (640) ----")
	await _fresh()
	var c := _at(640, &"iron_colossus") as IronColossus
	var ce := game.elapsed
	var tb := await _wait_for(func() -> bool: return c.is_bulwark_up(), 14.0)
	var bcue := _cue(c).has(&"bulwark")
	var hc := c.hp
	c.hit(10.0, &"lightning")
	var bl := hc - c.hp
	var tdown := await _wait_for(func() -> bool: return not c.is_bulwark_up(), 18.0)
	var hc2 := c.hp
	c.hit(10.0, &"lightning")
	var plain := hc2 - c.hp
	print("INFO B11 Colossus entered %.4f s: Bulwark %.4f-%.4f s; lightning during it %.4f, after %.4f" % [ce, tb, tdown, bl, plain])
	_check("B11 Bulwark: up 12 s after the Colossus entered (+-2 ticks) for 3 s (the cue shows it); meanwhile a lightning arrow deals (1 + 40) x 0.25 = 10.25, after it 41",
			absf(tb - (ce + Tuning.COLOSSUS_BULWARK_EVERY)) <= 2.0 * TICK and absf(tdown - tb - Tuning.COLOSSUS_BULWARK_TIME) <= 2.0 * TICK
			and bcue and _near(bl, 41.0 * Tuning.COLOSSUS_BULWARK_FACTOR) and _near(plain, 41.0))
	await _fresh()
	var c2 := _at(640, &"iron_colossus") as IronColossus
	var ce2 := game.elapsed
	await _until(11.0)
	c2.hit(0.0, &"ice")
	var tb2 := await _wait_for(func() -> bool: return c2.is_bulwark_up(), 16.0)
	print("INFO B11 chilled at 11 s: Bulwark at %.4f s (entered %.4f)" % [tb2, ce2])
	_check("B11 Bulwark: while the Colossus is chilled (from 11 s for 3 s) its cooldown pauses: the Bulwark comes at 15 s after entering (+-2 ticks)",
			absf(tb2 - (ce2 + Tuning.COLOSSUS_BULWARK_EVERY + Tuning.CHILL_DURATION)) <= 2.0 * TICK)

	print("---- B12 Iron Colossus's Charge: one walking from (640, 100); one at the wall (900) ----")
	await _fresh()
	var w := _at(640, &"iron_colossus", 100.0) as IronColossus
	var wall := _at(900, &"iron_colossus")
	var we := game.elapsed
	var tcw := await _wait_for(func() -> bool: return w.skill_state() == &"charge_windup", 17.0)
	var ccue := _cue(w).has(&"charge_windup")
	var tc := await _wait_for(func() -> bool: return w.skill_state() == &"charging", 18.0)
	var charging_cue := _cue(w).has(&"charging")
	var extra := 0.0
	var ticks := 0
	var py := w.position.y
	var wall_moved := false
	while w.skill_state() == &"charging" and ticks < 100:
		await physics_frame
		ticks += 1
		extra += (w.position.y - py) - w.velocity.y * TICK
		py = w.position.y
		wall_moved = wall_moved or wall.position.y != Tuning.SCARECROW_STOP_Y
	print("INFO B12 Colossus entered %.4f s: wind-up %.4f s, charging %.4f s for %d ticks, %.6f px beyond its walk; the one at the wall stayed at y 530: %s" % [
		we, tcw, tc, ticks, extra, not wall_moved])
	_check("B12 Charge: a 1 s wind-up 15 s after the Colossus entered (+-2 ticks), then it moves 80 px down beyond its walk over 0.4 s (cues shown); one at the wall moves nothing",
			absf(tcw - (we + Tuning.COLOSSUS_CHARGE_EVERY)) <= 2.0 * TICK and absf(tc - tcw - Tuning.COLOSSUS_CHARGE_WINDUP) <= 2.0 * TICK
			and ccue and charging_cue and _near(extra, Tuning.COLOSSUS_CHARGE_DIST, 1e-3) and not wall_moved and wall.position.y == Tuning.SCARECROW_STOP_Y)

	print("---- B13 Slime Mother's Leap: at the wall at x 400 (archer at 640), x 1000, and x 400 frozen at 7.5 s ----")
	await _fresh()
	var ml := _at(400, &"slime_mother") as SlimeMother
	var mr := _at(1000, &"slime_mother") as SlimeMother
	var me := game.elapsed
	var tl := await _wait_for(func() -> bool: return ml.skill_state() == &"leaping", 10.0)
	var lcue := _cue(ml).has(&"leaping")
	await _wait_for(func() -> bool: return ml.skill_state() == &"idle", 11.0)
	await _frames(2)
	var scue := _cue(ml).has(&"splash")
	print("INFO B13 Mothers entered %.4f s: leap at %.4f s; left one at x %.4f, right one at x %.4f; cues leaping %s splash %s" % [me, tl, ml.position.x, mr.position.x, lcue, scue])
	_check("B13 Leap: 8 s after it entered (+-2 ticks) it jumps 150 px away from the archer's x over 0.25 s (400 -> 250); one at 1000 jumping right is kept at 1140; cues leaping, then splash",
			absf(tl - (me + Tuning.MOTHER_LEAP_EVERY)) <= 2.0 * TICK and _near(ml.position.x, 250.0, 1e-3) and _near(mr.position.x, Tuning.MOTHER_LEAP_X_MAX, 1e-9)
			and lcue and scue)
	await _fresh()
	var mf := _at(400, &"slime_mother") as SlimeMother
	var mfe := game.elapsed
	await _until(7.5)
	mf.hit(0.0, &"ice")
	var tl2 := await _wait_for(func() -> bool: return mf.skill_state() == &"leaping", 11.0)
	print("INFO B13 frozen at 7.5 s: leap at %.4f s (entered %.4f)" % [tl2, mfe])
	_check("B13 Leap: while the Mother is frozen (0.8 s from 7.5 s) the cooldown pauses: the leap comes at 8.8 s after entering (+-2 ticks)",
			absf(tl2 - (mfe + Tuning.MOTHER_LEAP_EVERY + Tuning.MOTHER_FREEZE)) <= 2.0 * TICK)

	print("---- B14 Slime Mother's Split: at the wall (640) ----")
	await _fresh()
	var sums: Array = []
	var sp := _at(640, &"slime_mother")
	var rec := _record_summons(sums, [sp])
	var smh := sp.max_hp()
	sp.hit(smh * 0.5 - 1.0, &"none")
	var before_half := sums.size()
	sp.hit(1.0, &"none")
	var at_split := sums.size()
	sp.hit(10.0, &"none")
	var again := sums.size()
	var pos_ok := at_split == 2
	if pos_ok:
		pos_ok = sums[0][2] == Game.summon_position(sp.position + Vector2(-Tuning.MOTHER_SPLIT_SIDE, 0)) \
				and sums[1][2] == Game.summon_position(sp.position + Vector2(Tuning.MOTHER_SPLIT_SIDE, 0)) \
				and sums[0][1] == &"slime" and sums[1][1] == &"slime"
	var lethal := _at(300, &"slime_mother")
	var n0 := sums.size()
	lethal.hit(100000.0, &"none")
	var lethal_n := sums.size() - n0
	var fr := _at(1000, &"slime_mother")
	fr.hit(0.0, &"ice")
	var n1 := sums.size()
	fr.hit(fr.max_hp() * 0.3, &"none")        # frozen: x2, so 60 % of its HP: past half
	var frozen_n := sums.size() - n1
	game.enemies.child_entered_tree.disconnect(rec)
	print("INFO B14 split summons: above half %d, at half %d, after another hit %d; lethal hit %d; frozen %d (frozen %s)" % [before_half, at_split, again, lethal_n, frozen_n, fr.is_frozen()])
	_check("B14 Split: once, when its HP first falls to 50 % (not before), two slimes are summoned at its x -/+ 70 (summoned); never a second time",
			before_half == 0 and at_split == 2 and again == 2 and pos_ok)
	_check("B14 Split: none on a lethal hit; it happens while frozen too",
			lethal_n == 0 and frozen_n == 2)


# ---- B8 the mouse mark on a boss; the bot with bosses on the field -----------------------------------------

func _b8() -> void:
	print("---- B8 mark a Straw Giant at (640, 200) with the archer on; then the bot among the three bosses ----")
	await _fresh()
	game.archer.process_mode = Node.PROCESS_MODE_INHERIT
	var g := _at(640, &"straw_giant", 200.0)
	_click(g.global_position + Vector2(63.0, 0.0))
	var far: bool = game.archer.marked_target == null
	_click(g.global_position + Vector2(60.0, 0.0))
	_check("B8 a left click 60 px from a boss's centre marks it (pick radius 61.6); 63 px marks nothing",
			far and game.archer.marked_target == g)
	await _fresh()
	game.archer.process_mode = Node.PROCESS_MODE_INHERIT
	var bosses: Array = [_at(300, &"straw_giant", 120.0), _at(640, &"iron_colossus", 120.0), _at(980, &"slime_mother", 120.0)]
	var ok := true
	var hurt := false
	for pol: StringName in [&"e2_right", &"ice_build"]:
		var bot = Bot.new(game, self, &"e2_right", pol)
		for t in 300:
			bot.step()
			await physics_frame
		bot.release()
		ok = ok and bot.space_presses > 0
		var hps: Array = []
		for b in bosses:                          # a boss killed by the bot is freed: -1 (and counts as hurt)
			var alive: bool = is_instance_valid(b) and not b.is_queued_for_deletion()
			hps.append(b.hp if alive else -1.0)
			hurt = hurt or not alive or b.hp < b.max_hp()
		print("INFO bot %s: %d Space presses; boss HP %s" % [pol, bot.space_presses, str(hps)])
	_check("B8 the bot (e2_right, then ice_build elements) plays 300 ticks each among the three bosses: it switches elements, the run goes on, a boss is hurt",
			ok and game.state == Game.State.PLAYING and hurt)


func _click(p: Vector2) -> void:
	var at := root.get_final_transform() * (root.get_canvas_transform() * p)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = at
		ev.global_position = at
		Input.parse_input_event(ev)
		Input.flush_buffered_events()


# ---- B6 the extra card offer on a boss kill (menus on) ---------------------------------------------------

func _wait_guard() -> void:
	var k := 0
	while menus.card_input_blocked() and k < 1000:
		await process_frame
		k += 1
	await _frames(1)


func _take_first() -> StringName:
	await _wait_guard()
	var id: StringName = game.card_offer[0] if not game.card_offer.is_empty() else &""
	_key(KEY_ENTER, true)
	_key(KEY_ENTER, false)
	await _frames(2)
	return id


func _b6() -> void:
	print("---- B6 Endless with the menus: a boss kill opens an extra offer; the kill thresholds do not move ----")
	await _fresh()
	var bar := game.get_node("HUD/CardBar")
	var g := _at(640, &"straw_giant")
	g.hit(100000.0, &"none")
	await _ticks(2)
	await _frames(2)
	var name0: String = str(bar.get("accessibility_name"))
	print("INFO after the boss kill: kills %d, offer %s, bonus %s, offers_made %d, next at %d, paused %s, bar \"%s\"" % [
		game.kills, str(game.card_offer), game.offer_is_bonus, game.offers_made, game.next_card_kills, paused, name0])
	_check("B6 a boss kill (1 kill) opens an offer at once, marked as a boss offer; offers_made stays 0 and the next card is still at 5 kills",
			game.kills == 1 and game.card_offer.size() == 3 and game.offer_is_bonus and paused
			and game.offers_made == 0 and game.next_card_kills == Tuning.card_threshold(0))
	_check("B6 during the boss offer the experience bar shows its real progress: \"Next card: 1 of 5 XP\"", name0 == "Next card: 1 of 5 XP")
	var id := await _take_first()
	_check("B6 Enter takes a card from the boss offer: level 1, play resumes, thresholds unchanged",
			id != &"" and game.card_level(id) == 1 and not paused and game.card_offer.is_empty() and game.offers_made == 0 and game.next_card_kills == 5)
	for i in 3:
		_at(FODDER.x, &"scarecrow", FODDER.y).hit(1000.0, &"none")
	var g2 := _at(900, &"straw_giant")
	g2.hit(100000.0, &"none")
	await _ticks(2)
	await _frames(2)
	var first_bonus: bool = game.offer_is_bonus
	var first_made := game.offers_made
	await _take_first()
	await _ticks(2)
	await _frames(2)
	var second_bonus: bool = game.offer_is_bonus
	var second_made := game.offers_made
	var open2 := not game.card_offer.is_empty()
	await _take_first()
	print("INFO kills %d: first offer bonus %s (offers_made %d), second bonus %s (offers_made %d), cards taken %d" % [
		game.kills, first_bonus, first_made, second_bonus, second_made, game.cards_taken.size()])
	_check("B6 a boss kill that is also the 5th kill: the threshold offer comes first (offers_made 1, next at 12), then the boss offer (offers_made still 1)",
			game.kills == 5 and not first_bonus and first_made == 1 and open2 and second_bonus and second_made == 1
			and game.next_card_kills == 12 and game.cards_taken.size() == 3)


# ---- B7 the cards reach the bosses through the minions' rules --------------------------------------------------

func _take(id: StringName) -> void:
	var avail := game.available_cards()
	if not avail.has(id):
		_check("(setup) %s is available to take" % id, false, str(avail))
		return
	var r := RandomNumberGenerator.new()
	var s := 1
	while s < 5000:
		r.seed = s
		if Game.draw_cards(avail, r, Tuning.CARD_OFFER_SIZE).has(id):
			break
		s += 1
	game.card_rng.seed = s
	var lv := game.card_level(id)
	for i in game.next_card_kills - game.kills:
		game.spawn_scarecrow(FODDER).hit(1000.0, &"none")
	await _ticks(2)
	await _frames(2)
	await _wait_guard()
	for i in game.card_offer.find(id):
		await _press(KEY_RIGHT)
	_key(KEY_ENTER, true)
	_key(KEY_ENTER, false)
	await _frames(2)
	if game.card_level(id) != lv + 1 or paused:
		_check("(setup) took %s: level %d -> %d" % [id, lv, lv + 1], false, str(game.card_offer))


func _b7() -> void:
	print("---- B7 Melt (no card) on chilled bosses ----")
	await _fresh()
	var g := _at(300, &"straw_giant")
	var c := _at(900, &"iron_colossus")
	g.hit(0.0, &"ice")
	c.hit(0.0, &"ice")
	var hg := g.hp
	var hc := c.hp
	g.hit(10.0, &"fire")
	c.hit(10.0, &"fire")
	_check("B7 Melt: fire on a chilled Straw Giant deals 10 + 15; on a chilled Iron Colossus (10 + 15) x 0.1 = 2.5; the chill is used up",
			_near(hg - g.hp, 25.0) and _near(hc - c.hp, 2.5) and not g.is_chilled() and not c.is_chilled() and not g.is_burning())

	print("---- B7 Overload Lv 1: a burning straw at (400, 300) struck by lightning; Colossus 50 px right, Mother 50 px up ----")
	await _fresh()
	await _take(&"overload")
	var o := _at(400, &"scarecrow", 300.0)
	o.hit(0.0, &"fire")
	var oc := _at(450, &"iron_colossus", 300.0)
	var om := _at(400, &"slime_mother", 250.0)
	o.hit(10.0, &"lightning")
	var burst: float = Tuning.CARDS[&"overload"]["values"][0]
	_check("B7 Overload: the burst deals the Iron Colossus 50 %% (%.0f) and the Slime Mother all of it (%.0f)" % [burst * 0.5, burst],
			_near(oc.max_hp() - oc.hp, burst * 0.5) and _near(om.max_hp() - om.hp, burst))

	print("---- B7 Chain Lightning Lv 1: an iron at 300 struck by lightning, the Colossus at 400 (100 px) ----")
	await _fresh()
	await _take(&"chain_lightning")
	var ir := _at(300, &"iron")
	var cc := _at(400, &"iron_colossus")
	ir.hit(10.0, &"lightning")
	var plain := cc.max_hp() - cc.hp
	cc.hit(0.0, &"ice")
	var h1 := cc.hp
	ir.hit(10.0, &"lightning")
	# A10 run 8d (Revision 19.7, changed spec): the jump deals 70 % of the conduction (was 40 and 80).
	_check("B7 Chain Lightning jumps into the Iron Colossus for its conduction x 0.7: 40 x 0.7 = 28, and 80 x 0.7 = 56 while it is chilled",
			_near(plain, 40.0 * Tuning.CHAIN_DECAY) and _near(h1 - cc.hp, 80.0 * Tuning.CHAIN_DECAY))

	print("---- B7 Wildfire Lv 1: a burning straw at 400 at the wall, the Straw Giant 80 px away ----")
	await _fresh()
	await _take(&"wildfire")
	var w := _at(400, &"scarecrow")
	var wg := _at(480, &"straw_giant")
	w.hit(0.0, &"fire")
	await _ticks(61)
	_check("B7 Wildfire sets the Straw Giant alight like straw (within 100 px, at the 1 s check)", wg.is_burning())

	print("---- B7 Frost Nova Lv 1 then Frost Lv 1: ice on a straw at 400; burning Giant at 460, Mother at 340 ----")
	await _fresh()
	await _take(&"frost_nova")
	var a := _at(400, &"scarecrow")
	var ng := _at(460, &"straw_giant")
	var nm := _at(340, &"slime_mother")
	ng.hit(0.0, &"fire")
	a.hit(10.0, &"ice")
	var nm_fz: float = nm.get("freeze_time_left")
	# A10 run 8d (Revision 19.9, changed specs): 0.8 s (was 1.5 s); Frost no longer lengthens it (was 4 x 0.5 = 2 s)
	# and the immunity is 5 s (was 4 s).
	_check("B7 Frost Nova puts the Straw Giant's fire out and chills it, and freezes the Slime Mother for 0.8 s",
			not ng.is_burning() and ng.is_chilled() and nm.is_frozen() and nm_fz == Tuning.MOTHER_FREEZE)
	await _take(&"frost")
	var m2 := _at(1000, &"slime_mother")
	m2.hit(0.0, &"ice")
	var frost_fz: float = m2.get("freeze_time_left")
	_check("B7 with Frost Lv 1 the Slime Mother still freezes for only 0.8 s (Frost does not lengthen it); its immunity is 5 s (Revision 19.9)",
			frost_fz == Tuning.MOTHER_FREEZE and m2.freeze_immunity_time() == Tuning.MOTHER_IMMUNITY)

	print("---- B7 Brittle Lv 1: a frozen Slime Mother struck by lightning ----")
	await _fresh()
	await _take(&"brittle")
	var bm := _at(640, &"slime_mother")
	bm.hit(0.0, &"ice")
	var hb := bm.hp
	bm.hit(10.0, &"lightning")
	var b1: float = Tuning.CARDS[&"brittle"]["values"][0]
	_check("B7 Brittle and the frozen x2 multiply: (10 + 20) x (1 + 2 x %.2f) x 2 = %.1f" % [b1, 30.0 * (1.0 + 2.0 * b1) * 2.0],
			_near(hb - bm.hp, 30.0 * (1.0 + 2.0 * b1) * 2.0))

	print("---- B7 Storm: High Voltage 3, Chain Lightning 3, Storm; two Colossi at the wall, one chilled just before a discharge ----")
	await _fresh()
	await _take_to(&"high_voltage", 3)
	await _take_to(&"chain_lightning", 3)
	await _take(&"storm")
	var s1 := _at(300, &"iron_colossus")
	var s2 := _at(900, &"iron_colossus")
	var n := 0
	while game.storm_left > 0.4 and n < 1000:
		await physics_frame
		n += 1
	s2.hit(0.0, &"ice")
	var p1 := s1.hp
	var p2 := s2.hp
	var k := 0
	while s1.hp == p1 and k < 1000:
		await physics_frame
		k += 1
	var hv3: float = Tuning.CARDS[&"high_voltage"]["values"][2]
	print("INFO Storm on Colossi: plain %.4f, chilled %.4f" % [p1 - s1.hp, p2 - s2.hp])
	_check("B7 Storm strikes the Iron Colossus for 40 x %.1f = %.0f, doubled while it is chilled (High Voltage first, then the chill)" % [hv3, 40.0 * hv3],
			_near(p1 - s1.hp, 40.0 * hv3) and _near(p2 - s2.hp, 80.0 * hv3))


func _take_to(id: StringName, lv: int) -> void:
	while game.card_level(id) < lv:
		await _take(id)
