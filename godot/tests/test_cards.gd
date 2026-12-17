extends SceneTree
## A10 run 6: the level-up card flow with the STAND-IN pool and threshold (CHANGE-BRIEF.md §2.6, §10.5 #1,
## Revision 7.1 and 7.3). Real InputEventKey events through Input.parse_input_event only.
## Reads: main's mode, state, elapsed, gate_hp, kills, spawn_timer, card_offer, cards_taken,
## next_card_kills, gate_damage_factor; the archer's current_element; RunMenus.screen() and
## card_guard_left; the card buttons' visible, name and accessibility_name and their labels' text; the
## focus owner; get_tree().paused; the HUD Banner text.
## Writes only setup values earlier tests also write (menus_enabled before add_child, spawning_enabled),
## calls start_mode(), spawn_scarecrow() and Scarecrow.hit() (public; 4 lightning hits of 10 kill a 40 HP
## scarecrow, as an arrow would).
## Player fixture (printed): the archer stands at x 640 and never moves; every scarecrow is spawned at
## x 20, outside its 120° cone, so it never aims at them; kills are 4 lightning hits each.
##   ./scripts/run-one.sh test_cards.gd 60 600   (also 30 and 144)

const MAIN := preload("res://game/main.tscn")
const OUTSIDE_CONE := Vector2(20, 500)

var passed := 0
var failed := 0
var game: Game
var menus                     # game/run_menus.gd (no class_name), untyped


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var plain := MAIN.instantiate() as Game
	root.add_child(plain)
	await process_frame
	_check("C0 main.tscn on its own (menus_enabled false) has no RunMenus (Revision 7.1)",
			not plain.menus_enabled and plain.get_node_or_null("RunMenus") == null)
	plain.queue_free()
	await process_frame

	game = MAIN.instantiate() as Game
	game.menus_enabled = true
	game.spawning_enabled = false
	root.add_child(game)
	await _frames(2)
	menus = game.get_node_or_null("RunMenus")
	_check("C0 with menus_enabled, Main adds RunMenus; nothing is open", menus != null and menus.screen() == &"")
	print("FIXTURE archer at x 640, never moves; spawning off; scarecrows at x 20 (outside the cone); a kill = 4 lightning hits")
	print("INFO stand-ins: a card every %d kills, offer of %d, input guard %.2f s, pool %s" % [
		Tuning.CARD_STANDIN_EVERY, Tuning.CARD_OFFER_SIZE, Tuning.CARD_INPUT_GUARD, str(Tuning.CARD_STANDIN_POOL.keys())])

	await _first_offer()
	await _second_offer()
	await _third_and_fourth()
	await _pool_empty()
	await _restart_clears()
	await _no_cards_in_encounters()

	paused = false
	game.queue_free()
	await process_frame
	print("RESULT test_cards: %d passed, %d failed" % [passed, failed])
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


func _tap(code: Key) -> void:
	_key(code, true)
	_key(code, false)


func _press(code: Key) -> void:
	_tap(code)
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _focus() -> String:
	var f := root.gui_get_focus_owner()
	return "(none)" if f == null else String(f.name)


func _kill(n: int) -> void:
	for i in n:
		var s := game.spawn_scarecrow(OUTSIDE_CONE)
		for k in 4:
			s.hit(Tuning.ARROW_DAMAGE, &"lightning")


## Kills until kills == target, then waits for Main's next ticks (the offer is made at the start of a tick).
func _kill_to(target: int) -> void:
	_kill(target - game.kills)
	await _ticks(2)
	await _frames(2)


func _banner() -> String:
	return (game.get_node("HUD/Banner") as Label).text


func _offer_text() -> String:
	return str(game.card_offer)


## Waits until the card screen's input guard is over; returns the process time this wait took.
func _wait_guard() -> float:
	var t := 0.0
	var n := 0
	while menus.card_guard_left > 0.0 and n < 1000:
		await process_frame
		t += root.get_process_delta_time()
		n += 1
	await _frames(1)
	return t


func _cards_shown() -> Array:
	var out := []
	for b: Button in menus.card_buttons:
		if b.visible:
			out.append(b)
	return out


# ---- C1 first offer, the input guard, the card row, Mend -------------------------------------------

