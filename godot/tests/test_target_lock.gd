extends SceneTree
## A10 run 8c: the mouse target lock (CHANGE-BRIEF.md Revision 17.1, 17.8). Real InputEventMouseButton (and
## InputEventKey) events through Input.parse_input_event + Input.flush_buffered_events only.
## Reads (§4 plus the lock's read-only queries): each enemy's position, hp, enemy_type(), is_dead(),
## shield_durability; main's state, elapsed; the archer's marked_target, has_live_mark(), aim_target(),
## nearest_target(), position and its `fired` arrows (velocity, position); World/TargetMark's visible and
## position; get_tree().paused.
## Writes only setup values earlier tests also write (spawning_enabled, gate_damage_enabled) and calls
## start_mode(), spawn_scarecrow() and Scarecrow.hit() (public, as an arrow would).
## Player fixture (printed): the archer starts at x 640 and moves only in L4 (A held until x <= 420);
## clicks are given in world coordinates and converted to window coordinates with the root window's
## final transform (printed).
##   ./scripts/run-one.sh test_target_lock.gd 60   (also 30 and 144)

const MAIN := preload("res://game/main.tscn")
const WALL_Y := Tuning.SCARECROW_STOP_Y

var passed := 0
var failed := 0
var game: Game
var fired: Array = []         # [arrow direction, archer-to-what position at release] per arrow


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = MAIN.instantiate() as Game
	game.spawning_enabled = false
	game.gate_damage_enabled = false
	root.add_child(game)
	await _frames(2)
	game.archer.fired.connect(func(a: Arrow) -> void: fired.append(a.velocity.normalized()))
	print("FIXTURE window size %s, final transform %s, canvas transform %s; archer at x 640 unless stated" % [
		root.size, root.get_final_transform(), root.get_canvas_transform()])
	await _actions()
	await _pick()
	await _aim()
	await _cone()
	await _clears()
	await _ignored()
	await _no_clicks()
	await _encounter_2()
	game.queue_free()
	await _frames(2)
	print("RESULT test_target_lock: %d passed, %d failed" % [passed, failed])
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


func _key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


## A press and release of `button` at world point p (converted to window coordinates).
func _click(p: Vector2, button: MouseButton) -> void:
	var at := root.get_final_transform() * (root.get_canvas_transform() * p)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = button
		ev.pressed = pressed
		ev.position = at
		ev.global_position = at
		Input.parse_input_event(ev)
		Input.flush_buffered_events()


func _left(p: Vector2) -> void:
	_click(p, MOUSE_BUTTON_LEFT)


func _right(p: Vector2) -> void:
	_click(p, MOUSE_BUTTON_RIGHT)


func _fresh() -> void:
	paused = false
	game.start_mode(Game.Mode.ENDLESS)
	game.spawning_enabled = false
	game.gate_damage_enabled = false
	fired.clear()
	await _frames(1)


func _at(p: Vector2, type: StringName = &"scarecrow") -> Scarecrow:
	return game.spawn_scarecrow(p, type)


func _mark() -> Scarecrow:
	return game.archer.marked_target if game.archer.has_live_mark() else null


func _ring() -> Node2D:
	return game.get_node("World/TargetMark") as Node2D


# ---- L0 the input actions --------------------------------------------------------------------------------

func _actions() -> void:
	print("---- L0 input actions ----")
	var ok := true
	for pair in [["target_pick", MOUSE_BUTTON_LEFT], ["target_clear", MOUSE_BUTTON_RIGHT]]:
		var evs := InputMap.action_get_events(pair[0]) if InputMap.has_action(pair[0]) else []
		print("INFO %s: %s" % [pair[0], str(evs)])
		ok = ok and evs.size() == 1 and evs[0] is InputEventMouseButton and (evs[0] as InputEventMouseButton).button_index == pair[1]
	_check("L0 project.godot has target_pick (left mouse button) and target_clear (right mouse button)", ok)


# ---- L1-L2 which enemy a left click marks ------------------------------------------------------------------

func _pick() -> void:
	print("---- L1 a left click marks the enemy within 28 px of it; L2 the nearest of two ----")
	await _fresh()
	var e := _at(Vector2(400, 200))
	_left(e.global_position + Vector2(29.0, 0.0))
	var far := _mark()
	_left(e.global_position + Vector2(28.0, 0.0))
	var near := _mark()
	_check("L1 a click 29 px from the enemy marks nothing; one exactly 28 px away marks it", far == null and near == e,
			"29 px -> %s, 28 px -> %s" % [far, near])
	var a := _at(Vector2(600, 200))
	var b := _at(Vector2(630, 200))
	_left(Vector2(618, 200))
	_check("L2 a click 18 px from one enemy and 12 px from another marks the nearer one", _mark() == b)
	# The ring is placed in _process, so on a walking enemy it trails the physics position by up to one tick;
	# its placement is checked on an enemy at the wall, where nothing moves it.
	var w := _at(Vector2(1100, WALL_Y), &"iron")
	_left(w.global_position)
	await _frames(2)                          # process_frame comes before _process: two frames to see the ring
	var ring := _ring()
	_check("L7 World/TargetMark is shown exactly on the marked enemy (at the wall) and sits before World/SteeringDebug, which stays last",
			_mark() == w and ring.visible and ring.global_position == w.global_position
			and game.world.get_child(game.world.get_child_count() - 1).name == &"SteeringDebug",
			"visible %s at %s, enemy at %s" % [ring.visible, ring.global_position, w.global_position])
	_right(Vector2(10, 10))
	await _frames(2)
	_check("L7 after the mark is cleared the ring is hidden", not ring.visible and _mark() == null)
	a.hit(1000.0, &"none")


