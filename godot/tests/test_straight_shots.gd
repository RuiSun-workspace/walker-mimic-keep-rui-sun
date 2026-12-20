extends SceneTree
## A10 run 8d: the default aim of CHANGE-BRIEF.md Revision 19.1 and 19.13 (plan Q1-Q3): with no mark that can
## be shot the archer draws while any live enemy is on screen (0..1280 x 0..720, inclusive) and fires straight
## up; a mark inside the screen and the 120 degree cone is aimed at; a straight draw is cancelled during its
## startup once no live enemy is on screen; a draw in progress keeps its kind. (Multishot's fan around the shot
## direction and Homing's choice are checked with the cards in test_card_effects, A2 and A3.)
## Real InputEventMouseButton events through Input.parse_input_event + Input.flush_buffered_events only.
## Reads (§4 plus the archer's read-only queries): each enemy's position, hp; the archer's shot_armed,
## aim_kind, locked_target, marked_target, aim_target(), column_target(), enemy_on_screen(), its AnimationTree
## playback's current node, and its `fired` arrows (velocity).
## Writes only setup values earlier tests also write (spawning_enabled, gate_damage_enabled, the archer's
## process_mode) and calls reset(), spawn_scarecrow() and Scarecrow.hit() (public, as an arrow would).
## Player fixture (printed): the archer stands at x 640 and never moves.
##   ./scripts/run-one.sh test_straight_shots.gd 60   (also 30 and 144)

const MAIN := preload("res://game/main.tscn")
const UP := Vector2(0.0, -Tuning.ARROW_SPEED)

var passed := 0
var failed := 0
var game: Game
var fired: Array[Vector2] = []        # each arrow's velocity at release


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = MAIN.instantiate() as Game
	game.spawning_enabled = false
	game.gate_damage_enabled = false
	root.add_child(game)
	await _frames(2)
	game.archer.fired.connect(func(a: Arrow) -> void: fired.append(a.velocity))
	print("FIXTURE archer at x 640, never moves; spawning off, gate damage off; clicks in world coordinates through the root window's final transform")
	await _nothing_on_screen()
	await _enters_screen()
	await _mark_in_cone()
	await _mark_out_of_cone()
	await _cancel_when_none_left()
	await _kind_kept()
	await _column()
	game.queue_free()
	await _frames(2)
	print("RESULT test_straight_shots: %d passed, %d failed" % [passed, failed])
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


func _fresh() -> void:
	game.reset()
	game.spawning_enabled = false
	fired.clear()
	await _ticks(2)


func _at(p: Vector2) -> Scarecrow:
	return game.spawn_scarecrow(p)


# ---- S1 nothing on screen ----------------------------------------------------------------------------------

func _nothing_on_screen() -> void:
	print("---- S1 no enemy for 60 ticks, then one enemy above the screen (x 900, y -100) for 60 ticks ----")
	await _fresh()
	var armed := false
	for t in 60:
		await physics_frame
		armed = armed or game.archer.shot_armed
	var e := _at(Vector2(900, -100))
	for t in 60:
		await physics_frame
		armed = armed or game.archer.shot_armed
	print("INFO S1 enemy y after 60 ticks %.2f" % e.position.y)
	_check("S1 with no enemy on screen the archer never draws and fires nothing (none at all, then one above the screen at y < 0)",
			not armed and fired.is_empty() and e.position.y < 0.0 and not game.archer.enemy_on_screen())
	e.hit(1000.0, &"none")


# ---- S2-S3 an enemy walks onto the screen ------------------------------------------------------------------

