extends SceneTree
## Revision 31 (Codex-written instruction, Rui's order; this test: Claude): the main arrow and the extra arrows, the area
## damage of Wildfire and Frost Nova, the boss card offer, and that Mimi's Blessing (Revisions 26-29) is gone. It replaces
## tests/test_blessing.gd, whose subject R31 removed (its last run is kept in evidence/a10-rev30 and logs/).
##   M  the archer's releases: arrow 0 is the main arrow (10, or Sharp Arrows' 20 / 30 / 40, full lightning, the area of
##      its element's card); every other arrow deals 4 with 25 % lightning and no area; all 16 Sharp x Multishot physical
##      totals; the card order does not matter; a boss kill changes nothing.
##   X  an extra arrow on its own: it can hit first, it ignites (the ignition is not scaled), it chills and freezes, its
##      Pierce falls off from its own 4 (3.6 / 3.2 / 2.8) with no element; a main arrow that misses leaves no area.
##   L  Chain Lightning: the brief's case (no Sharp, no High Voltage, 5 arrows, Chain Lv 3, five irons): the main arrow
##      22 / 14 / 9.8 / 6.86 / 4.802, an extra arrow 5.8 / 3.5 / 2.45 / 1.715 / 1.2005, 20 jump hits for one 5-arrow
##      release; an extra arrow whose first enemy cannot conduct starts no chain, even when it pierces into an iron.
##   A  area damage: once per main arrow, around its first hit (Pierce adds none), to the others within the radius only
##      (Wildfire 3.25 m 18; Frost Nova 3.25 m 20 with its 2.75 m chill radius), iron half, no boss, no standing shield,
##      flat under Brittle, no status.
##   O  offers: a threshold and a boss card on the same tick both open, in that order, without skipping a threshold; with
##      every card at its top level no screen opens; a restart clears the progress.
##   B  no Blessing left: RunMods has no "blessing", no card text speaks of boss kills, the HUD line is hidden.
##   G  no game rng (rng, card_rng, boss_rng) is drawn by the M-A checks' hits.
## Reads (§4): hp, max_hp(), is_*(), shield_durability, the archer's `fired` arrows (is_main, damage, elec_scale,
## area_damage, area_radius, element), Scarecrow.chained, World/CardFx.pulses_started, offers_made, card_offer,
## next_card_kills, card_xp, cards_taken, the rng states, card texts, HUD/Blessing visibility.
## Fixtures (printed): Endless, spawning off, gate damage off, archer disabled except in M. Cards by take_card() with a
## one-card offer. Test-made arrows are built as the archer builds them (the fields above), 20 px below their first
## enemy, flying straight up, so each hits on the first physics tick.
##   ./scripts/run-one.sh test_main_extra.gd 60 300   (also 30 and 144)

const MAIN := preload("res://game/main.tscn")
const ARROW := preload("res://game/arrow.tscn")
const WALL_Y := Tuning.SCARECROW_STOP_Y
const EPS := 1e-6

var passed := 0
var failed := 0
var game: Game
var fired: Array[Arrow] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = MAIN.instantiate() as Game
	game.spawning_enabled = false
	root.add_child(game)
	await _frames(2)
	game.archer.fired.connect(func(a: Arrow) -> void: fired.append(a))
	print("FIXTURE Endless, spawning off, gate damage off; archer at x 640, enabled only in M; cards by take_card() with a one-card offer; test-made arrows 20 px below their first enemy, straight up")
	await _releases()
	var st := [game.rng.state, game.card_rng.state, game.boss_rng.state]
	await _extra_alone()
	await _chain()
	await _area()
	_check("G no game rng was drawn by the X, L and A hits (rng, card_rng, boss_rng states unchanged)",
			st == [game.rng.state, game.card_rng.state, game.boss_rng.state])
	_no_blessing()
	paused = false
	game.queue_free()
	await _frames(2)
	await _offers()
	print("RESULT test_main_extra: %d passed, %d failed" % [passed, failed])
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


static func _near(a: float, b: float, tol: float = EPS) -> bool:
	return absf(a - b) <= tol


