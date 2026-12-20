extends SceneTree
## Revision 27 (Codex-directed under Rui's delegation; implementation and this test: Claude): Homing on a Multishot fan
## (Archer.homing_plan(), Arrow.set_homing()).
##   H0  no Homing: no arrow homes; the fan flies straight (unchanged).
##   H1  a mark: every arrow focuses the mark at 270 deg/s and hits it.
##   H2  one eligible enemy: every arrow focuses it and hits it.
##   H3  several eligible enemies, no mark: the centre arrow keeps the auto target (270, fallback); each side arrow takes
##       its own enemy within 25 deg of its direction (150 deg/s, no fallback); ice chills all five; the decoy outside
##       every arrow's 25 deg is left alone.
##   H4  the plan is deterministic: the same layout spawned in reverse order gives the same plan; an exact tie in angle
##       goes to the nearer enemy; a used enemy is never assigned twice.
##   H5  not enough enemies: side arrows with no unused target fly straight and do not collapse onto the centre.
##   H6  a side arrow's target dies: it flies straight from then on (no retarget, no convergence).
##   H7  the centre arrow's target dies: it falls back to a live enemy ahead (the existing rule).
##   H8  turn rates: side arrows at most 150 deg/s, the centre at most 270 deg/s; steering stops at the first contact.
##   H9  no game rng is drawn.
## Reads (§4): the archer's `fired` arrows (homing, homing_mode, homing_target, homing_turn_deg, velocity, hit_count()),
## Archer.homing_plan() (read-only), enemy hp / is_chilled(), the rng states.
## Fixtures (printed): Endless, spawning off, gate damage off; the archer at x 640 (release point (640, 548)), enabled
## only to shoot one release, to hear Space and a left click; Multishot 3, Homing and Pierce given by take_card() with a
## one-card offer (as test_card_effects gives Homing). Enemies are irons (120 HP, fire deals 2, slow walk 20 px/s) placed
## by bearing and distance from the release point.
##   ./scripts/run-one.sh test_homing.gd 60 300   (also 30 and 144)

const MAIN := preload("res://game/main.tscn")
const EPS := 1e-6

var passed := 0
var failed := 0
var game: Game
var fired: Array[Arrow] = []
var from := Vector2.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = MAIN.instantiate() as Game
	game.spawning_enabled = false
	root.add_child(game)
	await _frames(2)
	from = Game.ARCHER_START + Archer.RELEASE_OFFSET
	game.archer.fired.connect(func(a: Arrow) -> void: fired.append(a))
	print("FIXTURE Endless, spawning off, gate damage off; archer at x 640, release point %s; cards by take_card(); irons placed by bearing (deg from straight up, minus = left) and distance from the release point" % str(from))
	var st := [game.rng.state, game.card_rng.state, game.boss_rng.state]
	await _h0_no_homing()
	await _h1_mark()
	await _h2_isolated()
	await _h3_spread()
	await _h4_plan()
	await _h5_not_enough()
	await _h6_side_dies()
	await _h7_centre_dies()
	await _h8_turns()
	_check("H9 no game rng was drawn (rng, card_rng, boss_rng states unchanged)",
			st == [game.rng.state, game.card_rng.state, game.boss_rng.state])
	paused = false
	game.queue_free()
	await _frames(2)
	print("RESULT test_homing: %d passed, %d failed" % [passed, failed])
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


func _fresh(homing: bool, pierce: int = 0) -> void:
	paused = false
	for a in game.arrows.get_children():
		a.queue_free()
	game.start_mode(Game.Mode.ENDLESS)
	game.spawning_enabled = false
	game.gate_damage_enabled = false
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(2)
	await _card(&"multishot", 3)
	if homing:
		await _card(&"homing", 1)
	await _card(&"pierce", pierce)


func _card(id: StringName, lv: int) -> void:
	while game.card_level(id) < lv:
		game.card_offer.assign([id])
		game.take_card(id)
	await _frames(1)


