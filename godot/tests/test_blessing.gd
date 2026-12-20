extends SceneTree
## Revision 26 (design: Codex under Rui's delegation; implementation and this test: Claude): Mimi's Blessing, the
## per-release Volley, the Pierce falloff and the Blessing pulse (Tuning, "Revision 26").
##   R  the archer's releases: no volley before a boss kill; one shared Volley per release after it, its state taken at
##      release (a boss killed while a volley flies does not change it); the Blessing level 1, 2, 3, 3 after 1-4 boss
##      kills, never a card (cards_taken, offers_made, card_offer unchanged); reset each run; Endless only.
##   D  the claimant's flat magic, 22 / 54 / 96 (Revision 27; was 92) + 9 / 4 / 0 / 0 (Revision 28; was 8 / 4 / 0 / 0) by
##      Multishot level, after defences and Brittle.
##   C  (Revision 28) only the claimant starts Chain Lightning; the other arrows keep their half conduction.
##   O  the other arrows of a release: half physical (every hit, Pierce included) and half conduction; element effects
##      and Melt unscaled; Pierce falloff 90 / 80 / 70 % for the claimant and the plain arrow.
##   S  a standing shield blocks the magic and spends the claim; chips follow the physical damage.
##   K  a dead enemy is skipped (never hit, never claims); one death, one kill.
##   P  the pulse: totals 13 / 26 / 39 (fire + Wildfire; 19 / 38 / 57 from Blessing 2, Revision 28), 6 / 12 / 18 (ice +
##      Frost Nova, Revision 28), +25 from Blessing 3 (any element), 130 px inclusive, iron half, flat (no Brittle,
##      Revision 28), no boss, no standing shield, not the claimant, no status, no hit signal, once per release.
##   G  no game rng (rng, card_rng, boss_rng) is drawn by any of it.
## Reads (§4): hp, max_hp(), is_*(), shield_durability, kills, card_xp, bosses_killed, cards_taken, offers_made,
## card_offer, card_level(), mods.blessing (RunMods, read-only), the archer's `fired` arrows and their volley fields,
## each arrow's physical_scale / claimed_volley (recorded on tree_exiting, since a landed arrow frees itself),
## World/CardFx.pulses_started, the three rng states.
## Fixtures (printed): an Endless run with spawning off, gate damage off and the archer disabled except in R. Cards are
## given by game.take_card() with a one-card offer (the fixture test_card_effects uses for Homing). Bosses are spawned
## with spawn_boss() and killed with hit(1e7, &"none"). In D-P the arrows are made by the test as the archer makes them
## (element, damage, pierce, volley), each 20 px below its first enemy, flying straight up, so each hits on the first
## physics tick; the Volley objects are built with the levels the check names. Enemies sit at the wall (y 530, nothing
## moves them) unless a check says otherwise.
##   ./scripts/run-one.sh test_blessing.gd 60 300   (also 30 and 144)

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
	print("FIXTURE Endless, spawning off, gate damage off; archer at x 640, enabled only in R; cards by take_card() with a one-card offer; bosses spawned and killed by hit(1e7); test-made arrows 20 px below their target, straight up")
	await _release_state()
	var st := [game.rng.state, game.card_rng.state, game.boss_rng.state]
	await _claim_damage()
	await _others_and_pierce()
	await _shield()
	await _dead_skip()
	await _pulse()
	await _chain_gate()
	_check("G no game rng was drawn by the volley, claim and pulse checks (rng, card_rng, boss_rng states unchanged)",
			st == [game.rng.state, game.card_rng.state, game.boss_rng.state])
	await _reset_rules()
	paused = false
	game.queue_free()
	await _frames(2)
	print("RESULT test_blessing: %d passed, %d failed" % [passed, failed])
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


## Fixture: card `id` up to level `lv` through take_card() with a one-card offer.
func _card(id: StringName, lv: int) -> void:
	while game.card_level(id) < lv:
		game.card_offer.assign([id])
		game.take_card(id)
	await _frames(1)


func _kill_boss() -> void:
	var b := game.spawn_boss(&"straw_giant", Vector2(80, 100))
	b.hit(1e7, &"none")
	await _frames(1)


func _at(x: float, type: StringName = &"scarecrow", y: float = WALL_Y) -> Scarecrow:
	return game.spawn_scarecrow(Vector2(x, y), type)


## An arrow as the archer makes one: 20 px below `target_at`, straight up.
func _arrow(target_at: Vector2, element: StringName, v: Volley, pierce: int = 0, damage: float = Tuning.ARROW_DAMAGE) -> Arrow:
	var a := ARROW.instantiate() as Arrow
	a.element = element
	a.damage = damage
	a.pierce = pierce
	a.volley = v
	a.launch(target_at + Vector2(0, 20), Vector2.UP)
	game.arrows.add_child(a)
	return a


## An arrow frees itself when it lands, so its facts are kept in a dictionary of the test's own: taken now, and again
## on tree_exiting (before the free). _fact() reads the arrow while it lives, the record after.
func _record(a: Arrow) -> Dictionary:
	var d := {"arrow": a, "physical_scale": a.physical_scale, "claimed_volley": a.claimed_volley, "exited": false}
	a.tree_exiting.connect(func() -> void:
		d["physical_scale"] = a.physical_scale
		d["claimed_volley"] = a.claimed_volley
		d["exited"] = true)
	return d


func _fact(d: Dictionary, key: String) -> Variant:
	var a: Variant = d["arrow"]
	if not bool(d["exited"]) and is_instance_valid(a):
		return (a as Arrow).get(key)
	return d[key]


func _clear_field() -> void:
	for e in game.enemies.get_children():
		if e is Scarecrow:
			e.remove_from_group("enemies")
			e.queue_free()
	for a in game.arrows.get_children():
		a.queue_free()
	await _frames(2)


## Untyped on purpose: a freed enemy must not pass through a typed parameter.
func _gone(s: Variant) -> bool:
	return not is_instance_valid(s) or (s as Scarecrow).is_dead()