func _fresh() -> void:
	paused = false
	game.start_mode(Game.Mode.ENDLESS)
	game.spawning_enabled = false
	game.gate_damage_enabled = false
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(2)


func _card(id: StringName, lv: int) -> void:
	while game.card_level(id) < lv:
		game.card_offer.assign([id])
		game.take_card(id)
	await _frames(1)


func _at(x: float, type: StringName = &"scarecrow", y: float = WALL_Y) -> Scarecrow:
	return game.spawn_scarecrow(Vector2(x, y), type)


## An arrow built as Archer._release() builds one (Revision 31 fields), 20 px below `target_at`, straight up.
func _arrow(target_at: Vector2, element: StringName, main: bool, pierce: int = 0) -> Arrow:
	var a := ARROW.instantiate() as Arrow
	a.element = element
	a.pierce = pierce
	a.is_main = main
	a.damage = game.mods.arrow_damage() if main else Tuning.SIDE_ARROW_DAMAGE
	a.elec_scale = 1.0 if main else Tuning.SIDE_ELEC_SCALE
	if main and element == &"fire":
		a.area_damage = game.mods.wildfire_area()
		a.area_radius = game.mods.wildfire_radius()
	elif main and element == &"ice":
		a.area_damage = game.mods.frost_nova_area()
		a.area_radius = Tuning.FROST_NOVA_AREA_RADIUS
	a.launch(target_at + Vector2(0, 20), Vector2.UP)
	game.arrows.add_child(a)
	return a


func _clear_field() -> void:
	for e in game.enemies.get_children():
		if e is Scarecrow:
			e.remove_from_group("enemies")
			e.queue_free()
	for a in game.arrows.get_children():
		a.queue_free()
	await _frames(2)


func _fx() -> Node:
	return game.get_node("World/CardFx")


func _shoot(n: int, cap: int = 600) -> void:
	game.archer.process_mode = Node.PROCESS_MODE_INHERIT
	var k := 0
	while fired.size() < n and k < cap:
		await physics_frame
		k += 1
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED


## The facts of the last release (read at once: the arrows free themselves when they land).
func _release_facts() -> Array:
	var out := []
	for a in fired:
		out.append([a.is_main, a.damage, a.elec_scale, a.area_damage, a.area_radius, a.element])
	return out


# ---- M: releases ------------------------------------------------------------------------------------------

func _one_release(ms: int, sharp: int, sharp_first: bool) -> Array:
	await _fresh()
	if sharp_first:
		await _card(&"sharp_arrows", sharp)
		await _card(&"multishot", ms)
	else:
		await _card(&"multishot", ms)
		await _card(&"sharp_arrows", sharp)
	_at(640, &"iron", 300.0).hp_scale = 100.0
	fired.clear()
	var n: int = game.mods.multishot()
	await _shoot(n)
	var facts := _release_facts()
	await _clear_field()
	return facts