func _clear_field() -> void:
	for e in game.enemies.get_children():
		if e is Scarecrow:
			e.remove_from_group("enemies")
			e.queue_free()
	for a in game.arrows.get_children():
		a.queue_free()
	await _frames(2)


## An iron at `deg` from straight up (minus = left) and `dist` px from the release point.
func _iron_at(deg: float, dist: float) -> Scarecrow:
	var r := deg_to_rad(deg)
	return game.spawn_scarecrow(from + Vector2(sin(r), -cos(r)) * dist, &"iron")


## The H3 layout: C straight up (the nearest, so the auto target), L15 / R15, L25 / R25, and a decoy at -50 deg (in the
## archer's cone, outside 25 deg of every arrow, farther than C).
const SPREAD := [["c", 0.0, 248.0], ["l15", -15.0, 300.0], ["r15", 15.0, 300.0], ["l25", -25.0, 320.0],
	["r25", 25.0, 320.0], ["decoy", -50.0, 400.0]]


func _spread(names: Array = [], reverse: bool = false) -> Dictionary:
	var specs: Array = SPREAD.duplicate()
	if reverse:
		specs.reverse()
	var d := {}
	for s: Array in specs:
		if names.is_empty() or names.has(s[0]):
			d[s[0]] = _iron_at(float(s[1]), float(s[2]))
	return d


## Enables the archer until one release (`n` arrows) has left, then disables it. The arrows are read at once.
func _shoot(n: int = 5, cap: int = 600) -> void:
	fired.clear()
	game.archer.process_mode = Node.PROCESS_MODE_INHERIT
	var k := 0
	while fired.size() < n and k < cap:
		await physics_frame
		k += 1
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED


func _tap(code: Key) -> void:
	game.archer.process_mode = Node.PROCESS_MODE_INHERIT
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = pressed
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await _frames(1)
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED


## A real left click at world point p (as test_card_effects). The archer must be processing to hear it.
func _click(p: Vector2) -> void:
	game.archer.process_mode = Node.PROCESS_MODE_INHERIT
	var at := root.get_final_transform() * (root.get_canvas_transform() * p)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = at
		ev.global_position = at
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
	await _frames(1)


func _modes() -> Array:
	return fired.map(func(a: Arrow) -> StringName: return a.homing_mode)


func _targets() -> Array:
	return fired.map(func(a: Arrow) -> Variant: return a.homing_target)


## Revision 31: float comparison for the 5.2 sums (0.8 is not exact in binary).
static func _near(a: float, b: float, eps: float = 1e-6) -> bool:
	return absf(a - b) <= eps


func _loss(s: Scarecrow) -> float:
	return 120.0 - s.hp if is_instance_valid(s) else 120.0


func _name_of(d: Dictionary, s: Variant) -> String:
	for k in d:
		if d[k] == s:
			return k
	return "null" if s == null else "?"


# ---- H0 -------------------------------------------------------------------------------------------------------

func _h0_no_homing() -> void:
	print("---- H0 Multishot 3, no Homing, the H3 layout ----")
	await _fresh(false)
	_spread()
	await _shoot()
	var none := fired.size() == 5
	var v0: Array = []
	for a in fired:
		none = none and not a.homing and a.homing_mode == &""
		v0.append(a.velocity)
	await _ticks(5)
	var same := true
	for i in fired.size():
		same = same and is_instance_valid(fired[i]) and fired[i].velocity == v0[i]
	_check("H0 without Homing no arrow homes (homing false, mode empty) and every velocity is unchanged 5 ticks later", none and same)
	await _clear_field()


# ---- H1, H2 ----------------------------------------------------------------------------------------------------