func _enters_screen() -> void:
	print("---- S2 a straw scarecrow from (900, -60) walks down; the archer at 640 ----")
	await _fresh()
	var e := _at(Vector2(900, -60))
	var first_on := -1
	var first_draw := -1
	var kind_ok := true
	var t := 0
	while t < 200 and first_draw < 0:
		await physics_frame
		t += 1
		if first_on < 0 and e.position.y >= 0.0:
			first_on = t
		if game.archer.shot_armed:
			first_draw = t
			kind_ok = game.archer.aim_kind == &"up" and game.archer.locked_target == null and game.archer.aim_target() == null
	print("INFO S2 first tick on screen %d, first draw %d" % [first_on, first_draw])
	_check("S2 the first draw starts on the tick the enemy is first on screen (y >= 0), not before (Revision 19.1)",
			first_on > 0 and first_draw == first_on)
	_check("S2 that draw is a straight one: aim_kind &\"up\", no locked target, aim_target() null (no mark)", kind_ok)
	while fired.is_empty() and t < 400:
		await physics_frame
		t += 1
	var v: Vector2 = fired[0] if not fired.is_empty() else Vector2.ZERO
	await _ticks(60)
	print("INFO S3 arrow velocity %s, released at tick %d; enemy HP %.1f" % [v, t, e.hp])
	_check("S3 the arrow flies straight up at full speed, (0, -900) exactly, and misses the enemy 260 px to the side (HP 40)",
			v == UP and e.hp == 40.0)
	e.hit(1000.0, &"none")


# ---- S4-S5 the mark ------------------------------------------------------------------------------------------

func _mark_in_cone() -> void:
	print("---- S4 a straw scarecrow at (760, 300) marked before the first draw ----")
	await _fresh()
	var e := _at(Vector2(760, 300))
	_click(e.global_position, MOUSE_BUTTON_LEFT)
	var t := 0
	while not game.archer.shot_armed and t < 60:
		await physics_frame
		t += 1
	var kind := game.archer.aim_kind
	var locked := game.archer.locked_target
	var from := game.archer.global_position + Archer.RELEASE_OFFSET
	var to_e := Vector2.ZERO
	while fired.is_empty() and t < 120:
		to_e = e.global_position - from        # the enemy's position before the release tick moves it
		await physics_frame
		t += 1
	var v: Vector2 = fired[0] if not fired.is_empty() else Vector2.ZERO
	var off := absf(rad_to_deg(v.angle_to(to_e))) if v != Vector2.ZERO else 999.0
	await _ticks(40)
	print("INFO S4 draw kind %s, locked on it %s; arrow %.4f deg off the enemy; enemy HP %.1f" % [kind, locked == e, off, e.hp])
	_check("S4 with a mark in the screen and the cone the draw is a mark draw (aim_kind &\"mark\", locked on it) and the arrow is aimed at it and hits it",
			kind == &"mark" and locked == e and off < 1.0 and e.hp < 40.0)
	_click(Vector2(10, 10), MOUSE_BUTTON_RIGHT)
	if is_instance_valid(e):
		e.hit(1000.0, &"none")


func _mark_out_of_cone() -> void:
	print("---- S5 M at (100, 520) marked (outside the cone), B at (900, 200) ----")
	await _fresh()
	var m := _at(Vector2(100, 520))
	var b := _at(Vector2(900, 200))
	_click(m.global_position, MOUSE_BUTTON_LEFT)
	var t := 0
	while not game.archer.shot_armed and t < 60:
		await physics_frame
		t += 1
	var kind := game.archer.aim_kind
	var aim := game.archer.aim_target()
	while fired.is_empty() and t < 120:
		await physics_frame
		t += 1
	var v: Vector2 = fired[0] if not fired.is_empty() else Vector2.ZERO
	print("INFO S5 mark kept %s, aim_target %s, draw kind %s, arrow %s" % [game.archer.marked_target == m, aim, kind, v])
	_check("S5 a mark outside the cone stays set, aim_target() is null and the archer fires straight up (0, -900)",
			game.archer.marked_target == m and aim == null and kind == &"up" and v == UP)
	_click(Vector2(10, 10), MOUSE_BUTTON_RIGHT)
	b.hit(1000.0, &"none")
	m.hit(1000.0, &"none")