func _fx() -> Node:
	return game.get_node("World/CardFx")


# ---- R: releases ------------------------------------------------------------------------------------------

func _shoot(n: int, cap: int = 600) -> void:
	game.archer.process_mode = Node.PROCESS_MODE_INHERIT
	var k := 0
	while fired.size() < n and k < cap:
		await physics_frame
		k += 1
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED


func _release_state() -> void:
	print("---- R the archer's releases: Multishot Lv 3, one iron at (640, 300) ----")
	await _fresh()
	await _card(&"multishot", 3)
	_at(640, &"iron", 300.0)
	fired.clear()
	await _shoot(5)
	var none := fired.size() == 5
	for a in fired:
		none = none and a.volley == null
	_check("R before any boss kill: a 5-arrow release has no volley (every arrow is the pre-Revision 26 arrow)", none, "%d arrows" % fired.size())
	var taken0 := game.cards_taken.size()
	var offers0 := game.offers_made
	await _kill_boss()
	_check("R one boss kill: Mimi's Blessing 1 (bosses_killed 1); no card taken or offered (cards_taken %d, offers_made %d, no offer)" % [game.cards_taken.size(), game.offers_made],
			game.mods.blessing == 1 and game.bosses_killed == 1 and game.cards_taken.size() == taken0
			and game.offers_made == offers0 and game.card_offer.is_empty())
	# The volleys are read at once (the arrows are freed when they land).
	fired.clear()
	await _shoot(5)
	var first: Array = fired.map(func(a: Arrow) -> Volley: return a.volley)
	await _kill_boss()                         # the first release may still be in flight
	fired.clear()
	await _shoot(5)
	var second: Array = fired.map(func(a: Arrow) -> Volley: return a.volley)
	var v1: Volley = first[0] if first.size() == 5 else null
	var v2: Volley = second[0] if second.size() == 5 else null
	var shared := v1 != null and v2 != null and v1 != v2
	for x in first:
		shared = shared and x == v1
	for x in second:
		shared = shared and x == v2
	print("INFO R volleys: first blessing %s ms %s element %s; second blessing %s ms %s" % [
		v1.blessing if v1 else -1, v1.ms_level if v1 else -1, v1.element if v1 else &"", v2.blessing if v2 else -1, v2.ms_level if v2 else -1])
	_check("R after the Blessing every release shares one Volley across its 5 arrows, and the next release has another",
			shared)
	_check("R a Volley keeps its release-time state: the first says Blessing 1 after the second boss kill, the second Blessing 2; both Multishot 3 and the archer's element",
			shared and v1.blessing == 1 and v2.blessing == 2 and v1.ms_level == 3 and v2.ms_level == 3
			and v1.element == game.archer.current_element and v2.element == game.archer.current_element)
	await _kill_boss()
	var b3 := game.mods.blessing
	await _kill_boss()
	_check("R the Blessing is 3 after the third boss kill and stays 3 after the fourth (bosses_killed %d)" % game.bosses_killed,
			b3 == 3 and game.mods.blessing == 3 and game.bosses_killed == 4)
	await _clear_field()


# ---- D: the claimant's magic ------------------------------------------------------------------------------

func _claim_damage() -> void:
	print("---- D claimant: one fire arrow on an iron at (640, 530): physical 2, never lit ----")
	await _fresh()
	var plain := _at(640, &"iron")
	var direct := _at(900, &"iron")
	_arrow(plain.global_position, &"fire", null)
	direct.hit(Tuning.ARROW_DAMAGE, &"fire")
	await _ticks(3)
	_check("D with no volley the arrow is exactly hit(damage, element): iron loses 2, as a direct hit does",
			plain.hp == direct.hp and _near(120.0 - plain.hp, 2.0), "%.4f / %.4f" % [plain.hp, direct.hp])
	await _clear_field()
	var cases := [[1, 0], [2, 0], [3, 0], [1, 1], [1, 2], [1, 3]]
	var rows: Array = []
	var ok := true
	for c: Array in cases:
		await _fresh()
		var iron := _at(640, &"iron")
		var v := Volley.new(int(c[0]), int(c[1]), 0, &"fire")
		_arrow(iron.global_position, &"fire", v)
		await _ticks(3)
		var want: float = 2.0 + Tuning.BLESSING_MAGIC[int(c[0]) - 1] + Tuning.BLESSING_MS_EXTRA[int(c[1])]
		rows.append("B%d MS%d %.2f/%.2f" % [c[0], c[1], 120.0 - iron.hp, want])
		ok = ok and _near(120.0 - iron.hp, want) and v.claimed
		await _clear_field()
	print("INFO D losses (got/want): %s" % ", ".join(rows))
	# Revision 27 (changed spec): the third Blessing is 96 (was 92), so Blessing 3 gave 2 + 96 + 8 = 106 (was 102).
	# Revision 28 (changed spec): the no-Multishot extra is 9 (was 8): 33, 65, 107 (were 32, 64, 106); the others unchanged.
	_check("D the claimant deals its hit + 22 / 54 / 96 (Blessing 1 / 2 / 3) + 9 / 4 / 0 / 0 (Multishot 0 / 1 / 2 / 3): iron 33, 65, 107, 28, 24, 24", ok, str(rows))
	var exact := [Tuning.BLESSING_MS_EXTRA[0], Tuning.BLESSING_MS_EXTRA[1], Tuning.BLESSING_MS_EXTRA[2], Tuning.BLESSING_MS_EXTRA[3]]
	_check("D Revision 28: BLESSING_MS_EXTRA is exactly [9, 4, 0, 0]", exact == [9.0, 4.0, 0.0, 0.0], str(exact))
	print("---- D Brittle Lv 1: a chilled iron, lightning claimant (Blessing 1, Multishot 0) ----")
	await _fresh()
	await _card(&"brittle", 1)
	var ci := _at(640, &"iron")
	ci.hit(0.0, &"ice")
	_arrow(ci.global_position, &"lightning", Volley.new(1, 0, 0, &"lightning"))
	await _ticks(3)
	# Revision 28 (changed spec): the magic is 22 + 9 = 31 (was 30).
	var want_b := (2.0 + 20.0) * (1.0 + 0.4) + 31.0
	_check("D the magic is flat, after defences and Brittle: a chilled iron with Brittle Lv 1 loses (2 + 20) x 1.4 + 31 = %.1f (got %.4f)" % [want_b, 120.0 - ci.hp],
			_near(120.0 - ci.hp, want_b))
	await _clear_field()


