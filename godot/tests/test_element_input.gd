extends SceneTree
## A10 run 1: the Space element switch through real InputEventKey events (CHANGE-BRIEF.md §2.1, §2.7
## stand-in, §10.5 #1/#3). Reads only the archer's current_element, each fired arrow's element and its
## sprite's modulate (how it looks), the HUD element display, main's state, and a scarecrow's statuses.
## A10 run 7 (Revision 10.1): the run-1 HUD/Element label became HUD/ElementDisk. The five checks that
## read the label read the disk under the same rule: it follows each press, shows the element's colour
## (its rim_color()), and has a readable name ("Arrow element: Fire/Lightning/Ice"). Count unchanged.
## Player fixtures (printed): the archer stands at x 640 unless stated; key presses as printed.
##   ./scripts/run-test.sh test_element_input.gd 30   (also 60 and 144)

const MAIN := preload("res://game/main.tscn")
const MAX_TICKS := 240

var passed := 0
var failed := 0
var game: Game
var disk: Control             # HUD/ElementDisk (element_disk.gd, no class_name)
const NAMES := {&"fire": "Fire", &"lightning": "Lightning", &"ice": "Ice"}
var shots: Array = []          # one {element, current, modulate} per fired arrow, recorded in the signal


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = MAIN.instantiate() as Game
	game.spawning_enabled = false
	root.add_child(game)
	await process_frame
	disk = game.get_node("HUD/ElementDisk") as Control
	game.archer.fired.connect(func(a: Arrow) -> void:
		shots.append({"element": a.element, "current": game.archer.current_element,
			"modulate": (a.get_node("Sprite") as Sprite2D).modulate}))

	_probe_accessibility()
	await _start_and_cycle()
	await _release_time_element()
	await _no_switch_while_paused()
	await _no_switch_after_loss()

	print("RESULT test_element_input: %d passed, %d failed" % [passed, failed])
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


func _tap(code: Key) -> void:
	_key(code, true)
	_key(code, false)


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _fresh() -> void:
	_key(KEY_A, false)
	_key(KEY_D, false)
	paused = false
	game.spawning_enabled = false
	game.reset()
	game.archer.process_mode = Node.PROCESS_MODE_INHERIT
	shots.clear()
	await process_frame
	await physics_frame


func _label_ok(e: StringName) -> bool:
	return disk.shown_element == e and disk.rim_color() == Tuning.ELEMENT_COLORS[e] \
		and str(disk.get("accessibility_name")) == "Arrow element: %s" % NAMES[e]


func _disk_text() -> String:
	return "%s / %s" % [disk.shown_element, disk.get("accessibility_name")]


func _probe_accessibility() -> void:
	var has := false
	for p in ClassDB.class_get_property_list("Control"):
		if p["name"] == "accessibility_name":
			has = true
	print("INFO \"accessibility_name\" in ClassDB.class_get_property_list(\"Control\") = %s (Godot %s)" % [
		has, Engine.get_version_info().string])
	if has:
		_check("HUD/ElementDisk has accessibility_name \"Arrow element: Fire\" at the start of a run",
			disk.get("accessibility_name") == "Arrow element: Fire", str(disk.get("accessibility_name")))


func _start_and_cycle() -> void:
	print("---- start and cycle: no enemies, Space tapped three times ----")
	await _fresh()
	await process_frame
	_check("a run starts on fire, and the HUD element disk says so", game.archer.current_element == &"fire" and _label_ok(&"fire"),
		"%s / %s" % [game.archer.current_element, _disk_text()])
	var want: Array[StringName] = [&"lightning", &"ice", &"fire"]
	var seen := []
	var ok := true
	for e in want:
		_tap(KEY_SPACE)
		await process_frame
		seen.append(String(game.archer.current_element))
		ok = ok and game.archer.current_element == e and _label_ok(e)
	_check("Space cycles fire -> lightning -> ice -> fire, the HUD element disk follows each press (element, colour, name)", ok,
		"seen %s, disk %s" % [str(seen), _disk_text()])