# ---- S6 a straight draw is cancelled when no enemy is left -------------------------------------------------

func _cancel_when_none_left() -> void:
	print("---- S6 the only enemy, at (900, 300), dies 5 ticks into a straight draw ----")
	await _fresh()
	var e := _at(Vector2(900, 300))
	var t := 0
	while not game.archer.shot_armed and t < 60:
		await physics_frame
		t += 1
	await _ticks(5)
	var armed_before := game.archer.shot_armed and game.archer.aim_kind == &"up"
	e.hit(1000.0, &"none")
	await physics_frame
	var cancelled := not game.archer.shot_armed and game.archer.aim_kind == &"" and game.archer.locked_target == null
	var pb := game.archer.get_node("AnimationTree").get("parameters/playback") as AnimationNodeStateMachinePlayback
	var node := String(pb.get_current_node())
	var redraw := false
	for k in 40:
		await physics_frame
		redraw = redraw or game.archer.shot_armed
	print("INFO S6 armed before %s, cancelled %s, node %s, redraw %s, arrows %d" % [armed_before, cancelled, node, redraw, fired.size()])
	_check("S6 (plan Q2) a straight draw whose last on-screen enemy dies during startup is cancelled on the next tick (back to idle), no arrow, no new draw",
			armed_before and cancelled and node == "idle" and not redraw and fired.is_empty())


# ---- S7 a draw keeps its kind --------------------------------------------------------------------------------

func _kind_kept() -> void:
	print("---- S7 a straight draw with B at (900, 200); 5 ticks in, A (700, 300) is marked; the next draw ----")
	await _fresh()
	var b := _at(Vector2(900, 200))
	var a := _at(Vector2(700, 300))
	var t := 0
	while not game.archer.shot_armed and t < 60:
		await physics_frame
		t += 1
	var first_kind := game.archer.aim_kind
	await _ticks(5)
	_click(a.global_position, MOUSE_BUTTON_LEFT)
	while fired.is_empty() and t < 120:
		await physics_frame
		t += 1
	var first: Vector2 = fired[0] if not fired.is_empty() else Vector2.ZERO
	var second_kind := &""
	while second_kind == &"" and t < 200:
		await physics_frame
		t += 1
		if game.archer.shot_armed:
			second_kind = game.archer.aim_kind
	print("INFO S7 first draw %s, first arrow %s, second draw %s" % [first_kind, first, second_kind])
	_check("S7 a straight draw in progress when a mark is made keeps its kind (its arrow flies straight up); the next draw takes the mark (Revision 17.8)",
			first_kind == &"up" and first == UP and second_kind == &"mark")
	_click(Vector2(10, 10), MOUSE_BUTTON_RIGHT)
	a.hit(1000.0, &"none")
	b.hit(1000.0, &"none")


# ---- S8 column_target() ---------------------------------------------------------------------------------------

func _column() -> void:
	print("---- S8 column_target(), archer disabled: A (660, 300), B (640, 450), C (700, 500), D (614, 200) ----")
	await _fresh()
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	var a := _at(Vector2(660, 300))
	var b := _at(Vector2(640, 450))
	var c := _at(Vector2(700, 500))
	var d := _at(Vector2(614, 200))
	var first := game.archer.column_target()
	b.hit(1000.0, &"none")
	var second := game.archer.column_target()
	a.hit(1000.0, &"none")
	var third := game.archer.column_target()
	d.hit(1000.0, &"none")
	var none := game.archer.column_target()
	_check("S8 column_target() is the live enemy with the largest y within its hit radius (26 px) of the archer's x: B, then A, then D (26 px away, inclusive), never C (60 px), then null",
			first == b and second == a and third == d and none == null)
	c.hit(1000.0, &"none")
	game.archer.process_mode = Node.PROCESS_MODE_INHERIT