# ---- O: the other arrows, and Pierce ------------------------------------------------------------------------

func _others_and_pierce() -> void:
	print("---- O five irons at the wall, x 640 (claimant), 200, 400, 880, 1080; lightning, Blessing 1, Multishot 3 ----")
	await _fresh()
	var v := Volley.new(1, 3, 0, &"lightning")
	var xs := [640.0, 200.0, 400.0, 880.0, 1080.0]
	var irons: Array[Scarecrow] = []
	var arrows: Array[Arrow] = []
	for x: float in xs:
		irons.append(_at(x, &"iron"))
	for i in xs.size():
		arrows.append(_arrow(irons[i].global_position, &"lightning", v))
	await _ticks(3)
	var losses: Array = irons.map(func(s: Scarecrow) -> float: return snappedf(120.0 - s.hp, 0.0001))
	print("INFO O losses %s" % str(losses))
	var others_ok := true
	for i in range(1, 5):
		others_ok = others_ok and _near(120.0 - irons[i].hp, 11.0)
	_check("O one claimant per release: the first arrow's iron loses 2 + 20 + 22 = 44; each other arrow's iron 0.5 x 2 + 0.5 x 20 = 11",
			_near(120.0 - irons[0].hp, 44.0) and others_ok, str(losses))
	await _clear_field()

	print("---- O ice: claimant iron at 300, other straw at 700; fire on a chilled straw at 1000 (Blessing 1, Multishot 1) ----")
	await _fresh()
	var vi := Volley.new(1, 1, 0, &"ice")
	var ci := _at(300, &"iron")
	var cs := _at(700)
	_arrow(ci.global_position, &"ice", vi)
	var oa := _record(_arrow(cs.global_position, &"ice", vi))
	await _ticks(3)
	_check("O an other ice arrow still chills (straw loses 5, chilled; physical_scale 0.5); the claimant's iron loses 2 + 22 + 4 = 28 and is chilled",
			_near(40.0 - cs.hp, 5.0) and cs.is_chilled() and _near(120.0 - ci.hp, 28.0) and ci.is_chilled() and float(_fact(oa, "physical_scale")) == Tuning.VOLLEY_OTHER_SCALE)
	await _clear_field()
	await _fresh()
	var vf := Volley.new(1, 1, 0, &"fire")
	var fi := _at(300, &"iron")
	var fs := _at(1000)
	fs.hit(0.0, &"ice")
	_arrow(fi.global_position, &"fire", vf)
	_arrow(fs.global_position, &"fire", vf)
	await _ticks(3)
	_check("O Melt is not scaled: an other fire arrow on a chilled straw deals 5 + 15 = 20 (HP 20), ends the chill and lights nothing",
			_near(fs.hp, 20.0) and not fs.is_chilled() and not fs.is_burning(), "hp %.4f chilled %s burning %s" % [fs.hp, fs.is_chilled(), fs.is_burning()])
	await _clear_field()

	print("---- O Pierce 3, lightning, Blessing 1, Multishot 0: claimant column x 300, other column x 900; straws at y 530, 470, 410, 350 ----")
	await _fresh()
	var vp := Volley.new(1, 0, 0, &"lightning")
	var colc: Array[Scarecrow] = []
	var colo: Array[Scarecrow] = []
	for k in 4:
		colc.append(_at(300, &"scarecrow", WALL_Y - 60.0 * k))
		colo.append(_at(900, &"scarecrow", WALL_Y - 60.0 * k))
	_arrow(colc[0].global_position, &"lightning", vp, 3)
	_arrow(colo[0].global_position, &"lightning", vp, 3)
	await _ticks(60)
	var hc: Array = []
	var ho: Array = []
	for k in 4:
		hc.append(-1.0 if _gone(colc[k]) else snappedf(colc[k].hp, 0.0001))
		ho.append(-1.0 if _gone(colo[k]) else snappedf(colo[k].hp, 0.0001))
	print("INFO O Pierce HP (-1 = dead): claimant column %s, other column %s" % [str(hc), str(ho)])
	_check("O Pierce, claimant: 10 + 31 kills the first (40 HP; Revision 28, was 10 + 30), then 9 / 8 / 7 (HP 31, 32, 33)",
			_gone(colc[0]) and _near(colc[1].hp, 31.0) and _near(colc[2].hp, 32.0) and _near(colc[3].hp, 33.0), str(hc))
	_check("O Pierce, other arrow: 0.5 x the whole arrow, Pierce included: 5, 4.5, 4, 3.5 (HP 35, 35.5, 36, 36.5)",
			_near(colo[0].hp, 35.0) and _near(colo[1].hp, 35.5) and _near(colo[2].hp, 36.0) and _near(colo[3].hp, 36.5), str(ho))
	await _clear_field()
	print("---- O Pierce 1 into iron with no volley: 10 x 0.9 x 0.2 = 1.8 ----")
	await _fresh()
	var pa := _at(640, &"iron")
	var pb := _at(640, &"iron", WALL_Y - 60.0)
	_arrow(pa.global_position, &"fire", null, 1)
	await _ticks(30)
	_check("O no volley: the iron passed through loses 10 x 0.9 x 0.2 = 1.8 (the first 2)",
			_near(120.0 - pa.hp, 2.0) and _near(120.0 - pb.hp, 1.8), "%.4f / %.4f" % [120.0 - pa.hp, 120.0 - pb.hp])
	await _clear_field()


# ---- S: a standing shield ------------------------------------------------------------------------------------