func _h1_mark() -> void:
	print("---- H1 a mark on T (640, 250) with irons at (150, 300) and (1130, 300); fire ----")
	await _fresh(true)
	var t := game.spawn_scarecrow(Vector2(640, 250), &"iron")
	var o1 := game.spawn_scarecrow(Vector2(150, 300), &"iron")
	var o2 := game.spawn_scarecrow(Vector2(1130, 300), &"iron")
	await _click(t.global_position)
	await _shoot()
	var modes := _modes()
	var ok := fired.size() == 5 and game.archer.marked_target == t
	for a in fired:
		ok = ok and a.homing_mode == &"focus" and a.homing_target == t and a.homing_turn_deg == Tuning.HOMING_TURN_DEG
	print("INFO H1 modes %s" % str(modes))
	_check("H1 a mark shot: all 5 arrows focus the mark at 270 deg/s", ok)
	await _ticks(60)
	# Revision 31 (changed spec; was 5 x 2 = 10): the main arrow deals 10 x 0.2 = 2 to iron and each extra arrow 4 x 0.2 = 0.8,
	# so all five hitting is 2 + 4 x 0.8 = 5.2 (fire: no conduction).
	_check("H1 all 5 hit the mark (2 + 4 x 0.8 = 5.2, Revision 31) and nothing else", _near(_loss(t), 5.2) and _loss(o1) == 0.0 and _loss(o2) == 0.0,
			"%.1f %.1f %.1f" % [_loss(t), _loss(o1), _loss(o2)])
	await _clear_field()


func _h2_isolated() -> void:
	print("---- H2 one iron at (640, 250), no mark; fire ----")
	await _fresh(true)
	var t := game.spawn_scarecrow(Vector2(640, 250), &"iron")
	await _shoot()
	var ok := fired.size() == 5
	for a in fired:
		ok = ok and a.homing_mode == &"focus" and a.homing_target == t and a.homing_turn_deg == Tuning.HOMING_TURN_DEG
	print("INFO H2 modes %s" % str(_modes()))
	_check("H2 one eligible enemy: all 5 arrows focus it at 270 deg/s", ok)
	await _ticks(60)
	_check("H2 all 5 hit it (2 + 4 x 0.8 = 5.2, Revision 31; was 10)", _near(_loss(t), 5.2), "%.1f" % _loss(t))
	await _clear_field()


# ---- H3 ---------------------------------------------------------------------------------------------------------

func _h3_spread() -> void:
	print("---- H3 the spread layout, no mark, ice ----")
	await _fresh(true)
	await _tap(KEY_SPACE)
	await _tap(KEY_SPACE)                     # fire -> lightning -> ice
	var d := _spread()
	await _shoot()
	var names: Array = _targets().map(func(t: Variant) -> String: return _name_of(d, t))
	print("INFO H3 element %s; modes %s; targets %s" % [game.archer.current_element, str(_modes()), str(names)])
	var ok := fired.size() == 5 and names == ["c", "l15", "r15", "l25", "r25"] \
			and _modes() == [&"centre", &"side", &"side", &"side", &"side"]
	if ok:
		ok = fired[0].homing_turn_deg == Tuning.HOMING_TURN_DEG
		for i in range(1, 5):
			ok = ok and fired[i].homing_turn_deg == Tuning.HOMING_SIDE_TURN_DEG
	_check("H3 the centre keeps the auto target C (270 deg/s); side arrows -8, +8, -16, +16 take L15, R15, L25, R25 (150 deg/s), each a different enemy",
			ok, str(names))
	await _ticks(60)
	var chilled: Array = []
	for k in ["c", "l15", "r15", "l25", "r25", "decoy"]:
		if (d[k] as Scarecrow).is_chilled():
			chilled.append(k)
	print("INFO H3 chilled %s" % str(chilled))
	_check("H3 one ice release chills five different enemies (C, L15, R15, L25, R25); the decoy is not chilled",
			chilled == ["c", "l15", "r15", "l25", "r25"], str(chilled))
	await _clear_field()


# ---- H4 ---------------------------------------------------------------------------------------------------------