## Fixture: one scarecrow at (640, 200), archer at x 640, no movement keys. Arrow 1 leaves on fire;
## Space is tapped 27 ticks (0.45 s) after arrow 1, inside the next draw (0.3 s to 0.6 s after a
## release); arrow 2 must be lightning. Space again 6 ticks (0.1 s) after arrow 2, in the cooldown;
## arrow 3 must be ice and, landing on the burning scarecrow, put the fire out and chill it.
func _release_time_element() -> void:
	print("---- release-time element: scarecrow at (640, 200), archer x 640; Space 27 ticks after arrow 1, 6 ticks after arrow 2 ----")
	await _fresh()
	var s := game.spawn_scarecrow(Vector2(640, 200))
	# Revision 22 (changed fixture): with the 6 ignition damage the 40 HP scarecrow died before arrow 3; spawned with
	# hp_scale 1.5 (60 HP) through the public setter at spawn.
	s.hp_scale = 1.5
	var n := 0
	while shots.size() < 1 and n < MAX_TICKS:
		await physics_frame
		n += 1
	await _ticks(27)
	var before_2 := shots.size()
	_tap(KEY_SPACE)
	n = 0
	while shots.size() < 2 and n < MAX_TICKS:
		await physics_frame
		n += 1
	await _ticks(6)
	_tap(KEY_SPACE)
	n = 0
	while shots.size() < 3 and n < MAX_TICKS:
		await physics_frame
		n += 1
	n = 0
	while is_instance_valid(s) and not s.is_chilled() and n < MAX_TICKS:
		await physics_frame
		n += 1
	if shots.size() < 3:
		_check("(setup) three arrows fired", false, "fired %d" % shots.size())
		return
	var kinds := shots.map(func(r: Dictionary) -> String: return String(r.element))
	print("INFO arrows: %s" % str(kinds))
	_check("arrow 1 is fire and its sprite modulate is (1, 1, 1, 1), the look of today's arrow",
		shots[0].element == &"fire" and shots[0].modulate == Color(1, 1, 1, 1), str(shots[0]))
	_check("Space mid-draw (arrow 2 not yet released when pressed) gives arrow 2 the new element, lightning",
		before_2 == 1 and shots[1].element == &"lightning", "fired before press %d, %s" % [before_2, str(shots[1])])
	_check("Space in the cooldown gives arrow 3 ice", shots[2].element == &"ice", str(shots[2]))
	var same := true
	for r in shots:
		same = same and r.element == r.current
	_check("every arrow's element equals current_element at its release", same, str(shots))
	_check("lightning and ice arrows are tinted with their element colours",
		shots[1].modulate == Tuning.ELEMENT_COLORS[&"lightning"] and shots[2].modulate == Tuning.ELEMENT_COLORS[&"ice"],
		"%s / %s" % [shots[1].modulate, shots[2].modulate])
	var detail := "scarecrow gone"
	if is_instance_valid(s):
		detail = "chilled %s burning %s hp %.2f" % [s.is_chilled(), s.is_burning(), s.hp]
	_check("the ice arrow on the burning scarecrow puts it out and chills it (Revision 1.2, real arrows)",
		is_instance_valid(s) and s.is_chilled() and not s.is_burning(), detail)


func _no_switch_while_paused() -> void:
	print("---- paused: P, Space, P, then Space ----")
	await _fresh()
	_tap(KEY_P)
	await process_frame
	var was_paused := paused
	_tap(KEY_SPACE)
	await process_frame
	await process_frame
	var during := game.archer.current_element
	_tap(KEY_P)
	await process_frame
	var after := game.archer.current_element
	_check("Space while paused does not switch (still fire during and after the pause)",
		was_paused and during == &"fire" and after == &"fire" and not paused and _label_ok(&"fire"),
		"paused %s during %s after %s" % [was_paused, during, after])
	_tap(KEY_SPACE)
	await process_frame
	_check("Space after resuming switches again (lightning)", game.archer.current_element == &"lightning")


func _no_switch_after_loss() -> void:
	print("---- after a loss: Space twice (ice), 12 scarecrows at the wall, Space after the loss, then R ----")
	await _fresh()
	_tap(KEY_SPACE)
	_tap(KEY_SPACE)
	var start := game.archer.current_element
	for i in 12:
		game.spawn_scarecrow(Vector2(80 + i * 100, Tuning.SCARECROW_STOP_Y))
	var n := 0
	while game.state == Game.State.PLAYING and n < 600:
		await physics_frame
		n += 1
	_check("(setup) the run is lost", start == &"ice" and game.state == Game.State.LOST,
		"start %s state %d" % [start, game.state])
	_tap(KEY_SPACE)
	await process_frame
	_check("Space after the run ended does not switch (still ice)", game.archer.current_element == &"ice",
		str(game.archer.current_element))
	_tap(KEY_R)
	await process_frame
	await process_frame
	_check("R restarts the run on fire, and the HUD element disk says so",
		game.state == Game.State.PLAYING and game.archer.current_element == &"fire" and _label_ok(&"fire"),
		"state %d element %s disk %s" % [game.state, game.archer.current_element, _disk_text()])