func _shield() -> void:
	print("---- S lightning, Blessing 1, Multishot 0: claimant on a standing shield at 300, others on a straw at 700 and a shield at 1000 ----")
	await _fresh()
	var v := Volley.new(1, 0, 0, &"lightning")
	var sh1 := _at(300, &"shield")
	var st := _at(700)
	var sh2 := _at(1000, &"shield")
	var a1 := _record(_arrow(sh1.global_position, &"lightning", v))
	_arrow(st.global_position, &"lightning", v)
	_arrow(sh2.global_position, &"lightning", v)
	await _ticks(3)
	var d1 := float(sh1.get("shield_durability"))
	var d2 := float(sh2.get("shield_durability"))
	print("INFO S shield 1 hp %.2f durability %.2f; straw hp %.2f; shield 2 hp %.2f durability %.2f" % [sh1.hp, d1, st.hp, sh2.hp, d2])
	_check("S a standing shield blocks the magic and the claim is spent: its body keeps 40, it chips 5 (35); the claim is that arrow's",
			sh1.hp == 40.0 and _near(d1, 35.0) and v.claimed and bool(_fact(a1, "claimed_volley")))
	_check("S the other arrows: the straw loses 5 (half), the second shield chips 0.5 x 5 = 2.5 (37.5), its body untouched",
			_near(st.hp, 35.0) and _near(d2, 37.5) and sh2.hp == 40.0)
	await _clear_field()


# ---- K: dead enemies are skipped; one death ---------------------------------------------------------------------

func _dead_skip() -> void:
	print("---- K two arrows of one release (lightning, Blessing 1, Multishot 0) at x 640: straw A at 530, straw B at 470 ----")
	await _fresh()
	var v := Volley.new(1, 0, 0, &"lightning")
	var a := _at(640)
	var b := _at(640, &"scarecrow", WALL_Y - 60.0)
	var deaths := [0]
	a.died.connect(func() -> void: deaths[0] += 1)
	var k0 := game.kills
	var x0 := game.card_xp
	_arrow(a.global_position, &"lightning", v)
	var second := _record(_arrow(a.global_position, &"lightning", v))
	await _ticks(30)
	print("INFO K A died %d times; kills +%d, card_xp +%d; B hp %.2f" % [deaths[0], game.kills - k0, game.card_xp - x0, b.hp if is_instance_valid(b) else -1.0])
	_check("K the claimant kills A (40 HP) with 10 + 31 = 41 (Revision 28, was 40): one died signal, kills +1, card XP +1",
			deaths[0] == 1 and game.kills - k0 == 1 and game.card_xp - x0 == 1)
	_check("K the second arrow skips the dead A (same tick) and hits B as an other arrow: 5 (HP 35), physical_scale 0.5",
			is_instance_valid(b) and _near(b.hp, 35.0) and float(_fact(second, "physical_scale")) == Tuning.VOLLEY_OTHER_SCALE)
	await _clear_field()


# ---- P: the pulse ---------------------------------------------------------------------------------------------

## The pulse layout round a claimant iron C at (640, 530): S1 straw 130 px right (inclusive), S2 straw 130.5 px left
## (outside), I iron 100 px above (walking), SH a standing shield 80 px left, G a Straw Giant 84.9 px away (a boss).
func _layout() -> Dictionary:
	var d := {}
	d["c"] = _at(640, &"iron")
	d["s1"] = _at(770)
	d["s2"] = _at(509.5)
	d["i"] = _at(640, &"iron", WALL_Y - 100.0)
	d["sh"] = _at(560, &"shield")
	d["g"] = _at(700, &"straw_giant", WALL_Y - 60.0)
	return d


func _signals(s: Scarecrow) -> Array:
	var n := [0]
	s.hit_taken.connect(func(_p: Vector2) -> void: n[0] += 1)
	s.struck.connect(func(_p: Vector2, _e: StringName, _c: bool) -> void: n[0] += 1)
	s.reacted.connect(func(_p: Vector2) -> void: n[0] += 1)
	return n