func _releases() -> void:
	print("---- M the archer's releases: Sharp Arrows 0-3 x Multishot 0-3 at one iron (640, 300) ----")
	var want := {0: [10, 14, 18, 26], 1: [20, 24, 28, 36], 2: [30, 34, 38, 46], 3: [40, 44, 48, 56]}
	var table_ok := true
	var roles_ok := true
	var order_ok := true
	var rows := []
	for sharp in [0, 1, 2, 3]:
		var row := []
		for ms in [0, 1, 2, 3]:
			var f: Array = await _one_release(ms, sharp, true)
			var total := 0.0
			for k in f.size():
				var x: Array = f[k]
				total += float(x[1])
				var main := k == 0
				roles_ok = roles_ok and x[0] == main and x[2] == (1.0 if main else Tuning.SIDE_ELEC_SCALE)
				roles_ok = roles_ok and float(x[1]) == (game.mods.arrow_damage() if main else Tuning.SIDE_ARROW_DAMAGE)
			row.append(total)
			table_ok = table_ok and f.size() == [1, 2, 3, 5][ms] and total == float(want[sharp][ms])
			if sharp > 0 and ms > 0:
				var g: Array = await _one_release(ms, sharp, false)
				order_ok = order_ok and g == f
		rows.append(row)
	print("INFO physical totals by Sharp 0-3 (rows) x Multishot 0-3 (columns): %s" % str(rows))
	_check("M all 16 Sharp x Multishot physical totals match the brief (10 / 14 / 18 / 26; 20 / 24 / 28 / 36; 30 / 34 / 38 / 46; 40 / 44 / 48 / 56)",
			table_ok, str(rows))
	_check("M in every release arrow 0 is the main arrow (Sharp Arrows' damage, lightning x 1) and every other arrow an extra arrow (4, lightning x 0.25)",
			roles_ok)
	_check("M taking Multishot before Sharp Arrows gives the same releases as the other order (9 combinations)", order_ok)
	# A boss kill changes nothing about a release (the Blessing of Revisions 26-29 is gone).
	await _fresh()
	await _card(&"multishot", 3)
	await _card(&"sharp_arrows", 2)
	await _card(&"wildfire", 1)
	_at(640, &"iron", 300.0).hp_scale = 100.0
	fired.clear()
	await _shoot(5)
	var before := _release_facts()
	# Menus are off in this game (as in the old Blessing test), so a boss kill opens no offer; the Blessing of Revisions
	# 26-29 did not need one (it was set in Endless on every boss kill).
	for i in 3:
		var b := game.spawn_boss(&"straw_giant", Vector2(80, 100))
		b.hit(1e7, &"none")
		await _frames(1)
	fired.clear()
	var lv := [game.card_level(&"multishot"), game.card_level(&"sharp_arrows"), game.card_level(&"wildfire")]
	await _shoot(5)
	var after := _release_facts()
	print("INFO release before 3 boss kills %s; after %s (levels %s)" % [str(before), str(after), str(lv)])
	_check("M after 3 boss kills (bosses_killed %d) a release (Multishot 3, Sharp 2, Wildfire 1, fire) is exactly the same as before: main 30 with the 18 area within 3.25 m, extras 4 with no area" % game.bosses_killed,
			before == after and before.size() == 5 and before[0] == [true, 30.0, 1.0, 18.0, 130.0, &"fire"]
			and before[1] == [false, 4.0, 0.25, 0.0, 0.0, &"fire"] and lv == [3, 2, 1] and game.bosses_killed == 3, "%s / %s" % [str(before), str(after)])
	await _clear_field()


# ---- X: an extra arrow on its own ----------------------------------------------------------------------------

func _extra_alone() -> void:
	print("---- X extra arrows on their own ----")
	await _fresh()
	await _card(&"wildfire", 1)
	var s := _at(400)
	s.hp_scale = 3.0
	var near := _at(460)
	var pulses_before: int = _fx().pulses_started     # a running count (World/CardFx is not reset by start_mode)
	_arrow(s.global_position, &"fire", false)
	await _ticks(2)
	var p0: int = _fx().pulses_started - pulses_before
	print("INFO extra fire arrow on straw: lost %.2f, burning %s, neighbour lost %.2f, pulses %d" % [s.max_hp() - s.hp, str(s.is_burning()), 40.0 - near.hp, p0])
	# Read 2 ticks after the hit: up to 2 ticks of 4/s burning (0.14) come on top of the 10.
	var l0 := s.max_hp() - s.hp
	_check("X an extra fire arrow hitting first deals 4 + the unscaled ignition 6 = 10 (plus at most 2 ticks of burning) and sets the straw burning; it makes no area (neighbour untouched)",
			l0 >= 10.0 - EPS and l0 <= 10.0 + 0.14 and s.is_burning() and near.hp == 40.0 and p0 == 0, "%.4f" % l0)
	var hp1 := s.hp
	_arrow(s.global_position, &"fire", false)
	await _ticks(2)
	_check("X a second extra fire arrow on the burning straw only refreshes it: 4 plus at most 2 ticks of burning (no second ignition of 6)",
			hp1 - s.hp >= 4.0 - EPS and hp1 - s.hp <= 4.0 + 0.14, "%.4f" % (hp1 - s.hp))
	await _clear_field()
	await _fresh()
	var sl := _at(400, &"slime")
	var st := _at(700)
	_arrow(sl.global_position, &"ice", false)
	_arrow(st.global_position, &"ice", false)
	await _ticks(2)
	_check("X extra ice arrows keep their element: a slime is frozen (50 - 4 = 46) and a straw chilled (36)",
			sl.is_frozen() and _near(sl.hp, 46.0) and st.is_chilled() and _near(st.hp, 36.0))
	await _clear_field()
	await _fresh()
	await _card(&"pierce", 3)
	var col: Array[Scarecrow] = []
	for k in 4:
		var e := _at(640, &"scarecrow", 400.0 - 60.0 * k)
		e.hp_scale = 3.0
		col.append(e)
	_arrow(col[0].global_position, &"fire", false, 3)
	await _ticks(40)
	var lost: Array = col.map(func(e: Scarecrow) -> float: return snappedf(e.max_hp() - e.hp, 0.0001))
	var burning: Array = col.map(func(e: Scarecrow) -> bool: return e.is_burning())
	print("INFO extra fire arrow with Pierce 3 through four straw: lost %s, burning %s" % [str(lost), str(burning)])
	# The first loses 4 + 6 ignition and then burns 4/s for the ticks since; read the pass-throughs only.
	_check("X an extra arrow's Pierce falls off from its own 4: 3.6 / 3.2 / 2.8, and only its first enemy takes the element (the others are not burning)",
			_near(lost[1], 3.6) and _near(lost[2], 3.2) and _near(lost[3], 2.8) and burning == [true, false, false, false])
	await _clear_field()
	await _spent_look()