func _first_offer() -> void:
	print("---- C1 Endless: a scarecrow at the wall (x 20) for 360 ticks, 9 kills, then the 10th ----")
	game.start_mode(Game.Mode.ENDLESS)
	await _frames(1)
	var wall := game.spawn_scarecrow(Vector2(OUTSIDE_CONE.x, Tuning.SCARECROW_STOP_Y))
	await _ticks(360)
	for k in 4:
		wall.hit(Tuning.ARROW_DAMAGE, &"lightning")
	await _kill_to(9)
	_check("C1 9 kills: no offer, not paused", game.kills == 9 and game.card_offer.is_empty() and not paused,
			"kills %d offer %s paused %s" % [game.kills, _offer_text(), paused])
	_kill(1)
	await _ticks(1)
	var t := 0.0
	await process_frame
	t += root.get_process_delta_time()
	await process_frame
	t += root.get_process_delta_time()
	_check("C1 the 10th kill offers Mend, Breather, Thick gate (stand-in pool order) and pauses",
			game.card_offer == [&"mend", &"breather", &"thick_gate"] and paused and menus.screen() == &"cards",
			"offer %s paused %s screen %s" % [_offer_text(), paused, menus.screen()])
	_check("C1 the card screen opens with Card0 focused; the pause banner is not shown over it",
			_focus() == "Card0" and _banner() == "", "%s / \"%s\"" % [_focus(), _banner()])
	var names_ok := true
	for b: Button in _cards_shown():
		var nm := (b.get_node("Name") as Label).text
		print("A11Y cards %s \"%s\" | name \"%s\" | text \"%s\" | icon \"%s\"" % [b.name, b.get("accessibility_name"), nm,
			(b.get_node("Text") as Label).text, b.get_node("Icon").get("accessibility_name")])
		names_ok = names_ok and nm.ends_with("(stand-in)") and str(b.get("accessibility_name")) != "" \
				and str(b.get_node("Icon").get("accessibility_name")) != ""
	print("A11Y cards CardTitle \"%s\"" % menus.get_node("Cards/CardTitle").get("accessibility_name"))
	_check("C1 every card's name ends in \"(stand-in)\" and the card and its icon carry an accessibility_name", names_ok)
	var e0 := game.elapsed
	var gate0 := game.gate_hp
	# Inside the guard: Space x5, D, Enter, P, Esc.
	var guard_at := float(menus.card_guard_left)
	for k in 5:
		_tap(KEY_SPACE)
	_tap(KEY_D)
	_tap(KEY_ENTER)
	_tap(KEY_P)
	_tap(KEY_ESCAPE)
	await _frames(2)
	print("INFO keys pressed %.4f s after the screen opened (guard left %.4f s)" % [t, guard_at])
	_check("C1 within the 0.5 s guard: Space x5, D, Enter, P, Esc take no card, move nothing, switch nothing (Revision 7.3)",
			guard_at > 0.0 and t < Tuning.CARD_INPUT_GUARD and game.cards_taken.is_empty() and game.card_offer.size() == 3
			and paused and menus.screen() == &"cards" and _focus() == "Card0" and game.archer.current_element == &"fire",
			"guard %.4f taken %s focus %s element %s" % [guard_at, str(game.cards_taken), _focus(), game.archer.current_element])
	var waited := await _wait_guard()
	print("INFO guard over after a further %.4f s of process time" % waited)
	await _ticks(30)
	_check("C1 while the cards are open the run is frozen (elapsed and gate unchanged over 30 ticks)",
			game.elapsed == e0 and game.gate_hp == gate0)
	await _press(KEY_P)
	await _press(KEY_ESCAPE)
	_check("C1 after the guard, P and Esc still neither pause-toggle nor close the cards",
			paused and menus.screen() == &"cards" and game.card_offer.size() == 3)
	var seen := []
	for code: Key in [KEY_D, KEY_RIGHT, KEY_RIGHT, KEY_A, KEY_LEFT, KEY_LEFT, KEY_UP, KEY_DOWN]:
		await _press(code)
		seen.append(_focus())
	print("FOCUS cards: Card0, D Right Right A Left Left Up Down -> %s" % str(seen))
	_check("C1 A/D and Left/Right move along the row and wrap; Up/Down stay",
			seen == ["Card1", "Card2", "Card0", "Card2", "Card1", "Card0", "Card0", "Card0"], str(seen))
	await _press(KEY_SPACE)
	print("INFO Mend: gate %.4f -> %.4f" % [gate0, game.gate_hp])
	_check("C1 Space after the guard takes the focused card (Mend): gate +20 exactly, offer closed, play resumes",
			game.cards_taken == [&"mend"] and game.card_offer.is_empty() and not paused and menus.screen() == &""
			and game.gate_hp == minf(gate0 + Tuning.CARD_STANDIN_MEND, Tuning.GATE_HP) and gate0 < 80.0,
			"taken %s gate %.4f paused %s" % [str(game.cards_taken), game.gate_hp, paused])
	_check("C1 that Space did not also switch the element (still fire), and nothing is focused (§10.5 #1)",
			game.archer.current_element == &"fire" and _focus() == "(none)" and game.next_card_kills == 20)
	await _press(KEY_SPACE)
	_check("C1 the next Space, in play, switches the element (lightning): the archer was listening",
			game.archer.current_element == &"lightning")


# ---- C2 second offer: tier 2 ------------------------------------------------------------------------