# ---- L3 the next draw aims at the mark ----------------------------------------------------------------------

## A at (640, 300) is the nearest; B at (800, 200) is farther but in the cone. Waits 70 ticks (the first
## arrow has landed, the second has not). Returns [A hp, B hp, first arrow's direction, directions to A and B].
func _shoot_layout(mark_b: bool) -> Array:
	await _fresh()
	var a := _at(Vector2(640, 300))
	var b := _at(Vector2(800, 200))
	if mark_b:
		_left(b.global_position)
	var from := game.archer.global_position + Vector2(0, -24)
	await _ticks(70)
	var first: Vector2 = fired[0] if not fired.is_empty() else Vector2.ZERO
	return [a.hp, b.hp, first, (a.global_position - from).normalized(), (b.global_position - from).normalized(), a, b]


func _aim() -> void:
	print("---- L3 nearest A at (640, 300), B at (800, 200); without and with a mark on B ----")
	var plain := await _shoot_layout(false)
	print("INFO no mark: A %.1f, B %.1f" % [plain[0], plain[1]])
	# A10 run 8d (Revision 19.1, name only): was "without a mark the archer shoots the nearest enemy"; A is
	# straight above the archer, so a straight shot hits it.
	_check("L3 without a mark the archer shoots straight up: A, straight above it, is hit, B untouched", plain[0] < 40.0 and plain[1] == 40.0)
	var marked := await _shoot_layout(true)
	print("INFO B marked: A %.1f, B %.1f, first arrow %s" % [marked[0], marked[1], marked[2]])
	_check("L3 with B marked the next draw takes B although A is nearer (B hit, A untouched)",
			marked[0] == 40.0 and marked[1] < 40.0 and game.archer.marked_target == marked[6])


# ---- L4 outside the cone: the nearest; back in the cone: the mark ------------------------------------------

func _cone() -> void:
	print("---- L4 at the wall: A straw at 640, M iron at 470 (marked), C straw at 400; archer walks left with A held ----")
	await _fresh()
	var a := _at(Vector2(640, WALL_Y))
	var m := _at(Vector2(470, WALL_Y), &"iron")
	var c := _at(Vector2(400, WALL_Y))
	_left(m.global_position)
	var out_aim := game.archer.aim_target()
	# A10 run 8d (Revision 19.1, Q1; changed spec): was out_aim == a == nearest_target(); with the mark outside the
	# cone aim_target() is now null and the archer shoots straight up.
	var out_ok := game.archer.marked_target == m and out_aim == null
	_key(KEY_A, true)
	var n := 0
	while game.archer.position.x > 420.0 and n < 240:
		await physics_frame
		n += 1
	_key(KEY_A, false)
	var x := game.archer.position.x
	var in_aim := game.archer.aim_target()
	var nearest := game.archer.nearest_target()
	print("FIXTURE L4 the archer held A for %d ticks and stopped at x %.1f" % [n, x])
	_check("L4 a mark outside the 120 degree cone stays set but aim_target() is null (the archer shoots straight up, Revision 19.1)", out_ok)
	_check("L4 once the mark is inside the cone the archer aims at it again (M), though C is nearer",
			in_aim == m and nearest == c and game.archer.marked_target == m, "aim %s nearest %s" % [in_aim, nearest])


# ---- L5 every way the mark clears ------------------------------------------------------------------------

func _clears() -> void:
	print("---- L5 the mark clears: right click, left click on empty ground, death, restart, end of run ----")
	await _fresh()
	var e := _at(Vector2(300, 150))
	_left(e.global_position)
	var had := _mark() == e
	_right(Vector2(900, 400))
	_check("L5 a right click (anywhere) clears the mark", had and game.archer.marked_target == null)
	_left(e.global_position)
	had = _mark() == e
	_left(Vector2(1000, 100))
	_check("L5 a left click on empty ground clears the mark", had and game.archer.marked_target == null)
	_left(e.global_position)
	had = _mark() == e
	e.hit(1000.0, &"none")
	_check("L5 the marked enemy's death clears the mark in the same call", had and game.archer.marked_target == null)
	var f := _at(Vector2(500, 150))
	_left(f.global_position)
	had = _mark() == f
	game.start_mode(Game.Mode.ENDLESS)
	_check("L5 a restart (start_mode / reset) clears the mark", had and game.archer.marked_target == null)
	game.spawning_enabled = false
	var g := _at(Vector2(300, 150))
	_left(g.global_position)
	had = _mark() == g
	for i in 10:
		_at(Vector2(700 + 30 * i, WALL_Y), &"iron")
	game.gate_damage_enabled = true
	var k := 0
	while game.state == Game.State.PLAYING and k < 600:
		await physics_frame
		k += 1
	await _frames(2)
	_check("L5 the end of the run clears the mark and hides the ring (LOST after %d ticks)" % k,
			had and game.state == Game.State.LOST and game.archer.marked_target == null and not _ring().visible)
	_left(g.global_position)
	_check("L6 after the run ended a left click on an enemy marks nothing", game.archer.marked_target == null)