## Revision 33 (Rui, new check): a Pierce arrow drops its element look after its first enemy.
func _spent_look() -> void:
	print("---- X Revision 33: a lightning main arrow with Pierce 2, released 200 px below a column of three straw ----")
	await _fresh()
	await _card(&"pierce", 2)
	var col: Array[Scarecrow] = []
	for k in 3:
		var e := _at(640, &"scarecrow", 300.0 - 60.0 * k)
		e.hp_scale = 3.0
		col.append(e)
	var a := _arrow(col[0].global_position + Vector2(0, 180), &"lightning", true, 2)
	await _ticks(2)
	var before := [a.element_spent, a.get_node("Sprite").modulate, a.get_node("Trail").shows_element(), a.get_node("Head").shows_element(), a.hit_count()]
	var k := 0
	while is_instance_valid(a) and a.hit_count() < 1 and k < 60:
		await physics_frame
		k += 1
	await _frames(1)
	var after: Array = [a.element_spent, a.get_node("Sprite").modulate, a.get_node("Trail").shows_element(), a.get_node("Head").shows_element(), a.hit_count(), a.element] if is_instance_valid(a) else []
	print("INFO before the first hit %s; after it %s" % [str(before), str(after)])
	_check("X Revision 33: before its first hit the arrow shows its element (lightning tint, trail and head); after it, flying on to pierce, it is a plain arrow (white, no trail, no head) while `element` stays lightning",
			before[0] == false and before[1] == Tuning.ELEMENT_COLORS[&"lightning"] and before[2] and before[3] and before[4] == 0
			and after.size() == 6 and after[0] == true and after[1] == Color.WHITE and not after[2] and not after[3] and after[4] == 1
			and after[5] == &"lightning", "%s / %s" % [str(before), str(after)])
	await _clear_field()
	await _fresh()
	var lone := _at(640, &"scarecrow", 300.0)
	lone.hp_scale = 3.0
	var b := _arrow(lone.global_position + Vector2(0, 180), &"ice", true, 0)
	var spent_seen := {"v": false}
	b.tree_exiting.connect(func() -> void: spent_seen["v"] = b.element_spent)
	var k2 := 0
	while is_instance_valid(b) and k2 < 60:
		await physics_frame
		k2 += 1
	_check("X Revision 33: an arrow without Pierce is freed at its hit and never marked spent", not spent_seen["v"] and not is_instance_valid(b))
	await _clear_field()


# ---- L: Chain Lightning ----------------------------------------------------------------------------------