func _pulse() -> void:
	print("---- P fire + Wildfire level L (Blessing 1, Multishot 0) on the claimant iron C (fireproof), L = 1, 2, 3 ----")
	for lv in [1, 2, 3]:
		await _fresh()
		var d := _layout()
		var sig := _signals(d["s1"])
		var p0: int = _fx().pulses_started
		_arrow((d["c"] as Scarecrow).global_position, &"fire", Volley.new(1, 0, lv, &"fire"))
		await _ticks(3)
		var amt: float = Tuning.WILDFIRE_PULSE[lv - 1]
		var s1: Scarecrow = d["s1"]
		var c: Scarecrow = d["c"]
		var i: Scarecrow = d["i"]
		var sh: Scarecrow = d["sh"]
		var g: Scarecrow = d["g"]
		print("INFO P L%d: C %.2f S1 %.2f S2 %.2f I %.2f SH %.2f/%.2f G %.2f/%.2f pulses +%d" % [lv, c.hp, s1.hp, (d["s2"] as Scarecrow).hp, i.hp,
			sh.hp, float(sh.get("shield_durability")), g.hp, g.max_hp(), _fx().pulses_started - p0])
		# Revision 28 (changed spec): the claimant's magic is 22 + 9 (was 22 + 8), so it loses 2 + 31 = 33 (was 32).
		_check("P L%d: the pulse total is %d (not multiplied again): S1 at exactly 130 px loses %d, the iron 100 px away %.1f (half); S2 at 130.5 px, the standing shield, the boss and the claimant (2 + 31) take nothing from it" % [lv, int(amt), int(amt), amt * 0.5],
				_near(40.0 - s1.hp, amt) and _near(120.0 - i.hp, amt * 0.5) and (d["s2"] as Scarecrow).hp == 40.0
				and sh.hp == 40.0 and float(sh.get("shield_durability")) == 40.0 and g.hp == g.max_hp() and _near(120.0 - c.hp, 33.0))
		_check("P L%d: one pulse cue (CardFx.pulses_started +1); S1 got no status (not burning, chilled or frozen) and emitted no hit_taken / struck / reacted" % lv,
				_fx().pulses_started - p0 == 1 and not s1.is_burning() and not s1.is_chilled() and not s1.is_frozen() and sig[0] == 0)
		await _clear_field()

	print("---- P no pulse: lightning with Wildfire 3 (not fire), Blessing 1 ----")
	await _fresh()
	var dn := _layout()
	var pn: int = _fx().pulses_started
	_arrow((dn["c"] as Scarecrow).global_position, &"lightning", Volley.new(1, 0, 3, &"lightning"))
	await _ticks(3)
	_check("P a non-fire release below Blessing 3 has no pulse (S1 40, iron 120, no cue)",
			(dn["s1"] as Scarecrow).hp == 40.0 and (dn["i"] as Scarecrow).hp == 120.0 and _fx().pulses_started == pn)
	await _clear_field()

	print("---- P Blessing 3: lightning (Multishot 2), then fire + Wildfire 1, then fire + Wildfire 3 ----")
	await _fresh()
	var d3 := _layout()
	_arrow((d3["c"] as Scarecrow).global_position, &"lightning", Volley.new(3, 2, 0, &"lightning"))
	await _ticks(3)
	# Revision 27 (changed spec): 2 + 20 + 96 = 118 (was 2 + 20 + 92 = 114).
	_check("P Blessing 3, any element: +25 (S1 loses 25, the iron 12.5); the claimant iron loses 2 + 20 + 96 = 118",
			_near(40.0 - (d3["s1"] as Scarecrow).hp, 25.0) and _near(120.0 - (d3["i"] as Scarecrow).hp, 12.5)
			and _near(120.0 - (d3["c"] as Scarecrow).hp, 118.0))
	await _clear_field()
	await _fresh()
	var d4 := _layout()
	_arrow((d4["c"] as Scarecrow).global_position, &"fire", Volley.new(3, 2, 1, &"fire"))
	await _ticks(3)
	# Revision 28 (changed spec): from Blessing 2 the Wildfire part is 19 (was 13), so the pulse is 19 + 25 = 44 (was 38):
	# the 40 HP S1 now dies (it lost 38 and lived), and the iron loses 22 (was 19).
	_check("P Blessing 3 + fire with Wildfire 1: one pulse of 19 + 25 = 44 (S1 dies, the iron loses 22)",
			_gone(d4["s1"]) and _near(120.0 - (d4["i"] as Scarecrow).hp, 22.0))
	await _clear_field()
	await _fresh()
	var d5 := _layout()
	var s5: Scarecrow = d5["s1"]
	var deaths := [0]
	s5.died.connect(func() -> void: deaths[0] += 1)
	var k0 := game.kills
	_arrow((d5["c"] as Scarecrow).global_position, &"fire", Volley.new(3, 2, 3, &"fire"))
	await _ticks(3)
	_check("P a pulse of 57 + 25 = 82 (Revision 28; was 39 + 25 = 64) kills S1 by the normal death: one died signal, kills +1 (the claimant and the iron live)",
			deaths[0] == 1 and game.kills - k0 == 1 and not _gone(d5["c"]) and not _gone(d5["i"]))
	await _clear_field()

	print("---- P Brittle Lv 1 and a chilled S1; fire + Wildfire 1, Blessing 1 ----")
	await _fresh()
	await _card(&"brittle", 1)
	var db := _layout()
	(db["s1"] as Scarecrow).hit(0.0, &"ice")
	_arrow((db["c"] as Scarecrow).global_position, &"fire", Volley.new(1, 0, 1, &"fire"))
	await _ticks(3)
	# Revision 28 (changed spec, Codex for Rui): the pulse is flat; Brittle no longer raises it (was 13 x 1.4 = 18.2).
	_check("P the pulse is flat: the chilled S1 with Brittle Lv 1 loses exactly 13 (not 13 x 1.4 = 18.2) and stays chilled",
			_near(40.0 - (db["s1"] as Scarecrow).hp, 13.0) and (db["s1"] as Scarecrow).is_chilled())
	await _clear_field()

	print("---- P Revision 28: fire + Wildfire L at Blessing 2 (Multishot 2), L = 1, 2, 3 ----")
	var b2_ok := true
	var b2_rows: Array = []
	for lv in [1, 2, 3]:
		await _fresh()
		var dw := _layout()
		_arrow((dw["c"] as Scarecrow).global_position, &"fire", Volley.new(2, 2, lv, &"fire"))
		await _ticks(3)
		var amt: float = Tuning.WILDFIRE_PULSE_B2[lv - 1]
		var s1w: Variant = dw["s1"]
		var s1_left: float = -1.0 if _gone(s1w) else (s1w as Scarecrow).hp
		b2_rows.append("L%d: iron %.2f, S1 %.2f" % [lv, 120.0 - (dw["i"] as Scarecrow).hp, s1_left])
		b2_ok = b2_ok and _near(120.0 - (dw["i"] as Scarecrow).hp, amt * 0.5)
		b2_ok = b2_ok and (_gone(s1w) if amt >= 40.0 else _near(s1_left, 40.0 - amt))
		await _clear_field()
	print("INFO P Blessing 2 Wildfire: %s" % ", ".join(b2_rows))
	_check("P from Blessing 2 the Wildfire pulse is 19 / 38 / 57: the iron loses 9.5 / 19 / 28.5 (half), S1 keeps 21 / 2 and dies to 57",
			b2_ok and Tuning.WILDFIRE_PULSE_B2[0] == 19.0 and Tuning.WILDFIRE_PULSE_B2[1] == 38.0 and Tuning.WILDFIRE_PULSE_B2[2] == 57.0
			and Tuning.WILDFIRE_PULSE[0] == 13.0 and Tuning.WILDFIRE_PULSE[2] == 39.0, str(b2_rows))

	print("---- P Revision 28: ice + Frost Nova N at Blessing 1 (Multishot 0), N = 1, 2, 3 (the card itself is not taken) ----")
	var nova_ok := true
	var nova_rows: Array = []
	for lv in [1, 2, 3]:
		await _fresh()
		var dv := _layout()
		_arrow((dv["c"] as Scarecrow).global_position, &"ice", Volley.new(1, 0, 0, &"ice", lv))
		await _ticks(3)
		var amt: float = Tuning.FROST_NOVA_PULSE[lv - 1]
		var s1n: Scarecrow = dv["s1"]
		nova_rows.append("N%d: S1 %.2f, iron %.2f" % [lv, 40.0 - s1n.hp, 120.0 - (dv["i"] as Scarecrow).hp])
		nova_ok = nova_ok and _near(40.0 - s1n.hp, amt) and _near(120.0 - (dv["i"] as Scarecrow).hp, amt * 0.5) \
				and not s1n.is_chilled() and _near(120.0 - (dv["c"] as Scarecrow).hp, 33.0)
		await _clear_field()
	print("INFO P Frost Nova pulse: %s" % ", ".join(nova_rows))
	_check("P an ice release with Frost Nova 1 / 2 / 3 (captured at release) pulses 6 / 12 / 18: S1 loses that, the iron half, S1 is not chilled by it; the claimant loses 2 + 31",
			nova_ok and Tuning.FROST_NOVA_PULSE[0] == 6.0 and Tuning.FROST_NOVA_PULSE[1] == 12.0 and Tuning.FROST_NOVA_PULSE[2] == 18.0,
			str(nova_rows))
	await _fresh()
	var d43 := _layout()
	_arrow((d43["c"] as Scarecrow).global_position, &"ice", Volley.new(3, 2, 0, &"ice", 3))
	await _ticks(3)
	_check("P Blessing 3 + ice with Frost Nova 3: one pulse of 18 + 25 = 43 (S1 dies, the iron loses 21.5)",
			_gone(d43["s1"]) and _near(120.0 - (d43["i"] as Scarecrow).hp, 21.5))
	await _clear_field()
	await _fresh()
	var dx := _layout()
	var px: int = _fx().pulses_started
	_arrow((dx["c"] as Scarecrow).global_position, &"lightning", Volley.new(1, 0, 3, &"lightning", 3))
	_arrow((dx["s2"] as Scarecrow).global_position, &"fire", Volley.new(1, 0, 0, &"fire", 3))
	await _ticks(3)
	_check("P no element part for another element: lightning with Wildfire 3 and Frost Nova 3, and fire with Frost Nova 3 only, pulse nothing (S1 40, iron 120, no cue)",
			(dx["s1"] as Scarecrow).hp == 40.0 and (dx["i"] as Scarecrow).hp == 120.0 and _fx().pulses_started == px)
	await _clear_field()
	print("---- P Revision 28: Brittle Lv 1, a chilled S1, ice + Frost Nova 1, Blessing 1 ----")
	await _fresh()
	await _card(&"brittle", 1)
	var dbn := _layout()
	(dbn["s1"] as Scarecrow).hit(0.0, &"ice")
	_arrow((dbn["c"] as Scarecrow).global_position, &"ice", Volley.new(1, 0, 0, &"ice", 1))
	await _ticks(3)
	_check("P the Frost Nova pulse is flat too: a chilled S1 with Brittle Lv 1 loses exactly 6 (not 8.4)",
			_near(40.0 - (dbn["s1"] as Scarecrow).hp, 6.0))
	await _clear_field()
	await _blaze_pulse()