func _second_offer() -> void:
	print("---- C2 kills to 20; Right, Right, Enter ----")
	await _kill_to(20)
	_check("C2 the 20th kill offers Breather, Thick gate and Mend II (unlocked by Mend)",
			game.card_offer == [&"breather", &"thick_gate", &"mend_2"] and paused, _offer_text())
	await _wait_guard()
	var gate0 := game.gate_hp
	await _press(KEY_RIGHT)
	await _press(KEY_RIGHT)
	var on := _focus()
	await _press(KEY_ENTER)
	_check("C2 Enter on Card2 takes Mend II: gate +40 (capped at 100), element unchanged (lightning)",
			on == "Card2" and game.cards_taken == [&"mend", &"mend_2"] and not paused
			and game.gate_hp == minf(gate0 + Tuning.CARD_STANDIN_MEND_2, Tuning.GATE_HP) and game.archer.current_element == &"lightning",
			"focus %s taken %s gate %.4f" % [on, str(game.cards_taken), game.gate_hp])


# ---- C3 two cards left, Thick gate; then one card, Breather ------------------------------------------

func _third_and_fourth() -> void:
	print("---- C3 kills to 30: two cards; Right, Right, Right, Enter (Thick gate); a scarecrow at the wall 60 ticks ----")
	await _kill_to(30)
	await _wait_guard()
	var shown := _cards_shown()
	var seen := []
	for k in 3:
		await _press(KEY_RIGHT)
		seen.append(_focus())
	_check("C3 the 30th kill offers the two cards left (Breather, Thick gate); only two shown; the row wraps over them",
			game.card_offer == [&"breather", &"thick_gate"] and shown.size() == 2 and seen == ["Card1", "Card0", "Card1"],
			"%s shown %d seen %s" % [_offer_text(), shown.size(), str(seen)])
	await _press(KEY_ENTER)
	_check("C3 Thick gate taken: gate damage factor 0.75", game.gate_damage_factor == Tuning.CARD_STANDIN_THICK_GATE and not paused)
	var wall := game.spawn_scarecrow(Vector2(OUTSIDE_CONE.x, Tuning.SCARECROW_STOP_Y))
	await _ticks(2)
	var g0 := game.gate_hp
	await _ticks(60)
	var lost := g0 - game.gate_hp
	print("INFO gate lost in 60 ticks with one scarecrow at the wall: %.6f (expected %.6f)" % [lost, Tuning.SCARECROW_GATE_DPS * 0.75])
	_check("C3 one scarecrow at the wall now costs 5 x 0.75 = 3.75 gate HP per second",
			absf(lost - Tuning.SCARECROW_GATE_DPS * Tuning.CARD_STANDIN_THICK_GATE) < 1e-3, "%.6f" % lost)
	for k in 4:
		wall.hit(Tuning.ARROW_DAMAGE, &"lightning")
	print("---- C4 kills to 40: one card (Breather), Enter ----")
	await _kill_to(40)
	await _wait_guard()
	var timer0 := game.spawn_timer
	var one := _cards_shown().size()
	await _press(KEY_ENTER)
	_check("C4 the 40th kill offers only Breather; taking it adds 5 s to the next spawn's wait",
			one == 1 and game.cards_taken.has(&"breather") and game.spawn_timer == timer0 + Tuning.CARD_STANDIN_BREATHER and not paused,
			"shown %d timer %.4f -> %.4f" % [one, timer0, game.spawn_timer])


func _pool_empty() -> void:
	print("---- C5 kills to 50 with every card taken ----")
	await _kill_to(50)
	_check("C5 every card is taken: the 50th kill offers nothing and the run does not pause",
			game.card_offer.is_empty() and not paused and menus.screen() == &"" and game.cards_taken.size() == 4,
			"%s paused %s" % [_offer_text(), paused])


func _restart_clears() -> void:
	print("---- C6 P, Down, Enter (Restart) ----")
	await _press(KEY_P)
	await _press(KEY_DOWN)
	var on := _focus()
	await _press(KEY_ENTER)
	_check("C6 Restart from the pause menu clears the card state (none taken, next card at 10, factor 1.0, kills 0)",
			on == "Restart" and not paused and game.cards_taken.is_empty() and game.card_offer.is_empty()
			and game.next_card_kills == Tuning.CARD_STANDIN_EVERY and game.gate_damage_factor == 1.0 and game.kills == 0
			and game.gate_hp == Tuning.GATE_HP, "focus %s taken %s" % [on, str(game.cards_taken)])


func _no_cards_in_encounters() -> void:
	print("---- C7 Encounter 1 and Encounter 2 with menus on: 12 kills each ----")
	for m: Game.Mode in [Game.Mode.ENCOUNTER_1, Game.Mode.ENCOUNTER_2]:
		game.start_mode(m)
		await _frames(1)
		await _kill_to(12)
		_check("C7 %s: 12 kills offer no card and never pause (§2.6)" % game.mode_name(),
				game.kills == 12 and game.card_offer.is_empty() and not paused and not game.cards_enabled())