func _irons(y: float) -> Array[Scarecrow]:
	var out: Array[Scarecrow] = []
	for k in 5:
		var e := _at(240.0 + 150.0 * k, &"iron", y)
		e.hp_scale = 100.0
		out.append(e)
	return out


func _chain() -> void:
	print("---- L Chain Lightning Lv 3, no Sharp Arrows, no High Voltage, five irons 150 px apart ----")
	await _fresh()
	await _card(&"chain_lightning", 3)
	var row := _irons(300.0)
	_arrow(row[0].global_position, &"lightning", true)
	await _ticks(2)
	var main_loss: Array = row.map(func(e: Scarecrow) -> float: return snappedf(e.max_hp() - e.hp, 0.00001))
	await _clear_field()
	var row2 := _irons(300.0)
	_arrow(row2[0].global_position, &"lightning", false)
	await _ticks(2)
	var extra_loss: Array = row2.map(func(e: Scarecrow) -> float: return snappedf(e.max_hp() - e.hp, 0.00001))
	print("INFO main arrow losses %s; extra arrow losses %s" % [str(main_loss), str(extra_loss)])
	var m_want := [22.0, 14.0, 9.8, 6.86, 4.802]
	var x_want := [5.8, 3.5, 2.45, 1.715, 1.2005]
	var ok_m := true
	var ok_x := true
	for k in 5:
		ok_m = ok_m and _near(main_loss[k], m_want[k], 1e-4)
		ok_x = ok_x and _near(extra_loss[k], x_want[k], 1e-4)
	_check("L the main arrow: 22 (2 + 20) on the first iron, then jumps 14 / 9.8 / 6.86 / 4.802", ok_m, str(main_loss))
	_check("L an extra arrow: 5.8 (0.8 + 5) on the first iron, then jumps 3.5 / 2.45 / 1.715 / 1.2005 (its 25 % taken once, not per jump)", ok_x, str(extra_loss))
	await _clear_field()
	# One 5-arrow release, each arrow's first enemy a different iron: every arrow starts its own 4-jump chain.
	var jumps := {"n": 0}
	# Five irons on a circle of radius 100 px around (640, 300): every pair is within 200 px (< Chain Lv 3's 240 px), so
	# each chain can make its 4 jumps.
	var rows: Array[Scarecrow] = []
	for k in 5:
		var e := _at(640.0 + 100.0 * cos(TAU * k / 5.0), &"iron", 300.0 + 100.0 * sin(TAU * k / 5.0))
		e.hp_scale = 100.0
		rows.append(e)
	for e in rows:
		e.chained.connect(func(_p: Vector2) -> void: jumps["n"] += 1)
	for k in 5:
		_arrow(rows[k].global_position, &"lightning", k == 0)
	await _ticks(2)
	print("INFO one release of 5 lightning arrows at 5 irons (one first enemy each): %d jump hits" % jumps["n"])
	_check("L one 5-arrow release (main + 4 extra arrows, Chain Lv 3): every arrow chains on its own, 5 x 4 = 20 jump hits", jumps["n"] == 20, str(jumps["n"]))
	await _clear_field()
	await _fresh()
	await _card(&"chain_lightning", 3)
	await _card(&"pierce", 1)
	var sh := _at(640, &"shield", 400.0)
	var ir := _at(640, &"iron", 340.0)
	ir.hp_scale = 10.0
	var ir2 := _at(780, &"iron", 340.0)
	ir2.hp_scale = 10.0
	_arrow(sh.global_position, &"lightning", false, 1)
	await _ticks(20)
	print("INFO extra lightning arrow, Pierce 1, standing shield first: shield durability %.2f, iron lost %.4f, the other iron %.4f" % [sh.shield_durability, ir.max_hp() - ir.hp, ir2.max_hp() - ir2.hp])
	_check("L an extra arrow whose first enemy is a standing shield (no conduction) starts no chain, even after piercing into an iron (it takes 4 x 0.9 x 0.2 = 0.72 physical only; the next iron nothing)",
			_near(ir.max_hp() - ir.hp, 0.72) and ir2.hp == ir2.max_hp())
	await _clear_field()