func _fan() -> Array:
	var a8 := deg_to_rad(Tuning.MULTISHOT_FAN_DEG)
	var a16 := deg_to_rad(Tuning.MULTISHOT_FAN_DEG * 2.0)
	return [[from, Vector2.UP], [from, Vector2.UP.rotated(-a8)], [from, Vector2.UP.rotated(a8)],
		[from, Vector2.UP.rotated(-a16)], [from, Vector2.UP.rotated(a16)]]


func _plan_names(d: Dictionary) -> Array:
	return game.archer.homing_plan(_fan()).map(func(e: Array) -> String: return "%s:%s" % [e[0], _name_of(d, e[1])])


func _h4_plan() -> void:
	print("---- H4 Archer.homing_plan() on the straight-up fan, no draw (auto, no shot target) ----")
	await _fresh(true)
	var d := _spread()
	var p1 := _plan_names(d)
	var p2 := _plan_names(d)
	await _clear_field()
	await _fresh(true)
	var r := _spread([], true)
	var p3 := _plan_names(r)
	print("INFO H4 plan %s; again %s; reverse spawn order %s" % [str(p1), str(p2), str(p3)])
	_check("H4 the plan is the same when made twice and when the layout is spawned in reverse order",
			p1 == p2 and p1 == p3 and p1.size() == 5, str(p3))
	_check("H4 with no shot target the centre entry has none; side arrows still pick by the smallest angle (L15, R15, L25, R25, not C)",
			p1 == ["centre:null", "side:l15", "side:r15", "side:l25", "side:r25"], str(p1))
	await _clear_field()
	print("---- H4 a tie: N at (640, 348) and F at (640, 188), both straight up (8 deg from both inner side arrows) ----")
	await _fresh(true)
	var n := game.spawn_scarecrow(from + Vector2(0, -200), &"iron")
	var f := game.spawn_scarecrow(from + Vector2(0, -360), &"iron")
	var dt := {"n": n, "f": f}
	var pt := _plan_names(dt)
	print("INFO H4 tie plan %s" % str(pt))
	_check("H4 an exact tie in angle goes to the nearer enemy (N to -8); the next arrow takes the other (F to +8); nothing is assigned twice, the outer arrows fly straight",
			pt == ["centre:null", "side:n", "side:f", "straight:null", "straight:null"], str(pt))
	await _clear_field()


# ---- H5, H6, H7 ---------------------------------------------------------------------------------------------------

func _h5_not_enough() -> void:
	print("---- H5 only C, L15 and R15; fire ----")
	await _fresh(true)
	var d := _spread(["c", "l15", "r15"])
	await _shoot()
	var names: Array = _targets().map(func(t: Variant) -> String: return _name_of(d, t))
	print("INFO H5 modes %s targets %s" % [str(_modes()), str(names)])
	_check("H5 two side arrows take L15 and R15; the outer two have no unused target and are straight (no target)",
			_modes() == [&"centre", &"side", &"side", &"straight", &"straight"] and names == ["c", "l15", "r15", "null", "null"])
	var v3: Vector2 = fired[3].velocity if fired.size() == 5 else Vector2.ZERO
	var v4: Vector2 = fired[4].velocity if fired.size() == 5 else Vector2.ZERO
	await _ticks(3)
	_check("H5 the straight arrows keep their velocity (3 ticks later)",
			fired.size() == 5 and is_instance_valid(fired[3]) and is_instance_valid(fired[4])
			and fired[3].velocity == v3 and fired[4].velocity == v4)
	await _ticks(60)
	_check("H5 they do not collapse onto the centre: C is hit once (2)", _loss(d["c"]) == 2.0, "%.1f" % _loss(d["c"]))
	await _clear_field()