## Revision 29 (Codex-directed under Rui's delegation): at Blessing 3 only, the pulse adds BLAZE_PULSE (15 / 30 / 45) by the
## Blaze level at release, for every element; flat, iron half, once per release, the claimant only.
func _blaze_pulse() -> void:
	_check("P Revision 29: BLAZE_PULSE is exactly [15, 30, 45]",
			Tuning.BLAZE_PULSE[0] == 15.0 and Tuning.BLAZE_PULSE[1] == 30.0 and Tuning.BLAZE_PULSE[2] == 45.0)
	print("---- P Revision 29: lightning, Blessing 3 (Multishot 2), Blaze L = 1, 2, 3 ----")
	var ok := true
	var rows: Array = []
	for lv in [1, 2, 3]:
		await _fresh()
		var d := _layout()
		_arrow((d["c"] as Scarecrow).global_position, &"lightning", Volley.new(3, 2, 0, &"lightning", 0, lv))
		await _ticks(3)
		var want: float = 25.0 + Tuning.BLAZE_PULSE[lv - 1]
		rows.append("L%d: iron %.2f, S1 dead %s" % [lv, 120.0 - (d["i"] as Scarecrow).hp, _gone(d["s1"])])
		ok = ok and _near(120.0 - (d["i"] as Scarecrow).hp, want * 0.5) and _gone(d["s1"])
		await _clear_field()
	print("INFO P Blaze pulse: %s" % ", ".join(rows))
	_check("P Blessing 3 + Blaze 1 / 2 / 3, any element (lightning here): one pulse of 25 + 15 / 30 / 45 = 40 / 55 / 70; the iron loses 20 / 27.5 / 35 (half), S1 dies",
			ok, str(rows))

	print("---- P Revision 29 gating: lightning with Blaze 3 at Blessing 2 and at Blessing 1 ----")
	var gate_ok := true
	for b in [1, 2]:
		await _fresh()
		var dg := _layout()
		var pg: int = _fx().pulses_started
		_arrow((dg["c"] as Scarecrow).global_position, &"lightning", Volley.new(b, 2, 0, &"lightning", 0, 3))
		await _ticks(3)
		gate_ok = gate_ok and (dg["s1"] as Scarecrow).hp == 40.0 and (dg["i"] as Scarecrow).hp == 120.0 and _fx().pulses_started == pg
		await _clear_field()
	_check("P below Blessing 3 Blaze adds nothing: lightning with Blaze 3 at Blessing 1 and 2 has no pulse (S1 40, iron 120, no cue)", gate_ok)

	print("---- P Revision 29 with the element parts: fire + Wildfire 3 + Blaze 3; ice + Frost Nova 3 + Blaze 2 (Blessing 3) ----")
	await _fresh()
	var df := _layout()
	_arrow((df["c"] as Scarecrow).global_position, &"fire", Volley.new(3, 2, 3, &"fire", 0, 3))
	await _ticks(3)
	_check("P fire + Wildfire 3 + Blaze 3 at Blessing 3: one pulse of 57 + 25 + 45 = 127 (the iron loses 63.5)",
			_near(120.0 - (df["i"] as Scarecrow).hp, 63.5), "%.2f" % (120.0 - (df["i"] as Scarecrow).hp))
	await _clear_field()
	await _fresh()
	var dc := _layout()
	_arrow((dc["c"] as Scarecrow).global_position, &"ice", Volley.new(3, 2, 0, &"ice", 3, 2))
	await _ticks(3)
	_check("P ice + Frost Nova 3 + Blaze 2 at Blessing 3: one pulse of 18 + 25 + 30 = 73 (the iron loses 36.5)",
			_near(120.0 - (dc["i"] as Scarecrow).hp, 36.5), "%.2f" % (120.0 - (dc["i"] as Scarecrow).hp))
	await _clear_field()

	print("---- P Revision 29 flat: Brittle Lv 1, the iron chilled, lightning Blessing 3 + Blaze 1 ----")
	await _fresh()
	await _card(&"brittle", 1)
	var db := _layout()
	(db["i"] as Scarecrow).hit(0.0, &"ice")
	_arrow((db["c"] as Scarecrow).global_position, &"lightning", Volley.new(3, 2, 0, &"lightning", 0, 1))
	await _ticks(3)
	_check("P the Blaze part is flat: the chilled iron with Brittle Lv 1 loses exactly 40 / 2 = 20 (not 28)",
			_near(120.0 - (db["i"] as Scarecrow).hp, 20.0) and (db["i"] as Scarecrow).is_chilled(), "%.2f" % (120.0 - (db["i"] as Scarecrow).hp))
	await _clear_field()

	print("---- P Revision 29 release snapshot: three boss kills, then Blaze taken 1 and 3 ----")
	await _fresh()
	for k in 3:
		await _kill_boss()
	var v0 := Volley.from_mods(game.mods, &"lightning")
	await _card(&"blaze", 1)
	var v1 := Volley.from_mods(game.mods, &"lightning")
	await _card(&"blaze", 3)
	var v3 := Volley.from_mods(game.mods, &"lightning")
	print("INFO P Blaze snapshot: blessing %d; pulses %.1f / %.1f / %.1f; blaze levels %d / %d / %d" % [game.mods.blessing,
		v0.pulse_amount(), v1.pulse_amount(), v3.pulse_amount(), v0.blaze_level, v1.blaze_level, v3.blaze_level])
	_check("P Blaze is taken at release: a volley made before Blaze keeps 25, one made at Blaze 1 keeps 40 after Blaze 3 is taken, a new one has 70",
			game.mods.blessing == 3 and v0.blaze_level == 0 and v1.blaze_level == 1 and v3.blaze_level == 3
			and v0.pulse_amount() == 25.0 and v1.pulse_amount() == 40.0 and v3.pulse_amount() == 70.0)
	var dd := _layout()
	var pd: int = _fx().pulses_started
	(dd["c"] as Scarecrow).hit(Tuning.ARROW_DAMAGE, &"fire")
	await _ticks(3)
	_check("P a direct hit outside a volley is unchanged at Blessing 3 with Blaze 3: the iron loses 2 (fireproof), no pulse (S1 40, no cue)",
			_near(120.0 - (dd["c"] as Scarecrow).hp, 2.0) and (dd["s1"] as Scarecrow).hp == 40.0 and _fx().pulses_started == pd)
	await _clear_field()

	print("---- P the claimant on a standing shield (Blessing 3, lightning); then two arrows of one release ----")
	await _fresh()
	var shc := _at(640, &"shield")
	var near := _at(770)
	_arrow(shc.global_position, &"lightning", Volley.new(3, 0, 0, &"lightning"))
	await _ticks(3)
	_check("P a standing-shield claimant still pulses (straw 130 px away loses 25); the shield body keeps 40 (magic blocked)",
			_near(40.0 - near.hp, 25.0) and shc.hp == 40.0)
	await _clear_field()
	await _fresh()
	var vv := Volley.new(3, 2, 0, &"lightning")
	var c1 := _at(640, &"iron")
	var n1 := _at(770)
	var c2 := _at(1000, &"iron")
	var n2 := _at(1100)
	var p2: int = _fx().pulses_started
	_arrow(c1.global_position, &"lightning", vv)
	_arrow(c2.global_position, &"lightning", vv)
	await _ticks(3)
	_check("P only the claimant pulses: the straw near it loses 25, the straw 100 px from the other arrow's iron keeps 40; one cue",
			_near(40.0 - n1.hp, 25.0) and n2.hp == 40.0 and _fx().pulses_started - p2 == 1 and _near(120.0 - c2.hp, 11.0))
	await _clear_field()


