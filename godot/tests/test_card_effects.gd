extends SceneTree
## A10 run 8: what every card does to its rule, at every level (CHANGE-BRIEF.md Revision 14.3, 14.5, 14.6,
## 14.7), and that a run without cards keeps today's numbers.
## Cards are taken only through real offers in an Endless run the menus started: the test picks the card
## seed (allowed: "a test can set the card seed", Revision 13.2/14.2) so the wanted card is in the next
## offer, kills to the threshold, waits out the fly-in and the input guard (run 8b), then presses Right to it
## and Enter.
## Reads (§4): each enemy's position, enemy_type(), hp, burn_time_left, chill_time_left, freeze_time_left,
## freeze_immune_left, is_*(), StatusView.display_state(), the Sprite's burn_mix; main's gate_hp, kills,
## card_level(), card_levels, card_offer, next_card_kills, available_cards(), storm_left; the archer's
## current_element and its `fired` arrows (damage, element, velocity, position, hit_count()); the children of
## World/Effects and World/HitFx; World/CardFx.worker_shown().
## Writes only setup values earlier tests also write (menus_enabled before add_child, spawning_enabled,
## gate_damage_enabled, the archer's process_mode, card_rng.seed); calls start_mode(), spawn_scarecrow() and
## Scarecrow.hit() (public, as an arrow would). Enemies are spawned and hit in the same frame (positions
## exact) or at the wall (y 530, where nothing moves them).
## Player fixture (printed): the archer stands at x 640 and never moves; it is disabled except in the arrow
## checks (A1-A5), where it shoots at the enemies the check places in its cone; kill fodder for the offers
## is spawned at x 20 y 500 and killed with hit(1000, &"none") (no element, so no card reacts to it).
##   ./scripts/run-one.sh test_card_effects.gd 60 600   (also 30 and 144)

const MAIN := preload("res://game/main.tscn")
const FODDER := Vector2(20, 500)
const WALL_Y := Tuning.SCARECROW_STOP_Y
const EPS := 1e-6