func _h6_side_dies() -> void:
	print("---- H6 the spread layout, fire; L15 (arrow -8's target) dies just after the release ----")
	await _fresh(true)
	var d := _spread()
	await _shoot()
	var a1: Arrow = fired[1] if fired.size() == 5 else null
	var was_l15: bool = a1 != null and a1.homing_target == d["l15"]
	(d["l15"] as Scarecrow).hit(1e7, &"none")
	await _ticks(1)
	var ok := a1 != null and is_instance_valid(a1) and a1.homing_target == null and a1.homing_mode == &"side"
	var v := a1.velocity if ok else Vector2.ZERO
	await _ticks(8)
	ok = ok and is_instance_valid(a1) and a1.velocity == v
	_check("H6 when a side arrow's target dies it drops it and flies straight (velocity unchanged for 8 ticks, no new target)",
			was_l15 and ok and a1.homing_target == null)
	await _ticks(60)
	_check("H6 it does not converge on the centre: C is hit once (2)", _loss(d["c"]) == 2.0, "%.1f" % _loss(d["c"]))
	await _clear_field()


func _h7_centre_dies() -> void:
	print("---- H7 the spread layout, fire; C (the centre arrow's target) dies just after the release ----")
	await _fresh(true)
	var d := _spread()
	await _shoot()
	var a0: Arrow = fired[0] if fired.size() == 5 else null
	var was_c: bool = a0 != null and a0.homing_target == d["c"]
	(d["c"] as Scarecrow).hit(1e7, &"none")
	await _ticks(1)
	var t: Variant = a0.homing_target if a0 != null and is_instance_valid(a0) else null
	var ok: bool = was_c and t != null and is_instance_valid(t) and not (t as Scarecrow).is_dead() \
			and (t as Scarecrow).global_position.y < a0.global_position.y and t != d["c"]
	print("INFO H7 the centre arrow now homes on %s" % _name_of(d, t))
	_check("H7 the centre arrow falls back to a live enemy ahead of it (the existing nearest-ahead rule)", ok)
	await _clear_field()


# ---- H8 -----------------------------------------------------------------------------------------------------------

func _h8_turns() -> void:
	print("---- H8 the spread layout, fire, Pierce 1: per-tick turns until 40 ticks; velocity after the first contact ----")
	await _fresh(true, 1)
	_spread()
	await _shoot()
	var recs: Array = []
	for a in fired:
		recs.append({"a": a, "mode": a.homing_mode, "prev": a.velocity, "max": 0.0, "hit_v": Vector2.ZERO, "hit": false, "changed": false})
	for t in 40:
		await physics_frame
		for r: Dictionary in recs:
			var a: Variant = r["a"]
			if not is_instance_valid(a) or (a as Arrow).is_queued_for_deletion():
				continue
			var v: Vector2 = (a as Arrow).velocity
			r["max"] = maxf(float(r["max"]), absf(angle_difference((r["prev"] as Vector2).angle(), v.angle())))
			if bool(r["hit"]) and v != r["hit_v"]:
				r["changed"] = true
			if not bool(r["hit"]) and (a as Arrow).hit_count() >= 1:
				r["hit"] = true
				r["hit_v"] = v
			r["prev"] = v
	var side_max := 0.0
	var centre_max := 0.0
	var hits := 0
	var changed := false
	for r: Dictionary in recs:
		if r["mode"] == &"side":
			side_max = maxf(side_max, float(r["max"]))
		else:
			centre_max = maxf(centre_max, float(r["max"]))
		hits += 1 if bool(r["hit"]) else 0
		changed = changed or bool(r["changed"])
	var dt := 1.0 / 60.0
	print("INFO H8 largest turn per tick: side %.4f deg, centre %.4f deg; arrows that made contact %d" % [rad_to_deg(side_max), rad_to_deg(centre_max), hits])
	_check("H8 side arrows turn at most 150 deg/s and the centre at most 270 deg/s (per 1/60 s tick)",
			recs.size() == 5 and side_max <= deg_to_rad(Tuning.HOMING_SIDE_TURN_DEG) * dt + EPS
			and centre_max <= deg_to_rad(Tuning.HOMING_TURN_DEG) * dt + EPS)
	_check("H8 after its first contact no arrow's velocity changes (Pierce 1; %d made contact)" % hits, hits >= 1 and not changed)
	await _clear_field()