# ---- L6 clicks while paused ------------------------------------------------------------------------------

func _ignored() -> void:
	print("---- L6 P pauses; clicks change nothing; P resumes ----")
	await _fresh()
	var e := _at(Vector2(300, 150))
	var f := _at(Vector2(900, 150))
	_left(e.global_position)
	_key(KEY_P, true)
	_key(KEY_P, false)
	var was_paused := paused
	_right(Vector2(600, 300))
	_left(f.global_position)
	var during := game.archer.marked_target
	_key(KEY_P, true)
	_key(KEY_P, false)
	_check("L6 while paused a right click and a left click on another enemy change nothing (the mark stays on the first)",
			was_paused and during == e and not paused)
	_left(f.global_position)
	_check("L6 after resuming, a left click marks again", _mark() == f)


# ---- L8 no clicks: exactly the nearest --------------------------------------------------------------------

func _no_clicks() -> void:
	print("---- L8 five walking enemies, no clicks, 180 ticks ----")
	await _fresh()
	for i in 5:
		_at(Vector2(200 + 220 * i, 60 + 40 * i), [&"scarecrow", &"iron", &"slime", &"shield", &"scarecrow"][i])
	# A10 run 8d (Revision 19.1, Q1; changed spec): was "aim_target() is nearest_target() on every tick (keyboard-only
	# play unchanged)". Keyboard-only play now shoots straight up: aim_target() is null on every tick and every arrow
	# flies (0, -900).
	var same := true
	for t in 180:
		await physics_frame
		same = same and game.archer.aim_target() == null
	var straight := not fired.is_empty()
	for v: Vector2 in fired:
		straight = straight and v == Vector2.UP
	print("INFO L8 %d arrows in 180 ticks" % fired.size())
	_check("L8 with no click, aim_target() is null on every tick and every arrow flies straight up (Revision 19.1)",
			same and straight and game.archer.marked_target == null)


# ---- L9 Encounter 2 with a mark --------------------------------------------------------------------------

func _encounter_2() -> void:
	print("---- L9 Encounter 2 (seed 2), archer at 640: mark the left shield at 3 s, then 180 ticks ----")
	paused = false
	game.gate_damage_enabled = false
	game.spawning_enabled = true
	game.start_mode(Game.Mode.ENCOUNTER_2)
	while game.elapsed < 3.0:
		await physics_frame
	var shield: Scarecrow = null
	var iron: Scarecrow = null
	for c in game.enemies.get_children():
		var s := c as Scarecrow
		if s == null:
			continue
		if s.enemy_type() == &"iron":
			iron = s
		elif s.enemy_type() == &"shield" and (shield == null or s.position.x < shield.position.x):
			shield = s
	_left(shield.global_position)
	var nearest_is_iron := game.archer.nearest_target() == iron
	# Revision 17.8: a shot already being drawn at the click keeps its target (the iron); that one arrow is
	# not counted. Arrows shot at the iron before the click may still be in the air: the iron's HP is read
	# 60 ticks after the click, once they have landed, and must not change after that.
	var drawing := game.archer.shot_armed
	fired.clear()
	var acc := {"shots": 0, "skip": 1 if drawing else 0, "ok": true, "worst": 0.0}   # lambdas capture locals by value
	var watch := func(a: Arrow) -> void:
		if acc["skip"] > 0:
			acc["skip"] -= 1
			return
		acc["shots"] += 1
		var to := (shield.global_position - (game.archer.global_position + Vector2(0, -24))).normalized()
		var off := absf(rad_to_deg(a.velocity.angle_to(to)))
		acc["worst"] = maxf(acc["worst"], off)
		acc["ok"] = acc["ok"] and off < 1.0
	game.archer.fired.connect(watch)
	await _ticks(60)
	var iron_hp := iron.hp
	await _ticks(120)
	game.archer.fired.disconnect(watch)
	print("INFO L9 a draw was in progress at the click: %s; shield at %s (durability %.1f), iron at %s (hp %.1f at +60 ticks, %.1f at +180); %d arrows after it, worst aim %.4f deg off the shield" % [
		drawing, shield.position, float(shield.get("shield_durability")), iron.position, iron_hp, iron.hp, acc["shots"], acc["worst"]])
	_check("L9 Encounter 2: the iron is the nearest, yet with the left shield marked every new draw is aimed at the shield and the iron takes nothing more",
			nearest_is_iron and acc["shots"] >= 3 and acc["ok"] and iron.hp == iron_hp)
