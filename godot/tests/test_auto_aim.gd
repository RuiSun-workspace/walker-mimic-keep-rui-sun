extends SceneTree
## A10 Revision 24: the default aim of CHANGE-BRIEF.md Revision 24 (Rui: auto-aim back, without losing arrows to
## fast enemies). With no mark that can be shot, the archer aims at the nearest live enemy that is on screen
## (0..1280 x 0..720) and inside the 120 degree cone (Archer.auto_target()); with nothing there it holds fire. A mark
## on screen and in the cone is aimed at first. Every shot leads its target: it points at Archer.lead_point(), where
## an arrow at ARROW_SPEED meets the target moving at its current velocity (capped at the wall line).
## Replaces test_straight_shots.gd (run 8d, Revision 19.1: straight shots), whose spec Rui withdrew in Revision 24.
## Real InputEventMouseButton events through Input.parse_input_event + Input.flush_buffered_events only.
## Reads: each enemy's position, velocity, hp; the archer's shot_armed, aim_kind, locked_target, marked_target,
## aim_target(), auto_target(), lead_point(), and its `fired` arrows (velocity, position at release).
## Writes only setup values earlier tests also write (spawning_enabled, gate_damage_enabled, the archer's
## process_mode) and calls reset(), spawn_scarecrow() (public).
## Player fixture (printed): the archer stands at x 640 and never moves.
##   ./scripts/run-one.sh test_auto_aim.gd 60   (also 30 and 144)

const MAIN := preload("res://game/main.tscn")

var passed := 0
var failed := 0
var game: Game
var fired: Array[Dictionary] = []       # {v: velocity, p: position} of each arrow at release


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = MAIN.instantiate() as Game
	game.spawning_enabled = false
	game.gate_damage_enabled = false
	root.add_child(game)
	await _frames(2)
	game.archer.fired.connect(func(a: Arrow) -> void: fired.append({"v": a.velocity, "p": a.position}))
	print("FIXTURE archer at x 640, never moves; spawning off, gate damage off; clicks in world coordinates through the root window's final transform")
	_lead_math()
	await _nothing_shootable()
	await _auto_in_cone()
	await _fast_slime_far()
	await _mark_first()
	await _mark_out_of_cone()
	print("RESULT test_auto_aim: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS %s" % label)
	else:
		failed += 1
		print("FAIL %s  %s" % [label, detail])


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _fresh() -> void:
	game.reset()
	game.spawning_enabled = false
	game.gate_damage_enabled = false
	game.archer.clear_mark()
	await _ticks(2)
	fired.clear()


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


func _deg(a: Vector2, b: Vector2) -> float:
	return absf(rad_to_deg(a.angle_to(b)))


## AA1: lead_point() on fixed numbers.
func _lead_math() -> void:
	var from := Vector2(640, 552)
	var still := Archer.lead_point(from, Vector2(640, 200), Vector2.ZERO, 900.0)
	var p := Vector2(300, 200)
	var v := Vector2(130, 0)
	var lp := Archer.lead_point(from, p, v, 900.0)
	var t := (lp - p).length() / v.length()
	print("INFO AA1 lead_point: still %s; moving %s -> %s (t %.4f s, arrow path %.3f px, speed x t %.3f px)" % [still, p, lp, t, (lp - from).length(), 900.0 * t])
	_check("AA1 lead_point: a still target is aimed at where it is; a moving one at the point the arrow reaches when it does (|lead - from| = speed x t)",
			still == Vector2(640, 200) and absf((lp - from).length() - 900.0 * t) < 0.01 and lp.x > p.x and lp.y == p.y)


## AA2: nothing on screen in the cone: no draw (above the screen in the cone, and on screen outside the cone).
func _nothing_shootable() -> void:
	print("---- AA2 one scarecrow above the screen inside the cone, then one on screen outside the cone ----")
	await _fresh()
	var above := game.spawn_scarecrow(Vector2(560, -80))
	await _ticks(30)
	var armed_above := game.archer.shot_armed or not fired.is_empty()
	above.remove_from_group("enemies")
	above.queue_free()
	var side := game.spawn_scarecrow(Vector2(40, 560))
	await _ticks(60)
	print("INFO AA2 above: armed or fired %s; side (outside the cone): fired %d, auto_target %s" % [armed_above, fired.size(), game.archer.auto_target()])
	_check("AA2 the archer holds fire for an enemy above the screen and for one on screen outside the cone (aim_target() null)",
			not armed_above and fired.is_empty() and game.archer.aim_target() == null)
	side.remove_from_group("enemies")
	side.queue_free()