var passed := 0
var failed := 0
var game: Game
var menus
var fired: Array[Arrow] = []
var fired_tick: Array[int] = []
var tick := 0
var take_tick := 0                    # `tick` when the last card was taken


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = MAIN.instantiate() as Game
	game.menus_enabled = true
	game.spawning_enabled = false
	root.add_child(game)
	await _frames(2)
	menus = game.get_node("RunMenus")
	game.archer.fired.connect(func(a: Arrow) -> void:
		fired.append(a)
		fired_tick.append(tick))
	physics_frame.connect(func() -> void: tick += 1)
	print("FIXTURE archer at x 640, never moves, disabled except in A1-A5; offers made by killing fodder at x 20; cards taken with Right/Enter")
	await _no_cards()
	await _arrows()
	await _blaze_frost()
	await _wildfire()
	await _high_voltage()
	await _chain()
	await _storm()
	await _melt_overload()
	await _brittle()
	await _frost_nova()
	await _gate_cards()
	await _restart()
	paused = false
	game.queue_free()
	await _frames(2)
	print("RESULT test_card_effects: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


# ---- helpers ---------------------------------------------------------------------------------------------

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


func _press(code: Key) -> void:
	_key(code, true)
	_key(code, false)
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


static func _near(a: float, b: float, tol: float = EPS) -> bool:
	return absf(a - b) <= tol


## A10 run 8b: a shield scarecrow's shield_durability (Revision 15.1, the test-contract name, 15.4).
static func _dur(s: Scarecrow) -> float:
	return float(s.get("shield_durability"))


## A real left click at world point p (converted to window coordinates), as test_target_lock. The archer must be
## processing to hear it.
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


## A fresh Endless run: no card, spawning off, archer disabled, gate damage off, nothing on the field.
func _fresh() -> void:
	paused = false
	game.start_mode(Game.Mode.ENDLESS)
	game.spawning_enabled = false
	game.gate_damage_enabled = false
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(2)


## Takes card `id` once through a real offer (see the header).
func _take(id: StringName) -> void:
	var avail := game.available_cards()
	# Revision 24 (changed fixture): Homing now requires Multishot 2 (checked in test_cards C9/C1). These checks study
	# single arrows, so Homing is given through take_card() with a one-card offer, without taking Multishot.
	if id == &"homing" and not avail.has(id) and game.card_level(&"homing") == 0:
		game.card_offer.assign([id])
		game.take_card(id)
		await _frames(1)
		return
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
	var n := game.next_card_kills - game.kills
	for i in n:
		game.spawn_scarecrow(FODDER).hit(1000.0, &"none")
	await _ticks(2)
	await _frames(2)
	var k := 0
	while menus.card_input_blocked() and k < 1000:     # A10 run 8b: the 0.6 s fly-in, then the 0.5 s guard
		await process_frame
		k += 1
	await _frames(1)
	var idx := game.card_offer.find(id)
	for i in idx:
		await _press(KEY_RIGHT)
	_key(KEY_ENTER, true)                 # the card is taken inside this call (Input is flushed at once)
	_key(KEY_ENTER, false)
	take_tick = tick
	await _frames(2)
	if game.card_level(id) != lv + 1 or paused:
		_check("(setup) took %s: level %d -> %d" % [id, lv, lv + 1], false, "level %d paused %s offer %s" % [game.card_level(id), paused, str(game.card_offer)])


func _take_to(id: StringName, lv: int) -> void:
	while game.card_level(id) < lv:
		await _take(id)


func _at(x: float, type: StringName = &"scarecrow", y: float = WALL_Y) -> Scarecrow:
	return game.spawn_scarecrow(Vector2(x, y), type)


func _clear_field() -> void:
	for e in game.enemies.get_children():
		if e is Scarecrow and not (e as Scarecrow).is_dead():
			e.remove_from_group("enemies")
			e.queue_free()
	for a in game.arrows.get_children():
		a.queue_free()
	await _frames(2)


func _count(box: String, path: String = "", conducted_only: bool = false) -> int:
	var n := 0
	for c in game.get_node(box).get_children():
		if c.is_queued_for_deletion():
			continue
		if path != "" and c.scene_file_path != path:
			continue
		if conducted_only and not bool(c.get("conducted")):
			continue
		n += 1
	return n


# ---- N: no card = today's numbers -------------------------------------------------------------------

func _no_cards() -> void:
	print("---- N no card: every rule as before run 8 ----")
	await _fresh()
	var st := _at(200)
	st.hit(10.0, &"fire")
	var ice := _at(300)
	ice.hit(10.0, &"ice")
	var iron := _at(500, &"iron")
	var iron2 := _at(560, &"iron")
	iron.hit(10.0, &"lightning")
	var straw_l := _at(700)
	straw_l.hit(10.0, &"lightning")
	var melt := _at(900)
	melt.hit(10.0, &"ice")
	var before := melt.hp
	melt.hit(10.0, &"fire")
	print("INFO no card: burn %.4f chill %.4f iron %.2f (neighbour %.2f) straw lightning %.2f melt fire hit %.2f" % [
		st.burn_time_left, ice.chill_time_left, iron.hp, iron2.hp, straw_l.hp, before - melt.hp])
	_check("N burn 4 s, chill 3 s, iron lightning 2 + 20 with no jump to the iron 60 px away, straw lightning 10 (no shock), ice-then-fire +15",
			st.burn_time_left == Tuning.BURN_DURATION and ice.chill_time_left == Tuning.CHILL_DURATION
			and iron.hp == 120.0 - 22.0 and iron2.hp == 120.0 and straw_l.hp == 30.0 and before - melt.hp == 25.0)
	var burning := _at(400)
	burning.hit(10.0, &"fire")
	var nb := _at(430)
	var fx0 := _count("World/HitFx")
	burning.hit(10.0, &"lightning")
	# Revision 22 (changed spec): the fire hit also dealt the 6 ignition damage, so 40 - 10 - 6 - 10 = 14 (was 20).
	_check("N lightning on a burning straw scarecrow is a plain hit: 10, it keeps burning, its neighbour 30 px away is untouched, no burst drawn",
			burning.hp == 14.0 and burning.is_burning() and nb.hp == 40.0 and _count("World/HitFx") == fx0)
	var a := _at(100)
	var b := _at(140)
	a.hit(10.0, &"fire")
	await _ticks(70)
	_check("N no Wildfire: a straw scarecrow 40 px from a burning one is not lit after 70 ticks", not b.is_burning())
	var g0 := game.gate_hp
	await _ticks(60)
	_check("N no Repairer and no Storm: the gate stays put, storm timer 0", game.gate_hp == g0 and game.storm_left == 0.0)
	_check("N World/CardFx draws no worker without Repairer", not game.get_node("World/CardFx").worker_shown())


# ---- A: arrow cards -------------------------------------------------------------------------------------

## Space switches the element; the archer only hears it while it processes (fixture: enabled for the press).
func _space() -> void:
	game.archer.process_mode = Node.PROCESS_MODE_INHERIT
	await _press(KEY_SPACE)
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED


## Lets the archer shoot until `n` arrows have been fired (or `cap` ticks), then disables it.
func _shoot(n: int, cap: int = 600) -> void:
	fired.clear()
	fired_tick.clear()
	game.archer.process_mode = Node.PROCESS_MODE_INHERIT
	var k := 0
	while fired.size() < n and k < cap:
		await physics_frame
		k += 1
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED


func _arrows() -> void:
	print("---- A1 Pierce: four straw scarecrows in a column above the archer (x 640, 60 px apart), lightning arrows ----")
	for lv in [0, 1, 2, 3]:
		await _fresh()
		await _take_to(&"pierce", lv)
		await _space()                       # lightning: 10 per hit, nothing else
		var col: Array[Scarecrow] = []
		for k in 4:
			col.append(_at(640, &"scarecrow", 340.0 - 60.0 * k))
		await _shoot(1)
		await _ticks(60)
		# Revision 24 (changed spec): the second enemy hit took 10 + 6 (PIERCE_SECOND_BONUS); was 10 for every one.
		# Revision 26 (changed spec, Codex for Rui: a later target must never take more): the first takes 10, the k-th
		# passed through 10 x PIERCE_FALLOFF[k - 1] = 9 / 8 / 7 (was 16 for the second, 10 after).
		var want: Array = []
		for k in 4:
			want.append(40.0 if k > lv else (40.0 - (10.0 if k == 0 else 10.0 * Tuning.PIERCE_FALLOFF[k - 1])))
		var got: Array = col.map(func(s): return s.hp)
		print("INFO Pierce Lv %d: HP %s (want %s)" % [lv, str(got), str(want)])
		var close := got.size() == want.size()
		for k in mini(got.size(), want.size()):
			close = close and _near(float(got[k]), float(want[k]))
		_check("A1 Pierce Lv %d: one arrow hits %d distinct enemies, each once (10, then 9 / 8 / 7; Revision 26)" % [lv, lv + 1],
				close, "got %s" % str(got))
		await _clear_field()

	print("---- A2 Multishot: one iron at (640, 250) ----")
	var want_angles := {1: [0.0, 0.0], 2: [-8.0, 0.0, 8.0], 3: [-16.0, -8.0, 0.0, 8.0, 16.0]}
	for lv in [1, 2, 3]:
		await _fresh()
		await _take_to(&"multishot", lv)
		await _space()
		_at(640, &"iron", 250.0)
		await _shoot(1)
		await _ticks(1)
		var volley: Array[Arrow] = []
		for i in fired.size():
			if fired_tick[i] == fired_tick[0]:
				volley.append(fired[i])
		var centre := 0.0
		for a in volley:
			centre += a.velocity.angle()
		centre /= maxf(volley.size(), 1)
		var angles: Array = volley.map(func(a: Arrow) -> float: return snappedf(rad_to_deg(angle_difference(centre, a.velocity.angle())), 0.01))
		angles.sort()
		# Revision 31 (changed spec; was "each with full damage 10"): arrow 0 of the release is the main arrow (damage 10,
		# full lightning); every other arrow is an extra arrow (damage SIDE_ARROW_DAMAGE 4, lightning x SIDE_ELEC_SCALE).
		var same := true
		for k in volley.size():
			var a := volley[k]
			var main := k == 0
			same = same and a.element == &"lightning" and a.is_main == main \
					and a.damage == (Tuning.ARROW_DAMAGE if main else Tuning.SIDE_ARROW_DAMAGE) \
					and a.elec_scale == (1.0 if main else Tuning.SIDE_ELEC_SCALE)
		var gap := volley[0].position.distance_to(volley[1].position) if volley.size() == 2 else -1.0
		print("INFO Multishot Lv %d: %d arrows in one release, angles %s, gap %.3f" % [lv, volley.size(), str(angles), gap])
		var angles_ok := true
		var want: Array = want_angles[lv]
		for i in mini(angles.size(), want.size()):
			angles_ok = angles_ok and absf(angles[i] - want[i]) < 0.02
		_check("A2 Multishot Lv %d: %d arrows per release at %s deg (Lv 1: parallel, 12 px apart), the release-time element on each; the first is the main arrow (10, full lightning), the others extra arrows (4, lightning x 0.25; Revision 31)" % [lv, want.size(), str(want)],
				volley.size() == want.size() and angles_ok and same and (lv != 1 or _near(gap, Tuning.MULTISHOT_GAP, 0.01)))
		# A10 run 8d (Revision 19.1, new check): with no mark the volley is centred on straight up.
		_check("A2 Multishot Lv %d: with no mark the volley is centred on straight up (centre %.4f deg from up)" % [lv, rad_to_deg(angle_difference(centre, -PI / 2.0))],
				absf(angle_difference(centre, -PI / 2.0)) < 1e-4)
		await _clear_field()
	print("---- A2 Multishot Lv 3 with a mark: one iron at the wall (700, 530), marked with a left click ----")
	await _fresh()
	await _take_to(&"multishot", 3)
	var mk := _at(700, &"iron")
	game.archer.process_mode = Node.PROCESS_MODE_INHERIT
	_click(mk.global_position)
	await _shoot(1)
	await _ticks(1)
	var mvol: Array[Arrow] = []
	for i in fired.size():
		if fired_tick[i] == fired_tick[0]:
			mvol.append(fired[i])
	var mcentre := 0.0
	for a in mvol:
		mcentre += a.velocity.angle()
	mcentre /= maxf(mvol.size(), 1)
	var to_mark := (Vector2(700, WALL_Y) - (Game.ARCHER_START + Archer.RELEASE_OFFSET)).angle()
	print("INFO Multishot Lv 3 marked: %d arrows, centre %.4f deg, to the mark at release %.4f deg" % [mvol.size(), rad_to_deg(mcentre), rad_to_deg(to_mark)])
	_check("A2 Multishot Lv 3 with a mark in the cone: the 5-arrow fan is centred on the mark (Revision 19.1)",
			mvol.size() == 5 and absf(angle_difference(mcentre, to_mark)) < 0.01)
	await _clear_field()

	# A10 run 8b (Revision 15.1): every Pierce and Multishot arrow that hits a standing shield chips it.
	print("---- A6 shield chips: Pierce Lv 1, two standing shields in a column above the archer (x 640, y 340 and 280); Multishot Lv 1, one standing shield at (640, 250); lightning arrows ----")
	await _fresh()
	await _take(&"pierce")
	await _space()
	var pa := _at(640, &"shield", 340.0)
	var pb := _at(640, &"shield", 280.0)
	await _shoot(1)
	await _ticks(60)
	print("INFO Pierce Lv 1 at two shields: durability %.2f / %.2f, hp %.1f / %.1f" % [_dur(pa), _dur(pb), pa.hp, pb.hp])
	# Revision 24 (changed spec): the second took 10 + 6, so its chip was 0.5 x 16 = 8 (32; was 35).
	# Revision 26 (changed spec): the second takes 10 x 0.9 = 9, so its chip is 0.5 x 9 = 4.5 (35.5; was 32).
	_check("A6 Pierce Lv 1: one arrow passes through the first standing shield into the second and chips them 5 and 4.5 (35 / 35.5), bodies untouched",
			_dur(pa) == 35.0 and _near(_dur(pb), 35.5) and pa.hp == 40.0 and pb.hp == 40.0)
	await _clear_field()
	await _fresh()
	await _take(&"multishot")
	await _space()
	var ms := _at(640, &"shield", 250.0)
	await _shoot(1)
	await _ticks(60)
	var vol := 0
	for i in fired.size():
		if fired_tick[i] == fired_tick[0]:
			vol += 1
	print("INFO Multishot Lv 1 at one shield: %d arrows in the volley, durability %.2f, hp %.1f" % [vol, _dur(ms), ms.hp])
	# Revision 31 (changed spec; was 5 + 5, 40 -> 30): the main arrow chips 0.5 x 10 = 5 and the extra arrow 0.5 x 4 = 2.
	_check("A6 Multishot Lv 1: both parallel arrows of one volley hit the standing shield, the main arrow chips 5 and the extra arrow 2 (40 -> 33), body untouched",
			vol == 2 and _dur(ms) == 33.0 and ms.hp == 40.0)
	await _clear_field()

	# A10 run 8d (Revision 19.2, new checks): only the first enemy a Pierce arrow hits takes its element.
	print("---- P Pierce Lv 1: a first enemy at (640, 340) and a pass-through enemy above it, one arrow each ----")
	await _fresh()
	await _take(&"pierce")
	await _space()
	await _space()                            # ice
	var p1a := _at(640, &"scarecrow", 340.0)
	var p1b := _at(640, &"scarecrow", 280.0)
	await _shoot(1)
	await _ticks(60)
	# Revision 24 (changed spec, P1-P4): the enemy passed through took 10 + 6 physical (iron 0.2 x 16 = 3.2).
	# Revision 26 (changed spec, P1-P4): it takes 10 x 0.9 = 9 physical (HP 31; iron 0.2 x 9 = 1.8); was 16 (HP 24).
	_check("P1 Pierce: an ice arrow chills only the first enemy; the one it passes through takes 10 x 0.9 = 9 physical and is not chilled",
			p1a.hp == 30.0 and p1a.is_chilled() and _near(p1b.hp, 31.0) and not p1b.is_chilled(), "%.1f %s / %.1f %s" % [p1a.hp, p1a.is_chilled(), p1b.hp, p1b.is_chilled()])
	await _clear_field()
	await _fresh()
	await _take(&"pierce")
	await _space()                            # lightning
	var p2a := _at(640, &"iron", 340.0)
	var p2b := _at(640, &"iron", 280.0)
	await _shoot(1)
	await _ticks(60)
	_check("P2 Pierce: a lightning arrow conducts only into the first iron (2 + 20); the iron it passes through takes 0.2 x 9 = 1.8 and no conduction (Revision 26; was 3.2)",
			_near(120.0 - p2a.hp, 22.0) and _near(120.0 - p2b.hp, 1.8), "%.2f / %.2f" % [120.0 - p2a.hp, 120.0 - p2b.hp])
	await _clear_field()
	await _fresh()
	await _take(&"pierce")
	var p3a := _at(640, &"scarecrow", 340.0)
	var p3b := _at(640, &"scarecrow", 280.0)
	p3b.hit(0.0, &"ice")
	await _shoot(1)
	await _ticks(60)
	_check("P3 Pierce: a fire arrow ignites only the first enemy; a chilled enemy it passes through takes 10 x 0.9 = 9 (no Melt; Revision 26, was 10 + 6), stays chilled and does not burn",
			p3a.is_burning() and _near(p3b.hp, 31.0) and p3b.is_chilled() and not p3b.is_burning(), "%.1f chilled %s burning %s" % [p3b.hp, p3b.is_chilled(), p3b.is_burning()])
	await _clear_field()
	await _fresh()
	await _take(&"pierce")
	await _take(&"frost_nova")
	await _space()
	await _space()                            # ice
	var nr: float = Tuning.CARDS[&"frost_nova"]["values"][0]
	var p4a := _at(640, &"scarecrow", 340.0)
	var p4b := _at(640, &"scarecrow", 200.0)
	var p4c := _at(640 + nr - 30.0, &"scarecrow", 200.0)
	await _shoot(1)
	await _ticks(60)
	_check("P4 Pierce: Frost Nova starts only from the first enemy: the pass-through enemy is not chilled and its neighbour %.0f px away is not chilled either" % (nr - 30.0),
			p4a.is_chilled() and _near(p4b.hp, 31.0) and not p4b.is_chilled() and not p4c.is_chilled())   # Revision 26: 9 (was 16)
	await _clear_field()

	print("---- A3 Homing: a water slime at (900, 200), fire arrows; then the target dies after the release ----")
	var res := {}
	for lv in [0, 1]:
		await _fresh()
		await _take_to(&"homing", lv)
		var sl := _at(900, &"slime", 200.0)
		await _shoot(1)
		await _ticks(90)
		res[lv] = sl.hp
		await _clear_field()
	print("INFO Homing: slime HP without %.1f, with %.1f" % [res[0], res[1]])
	# Revision 24 (changed spec): auto-aim leads its target, so the arrow without Homing now hits the running slime too
	# (was "a straight arrow misses it (HP 50)": the Revision 19.1 straight shot).
	_check("A3 the auto-aimed arrow leads the running slime and hits it (HP 40), with or without Homing",
			res[0] == 40.0 and res[1] == 40.0)
	await _fresh()
	await _take(&"homing")
	var t1 := _at(900, &"slime", 200.0)
	var t2 := _at(980, &"slime", 130.0)
	await _shoot(1)
	t1.hit(1000.0, &"none")
	await _ticks(90)
	print("INFO Homing, target killed at release: the other slime's HP %.1f" % t2.hp)
	# A10 run 8d (Revision 19.1, changed spec): was "homes on the live enemy nearest to it (Revision 14.6)". A straight
	# shot homes on the nearest live enemy ahead and picks again when that one dies.
	_check("A3 with Homing, if the enemy the arrow homes on dies first, it picks the nearest live enemy ahead and hits it (Revision 19.1)",
			t2.hp == 40.0)
	await _clear_field()
	print("---- A3 Homing: B straw at (1000, 545), just ahead of the release point and behind the arrow after one tick; T straw at (400, 150) ----")
	await _fresh()
	await _take(&"homing")
	var hb := _at(1000, &"scarecrow", 545.0)
	var ht := _at(400, &"scarecrow", 150.0)
	await _shoot(1)
	await _ticks(90)
	print("INFO Homing, enemy behind: B HP %.1f, T HP %.1f" % [hb.hp, ht.hp])
	_check("A3 with Homing, an enemy that falls behind the arrow (larger y) is dropped and never chosen again; the arrow turns to the nearest one ahead and hits it (Revision 19.1)",
			hb.hp == 40.0 and ht.hp < 40.0)
	await _clear_field()

	print("---- A4 Quick Shot: ticks between releases at one iron (640, 250) ----")
	var prev := 1000
	for lv in [0, 1, 2, 3]:
		await _fresh()
		await _take_to(&"quick_shot", lv)
		_at(640, &"iron", 250.0)
		await _shoot(3)
		var d1 := fired_tick[1] - fired_tick[0]
		var d2 := fired_tick[2] - fired_tick[1]
		var interval: float = Tuning.FIRE_INTERVAL if lv == 0 else Tuning.CARDS[&"quick_shot"]["values"][lv - 1]
		var x := (interval - Archer.DRAW_LEAD) * 60.0 + 18.0
		print("INFO Quick Shot Lv %d: interval %.2f s -> %d and %d ticks between releases (rule: (interval - 0.3) x 60 + 18 = %.2f, rounded up)" % [lv, interval, d1, d2, x])
		_check("A4 Quick Shot Lv %d: releases every %d ticks, the cooldown %.2f s rounded up to whole ticks, fewer than the level before" % [lv, d1, interval],
				d1 == d2 and d1 >= floori(x) and d1 <= ceili(x + 1e-6) and float(d1) / 60.0 >= interval - EPS and d1 < prev)
		prev = d1
		await _clear_field()

	print("---- A5 Sharp Arrows: a lightning arrow at a straw scarecrow (640, 300); the same damage on iron and a standing shield ----")
	for lv in [1, 2, 3]:
		await _fresh()
		await _take_to(&"sharp_arrows", lv)
		await _space()
		var s := _at(640, &"scarecrow", 300.0)
		s.hp_scale = 2.0                   # Revision 31 (changed fixture): Lv 3's 40 would free a 40 HP straw before it is read
		await _shoot(1)
		var dmg := fired[0].damage
		await _ticks(60)
		var iron := _at(300, &"iron")
		iron.hit(dmg, &"fire")
		var sh := _at(900, &"shield")
		sh.hit(dmg, &"fire")
		var want: float = Tuning.CARDS[&"sharp_arrows"]["values"][lv - 1]
		print("INFO Sharp Arrows Lv %d: arrow damage %.1f, straw lost %.2f, iron lost %.4f, standing shield lost %.2f, its durability %.2f" % [lv, dmg, s.max_hp() - s.hp, 120.0 - iron.hp, 40.0 - sh.hp, _dur(sh)])
		_check("A5 Sharp Arrows Lv %d: arrows deal %.0f (straw), iron takes 0.2 of it, a standing shield 0 and its durability is chipped 0.5 x %.0f (Revision 15.1)" % [lv, want, want],
				dmg == want and s.hp == s.max_hp() - want and _near(120.0 - iron.hp, want * Tuning.IRON_PHYSICAL_FACTOR) and sh.hp == 40.0
				and _dur(sh) == Tuning.SHIELD_DURABILITY - Tuning.SHIELD_CHIP_FACTOR * want)
		await _clear_field()


# ---- B: Blaze, Frost ------------------------------------------------------------------------------------

func _blaze_frost() -> void:
	# A10 run 8d (Revision 19.4, changed spec): was "a fire hit burns for 8 / 12 / 16 s, and the tint fades over
	# those s" (Blaze lengthened Burning). Blaze now raises the burn damage per second (6 / 8 / 10) and Burning
	# lasts 4 s at every level, so the tint still fades over 4 s.
	print("---- B1 Blaze: burn damage per second per level; Burning lasts 4 s; the burning tint fades over 4 s; shield burning is not changed by Blaze ----")
	for lv in [1, 2, 3]:
		await _fresh()
		await _take_to(&"blaze", lv)
		var want: float = Tuning.CARDS[&"blaze"]["values"][lv - 1]
		var s := _at(200)
		# Revision 24 (changed fixture): the straw ignition is now 14 / 24 / 26, so a 40 HP straw died before the read;
		# it is spawned with hp_scale 2 (80 HP) through the public setter.
		s.hp_scale = 2.0
		var hb := s.hp
		s.hit(0.0, &"fire")       # 0 physical, so only the ignition and the burn take HP
		var ig_got := hb - s.hp
		var ig_want: float = Tuning.CARDS[&"blaze"]["ignite_straw"][lv - 1]
		_check("B0 Blaze Lv %d: lighting a plain straw scarecrow deals the straw ignition %.0f at once (Revision 24: 14 / 24 / 26)" % [lv, ig_want],
				_near(ig_got, ig_want, 1e-6), "got %.4f" % ig_got)
		var b0 := s.burn_time_left
		await physics_frame                       # read on a physics_frame boundary: exactly 120 ticks follow
		var h0 := s.hp
		await _ticks(120)
		var lost := h0 - s.hp
		await _frames(1)
		var mix := float((s.get_node("Sprite").material as ShaderMaterial).get_shader_parameter("burn_mix"))
		print("INFO Blaze Lv %d: burn_time_left %.4f at the hit; burning took %.6f in 120 ticks; half way the tint's burn_mix is %.4f (left %.4f)" % [lv, b0, lost, mix, s.burn_time_left])
		_check("B1 Blaze Lv %d: a fire hit burns for 4 s at %.0f per second (%.0f in 2 s), and the tint fades over those 4 s (half way: burn_mix 0.65 x left / 4)" % [lv, want, 2.0 * want],
				b0 == Tuning.BURN_DURATION and _near(lost, 2.0 * want, 1e-6) and _near(mix, 0.65 * s.burn_time_left / Tuning.BURN_DURATION, 0.02) and mix < 0.6)
		if lv == 3:
			var g := _at(700, &"straw_giant")
			var gb := g.hp
			g.hit(0.0, &"fire")
			_check("B0 Blaze Lv 3: lighting the Straw Giant deals the ordinary ignition 18, not the straw 26 (Revision 24)",
					_near(gb - g.hp, float(Tuning.CARDS[&"blaze"]["ignite"][2]), 1e-6), "got %.4f" % (gb - g.hp))
			await physics_frame
			var gh := g.hp
			await _ticks(60)
			print("INFO Blaze Lv 3: the burning Straw Giant lost %.6f in 60 ticks" % (gh - g.hp))
			_check("B1 Blaze Lv 3: the Straw Giant's burning deals 3 x %.0f = %.0f per second (Revision 19.4)" % [want, 3.0 * want],
					_near(gh - g.hp, 3.0 * want, 1e-6))
	# A10 run 8b (changed spec, Revision 15.1): was "falls after 5 s of burning" (standing at 299 ticks, down at
	# 301). Now one fire arrow chips 5 and burning removes 8/s: 35 / 8 = 4.375 s = 262.5 ticks, with Blaze
	# Lv 3 exactly as without it (standing at 262, down by 264).
	var shb := _at(600, &"shield")
	shb.hit(10.0, &"fire")
	await _ticks(262)
	var standing := shb.is_shield_standing()
	await _ticks(2)
	_check("B1 with Blaze Lv 3 one fire arrow's shield still falls after 35 / 8 = 4.375 s of burning (standing at 262 ticks, down by 264; Blaze does not change shield burning, Revision 15.1)",
			standing and not shb.is_shield_standing())

	print("---- B2 Frost: chill on straw, shield and iron, the slime's freeze, immunity still 2 s, the displays ----")
	for lv in [1, 2, 3]:
		await _fresh()
		await _take_to(&"frost", lv)
		var want: float = Tuning.CARDS[&"frost"]["values"][lv - 1]
		var st := _at(200)
		var sh := _at(300, &"shield")
		var ir := _at(400, &"iron")
		var sl := _at(600, &"slime")
		for e in [st, sh, ir]:
			e.hit(10.0, &"ice")
		sl.hit(10.0, &"ice")
		var chills := [st.chill_time_left, sh.chill_time_left, ir.chill_time_left]
		var fz: float = sl.get("freeze_time_left")
		var view0: Dictionary = st.get_node("StatusView").display_state()    # read in the hit's frame
		print("INFO Frost Lv %d: chill %s, freeze %.4f, display chilled %.3f" % [lv, str(chills), fz, view0.chilled])
		_check("B2 Frost Lv %d: chill %.1f s on straw, shield and iron; the slime freezes for %.1f s; the chill display starts full" % [lv, want, want],
				chills == [want, want, want] and fz == want and view0.chilled == 1.0)
		await _ticks(roundi(want * 30.0))
		await _frames(1)
		var view1: Dictionary = st.get_node("StatusView").display_state()
		_check("B2 Frost Lv %d: half way through, the chill display shows half (divided by %.1f s, Revision 14.4)" % [lv, want],
				_near(view1.chilled, st.chill_time_left / want, 1e-4) and _near(view1.chilled, 0.5, 0.03), str(view1))
		if lv == 3:
			var n := 0
			while sl.is_frozen() and n < 1000:
				await physics_frame
				n += 1
			var thaw_imm: float = sl.get("freeze_immune_left")
			var m := 0
			while sl.is_freeze_immune() and m < 1000:
				await physics_frame
				m += 1
			print("INFO Frost Lv 3: immunity at the thaw %.4f s, lasted %d ticks" % [thaw_imm, m])
			_check("B2 Frost Lv 3: freeze immunity after the thaw is still 2 s", thaw_imm == Tuning.FREEZE_IMMUNITY and absi(m - 120) <= 1)
		await _clear_field()
	await _frost_freeze()


## A10 run 8d (Revision 19.5, Q8; new checks): Frost Lv 3 freezes an ordinary enemy that is already chilled.
func _frost_freeze() -> void:
	print("---- F3 Frost Lv 3: a second ice hit on chilled straw (200), standing shield (400), iron (600) at the wall, Straw Giant (900) ----")
	await _fresh()
	await _take_to(&"frost", 3)
	var fz: float = Tuning.FROST_FREEZE_DURATION
	var st := _at(200)
	var sh := _at(400, &"shield")
	var ir := _at(600, &"iron")
	var g := _at(900, &"straw_giant")
	for e in [st, sh, ir, g]:
		e.hit(10.0, &"ice")
	var first_chilled := st.is_chilled() and sh.is_chilled() and ir.is_chilled() and g.is_chilled() and not st.is_frozen()
	for e in [st, sh, ir, g]:
		e.hit(10.0, &"ice")
	var view: Dictionary = st.get_node("StatusView").display_state()
	print("INFO F3: freeze %.4f / %.4f / %.4f, giant frozen %s chilled %s, display frozen %.3f" % [
		float(st.get("freeze_time_left")), float(sh.get("freeze_time_left")), float(ir.get("freeze_time_left")), g.is_frozen(), g.is_chilled(), view.frozen])
	_check("F3 Frost Lv 3: an ice hit on a chilled straw, standing shield and iron freezes each for %.1f s and ends the chill; a boss (the Straw Giant) only stays chilled; the frozen display starts full" % fz,
			first_chilled and st.is_frozen() and sh.is_frozen() and ir.is_frozen() and not st.is_chilled() and not sh.is_chilled() and not ir.is_chilled()
			and float(st.get("freeze_time_left")) == fz and float(sh.get("freeze_time_left")) == fz and float(ir.get("freeze_time_left")) == fz
			and g.is_chilled() and not g.is_frozen() and view.frozen == 1.0)
	await physics_frame
	var left0: float = st.get("freeze_time_left")
	st.hit(10.0, &"ice")
	_check("F3 Frost Lv 3: ice on a frozen enemy does nothing more (the freeze keeps its remaining time, no chill)",
			float(st.get("freeze_time_left")) == left0 and not st.is_chilled())
	game.gate_damage_enabled = true
	var g0 := game.gate_hp
	await _ticks(30)
	var gate_lost := g0 - game.gate_hp
	game.gate_damage_enabled = false
	print("INFO F3: gate loss in 30 ticks with the straw, shield and iron frozen and the giant chilled at the wall: %.6f" % gate_lost)
	_check("F3 Frost Lv 3: frozen ordinary enemies at the wall deal no gate damage (only the chilled Straw Giant does: 20 x 0.5 s = 10)",
			_near(gate_lost, Tuning.GIANT_GATE_DPS * 0.5, 1e-6))
	var n := 0
	while st.is_frozen() and n < 600:
		await physics_frame
		n += 1
	var imm: float = st.get("freeze_immune_left")
	st.hit(0.0, &"ice")
	var imm_chill := st.is_chilled() and not st.is_frozen()
	st.hit(0.0, &"ice")
	var still_chill := st.is_chilled() and not st.is_frozen()
	print("INFO F3: thawed after %d more ticks; immunity %.4f; ice during immunity chills %s / %s" % [n, imm, imm_chill, still_chill])
	_check("F3 Frost Lv 3: after the freeze it thaws, then is immune to the freeze for %.0f s: ice on it then only chills, even when it is chilled" % Tuning.FROST_FREEZE_IMMUNITY,
			imm == Tuning.FROST_FREEZE_IMMUNITY and imm_chill and still_chill)
	await _clear_field()
	print("---- F3 a walking straw scarecrow at (1000, 200), frozen by two ice hits after 30 ticks ----")
	var w := _at(1000, &"scarecrow", 200.0)
	await _ticks(30)
	var v0 := w.velocity.length()
	w.hit(0.0, &"ice")
	w.hit(0.0, &"ice")
	await physics_frame
	await physics_frame
	var p0 := w.position
	var v1 := w.velocity
	await _ticks(30)
	print("INFO F3 walking straw: speed %.4f before, velocity %s on the tick after the freeze, moved %.4f px in 30 frozen ticks" % [v0, v1, w.position.distance_to(p0)])
	_check("F3 Frost Lv 3: a frozen walking enemy's velocity is 0 on the next decision (the Revision 2.1 exception) and it does not move while frozen",
			v0 > 40.0 and v1 == Vector2.ZERO and w.position == p0 and w.is_frozen())
	await _clear_field()
	await _take(&"brittle")
	var b1: float = Tuning.CARDS[&"brittle"]["values"][0]
	var bs := _at(300)
	bs.hit(0.0, &"ice")
	bs.hit(0.0, &"ice")
	var bh := bs.hp
	bs.hit(10.0, &"lightning")
	_check("F3 Frost Lv 3 + Brittle Lv 1: a frozen straw scarecrow takes Brittle's frozen bonus, 10 x (1 + 2 x %.1f) = %.0f" % [b1, 10.0 * (1.0 + 2.0 * b1)],
			bs.is_frozen() and _near(bh - bs.hp, 10.0 * (1.0 + 2.0 * b1)))
	await _clear_field()


# ---- W: Wildfire ------------------------------------------------------------------------------------

func _wildfire() -> void:
	print("---- W Wildfire: at the wall; A lit at x 200, B at +R, C at -(R+1), iron at +R/2, standing shield at -R/2, chilled straw at +R/4 ----")
	for lv in [1, 2, 3]:
		await _fresh()
		await _take_to(&"wildfire", lv)
		var r: float = Tuning.CARDS[&"wildfire"]["values"][lv - 1]
		var a := _at(200)
		var b := _at(200 + r)
		var c := _at(200 - r - 1.0)
		var ir := _at(200 + r / 2.0, &"iron")
		var sh := _at(200 - r / 2.0, &"shield")
		var d := _at(200 + r / 4.0)
		d.hit(10.0, &"ice")
		a.hit(10.0, &"fire")
		# Revision 23 (changed spec): the first check comes WILDFIRE_CHECK (0.5 s, was 1 s) after ignition; read 2 ticks
		# before it and 1 tick after it (was ticks 58 and 61).
		var ck := roundi(Tuning.WILDFIRE_CHECK * 60.0)
		await _ticks(ck - 2)
		var early := b.is_burning()
		await _ticks(3)
		var on_time := b.is_burning()
		await _ticks(121 - ck - 1)
		print("INFO Wildfire Lv %d (R %.0f): B lit at %d ticks %s, at %d %s; after 121: C %s iron %s shield %s/%s chilled %s" % [
			lv, r, ck - 2, early, ck + 1, on_time, c.is_burning(), ir.is_burning(), sh.is_shield_burning(), sh.is_burning(), d.is_burning()])
		_check("W Wildfire Lv %d: the straw scarecrow exactly %.0f px away catches at the %.1f s check, not before" % [lv, r, Tuning.WILDFIRE_CHECK], not early and on_time)
		_check("W Wildfire Lv %d: never one %.0f px away, never iron, a standing shield or a chilled scarecrow (121 ticks)" % [lv, r + 1.0],
				not c.is_burning() and not ir.is_burning() and not sh.is_burning() and not sh.is_shield_burning() and not d.is_burning())
		if lv == 1:
			var f := _at(900, &"shield")
			f.hit(10.0, &"fire")
			await _ticks(302)
			var fallen := not f.is_shield_standing()
			var a2 := _at(930)
			a2.hit(10.0, &"fire")
			await _ticks(62)
			_check("W Wildfire Lv 1: a shield scarecrow whose shield has fallen catches like straw (Revision 14.6)", fallen and f.is_burning())
		await _clear_field()


# ---- V: High Voltage --------------------------------------------------------------------------------

## Revision 31: High Voltage's shock on straw at `lv` (6 / 9 / 12), from the card table.
static func _hv_shock(lv: int) -> float:
	return float(Tuning.CARDS[&"high_voltage"]["shock"][lv - 1])


func _high_voltage() -> void:
	print("---- V High Voltage: one lightning hit (10) on each type, spawned and hit in the same frame ----")
	for lv in [1, 2, 3]:
		await _fresh()
		await _take_to(&"high_voltage", lv)
		# Revision 31 (changed spec): shock 6 / 9 / 12 from the card's "shock" (was HV_SHOCK 8 x 1 / 1.5 / 2) and conduction
		# x 1 / 1.25 / 1.5 from its "values" (was x 1 / 1.5 / 2, Lv 1 being 1 either way).
		var f: float = Tuning.CARDS[&"high_voltage"]["values"][lv - 1]
		var shock: float = Tuning.CARDS[&"high_voltage"]["shock"][lv - 1]
		var cond := f
		var st := _at(100)
		st.hit(10.0, &"lightning")
		var ir := _at(300, &"iron")
		ir.hit(10.0, &"lightning")
		var sl := _at(500, &"slime")
		sl.hit(10.0, &"lightning")
		var sh := _at(700, &"shield")
		sh.hit(10.0, &"lightning")
		print("INFO High Voltage Lv %d: straw lost %.2f, iron %.2f, slime %.2f, standing shield %.2f (durability %.2f)" % [lv, 40.0 - st.hp, 120.0 - ir.hp, 50.0 - sl.hp, 40.0 - sh.hp, _dur(sh)])
		_check("V High Voltage Lv %d: straw 10 + shock %.1f, iron 2 + %.0f, slime 10 + %.0f, a standing shield 0 (it blocks the shock); the arrow chips it to 35, the shock does not (Revision 15.1)" % [lv, shock, 20.0 * cond, 10.0 * cond],
				_near(40.0 - st.hp, 10.0 + shock) and _near(120.0 - ir.hp, 2.0 + 20.0 * cond) and _near(50.0 - sl.hp, 10.0 + 10.0 * cond)
				and sh.hp == 40.0 and _dur(sh) == 35.0)
		if lv == 1:
			sh.hit(10.0, &"fire")
			await _ticks(302)
			var hp0 := sh.hp
			sh.hit(10.0, &"lightning")
			_check("V High Voltage Lv 1: a shield scarecrow whose shield has fallen is shocked like straw (10 + the Lv 1 shock %.0f, Revision 16.3)" % shock,
					not sh.is_shield_standing() and _near(hp0 - sh.hp, 10.0 + shock), "%.2f" % (hp0 - sh.hp))
		await _clear_field()


# ---- L: Chain Lightning -------------------------------------------------------------------------------

func _chain() -> void:
	print("---- L Chain Lightning: irons on one line (y 300), spawned and hit in the same frame; P is struck (10 lightning) ----")
	# Revision 16.3 (changed spec): Lv 1/2/3 now jump 2/3/5 times within 160/220/280 px (was 1/2/3 within 120/160/200).
	# A10 run 8d (Revision 19.7, Q6; changed spec): Lv 1/2/3 jump 2/3/4 times within 160/200/240 px, and jump k deals
	# the target's conduction x 0.7^k (20 -> 14, 9.8, 6.86, 4.802), where every jump dealt the full 20 before.
	# Lv 1: the first jump at exactly 160 px, the next candidate 161 px away (out of range). Lv 2: three jumps at
	# exactly 200 px, a fourth iron past the jump count. Lv 3: four jumps at exactly 240 px, a fifth past the count.
	var d := Tuning.CHAIN_DECAY
	var lay := {1: [300.0, 460.0, 621.0], 2: [100.0, 300.0, 500.0, 700.0, 900.0], 3: [40.0, 280.0, 520.0, 760.0, 1000.0, 1240.0]}
	var want := {1: [22.0, 20.0 * d, 0.0], 2: [22.0, 20.0 * d, 20.0 * d * d, 20.0 * d * d * d, 0.0],
		3: [22.0, 20.0 * d, 20.0 * d * d, 20.0 * d * d * d, 20.0 * d * d * d * d, 0.0]}
	for lv in [1, 2, 3]:
		await _fresh()
		await _take_to(&"chain_lightning", lv)
		var xs: Array = lay[lv]
		var row: Array[Scarecrow] = []
		for x in xs:
			row.append(_at(x, &"iron", 300.0))
		var fx0 := _count("World/Effects", "res://effects/lightning_hit.tscn", true)
		row[0].hit(10.0, &"lightning")
		var lost := row.map(func(s): return 120.0 - s.hp)
		var fx := _count("World/Effects", "res://effects/lightning_hit.tscn", true) - fx0
		print("INFO Chain Lv %d at x %s: lost %s, conducting lightning effects +%d" % [lv, str(xs), str(lost), fx])
		var hits := (want[lv] as Array).filter(func(v): return v > 0.0).size()
		var same := lost.size() == (want[lv] as Array).size()
		for i in mini(lost.size(), (want[lv] as Array).size()):
			same = same and _near(lost[i], want[lv][i])
		_check("L Chain Lightning Lv %d: up to %d jump(s), each to the nearest within %.0f px of the last struck (inclusive), jump k dealing 20 x 0.7^k (%s); the next one out of range or past the jump count takes nothing; one conducting effect per hit and jump" % [
				lv, Tuning.CARDS[&"chain_lightning"]["values"][lv - 1], Tuning.CARDS[&"chain_lightning"]["range"][lv - 1], str(want[lv])],
				same and fx == hits, str(lost))
		await _clear_field()
	await _fresh()
	await _take_to(&"chain_lightning", 3)
	var p := _at(400, &"iron", 300.0)
	var q := _at(550, &"iron", 300.0)
	p.hit(10.0, &"lightning")
	# A10 run 8d (Revision 19.7, changed spec): the one jump deals 20 x 0.7 = 14 (was 20).
	_check("L Lv 3 with only two irons: the second takes 20 x 0.7 = 14 once and the chain never returns to the first (22 only)",
			_near(120.0 - q.hp, 14.0) and 120.0 - p.hp == 22.0)
	await _clear_field()
	await _fresh()
	await _take_to(&"chain_lightning", 1)
	var p2 := _at(400, &"iron", 60.0)
	var off := _at(400, &"iron", -40.0)
	var q2 := _at(510, &"iron", 60.0)
	var sh := _at(440, &"shield", 60.0)
	var st := _at(380, &"scarecrow", 60.0)
	p2.hit(10.0, &"lightning")
	_check("L Lv 1 skips the off-screen iron (100 px, y -40), the standing shield (durability still 40) and the straw (no High Voltage), and jumps to the on-screen iron 110 px away (20 x 0.7 = 14, Revision 19.7)",
			off.hp == 120.0 and sh.hp == 40.0 and _dur(sh) == 40.0 and st.hp == 40.0 and _near(120.0 - q2.hp, 14.0))
	await _clear_field()
	await _fresh()
	await _take_to(&"chain_lightning", 1)
	var sl := _at(400, &"slime", 300.0)
	var q3 := _at(500, &"iron", 300.0)
	sl.hit(10.0, &"lightning")
	sl.hit(10.0, &"lightning")
	var before := q3.hp
	sl.hit(10.0, &"lightning")
	_check("L a lethal hit still chains (Revision 14.4): the third hit kills the slime and the iron still takes its jump, 20 x 0.7 = 14 (Revision 19.7)",
			sl.is_dead() and _near(before - q3.hp, 14.0), "slime %.1f iron %.1f -> %.1f" % [sl.hp, before, q3.hp])
	await _clear_field()
	await _fresh()
	await _take(&"high_voltage")
	await _take(&"chain_lightning")
	var s0 := _at(400, &"scarecrow", 300.0)
	var shn := _at(450, &"shield", 300.0)
	var s1 := _at(500, &"scarecrow", 300.0)
	s0.hit(10.0, &"lightning")
	print("INFO HV 1 + Chain 1: struck straw lost %.1f, standing shield %.1f, straw 100 px away %.1f" % [40.0 - s0.hp, 40.0 - shn.hp, 40.0 - s1.hp])
	_check("L with High Voltage Lv 1 a shocked straw scarecrow starts a chain and it may jump to a straw scarecrow (the Lv 1 shock x 0.7 = 5.6, Revision 19.7), never to a standing shield, which is not chipped (Revision 14.6, 15.1, 16.3)",
			40.0 - s0.hp == 10.0 + _hv_shock(1) and shn.hp == 40.0 and _dur(shn) == 40.0 and _near(40.0 - s1.hp, _hv_shock(1) * Tuning.CHAIN_DECAY))
	await _clear_field()


# ---- S: Storm -----------------------------------------------------------------------------------------

func _storm() -> void:
	# Revision 21 (changed spec): Storm is available from High Voltage 2 + Chain Lightning 2 (was 3 + 3) and strikes
	# every 6 s, every 4 s once both are at 3 (was always 4 s); Revision 28: 7.0 s and 5.5 s. The strike rules (own conduction or shock, no chain, a
	# standing shield and off-screen enemies untouched) are unchanged.
	print("---- S Storm: High Voltage 2, Chain Lightning 1 then 2, then Storm (6 s); then both to 3 (4 s); irons at x 300 and 400 (wall), straw at 600, standing shield at 800, iron off screen (x 1000, y -300) ----")
	await _fresh()
	_check("S Storm is not available before High Voltage 2 and Chain Lightning 2", not game.available_cards().has(&"storm"))
	await _take_to(&"high_voltage", 2)
	await _take_to(&"chain_lightning", 1)
	_check("S ... nor with Chain Lightning at 1", not game.available_cards().has(&"storm"))
	await _take_to(&"chain_lightning", 2)
	_check("S Storm is available once both are at 2", game.available_cards().has(&"storm"))
	await _take(&"storm")
	var left := game.storm_left
	var since := tick - take_tick
	var a := _at(300, &"iron")
	var b := _at(400, &"iron")
	var c := _at(600)
	var d := _at(800, &"shield")
	var e := _at(1000, &"iron", -300.0)
	var hp := [a.hp, b.hp, c.hp, d.hp, e.hp]
	var n := 0
	while a.hp == hp[0] and n < 1000:
		await physics_frame
		n += 1
	var lost := [hp[0] - a.hp, hp[1] - b.hp, hp[2] - c.hp, hp[3] - d.hp, hp[4] - e.hp]
	print("INFO Storm: timer %.4f s, %d ticks after the take; first discharge %d ticks later; lost %s; off-screen iron y %.1f" % [left, since, n, str(lost), e.position.y])
	var slow: float = Tuning.CARDS[&"storm"]["values"][0]
	var hv2: float = Tuning.CARDS[&"high_voltage"]["values"][1]
	var w_iron := 20.0 * hv2
	var w_straw := _hv_shock(2)              # Revision 31: the card's Lv 2 shock (9; was HV_SHOCK x 1.5 = 12)
	# Revision 28 (changed spec, Codex for Rui): the period is 7.0 s and 5.5 s with both at 3 (was 6 s and 4 s); the timing
	# checks below read the constants, and this one pins them.
	_check("S Revision 28: Storm's period is exactly 7.0 s, and STORM_FAST_PERIOD exactly 5.5 s",
			slow == 7.0 and Tuning.STORM_FAST_PERIOD == 5.5, "%.3f / %.3f" % [slow, Tuning.STORM_FAST_PERIOD])
	_check("S the %.1f s Storm timer starts when the card is taken (%.4f s left %d ticks after it) and the discharge comes when it runs out" % [slow, left, since],
			_near(left, slow - since / 60.0, 1e-6) and absi(n - roundi(left * 60.0)) <= 1)
	_check("S each discharge strikes every on-screen enemy for its own conduction (iron %.0f at High Voltage 2, straw's shock %.0f), a standing shield 0 and unchipped (durability 40), the off-screen iron 0, and no chain (the irons 100 px apart take %.0f each, not more)" % [w_iron, w_straw, w_iron],
			lost == [w_iron, w_iron, w_straw, 0.0, 0.0] and _dur(d) == 40.0)
	var m := 0
	var a1 := a.hp
	while a.hp == a1 and m < 1000:
		await physics_frame
		m += 1
	print("INFO Storm: second discharge %d ticks later" % m)
	_check("S at High Voltage 2 + Chain Lightning 2 the next discharge comes %.1f s later (%d ticks); the off-screen iron is untouched" % [slow, roundi(slow * 60.0)],
			absi(m - roundi(slow * 60.0)) <= 1 and e.hp == 120.0)
	_check("S Revision 28: that gap is 420 ticks (7.0 s; was 360)", absi(m - 420) <= 1, "%d" % m)
	# Both to 3: the period becomes STORM_FAST_PERIOD from the discharge after the one already counting down.
	await _take_to(&"high_voltage", 3)
	await _take_to(&"chain_lightning", 3)
	var fast := Tuning.STORM_FAST_PERIOD
	var a2 := a.hp
	var m2 := 0
	while is_instance_valid(a) and a.hp == a2 and m2 < 1000:
		await physics_frame
		m2 += 1
	var a3 := a.hp if is_instance_valid(a) else -1.0
	var m3 := 0
	while is_instance_valid(a) and a.hp == a3 and m3 < 1000:
		await physics_frame
		m3 += 1
	print("INFO Storm after both at 3: storm_period %.2f; discharge after %d ticks, then %d ticks" % [game.mods.storm_period(), m2, m3])
	_check("S with both at 3 the period is %.1f s (storm_period() %.2f) and the discharge after the next one comes %d ticks later" % [fast, game.mods.storm_period(), roundi(fast * 60.0)],
			is_equal_approx(game.mods.storm_period(), fast) and absi(m3 - roundi(fast * 60.0)) <= 1)
	_check("S Revision 28: with both at 3 the gap is 330 ticks (5.5 s; was 240)", absi(m3 - 330) <= 1, "%d" % m3)
	await _clear_field()


# ---- M/O: Melt and Overload -------------------------------------------------------------------------

func _melt_overload() -> void:
	print("---- M Melt: ice, then fire, spawned and hit in the same frame ----")
	for lv in [1, 2, 3]:
		await _fresh()
		await _take_to(&"melt", lv)
		var m: float = Tuning.CARDS[&"melt"]["values"][lv - 1]
		var st := _at(200)
		var ir := _at(400, &"iron")
		var sh := _at(600, &"shield")
		for e in [st, ir, sh]:
			e.hit(10.0, &"ice")
		var h := [st.hp, ir.hp, sh.hp]
		for e in [st, ir, sh]:
			e.hit(10.0, &"fire")
		var lost := [h[0] - st.hp, h[1] - ir.hp, h[2] - sh.hp]
		print("INFO Melt Lv %d: fire on chilled lost %s" % [lv, str(lost)])
		_check("M Melt Lv %d: the reaction deals +%.0f (straw 10 + %.0f), iron 0.2 of it, a standing shield 0 (O2 unchanged) but the ice and the Melt arrow each chip it (durability 30, Revision 15.1); the chill is used up, no burning" % [lv, m, m],
				lost[0] == 10.0 + m and _near(lost[1], 0.2 * (10.0 + m)) and lost[2] == 0.0 and not st.is_chilled() and not st.is_burning()
				and _dur(sh) == 30.0 and not sh.is_shield_burning() and not sh.is_chilled())
		await _clear_field()

	print("---- O Overload: A burning straw at (400, 300) struck by lightning; B straw at +R, C straw at -(R+1), iron at +R/2, standing shield at -R/2, slime at (400, 300 - 0.6R) ----")
	for lv in [1, 2, 3]:
		await _fresh()
		await _take_to(&"overload", lv)
		var dmg: float = Tuning.CARDS[&"overload"]["values"][lv - 1]
		var r: float = Tuning.CARDS[&"overload"]["range"][lv - 1]
		var a := _at(400, &"scarecrow", 300.0)
		a.hit(10.0, &"fire")
		var b := _at(400 + r, &"scarecrow", 300.0)
		var c := _at(400 - r - 1.0, &"scarecrow", 300.0)
		var ir := _at(400 + r / 2.0, &"iron", 300.0)
		var sh := _at(400 - r / 2.0, &"shield", 300.0)
		var sl := _at(400, &"slime", 300.0 - 0.6 * r)
		var a0 := a.hp
		var fx0 := _count("World/HitFx")
		a.hit(10.0, &"lightning")
		print("INFO Overload Lv %d (%.0f within %.0f px): A lost %.1f (burning %s), B %.1f, C %.1f, iron %.2f, shield standing %s body %.1f, slime %.1f, HitFx +%d" % [
			lv, dmg, r, a0 - a.hp, a.is_burning(), 40.0 - b.hp, 40.0 - c.hp, 120.0 - ir.hp, sh.is_shield_standing(), sh.hp, 50.0 - sl.hp, _count("World/HitFx") - fx0])
		_check("O Overload Lv %d: the struck enemy takes 10 + %.0f and stops burning; straw exactly %.0f px away and the slime take %.0f; straw %.0f px away nothing" % [lv, dmg, r, dmg, r + 1.0],
				a0 - a.hp == 10.0 + dmg and not a.is_burning() and 40.0 - b.hp == dmg and 50.0 - sl.hp == dmg and c.hp == 40.0)
		_check("O Overload Lv %d (Revision 14.7): iron takes exactly 50 %% (%.0f); a standing shield in the burst falls at once and its body HP is unchanged (40)" % [lv, dmg * 0.5],
				120.0 - ir.hp == dmg * 0.5 and not sh.is_shield_standing() and sh.hp == 40.0)
		_check("O Overload Lv %d: one burst is drawn in World/HitFx" % lv, _count("World/HitFx") - fx0 == 1)
		if lv == 1:
			var s2 := _at(900, &"shield", 300.0)
			s2.hit(10.0, &"fire")
			var nb := _at(930, &"scarecrow", 300.0)
			var s2hp := s2.hp
			s2.hit(10.0, &"lightning")
			_check("O Overload Lv 1: lightning on a burning standing shield bursts (the straw 30 px away takes the Lv 1 burst, %.0f) and the burst blows that shield off; its body takes 0" % dmg,
					40.0 - nb.hp == dmg and not s2.is_shield_standing() and s2.hp == s2hp)
			var cold := _at(1100, &"scarecrow", 300.0)
			var cold_nb := _at(1130, &"scarecrow", 300.0)
			cold.hit(10.0, &"lightning")
			_check("O Overload Lv 1: lightning on an enemy that is not burning does not burst", cold_nb.hp == 40.0 and cold.hp == 30.0)
		await _clear_field()


# ---- BR: Brittle (A10 run 8c, Revision 17.2, 17.8) ----------------------------------------------------

## One row of Brittle checks at the wall, spawned and hit in the same frame: chilled straw, frozen slime,
## chilled iron, chilled standing shield, and Melt (the plain +15 reaction) on a chilled straw.
## Returns [straw lightning, slime lightning, iron lightning, shield loss, shield durability, melt fire, first ice].
func _brittle_row(x0: float) -> Array:
	var st := _at(x0)
	var sl := _at(x0 + 60, &"slime")
	var ir := _at(x0 + 120, &"iron")
	var sh := _at(x0 + 180, &"shield")
	var mt := _at(x0 + 240)
	for e in [st, sl, ir, sh, mt]:
		e.hit(10.0, &"ice")
	var first_ice := 40.0 - st.hp
	var h := [st.hp, sl.hp, ir.hp, sh.hp, mt.hp]
	st.hit(10.0, &"lightning")
	sl.hit(10.0, &"lightning")
	ir.hit(10.0, &"lightning")
	sh.hit(10.0, &"lightning")
	mt.hit(10.0, &"fire")
	return [h[0] - st.hp, h[1] - sl.hp, h[2] - ir.hp, h[3] - sh.hp, _dur(sh), h[4] - mt.hp, first_ice]


func _brittle() -> void:
	print("---- BR Brittle: ice first (chills, or freezes the slime), then lightning (fire for Melt), at the wall ----")
	await _fresh()
	var z := _brittle_row(100)
	print("INFO Brittle Lv 0: lost %s" % str(z))
	_check("BR no Brittle: chilled straw 10, frozen slime 10 + 10, chilled iron 2 + 20, chilled shield 0 (durability 30), Melt 25: exactly the run-8b numbers (==)",
			z[0] == 10.0 and z[1] == 20.0 and z[2] == 22.0 and z[3] == 0.0 and z[4] == 30.0 and z[5] == 25.0 and z[6] == 10.0)
	await _clear_field()
	for lv in [1, 2, 3]:
		await _take_to(&"brittle", lv)
		var b: float = Tuning.CARDS[&"brittle"]["values"][lv - 1]
		var r := _brittle_row(100)
		print("INFO Brittle Lv %d (+%.0f %%): lost %s" % [lv, b * 100.0, str(r)])
		# Revision 24 (changed spec): from Lv 2 the frozen slime dies of its hit ((10 + 10) x 2.4 >= its 40 left) and
		# shatters: the chilled straw (60 px away, already hit) and the chilled iron (60 px, hit after) each take
		# SHATTER_DAMAGE x (1 + b) more; the shield (120 px) and the Melt straw (240 px) are out of its range.
		var sh_extra := Tuning.SHATTER_DAMAGE * (1.0 + b) if lv >= Tuning.SHATTER_FROM_BRITTLE else 0.0
		_check("BR Brittle Lv %d: the ice hit that chills is not boosted (10: the state before the hit); then a chilled straw takes 10 x %.2f, a frozen slime (10 + 10) x %.2f (twice the bonus), a chilled iron (2 + 20) x %.2f; plus a shatter of 10 x %.2f each from Lv 2" % [lv, 1.0 + b, 1.0 + 2.0 * b, 1.0 + b, 1.0 + b],
				r[6] == 10.0 and _near(r[0], 10.0 * (1.0 + b) + sh_extra) and _near(r[1], 20.0 * (1.0 + 2.0 * b)) and _near(r[2], 22.0 * (1.0 + b) + sh_extra))
		_check("BR Brittle Lv %d: a chilled standing shield still takes 0 and each arrow still chips 5 (durability 30); Melt on a chilled straw is (10 + 15) x %.2f (judged before the reaction ends the chill)" % [lv, 1.0 + b],
				r[3] == 0.0 and r[4] == 30.0 and _near(r[5], 25.0 * (1.0 + b)))
		await _clear_field()
	await _brittle_immune()
	# Brittle Lv 3 with the other damage sources: Chain Lightning (conduct_hit), Overload (overload_hit), Storm.
	var b3: float = Tuning.CARDS[&"brittle"]["values"][2]
	await _take(&"chain_lightning")
	await _take(&"overload")
	var a := _at(300, &"iron")
	var c := _at(360, &"iron")
	c.hit(10.0, &"ice")
	var c0 := c.hp
	a.hit(10.0, &"lightning")
	var chain_lost := c0 - c.hp
	var o := _at(700, &"scarecrow", 300.0)
	o.hit(10.0, &"fire")
	var nb := _at(730, &"scarecrow", 300.0)
	nb.hit(10.0, &"ice")
	var nb0 := nb.hp
	o.hit(10.0, &"lightning")
	var burst: float = Tuning.CARDS[&"overload"]["values"][0]
	print("INFO Brittle Lv 3 + Chain Lv 1 + Overload Lv 1: chained into a chilled iron %.4f; burst on a chilled straw %.4f" % [chain_lost, nb0 - nb.hp])
	# A10 run 8d (Revision 19.7, changed spec): the jump deals 20 x 0.7 (was 20) before Brittle.
	_check("BR Brittle Lv 3: a Chain Lightning jump into a chilled iron deals 20 x 0.7 x %.2f; an Overload burst on a chilled straw deals %.0f x %.2f" % [1.0 + b3, burst, 1.0 + b3],
			_near(chain_lost, 20.0 * Tuning.CHAIN_DECAY * (1.0 + b3)) and _near(nb0 - nb.hp, burst * (1.0 + b3)))
	await _clear_field()
	await _take_to(&"high_voltage", 3)
	await _take_to(&"chain_lightning", 3)
	await _take(&"storm")
	var ia := _at(300, &"iron")
	var ib := _at(600, &"iron")
	var n := 0
	while game.storm_left > 0.4 and n < 1000:
		await physics_frame
		n += 1
	ib.hit(0.0, &"ice")                       # chilled now; the discharge comes within 0.4 s (chill lasts 3 s)
	var ha := ia.hp
	var hb := ib.hp
	var m := 0
	while ia.hp == ha and m < 1000:
		await physics_frame
		m += 1
	var hv3: float = Tuning.CARDS[&"high_voltage"]["values"][2]
	print("INFO Brittle Lv 3 + Storm: plain iron lost %.4f, chilled iron lost %.4f" % [ha - ia.hp, hb - ib.hp])
	_check("BR Brittle Lv 3: a Storm discharge deals a plain iron 20 x %.1f and a chilled iron that x %.2f" % [hv3, 1.0 + b3],
			_near(ha - ia.hp, 20.0 * hv3) and _near(hb - ib.hp, 20.0 * hv3 * (1.0 + b3)))
	await _clear_field()


## A slime chilled during its freeze immunity (O4) takes Brittle's single bonus, not the frozen double.
func _brittle_immune() -> void:
	var b3: float = Tuning.CARDS[&"brittle"]["values"][2]
	var sl := _at(900, &"slime")
	sl.hit(0.0, &"ice")
	var n := 0
	while not sl.is_freeze_immune() and n < 1000:
		await physics_frame
		n += 1
	sl.hit(0.0, &"ice")                       # immune: chilled instead (O4)
	var chilled := sl.is_chilled() and not sl.is_frozen()
	var h := sl.hp
	sl.hit(10.0, &"lightning")
	var cond := Tuning.SLIME_CONDUCTION              # only Brittle is held here (no High Voltage)
	print("INFO Brittle Lv 3: slime chilled during immunity %s, lightning lost %.4f" % [chilled, h - sl.hp])
	_check("BR Brittle Lv 3: a slime chilled during its freeze immunity takes (10 + %.0f) x %.2f (the single bonus, not the frozen double)" % [cond, 1.0 + b3],
			chilled and _near(h - sl.hp, (10.0 + cond) * (1.0 + b3)))
	await _clear_field()


# ---- FN: Frost Nova (A10 run 8c, Revision 17.2, 17.8) -------------------------------------------------

func _frost_nova() -> void:
	print("---- FN Frost Nova: at the wall, A struck by ice at x 400; B straw at +R, C straw at -(R+1), D burning straw at +R/2, E burning standing shield at -R/2, F slime at +R/4, G slime frozen 30 ticks earlier at -R/4, I iron at +3R/4, K straw at +1.9R (within R of B only) ----")
	await _fresh()
	var a0 := _at(400)
	var b0 := _at(440)
	var fx0 := _count("World/HitFx")
	a0.hit(10.0, &"ice")
	_check("FN no Frost Nova: an ice hit chills only the enemy it hits; nothing is drawn in World/HitFx",
			a0.is_chilled() and not b0.is_chilled() and _count("World/HitFx") == fx0)
	await _clear_field()
	for lv in [1, 2, 3]:
		await _take_to(&"frost_nova", lv)
		var r: float = Tuning.CARDS[&"frost_nova"]["values"][lv - 1]
		var g := _at(400 - r / 4.0, &"slime")
		g.hit(0.0, &"ice")         # frozen first, alone on the field, so its own nova reaches no one
		await _ticks(30)
		var a := _at(400)
		var b := _at(400 + r)
		var c := _at(400 - r - 1.0)
		var d := _at(400 + r / 2.0)
		var e := _at(400 - r / 2.0, &"shield")
		var f := _at(400 + r / 4.0, &"slime")
		var ir := _at(400 + 3.0 * r / 4.0, &"iron")
		var k := _at(400 + 1.9 * r)
		d.hit(0.0, &"fire")
		e.hit(10.0, &"fire")
		var g_left: float = g.get("freeze_time_left")
		var hp0 := [b.hp, c.hp, d.hp, e.hp, f.hp, g.hp, ir.hp, k.hp]
		var e_dur := _dur(e)
		var fx1 := _count("World/HitFx")
		a.hit(10.0, &"ice")
		var hp1 := [b.hp, c.hp, d.hp, e.hp, f.hp, g.hp, ir.hp, k.hp]
		print("INFO Frost Nova Lv %d (R %.0f): B chilled %s, C %s, D burning %s chilled %s, E shield burning %s chilled %s durability %.3f -> %.3f, F frozen %s, G freeze %.4f -> %.4f, iron chilled %s, K %s, HitFx +%d" % [
			lv, r, b.is_chilled(), c.is_chilled(), d.is_burning(), d.is_chilled(), e.is_shield_burning(), e.is_chilled(),
			e_dur, _dur(e), f.is_frozen(), g_left, float(g.get("freeze_time_left")), ir.is_chilled(), k.is_chilled(), _count("World/HitFx") - fx1])
		_check("FN Frost Nova Lv %d: the straw exactly %.0f px away is chilled, the one %.0f px away is not; the iron is chilled; the slime freezes" % [lv, r, r + 1.0],
				b.is_chilled() and not c.is_chilled() and ir.is_chilled() and f.is_frozen() and not f.is_chilled())
		_check("FN Frost Nova Lv %d: a burning straw is put out and chilled; a burning standing shield is put out and chilled, its durability unchanged; a frozen slime keeps its remaining freeze" % lv,
				not d.is_burning() and d.is_chilled() and not e.is_shield_burning() and e.is_chilled() and _dur(e) == e_dur
				and float(g.get("freeze_time_left")) == g_left)
		_check("FN Frost Nova Lv %d: no neighbour loses HP; it does not chain (K, within R of B but not of A, stays unchilled); one ring is drawn in World/HitFx" % lv,
				hp0 == hp1 and not k.is_chilled() and _count("World/HitFx") - fx1 == 1)
		if lv == 3:
			var l := _at(1000)
			var l2 := _at(1015)
			var fx2 := _count("World/HitFx")
			l.hit(10.0, &"fire")
			l.hit(10.0, &"lightning")
			var no_nova := not l2.is_chilled() and _count("World/HitFx") == fx2
			var q := _at(1150)
			var q2 := _at(1170)
			q.hit(1000.0, &"ice")
			_check("FN Frost Nova: fire and lightning hits make no nova; a lethal ice hit still makes one (its neighbour 20 px away is chilled)",
					no_nova and q2.is_chilled())
		await _clear_field()


# ---- G: Thick Gate, Repairer --------------------------------------------------------------------------

func _gate_cards() -> void:
	print("---- G1 Thick Gate: one straw scarecrow at the wall for 60 ticks, gate damage on ----")
	for lv in [1, 2, 3]:
		await _fresh()
		await _take_to(&"thick_gate", lv)
		var f: float = Tuning.CARDS[&"thick_gate"]["values"][lv - 1]
		game.gate_damage_enabled = true
		var w := _at(1200)
		await _ticks(2)
		var g0 := game.gate_hp
		await _ticks(60)
		var lost := g0 - game.gate_hp
		print("INFO Thick Gate Lv %d: lost %.6f in 60 ticks (factor %.2f)" % [lv, lost, game.gate_damage_factor])
		_check("G1 Thick Gate Lv %d: the gate takes %.0f %% less: 5 x %.2f per second" % [lv, (1.0 - f) * 100.0, f],
				game.gate_damage_factor == f and _near(lost, Tuning.SCARECROW_GATE_DPS * f, 1e-3))
		w.hit(1000.0, &"none")
		await _clear_field()

	print("---- G2 Repairer: the gate brought down by a scarecrow at the wall for 300 ticks, then 60 ticks of repair ----")
	for lv in [1, 2, 3]:
		await _fresh()
		game.gate_damage_enabled = true
		var w := _at(1200)
		await _ticks(300)
		w.hit(1000.0, &"none")
		game.gate_damage_enabled = false
		await _ticks(2)
		var low := game.gate_hp
		await _take_to(&"repairer", lv)
		var rate: float = Tuning.CARDS[&"repairer"]["values"][lv - 1]
		await _ticks(1)                               # read on a physics_frame boundary, like the 60 below
		var g0 := game.gate_hp
		await _ticks(60)
		var gain := game.gate_hp - g0
		print("INFO Repairer Lv %d: gate %.4f after the damage, %.4f after the takes, +%.6f in 60 ticks" % [lv, low, g0, gain])
		_check("G2 Repairer Lv %d: the gate gains %.1f HP per second; the worker is drawn" % [lv, rate],
				_near(gain, rate, 1e-6) and game.get_node("World/CardFx").worker_shown())
		if lv == 3:
			var n := 0
			while game.gate_hp < Tuning.GATE_HP and n < 2000:
				await physics_frame
				n += 1
			await _ticks(30)
			_check("G2 Repairer: the gate stops at 100 (capped)", game.gate_hp == Tuning.GATE_HP)
		await _clear_field()


func _restart() -> void:
	print("---- R restart after cards: every card level back to 0 and every rule back to its no-card value ----")
	await _fresh()
	for id: StringName in [&"blaze", &"frost", &"high_voltage", &"repairer", &"melt"]:
		await _take(id)
	var had := game.card_levels.size()
	await _fresh()
	var st := _at(200)
	st.hit(10.0, &"fire")
	var ice := _at(300)
	ice.hit(10.0, &"ice")
	var ir := _at(500, &"iron")
	ir.hit(10.0, &"lightning")
	var sl := _at(700)
	sl.hit(10.0, &"lightning")
	_check("R after a restart (%d cards were held): no level, burn 4 s, chill 3 s, iron 2 + 20, straw lightning 10, no worker" % had,
			had == 5 and game.card_levels.is_empty() and st.burn_time_left == Tuning.BURN_DURATION
			and ice.chill_time_left == Tuning.CHILL_DURATION and ir.hp == 98.0 and sl.hp == 30.0
			and not game.get_node("World/CardFx").worker_shown())
	await _clear_field()