# ---- A: area damage ---------------------------------------------------------------------------------------

func _area() -> void:
	print("---- A area damage around a main arrow's first hit ----")
	await _fresh()
	await _card(&"wildfire", 1)
	await _card(&"pierce", 1)
	var a := _at(400, &"scarecrow", 400.0)
	a.hp_scale = 3.0
	var behind := _at(400, &"scarecrow", 250.0)        # 150 px above: outside the 130 px area
	behind.hp_scale = 3.0
	var b := _at(520, &"scarecrow", 400.0)
	var c := _at(400 - 125, &"iron", 400.0)
	var sh := _at(400, &"shield", 480.0)
	var far := _at(400 + 140, &"scarecrow", 470.0)
	var boss := game.spawn_boss(&"straw_giant", Vector2(470, 300))
	var boss0 := boss.hp
	var p0: int = _fx().pulses_started
	_arrow(a.global_position, &"fire", true, 1)
	await _ticks(20)
	var pulses: int = _fx().pulses_started - p0
	print("INFO Wildfire 1 main fire arrow (Pierce 1): first %.2f, pierced %.2f, straw 120 px %.2f, iron 125 px %.2f, standing shield %.2f (dur %.2f), straw 156.5 px %.2f, boss %.2f; pulses %d" % [
		a.max_hp() - a.hp, behind.max_hp() - behind.hp, 40.0 - b.hp, 120.0 - c.hp, 40.0 - sh.hp, sh.shield_durability, 40.0 - far.hp, boss0 - boss.hp, pulses])
	# Read after 20 ticks, before Wildfire's own first spread check (0.5 s after a was lit): the area sets no status.
	_check("A a Wildfire 1 main fire arrow: one area (Pierce adds none) of 18 within 3.25 m around its first hit: straw 120 px 18, iron 125 px 9 (half), the standing shield, the boss and the straw 156.5 px away 0; the first enemy takes 10 + 6 ignition (+ its burning) and no area; the pierced one, 150 px up, 9",
			pulses == 1 and _near(40.0 - b.hp, 18.0) and _near(120.0 - c.hp, 9.0) and sh.hp == 40.0 and _near(sh.shield_durability, 40.0)
			and far.hp == 40.0 and boss.hp == boss0 and a.max_hp() - a.hp >= 16.0 - EPS and a.max_hp() - a.hp <= 16.0 + 4.0 * 20.0 / 60.0 + EPS
			and _near(behind.max_hp() - behind.hp, 9.0))
	await _clear_field()
	await _fresh()
	await _card(&"frost_nova", 1)
	await _card(&"brittle", 1)
	var t := _at(600, &"scarecrow", 400.0)
	t.hp_scale = 3.0
	var in_both := _at(700, &"scarecrow", 400.0)
	var area_only := _at(600, &"scarecrow", 400.0 - 120.0)
	var outside := _at(600 - 135, &"scarecrow", 400.0)
	_arrow(t.global_position, &"ice", true)
	await _ticks(2)
	print("INFO Frost Nova 1 + Brittle 1 main ice arrow: 100 px %.2f chilled %s; 120 px %.2f chilled %s; 135 px %.2f" % [40.0 - in_both.hp, str(in_both.is_chilled()), 40.0 - area_only.hp, str(area_only.is_chilled()), 40.0 - outside.hp])
	_check("A a Frost Nova 1 main ice arrow: 20 within 3.25 m (flat: 20 on a straw its nova just chilled, not 28 under Brittle 1); the 2.75 m chill reaches 100 px but not 120 px; 135 px takes nothing",
			_near(40.0 - in_both.hp, 20.0) and in_both.is_chilled() and _near(40.0 - area_only.hp, 20.0) and not area_only.is_chilled()
			and outside.hp == 40.0)
	await _clear_field()
	await _fresh()
	await _card(&"wildfire", 3)
	var l1 := _at(600, &"scarecrow", 400.0)
	l1.hp_scale = 3.0
	var l2 := _at(680, &"scarecrow", 400.0)
	var p1: int = _fx().pulses_started
	_arrow(l1.global_position, &"lightning", true)
	_arrow(l1.global_position + Vector2(0, -2), &"fire", false)
	await _ticks(2)
	_check("A no area from a lightning main arrow or a fire extra arrow (Wildfire 3 taken)", _fx().pulses_started == p1 and l2.hp == 40.0,
			"%d %.2f" % [_fx().pulses_started - p1, 40.0 - l2.hp])
	await _clear_field()