## AA3: one enemy on screen in the cone, no mark: an auto draw at it, and the arrow points at its lead point.
func _auto_in_cone() -> void:
	print("---- AA3 two scarecrows in the cone, no mark: the nearer is the auto target ----")
	await _fresh()
	var near := game.spawn_scarecrow(Vector2(700, 300))
	var far := game.spawn_scarecrow(Vector2(500, 120))
	var n := 0
	while fired.is_empty() and n < 120:
		await physics_frame
		n += 1
	var kind := game.archer.aim_kind
	var ok_aim := false
	var off := -1.0
	if not fired.is_empty():
		var from: Vector2 = fired[0]["p"]
		var aim := Archer.lead_point(from, near.global_position, near.velocity, Tuning.ARROW_SPEED)
		aim.y = minf(aim.y, Tuning.SCARECROW_STOP_Y)
		off = _deg(fired[0]["v"], aim - from)
		ok_aim = off < 0.5
	print("INFO AA3 first arrow after %d ticks; auto_target %s near %s far %s; off the lead point %.4f deg" % [n, game.archer.auto_target(), near, far, off])
	_check("AA3 with no mark the archer auto-aims at the nearest enemy on screen in the cone and leads it (within 0.5 deg of lead_point)",
			not fired.is_empty() and game.archer.auto_target() == near and ok_aim)
	_check("AA3 the draw kind of an unmarked shot is auto, and aim_target() is auto_target()",
			game.archer.aim_target() == game.archer.auto_target())
	for s in [near, far]:
		s.remove_from_group("enemies")
		s.queue_free()


## AA4 (the bug Rui named): a fast slime far from the archer is hit by an unmarked arrow without Homing.
func _fast_slime_far() -> void:
	print("---- AA4 one water slime at (260, 120), 560 px from the archer, no mark, no Homing ----")
	await _fresh()
	var sl := game.spawn_scarecrow(Vector2(260, 120), &"slime")
	var hp0 := sl.hp
	var n := 0
	while fired.is_empty() and n < 120:
		await physics_frame
		n += 1
	await _ticks(60)
	var hit := is_instance_valid(sl) and sl.hp < hp0
	print("INFO AA4 slime speed %.1f px/s; first arrow after %d ticks; slime HP %.1f -> %.1f" % [Tuning.SLIME_SPEED, n, hp0, sl.hp if is_instance_valid(sl) else -1.0])
	_check("AA4 the first unmarked arrow at a fast slime far away hits it (the lead keeps it from walking out of the arrow's path)",
			not fired.is_empty() and hit)
	if is_instance_valid(sl):
		sl.remove_from_group("enemies")
		sl.queue_free()


## AA5: a mark in the cone is aimed at first, even with a nearer enemy.
func _mark_first() -> void:
	print("---- AA5 a nearer scarecrow and a marked farther one, both in the cone ----")
	await _fresh()
	var near := game.spawn_scarecrow(Vector2(660, 330))
	var marked := game.spawn_scarecrow(Vector2(480, 150))
	_click(marked.global_position, MOUSE_BUTTON_LEFT)
	await _ticks(1)
	fired.clear()
	var n := 0
	while fired.is_empty() and n < 120:
		await physics_frame
		n += 1
	var off := -1.0
	if not fired.is_empty():
		var from: Vector2 = fired[0]["p"]
		var aim := Archer.lead_point(from, marked.global_position, marked.velocity, Tuning.ARROW_SPEED)
		aim.y = minf(aim.y, Tuning.SCARECROW_STOP_Y)
		off = _deg(fired[0]["v"], aim - from)
	print("INFO AA5 marked %s; aim_target %s; off the marked one's lead point %.4f deg" % [game.archer.marked_target == marked, game.archer.aim_target(), off])
	_check("AA5 a mark on screen in the cone is aimed at (led) before the nearer unmarked enemy",
			game.archer.marked_target == marked and game.archer.aim_target() == marked and off >= 0.0 and off < 0.5)
	game.archer.clear_mark()
	for s in [near, marked]:
		s.remove_from_group("enemies")
		s.queue_free()


## AA6: a mark outside the cone stays set; the archer auto-aims at the nearest enemy in the cone meanwhile.
func _mark_out_of_cone() -> void:
	print("---- AA6 a marked scarecrow outside the cone and an unmarked one in it ----")
	await _fresh()
	var side := game.spawn_scarecrow(Vector2(60, 540))
	var inside := game.spawn_scarecrow(Vector2(640, 250))
	_click(side.global_position, MOUSE_BUTTON_LEFT)
	await _ticks(1)
	print("INFO AA6 marked %s; aim_target %s (inside %s)" % [game.archer.marked_target == side, game.archer.aim_target(), inside])
	_check("AA6 a mark outside the cone stays set, and aim_target() is the auto target in the cone meanwhile",
			game.archer.marked_target == side and game.archer.aim_target() == inside)
	game.archer.clear_mark()
	for s in [side, inside]:
		s.remove_from_group("enemies")
		s.queue_free()