# ---- C: only the claimant starts Chain Lightning (Revision 28) -----------------------------------------------------

## Chain Lightning Lv 1 (2 jumps within 160 px, 70 %), no High Voltage. Irons at the wall: A (300) with NA 120 px right,
## B (900) with NB 120 px right; a jump into an iron is 20 x 0.7 = 14.
func _chain_layout() -> Dictionary:
	return {"a": _at(300, &"iron"), "na": _at(420, &"iron"), "b": _at(900, &"iron"), "nb": _at(1020, &"iron")}


func _chain_gate() -> void:
	print("---- C no Blessing: plain lightning arrows (no volley) at A and B ----")
	await _fresh()
	await _card(&"chain_lightning", 1)
	var d0 := _chain_layout()
	_arrow((d0["a"] as Scarecrow).global_position, &"lightning", null)
	_arrow((d0["b"] as Scarecrow).global_position, &"lightning", null)
	await _ticks(3)
	_check("C without a volley every lightning arrow chains as before: A and B lose 22, NA and NB 14 each",
			_near(120.0 - (d0["a"] as Scarecrow).hp, 22.0) and _near(120.0 - (d0["b"] as Scarecrow).hp, 22.0)
			and _near(120.0 - (d0["na"] as Scarecrow).hp, 14.0) and _near(120.0 - (d0["nb"] as Scarecrow).hp, 14.0))
	await _clear_field()

	print("---- C Blessing 1, Multishot 0: one volley, claimant at A, other arrow at B; then a second volley, claimant at B ----")
	await _fresh()
	await _card(&"chain_lightning", 1)
	var d := _chain_layout()
	var v1 := Volley.new(1, 0, 0, &"lightning")
	_arrow((d["a"] as Scarecrow).global_position, &"lightning", v1)
	_arrow((d["b"] as Scarecrow).global_position, &"lightning", v1)
	await _ticks(3)
	var l1 := [120.0 - (d["a"] as Scarecrow).hp, 120.0 - (d["na"] as Scarecrow).hp, 120.0 - (d["b"] as Scarecrow).hp, 120.0 - (d["nb"] as Scarecrow).hp]
	print("INFO C first volley losses A, NA, B, NB: %s" % str(l1))
	_check("C only the claimant chains: A loses 2 + 20 + 31 = 53 and NA 14; the other arrow's B loses 1 + 10 = 11 (half physical, half conduction) and NB nothing",
			_near(l1[0], 53.0) and _near(l1[1], 14.0) and _near(l1[2], 11.0) and _near(l1[3], 0.0), str(l1))
	var v2 := Volley.new(1, 0, 0, &"lightning")
	_arrow((d["b"] as Scarecrow).global_position, &"lightning", v2)
	_arrow((d["a"] as Scarecrow).global_position, &"lightning", v2)
	await _ticks(3)
	var l2 := [120.0 - (d["a"] as Scarecrow).hp, 120.0 - (d["na"] as Scarecrow).hp, 120.0 - (d["b"] as Scarecrow).hp, 120.0 - (d["nb"] as Scarecrow).hp]
	print("INFO C after the second volley, losses A, NA, B, NB: %s" % str(l2))
	_check("C each volley gates its own chain: the second volley's claimant B chains into NB (14); its other arrow on A adds 11 and no chain (NA stays 14)",
			_near(l2[0], 64.0) and _near(l2[1], 14.0) and _near(l2[2], 64.0) and _near(l2[3], 14.0), str(l2))
	await _clear_field()

	print("---- C a standing-shield claimant (300, neighbour iron 420), other arrow at iron B (900, NB 1020) ----")
	await _fresh()
	await _card(&"chain_lightning", 1)
	var sh := _at(300, &"shield")
	var ns := _at(420, &"iron")
	var b := _at(900, &"iron")
	var nb := _at(1020, &"iron")
	var vs := Volley.new(1, 0, 0, &"lightning")
	_arrow(sh.global_position, &"lightning", vs)
	_arrow(b.global_position, &"lightning", vs)
	await _ticks(3)
	_check("C a volley whose claimant hit a standing shield starts no chain: the shield body keeps 40, NS and NB 120; B still takes its 11",
			sh.hp == 40.0 and ns.hp == 120.0 and nb.hp == 120.0 and _near(120.0 - b.hp, 11.0) and vs.claimed)
	await _clear_field()

	print("---- C kills: A at 30 HP and NA at 10 HP (fire hits, 2 each), the claimant at A chains into NA ----")
	await _fresh()
	await _card(&"chain_lightning", 1)
	var dk := _chain_layout()
	for k in 45:
		(dk["a"] as Scarecrow).hit(Tuning.ARROW_DAMAGE, &"fire")
	for k in 55:
		(dk["na"] as Scarecrow).hit(Tuning.ARROW_DAMAGE, &"fire")
	var deaths := [0, 0]
	(dk["a"] as Scarecrow).died.connect(func() -> void: deaths[0] += 1)
	(dk["na"] as Scarecrow).died.connect(func() -> void: deaths[1] += 1)
	var k0 := game.kills
	var x0 := game.card_xp
	_arrow((dk["a"] as Scarecrow).global_position, &"lightning", Volley.new(1, 0, 0, &"lightning"))
	await _ticks(3)
	print("INFO C kills +%d, card_xp +%d, deaths %s" % [game.kills - k0, game.card_xp - x0, str(deaths)])
	_check("C the claimant's lethal hit still chains and the jump kills NA: one death each, kills +2, card XP +4 (iron 2 each, unchanged)",
			deaths == [1, 1] and game.kills - k0 == 2 and game.card_xp - x0 == 4)
	await _clear_field()

	print("---- C Volley.from_mods captures Frost Nova at release ----")
	await _fresh()
	await _card(&"frost_nova", 2)
	await _kill_boss()
	var vf := Volley.from_mods(game.mods, &"ice")
	_check("C a release after a boss kill records Frost Nova 2 in its volley (and Blessing 1)",
			vf != null and vf.frost_nova_level == 2 and vf.blessing == 1)
	await _clear_field()


# ---- reset and modes ------------------------------------------------------------------------------------------

func _reset_rules() -> void:
	print("---- reset: Endless restart; Encounter 2 with a boss killed ----")
	await _fresh()
	await _kill_boss()
	var before := game.mods.blessing
	game.start_mode(Game.Mode.ENDLESS)
	await _frames(1)
	_check("a restart sets Mimi's Blessing back to 0 (was %d) and bosses_killed to 0; the next release has no volley" % before,
			before == 1 and game.mods.blessing == 0 and game.bosses_killed == 0 and Volley.from_mods(game.mods, &"fire") == null)
	game.start_mode(Game.Mode.ENCOUNTER_2)
	game.spawning_enabled = false
	await _frames(1)
	await _kill_boss()
	_check("the Blessing is Endless only: a boss killed in Encounter 2 leaves it 0 (no volley)",
			game.mods.blessing == 0 and Volley.from_mods(game.mods, &"fire") == null)
	await _clear_field()
	await _fresh()