# ---- O: offers ------------------------------------------------------------------------------------------

func _take_first() -> void:
	game.take_card(game.card_offer[0])
	paused = false                     # RunMenus paused the tree when the offer opened; the test takes the card directly


func _offers() -> void:
	print("---- O threshold and boss offers (a game with menus on, cards taken with take_card()) ----")
	game = MAIN.instantiate() as Game
	game.spawning_enabled = false
	game.menus_enabled = true
	root.add_child(game)
	await _frames(2)
	await _fresh()
	# Five offers to bring offers_made to 5 (next threshold 50).
	for i in 5:
		game.card_xp = game.next_card_kills
		await _ticks(1)
		if not game.card_offer.is_empty():
			await _take_first()
		await _ticks(1)
	var guard := 0
	while not game.card_offer.is_empty() and guard < 10:   # an offer still open from the loop above is taken first
		guard += 1
		await _take_first()
		await _ticks(1)
	var made0 := game.offers_made
	var next0 := game.next_card_kills
	game.card_xp = next0
	var b := game.spawn_boss(&"straw_giant", Vector2(80, 100))
	b.hit(1e7, &"none")
	var seen: Array = []
	for i in 6:
		await _ticks(1)
		if not game.card_offer.is_empty():
			seen.append("bonus" if game.offer_is_bonus else "threshold")
			await _take_first()
	print("INFO offers_made %d -> %d, next threshold %d -> %d, offers seen %s" % [made0, game.offers_made, next0, game.next_card_kills, str(seen)])
	_check("O a threshold (50) and a boss card due on the same tick: both open, the threshold first, then the boss card; offers_made +1 only and the next threshold is 62 (none skipped)",
			made0 == 5 and next0 == 50 and seen == ["threshold", "bonus"] and game.offers_made == 6 and game.next_card_kills == 62)
	await _fresh()
	for id: StringName in Tuning.CARDS:
		game.mods.levels[id] = int(Tuning.CARDS[id]["max"])
	game.card_xp = game.next_card_kills
	var b2 := game.spawn_boss(&"straw_giant", Vector2(80, 100))
	b2.hit(1e7, &"none")
	var opened := false
	for i in 4:
		await _ticks(1)
		opened = opened or not game.card_offer.is_empty() or paused
	_check("O with every card at its top level (47 levels), a threshold and a boss kill open no card screen", not opened and game.available_cards().is_empty())
	var total := 0
	for id: StringName in Tuning.CARDS:
		total += int(Tuning.CARDS[id]["max"])
	game.reset()
	await _frames(1)
	_check("O the pool has 17 cards and 47 levels; a restart clears the progress (no levels, card XP 0, offers 0, next threshold 5)",
			Tuning.CARDS.size() == 17 and total == 47 and game.mods.levels.is_empty() and game.card_xp == 0 and game.offers_made == 0
			and game.next_card_kills == 5 and game.cards_taken.is_empty())
	paused = false
	game.queue_free()
	await _frames(2)


# ---- B: no Blessing left -----------------------------------------------------------------------------

func _no_blessing() -> void:
	var texts_ok := true
	for id: StringName in Tuning.CARDS:
		for line: String in Tuning.CARDS[id]["text"]:
			texts_ok = texts_ok and not line.to_lower().contains("boss kill") and not line.contains("Blessing")
	var hud_line: Variant = game.get_node("HUD").get("blessing")
	_check("B Mimi's Blessing is gone: RunMods has no \"blessing\", no card text speaks of boss kills or the Blessing, and the HUD's Blessing line is hidden",
			game.mods.get("blessing") == null and texts_ok and (hud_line == null or not (hud_line as Label).visible))
