extends SceneTree
## A10 run 6 card flow, restated in run 8 for the real pool (CHANGE-BRIEF.md §2.6, §10.5 #1, Revision 7.1,
## 7.3, 13.1 thresholds, 14.1-14.2 levels and the draw). Real InputEventKey events through
## Input.parse_input_event only.
## Run 8 changed spec (not loosened): the run-6 checks of the stand-ins (pool order mend/breather/thick_gate,
## "(stand-in)" names, Mend +20, Mend II +40 after Mend, Breather +5 s, Thick gate 0.75, an offer every 10
## kills) are replaced by the Revision 14 rules (seeded draw from the available cards, levels, Storm's
## requirement, "Name  Lv n" names, thresholds 10/25/45/70/100 then +5 per gap). Every flow check is kept:
## the 0.5 s input guard, Space/Enter take a card without switching the element, A/D and Left/Right move and
## wrap, the run is frozen while the cards are open, P/Esc do nothing there, fewer cards when fewer are
## left, no offer when none are left, Restart clears the card state, no cards in the encounters.
## Reads: main's mode, state, elapsed, gate_hp, kills, card_offer, cards_taken, card_level(), card_levels,
## available_cards(), offers_made, next_card_kills, gate_damage_factor, rng.state, card_rng (seed set by the
## test); the archer's current_element; RunMenus.screen() and card_guard_left; the card buttons' visible,
## accessibility_name and their labels' text; the focus owner; get_tree().paused; the HUD Banner and Status
## text; each enemy's spawn_index, enemy_type(), position. Calls Game.draw_cards() and Tuning.card_threshold()
## (public, static) to predict.
## A10 run 8b (Revision 15.2, changed spec): the cards first fly out of Mimi's mouth for 0.6 s, and the
## 0.5 s guard starts only after that; the HUD's "Next card in N" text is replaced by HUD/CardBar. Also read:
## RunMenus.card_fly_left, card_input_blocked() and $Cards/Row's scale; HUD/CardBar's visible, fill(),
## accessibility_name and its Badge's text; Keep.is_mimi_open().
## Writes only setup values earlier tests also write (menus_enabled before add_child, spawning_enabled,
## gate_damage_enabled, the archer's process_mode, rng.seed and card_rng.seed after start_mode), calls
## start_mode(), spawn_scarecrow() and Scarecrow.hit() (public; 4 lightning hits of 10 kill a 40 HP
## scarecrow, as arrows would).
## Player fixture (printed): the archer stands at x 640 and never moves; kill fodder is spawned at x 20,
## outside its 120 degree cone; every card is taken with Enter on the focused card unless stated.
##   ./scripts/run-one.sh test_cards.gd 60 600   (also 30 and 144)

const MAIN := preload("res://game/main.tscn")
const OUTSIDE_CONE := Vector2(20, 500)
const CARD_SEED := 1
## Revision 23 (changed spec: the 6th is 50, was 56; Revision 16.2), typed from the brief.
## Revision 26 (changed spec, Codex for Rui): the 5th is 40 (was 42); every later value is unchanged.
const THRESHOLDS_BRIEF := [5, 12, 20, 30, 40, 50, 72, 90, 110]
const SPAWN_SEED := 7
const SPAWN_SECONDS := 60.0

var passed := 0
var failed := 0
var game: Game
var menus                     # game/run_menus.gd (no class_name), untyped
var pred := RandomNumberGenerator.new()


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

	_static_rules()
	_rev22_23_static()

	game = MAIN.instantiate() as Game
	game.menus_enabled = true
	game.spawning_enabled = false
	root.add_child(game)
	await _frames(2)
	menus = game.get_node_or_null("RunMenus")
	_check("C0 with menus_enabled, Main adds RunMenus; nothing is open", menus != null and menus.screen() == &"")
	print("FIXTURE archer at x 640, never moves; spawning off; kill fodder at x 20 (outside the cone); a kill = 4 lightning hits")
	print("INFO pool %s, offer of %d, input guard %.2f s" % [str(Tuning.CARDS.keys()), Tuning.CARD_OFFER_SIZE, Tuning.CARD_INPUT_GUARD])

	await _first_offer()
	await _second_offer()
	await _to_the_end()
	await _restart_clears()
	await _no_cards_in_encounters()
	await _rev22_23_rules()

	paused = false
	game.queue_free()
	await process_frame
	await _spawns_unchanged()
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


static func _near(a: float, b: float, tol: float = 1e-6) -> bool:
	return absf(a - b) <= tol


## A10 run 8b: the experience bar (HUD/CardBar) and Mimi (Keep).
func _bar() -> Control:
	return game.get_node("HUD/CardBar") as Control


func _bar_name() -> String:
	return str(_bar().get("accessibility_name"))


func _badge() -> String:
	return (game.get_node("HUD/CardBar/Badge") as Label).text


func _mimi_open() -> bool:
	return game.get_node("Keep").is_mimi_open()


func _offer_text() -> String:
	return str(game.card_offer)


## Waits until the card screen's fly-in and input guard are over (run 8b: both block input); returns the
## process time this wait took.
func _wait_guard() -> float:
	var t := 0.0
	var n := 0
	while menus.card_input_blocked() and n < 1000:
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


## The offer the game should make now, from the predictor seeded like card_rng (Revision 14.2).
func _predict() -> Array[StringName]:
	# Revision 22, 23 (changed spec): the offer is the draw, then the output guarantee for the first 3 threshold offers,
	# then Storm in the last slot the first time it is available (Game._offer_cards()); this mirrors that order.
	var avail := game.available_cards()
	var draw := Game.draw_cards(avail, pred, Tuning.CARD_OFFER_SIZE)
	if game.offers_made + 1 <= Tuning.FIRST_OFFERS_WITH_OUTPUT:
		draw = Game.guarantee_output(draw, avail, pred)
	if not game.storm_guaranteed and avail.has(&"storm") and not draw.has(&"storm"):
		draw[draw.size() - 1] = &"storm"
	return draw


## A10 run 8d: the substrings level `lv` (0-based) of card `id` must show, from its value(s) in Tuning.CARDS.
static func _card_value_texts(id: StringName, lv: int) -> Array[String]:
	var card: Dictionary = Tuning.CARDS[id]
	var v: float = float(card["values"][lv])
	var out: Array[String] = []
	match id:
		&"pierce":
			out.append("through %d " % int(v))
			# Revision 26 (new): the damage share of the last enemy passed through at this level (90 / 80 / 70 %).
			out.append("%d %%" % roundi(Tuning.PIERCE_FALLOFF[int(v) - 1] * 100.0))
		&"multishot":
			out.append("%d arrows" % int(v))
			out.append("extra arrows deal half")      # Revision 26: VOLLEY_OTHER_SCALE after a boss kill
		&"homing":
			out.append("side arrows each seek a different enemy")   # Revision 27: the unmarked fan spreads
		&"quick_shot":
			out.append("%.2f s" % v)
		&"sharp_arrows":
			out.append("deal %d" % int(v))
		&"blaze":
			out.append("%d per second" % int(v))
			# Revision 29 (new): the Blessing 3 pulse bonus and its radius.
			out.append("after 3 boss kills, a release's first hit deals +%d within %s" % [int(Tuning.BLAZE_PULSE[lv]), Tuning.metres(Tuning.BLESSING_PULSE_RADIUS)])
		&"wildfire", &"frost_nova":
			out.append(Tuning.metres(v))             # Revision 24: lengths are shown in metres (40 px = 1 m)
			if id == &"wildfire":
				# Revision 26 (new): the Blessing pulse's radius and this level's total.
				out.append("within %s for %d" % [Tuning.metres(Tuning.BLESSING_PULSE_RADIUS), int(Tuning.WILDFIRE_PULSE[lv])])
				# Revision 28 (new): the total from Blessing 2.
				out.append("(%d after 2 boss kills)" % int(Tuning.WILDFIRE_PULSE_B2[lv]))
			else:
				# Revision 28 (new): Frost Nova's Blessing pulse part and its radius.
				out.append("deals %d within %s" % [int(Tuning.FROST_NOVA_PULSE[lv]), Tuning.metres(Tuning.BLESSING_PULSE_RADIUS)])
		&"frost":
			out.append("%d s" % int(v))
			if lv == 2:
				out.append("%s s" % String.num(Tuning.FROST_FREEZE_DURATION))
		&"brittle":
			out.append("%d %%" % roundi(v * 100.0))
		&"high_voltage":
			out.append("%d" % roundi(Tuning.HV_SHOCK * v))
			if lv >= 1:
				# whole factors are written without a decimal ("x2"); String.num(2.0) gives "2.0" in Godot 4.7.2
				out.append("x%d" % int(v) if v == floorf(v) else "x%s" % String.num(v))
		&"chain_lightning":
			out.append(Tuning.metres(float(card["range"][lv])))
			out.append("%d %%" % roundi(Tuning.CHAIN_DECAY * 100.0))
		&"storm":
			out.append("Every %d s" % int(v))
			out.append("(%s s with both at Lv 3)" % String.num(Tuning.STORM_FAST_PERIOD))   # Revision 28: "5.5 s"
		&"melt":
			out.append("+%d" % int(v))
		&"overload":
			out.append("%d within %s" % [int(v), Tuning.metres(float(card["range"][lv]))])
		&"repairer":
			out.append("%d HP/s" % int(v))
		&"thick_gate":
			out.append("%d %%" % roundi((1.0 - v) * 100.0))
	return out


func _distinct_and_available(offer: Array[StringName], avail: Array[StringName]) -> bool:
	var seen := {}
	for id in offer:
		if seen.has(id) or not avail.has(id):
			return false
		seen[id] = true
	return true


# ---- C9 static rules: thresholds, the table, the icons --------------------------------------------------

func _static_rules() -> void:
	print("---- C9 thresholds and the pool table ----")
	var got := []
	for i in THRESHOLDS_BRIEF.size():
		got.append(Tuning.card_threshold(i))
	print("INFO card_threshold(0..8) = %s" % str(got))
	_check("C9 offers at 5, 12, 20, 30, 40 (Revision 26), 50 (Revision 23), then 72, 90, 110 (the Revision 16.2 rule, still from 42)",
			got == THRESHOLDS_BRIEF, str(got))
	# Revision 26 (new check): only the 5th threshold moved; the 10th and 11th still follow the gap rule from 42 (132, 156).
	_check("C9 Revision 26: card_threshold(4) is 40, card_threshold(9) 132 and card_threshold(10) 156 (unchanged)",
			Tuning.card_threshold(4) == 40 and Tuning.card_threshold(9) == 132 and Tuning.card_threshold(10) == 156,
			"%d %d %d" % [Tuning.card_threshold(4), Tuning.card_threshold(9), Tuning.card_threshold(10)])
	var maxes := {}
	for id: StringName in Tuning.CARDS:
		maxes[id] = Tuning.CARDS[id]["max"]
	print("INFO max levels %s" % str(maxes))
	# Revision 17.2 (changed spec): was 15 cards and 13 at three levels; Brittle and Frost Nova (three levels each) join.
	# Revision 21 (changed spec): Storm's requirement is High Voltage 2 + Chain Lightning 2 (was 3 + 3).
	# Revision 24 (changed spec): Homing requires Multishot 2.
	_check("C9 the pool is Revision 14.3 + 14.5 + 17.2: 17 cards, Homing and Storm one level, the rest three (Brittle and Frost Nova included); only Homing (Multishot 2, Revision 24) and Storm (High Voltage 2, Chain Lightning 2) have requirements",
			Tuning.CARDS.size() == 17 and maxes[&"homing"] == 1 and maxes[&"storm"] == 1
			and maxes.values().count(3) == 15 and maxes[&"brittle"] == 3 and maxes[&"frost_nova"] == 3
			and Tuning.CARDS[&"storm"]["requires"] == {&"high_voltage": 2, &"chain_lightning": 2}
			and Tuning.CARDS[&"homing"]["requires"] == {&"multishot": 2}
			and Tuning.CARDS.keys().filter(func(k): return not Tuning.CARDS[k]["requires"].is_empty()) == [&"homing", &"storm"])
	var icon_script := load("res://front/card_icon.gd") as Script
	var drawn: Array = icon_script.get_script_constant_map().get("DRAWN", []) if icon_script else []
	var all_drawn := true
	for id: StringName in Tuning.CARDS:
		all_drawn = all_drawn and drawn.has(id)
	_check("C9 card_icon.gd draws an icon for every card in the pool", all_drawn and drawn.size() == Tuning.CARDS.size(),
			str(drawn))
	# A10 run 8d (new check, plan C10): every card's line names its level's value, so a value cannot change without its
	# text (the Revision 18 slip that Revision 19.8 corrects: Brittle and Frost Nova kept their Revision 17 texts).
	var text_bad: Array = []
	for id: StringName in Tuning.CARDS:
		var card: Dictionary = Tuning.CARDS[id]
		for lv in int(card["max"]):
			for want: String in _card_value_texts(id, lv):
				if not String(card["text"][lv]).contains(want):
					text_bad.append("%s Lv %d: \"%s\" lacks \"%s\"" % [id, lv + 1, card["text"][lv], want])
	_check("C10 every card's line names its level's value (Pierce count, Quick Shot interval, Blaze per second, Frost s, Brittle %, Frost Nova m, High Voltage shock and factor, Chain jumps and m, ...; lengths in metres, Revision 24)",
			text_bad.is_empty(), str(text_bad))
	# Revision 24 (new check): no card line shows a length in px.
	var px_lines: Array = []
	for id: StringName in Tuning.CARDS:
		for line: String in Tuning.CARDS[id]["text"]:
			if line.contains(" px"):
				px_lines.append(line)
	_check("C10 no card line shows px (lengths are in metres, 40 px = 1 m; Revision 24)", px_lines.is_empty(), str(px_lines))
	var r1 := RandomNumberGenerator.new()
	var r2 := RandomNumberGenerator.new()
	r1.seed = 5
	r2.seed = 5
	var avail: Array[StringName] = []
	for id: StringName in Tuning.CARDS:
		avail.append(id)
	var a := Game.draw_cards(avail, r1, 3)
	var b := Game.draw_cards(avail, r2, 3)
	var two := Game.draw_cards([&"pierce", &"homing"] as Array[StringName], r1, 3)
	_check("C9 draw_cards: the same seed gives the same three distinct cards; with two available it returns those two; with none, none",
			a == b and a.size() == 3 and _distinct_and_available(a, avail) and two.size() == 2
			and two.has(&"pierce") and two.has(&"homing") and Game.draw_cards([] as Array[StringName], r1, 3).is_empty(),
			"%s %s %s" % [a, b, two])


# ---- C1 first offer, the input guard, the card row -----------------------------------------------------

func _first_offer() -> void:
	print("---- C1 Endless, card seed %d: a scarecrow at the wall (x 20) for 360 ticks, 4 kills, then the 5th ----" % CARD_SEED)
	game.start_mode(Game.Mode.ENDLESS)
	game.card_rng.seed = CARD_SEED
	pred.seed = CARD_SEED
	await _frames(2)
	print("A11Y bar at the start: \"%s\", badge \"%s\"" % [_bar_name(), _badge()])
	_check("C1 Endless (run the title started): the experience bar is shown, empty, named \"Next card: 0 of 5 XP\", badge 0, Mimi closed (Revision 15.2, 16.2)",
			_bar().visible and _bar().fill() == 0.0 and _bar_name() == "Next card: 0 of 5 XP" and _badge() == "0" and not _mimi_open(),
			"visible %s fill %.3f name %s badge %s" % [_bar().visible, _bar().fill(), _bar_name(), _badge()])
	var wall := game.spawn_scarecrow(Vector2(OUTSIDE_CONE.x, Tuning.SCARECROW_STOP_Y))
	await _ticks(360)
	for k in 4:
		wall.hit(Tuning.ARROW_DAMAGE, &"lightning")
	await _kill_to(4)
	_check("C1 4 kills: no offer, not paused", game.kills == 4 and game.card_offer.is_empty() and not paused,
			"kills %d offer %s paused %s" % [game.kills, _offer_text(), paused])
	var status := (game.get_node("HUD/Status") as Label).text
	print("INFO HUD status at 4 kills: \"%s\"; bar \"%s\" fill %.3f" % [status, _bar_name(), _bar().fill()])
	# A10 run 8b (changed spec, Revision 15.2): was "status ends with Next card in 1"; the bar replaces that text.
	_check("C1 at 4 kills the experience bar shows 4 of 5 (fill 0.8, named \"Next card: 4 of 5 XP\") and the status line no longer has \"Next card\" (Revision 15.2, 16.2)",
			_near(_bar().fill(), 0.8) and _bar_name() == "Next card: 4 of 5 XP" and not status.contains("Next card"),
			"%s / %.3f / %s" % [_bar_name(), _bar().fill(), status])
	var state0: int = game.rng.state
	var avail := game.available_cards()
	var want := _predict()
	_kill(1)
	await _ticks(1)
	var t := 0.0
	await process_frame
	t += root.get_process_delta_time()
	await process_frame
	t += root.get_process_delta_time()
	print("INFO offer 1: %s, predicted %s" % [_offer_text(), str(want)])
	_check("C1 the 10th kill offers three distinct available cards, the draw of card_rng seed %d, and pauses" % CARD_SEED,
			game.card_offer == want and game.card_offer.size() == 3 and _distinct_and_available(game.card_offer, avail)
			and paused and menus.screen() == &"cards", "offer %s paused %s screen %s" % [_offer_text(), paused, menus.screen()])
	# Revision 17.2 (changed spec): was "the 14 others"; Brittle and Frost Nova make 16.
	# Revision 24 (changed spec): Homing is not available at the start either (Multishot 2); was 16 others.
	_check("C1 Storm (High Voltage 2 + Chain Lightning 2) and Homing (Multishot 2) are not available at the start; the 15 others are",
			not avail.has(&"storm") and not avail.has(&"homing") and avail.size() == 15, str(avail))
	_check("C1 the draw did not touch the spawn rng (rng.state unchanged)", game.rng.state == state0)
	_check("C1 the card screen opens with Card0 focused; the pause banner is not shown over it",
			_focus() == "Card0" and _banner() == "", "%s / \"%s\"" % [_focus(), _banner()])
	var names_ok := true
	for b: Button in _cards_shown():
		var i: int = menus.card_buttons.find(b)
		var id: StringName = game.card_offer[i]
		var nm := (b.get_node("Name") as Label).text
		var tx := (b.get_node("Text") as Label).text
		print("A11Y cards %s \"%s\" | name \"%s\" | text \"%s\" | icon \"%s\" card_id %s" % [b.name, b.get("accessibility_name"), nm,
			tx, b.get_node("Icon").get("accessibility_name"), b.get_node("Icon").get("card_id")])
		names_ok = names_ok and nm == "%s  Lv 1" % Tuning.CARDS[id]["name"] and tx == Tuning.CARDS[id]["text"][0] \
				and not nm.contains("stand-in") and str(b.get("accessibility_name")) != "" \
				and str(b.get_node("Icon").get("accessibility_name")) != "" and b.get_node("Icon").get("card_id") == id
	print("A11Y cards CardTitle \"%s\"" % menus.get_node("Cards/CardTitle").get("accessibility_name"))
	_check("C1 every card shows \"<Name>  Lv 1\" and level 1's line (no \"(stand-in)\"), its icon is that card's, and the card and icon carry an accessibility_name",
			names_ok)
	var e0 := game.elapsed
	var gate0 := game.gate_hp
	# A10 run 8b (Revision 15.2): the cards fly out of Mimi's mouth first; the 0.5 s guard starts after.
	var fly_at := float(menus.card_fly_left)
	var guard0 := float(menus.card_guard_left)
	var scale0: float = menus.cards_row.scale.x
	print("INFO %.4f s after the screen opened: fly-in left %.4f s, guard %.4f s, row scale %.4f, Mimi open %s, bar \"%s\"" % [
		t, fly_at, guard0, scale0, _mimi_open(), _bar_name()])
	_check("C1 the offer opens Mimi (open lid) and the bar shows full (5 of 5) while the cards are offered (Revision 15.2, 15.4, 16.2)",
			_mimi_open() and _bar().fill() == 1.0 and _bar_name() == "Next card: 5 of 5 XP", "%s %s" % [_mimi_open(), _bar_name()])
	_check("C1 the cards are flying out (row smaller than full size, fly-in time left) and the guard has not started yet (0)",
			fly_at > 0.0 and scale0 < 1.0 and guard0 == 0.0, "fly %.4f scale %.4f guard %.4f" % [fly_at, scale0, guard0])
	# Inside the fly-in: Space x5, D, Enter, P, Esc.
	for k in 5:
		_tap(KEY_SPACE)
	_tap(KEY_D)
	_tap(KEY_ENTER)
	_tap(KEY_P)
	_tap(KEY_ESCAPE)
	await _frames(2)
	t += root.get_process_delta_time() * 2.0
	_check("C1 during the 0.6 s fly-in: Space x5, D, Enter, P, Esc take no card, move nothing, switch nothing (Revision 15.2)",
			game.cards_taken.is_empty() and game.card_offer.size() == 3
			and paused and menus.screen() == &"cards" and _focus() == "Card0" and game.archer.current_element == &"fire",
			"taken %s focus %s element %s" % [str(game.cards_taken), _focus(), game.archer.current_element])
	var fly_guard_ok := true
	var n := 0
	while menus.card_fly_left > 0.0 and n < 1000:
		fly_guard_ok = fly_guard_ok and menus.card_guard_left == 0.0
		await process_frame
		t += root.get_process_delta_time()
		n += 1
	var dt := root.get_process_delta_time()
	var guard_at := float(menus.card_guard_left)
	var scale1: float = menus.cards_row.scale.x
	print("INFO fly-in over about %.4f s after the screen opened (frame %.4f s); guard then %.4f s; row scale %.4f" % [t, dt, guard_at, scale1])
	_check("C1 the fly-in lasts 0.6 s (%.4f s measured, +- 2 frames) and ends with the cards at full size; the guard stayed 0 during it" % t,
			absf(t - Tuning.CARD_FLY_TIME) <= 2.0 * dt + 1e-6 and scale1 == 1.0 and fly_guard_ok)
	_check("C1 the 0.5 s guard starts when the fly-in ends (%.4f s left, within one frame of 0.5) (Revision 15.2)" % guard_at,
			guard_at <= Tuning.CARD_INPUT_GUARD and guard_at > Tuning.CARD_INPUT_GUARD - dt - 1e-6)
	# Inside the guard: Space x5, D, Enter, P, Esc.
	for k in 5:
		_tap(KEY_SPACE)
	_tap(KEY_D)
	_tap(KEY_ENTER)
	_tap(KEY_P)
	_tap(KEY_ESCAPE)
	await _frames(2)
	print("INFO keys pressed with %.4f s of the guard left" % guard_at)
	_check("C1 within the 0.5 s guard: Space x5, D, Enter, P, Esc take no card, move nothing, switch nothing (Revision 7.3)",
			guard_at > 0.0 and menus.card_guard_left > 0.0 and game.cards_taken.is_empty() and game.card_offer.size() == 3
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
	var first: StringName = game.card_offer[0]
	await _press(KEY_SPACE)
	print("INFO took %s with Space" % first)
	_check("C1 Space after the guard takes the focused card (Card0): its level goes 0 -> 1, offer closed, play resumes",
			game.cards_taken == [first] and game.card_level(first) == 1 and game.card_offer.is_empty() and not paused
			and menus.screen() == &"", "taken %s levels %s paused %s" % [str(game.cards_taken), str(game.card_levels), paused])
	_check("C1 that Space did not also switch the element (still fire), nothing is focused, and the next card is at 12 kills (§10.5 #1, Revision 16.2)",
			game.archer.current_element == &"fire" and _focus() == "(none)" and game.next_card_kills == 12
			and game.offers_made == 1)
	print("A11Y bar after the take: \"%s\", badge \"%s\"" % [_bar_name(), _badge()])
	_check("C1 after the take Mimi closes, the bar empties toward the next threshold (0 of 7) and the badge shows 1 card taken (Revision 15.2, 16.2)",
			not _mimi_open() and _bar().fill() == 0.0 and _bar_name() == "Next card: 0 of 7 XP" and _badge() == "1"
			and str((game.get_node("HUD/CardBar/Badge") as Label).get("accessibility_name")) == "Cards taken: 1",
			"mimi %s bar %s badge %s" % [_mimi_open(), _bar_name(), _badge()])
	await _press(KEY_SPACE)
	_check("C1 the next Space, in play, switches the element (lightning): the archer was listening",
			game.archer.current_element == &"lightning")


# ---- C2 second offer: Right, Right, Enter ------------------------------------------------------------

func _second_offer() -> void:
	print("---- C2 kills to 12; Right, Right, Enter ----")
	var want := _predict()
	await _kill_to(12)
	_check("C2 the 12th kill (the second threshold, Revision 16.2) offers the predicted draw", game.card_offer == want and paused,
			"%s want %s" % [_offer_text(), str(want)])
	await _wait_guard()
	var target: StringName = game.card_offer[2]
	var lv0 := game.card_level(target)
	var name_l := (menus.card_buttons[2].get_node("Name") as Label).text
	await _press(KEY_RIGHT)
	await _press(KEY_RIGHT)
	var on := _focus()
	await _press(KEY_ENTER)
	_check("C2 Card2 shows its next level (\"Lv %d\"); Enter on Card2 takes it: level +1, element unchanged (lightning)" % (lv0 + 1),
			on == "Card2" and name_l.ends_with("Lv %d" % (lv0 + 1)) and game.card_level(target) == lv0 + 1 and not paused
			and game.archer.current_element == &"lightning",
			"focus %s name %s levels %s" % [on, name_l, str(game.card_levels)])


# ---- C3-C5 every offer until the pool is empty ------------------------------------------------------

func _to_the_end() -> void:
	print("---- C3 every later offer, Enter on Card0 each time, until no card is left ----")
	var state0: int = game.rng.state
	var total := 0
	for id: StringName in Tuning.CARDS:
		total += int(Tuning.CARDS[id]["max"])
	var all_predicted := true
	var all_levels_ok := true
	var max_never_offered := true
	var storm_ok := true
	var storm_seen_at := -1
	var two_checked := false
	var one_checked := false
	var thresholds_ok := true
	var n := 0
	while not game.available_cards().is_empty() and n < 60:
		n += 1
		var avail := game.available_cards()
		var want := _predict()
		var at := game.next_card_kills
		thresholds_ok = thresholds_ok and at == Tuning.card_threshold(game.offers_made)
		await _kill_to(at)
		var offer := game.card_offer.duplicate()
		all_predicted = all_predicted and offer == want and paused and offer.size() == mini(3, avail.size())
		for id: StringName in offer:
			max_never_offered = max_never_offered and game.card_level(id) < int(Tuning.CARDS[id]["max"])
			if id == &"storm":
				storm_ok = storm_ok and game.card_level(&"high_voltage") >= 2 and game.card_level(&"chain_lightning") >= 2
				if storm_seen_at < 0:
					storm_seen_at = game.kills
		if game.card_level(&"storm") == 0 and avail.has(&"storm") != (game.card_level(&"high_voltage") >= 2 and game.card_level(&"chain_lightning") >= 2):
			storm_ok = false
		await _wait_guard()
		var shown := _cards_shown()
		if avail.size() == 2 and not two_checked:
			two_checked = true
			var seen := []
			for k in 3:
				await _press(KEY_RIGHT)
				seen.append(_focus())
			_check("C3 with two cards left only two are shown and the row wraps over them",
					shown.size() == 2 and seen == ["Card1", "Card0", "Card1"], "shown %d seen %s" % [shown.size(), str(seen)])
			await _press(KEY_RIGHT)                   # back on Card0
		if avail.size() == 1 and not one_checked:
			one_checked = true
			_check("C4 with one card left only that card is shown (%s)" % str(offer), shown.size() == 1 and offer.size() == 1)
		var id0: StringName = game.card_offer[0]
		var lv := game.card_level(id0)
		await _press(KEY_ENTER)
		all_levels_ok = all_levels_ok and game.card_level(id0) == lv + 1 and not paused and game.card_offer.is_empty()
	var levels_full := true
	for id: StringName in Tuning.CARDS:
		levels_full = levels_full and game.card_level(id) == int(Tuning.CARDS[id]["max"])
	print("INFO %d further offers; kills %d; Storm first offered at %d kills; taken %d levels of %d; levels %s" % [
		n, game.kills, storm_seen_at, game.cards_taken.size(), total, str(game.card_levels)])
	_check("C3 each offer came at the next threshold and was the seeded draw of the available cards (3, or fewer when fewer were left)",
			all_predicted and thresholds_ok)
	_check("C3 each taken card rose exactly one level and play resumed; a card at its maximum was never offered",
			all_levels_ok and max_never_offered)
	_check("C3 Storm was available and offered only once High Voltage and Chain Lightning were both at level 2 or more (Revision 21; was 3), and it was offered",
			storm_ok and storm_seen_at > 0)
	_check("C3 every card reached its maximum level (%d takes in all)" % total, levels_full and game.cards_taken.size() == total)
	_check("C3 the fewer-than-three cases were seen (two left, one left)", two_checked and one_checked)
	_check("C3 no draw touched the spawn rng (rng.state unchanged over every offer and take)", game.rng.state == state0)
	print("---- C5 kills to the next threshold with every card at its maximum ----")
	await _kill_to(game.next_card_kills)
	_check("C5 nothing is left: the next threshold offers nothing and the run does not pause",
			game.card_offer.is_empty() and not paused and menus.screen() == &"", "%s paused %s" % [_offer_text(), paused])


func _restart_clears() -> void:
	print("---- C6 P, Down, Enter (Restart) ----")
	await _press(KEY_P)
	await _press(KEY_DOWN)
	var on := _focus()
	await _press(KEY_ENTER)
	_check("C6 Restart from the pause menu clears the card state (no level, none taken, next card at 5, factor 1.0, Storm timer 0, kills 0)",
			on == "Restart" and not paused and game.cards_taken.is_empty() and game.card_offer.is_empty()
			and game.card_levels.is_empty() and game.offers_made == 0 and game.storm_left == 0.0
			and game.next_card_kills == Tuning.card_threshold(0) and game.gate_damage_factor == 1.0 and game.kills == 0
			and game.gate_hp == Tuning.GATE_HP and game.available_cards().size() == 15,    # Revision 24: was 16 (Homing now needs Multishot 2); Revision 17.2: was 14
			"focus %s taken %s levels %s" % [on, str(game.cards_taken), str(game.card_levels)])
	await _frames(1)
	_check("C6 after Restart the bar starts again from 0 of 5, the badge shows 0, Mimi is closed (Revision 15.2, 16.2)",
			_bar().visible and _bar_name() == "Next card: 0 of 5 XP" and _badge() == "0" and not _mimi_open(),
			"%s badge %s mimi %s" % [_bar_name(), _badge(), _mimi_open()])


func _no_cards_in_encounters() -> void:
	print("---- C7 Encounter 1 and Encounter 2 with menus on: 12 kills each ----")
	for m: Game.Mode in [Game.Mode.ENCOUNTER_1, Game.Mode.ENCOUNTER_2]:
		game.start_mode(m)
		await _frames(1)
		await _kill_to(12)
		_check("C7 %s: 12 kills offer no card and never pause (§2.6)" % game.mode_name(),
				game.kills == 12 and game.card_offer.is_empty() and not paused and not game.cards_enabled())
		_check("C7 %s: no experience bar is shown and Mimi never opens (Revision 15.2)" % game.mode_name(),
				not _bar().visible and not _mimi_open())


# ---- C8 the Endless spawn sequence does not depend on the cards ----------------------------------------

## One Endless run, spawn rng seeded SPAWN_SEED, spawning on, gate damage off, archer disabled; every enemy
## is killed the tick it is seen (lightning hits; a shield is chipped by them, lit, and killed once it falls),
## and with menus on every offer is taken with Enter. Returns "index type x elapsed" per spawn.
func _spawn_list(with_menus: bool, card_seed: int) -> Array:
	var g := MAIN.instantiate() as Game
	g.menus_enabled = with_menus
	g.gate_damage_enabled = false
	root.add_child(g)
	await _frames(2)
	g.start_mode(Game.Mode.ENDLESS)
	g.rng.seed = SPAWN_SEED
	g.card_rng.seed = card_seed
	g.archer.process_mode = Node.PROCESS_MODE_DISABLED
	game = g
	menus = g.get_node_or_null("RunMenus")
	var out := []
	var seen := {}
	var taken := []
	var guard := 0
	# Recorded as each enemy enters the tree: the x Main placed it at, before anything moves it.
	g.enemies.child_entered_tree.connect(func(n: Node) -> void:
		var s0 := n as Scarecrow
		if s0 != null:
			out.append("%d %s %.4f %.4f" % [s0.spawn_index, s0.enemy_type(), s0.position.x, g.elapsed]))
	while g.elapsed < SPAWN_SECONDS and guard < 20000:
		guard += 1
		await physics_frame
		if not g.card_offer.is_empty():
			await _wait_guard()
			taken.append(g.card_offer[0])
			await _press(KEY_ENTER)
			continue
		for e in g.enemies.get_children():
			var s := e as Scarecrow
			if s == null or seen.has(s.spawn_index):
				continue
			seen[s.spawn_index] = true
			for k in 6:
				s.hit(Tuning.ARROW_DAMAGE, &"lightning")
			if s.enemy_type() == &"shield":
				s.hit(Tuning.ARROW_DAMAGE, &"fire")     # the 6 hits above chipped it to 10; this one to 5 and lit (Revision 15.1); killed below once it falls
		for e in g.enemies.get_children():
			var s := e as Scarecrow
			if s != null and not s.is_dead() and not s.is_shield_standing():
				for k in 6:
					s.hit(Tuning.ARROW_DAMAGE, &"lightning")
	print("INFO spawn run menus=%s card seed %d: %d spawns, %d kills, cards taken %s" % [with_menus, card_seed, out.size(), g.kills, str(taken)])
	g.queue_free()
	paused = false
	await _frames(2)
	return [out, taken]


func _spawns_unchanged() -> void:
	print("---- C8 Endless, spawn rng seed %d, %.0f s: menus off (no cards), menus on with card seeds 1 and 2 ----" % [SPAWN_SEED, SPAWN_SECONDS])
	# The second card seed is the first one after 1 whose first offer starts with a different card (printed).
	var all14: Array[StringName] = []
	for id: StringName in Tuning.CARDS:
		if Tuning.CARDS[id]["requires"].is_empty():
			all14.append(id)
	var r := RandomNumberGenerator.new()
	r.seed = 1
	var first1: StringName = Game.draw_cards(all14, r, 3)[0]
	var seed2 := 2
	while seed2 < 100:
		r.seed = seed2
		if Game.draw_cards(all14, r, 3)[0] != first1:
			break
		seed2 += 1
	print("FIXTURE card seeds 1 and %d (first offers start with different cards)" % seed2)
	var a: Array = await _spawn_list(false, 1)
	var b: Array = await _spawn_list(true, 1)
	var c: Array = await _spawn_list(true, seed2)
	print("INFO first spawns (no cards): %s" % str((a[0] as Array).slice(0, 4)))
	_check("C8 cards were offered and taken in the menus-on runs, and the two card seeds took different cards",
			not (b[1] as Array).is_empty() and not (c[1] as Array).is_empty() and b[1] != c[1], "%s / %s" % [b[1], c[1]])
	_check("C8 the Endless spawn sequence (index, type, x, elapsed) is identical with no cards and with either card seed (Revision 14.2)",
			(a[0] as Array).size() > 10 and a[0] == b[0] and a[0] == c[0], "%d / %d / %d spawns" % [(a[0] as Array).size(), (b[0] as Array).size(), (c[0] as Array).size()])


## Revision 22, 23 (new checks): the output guarantee, the slow-down factors and the 6th threshold, read directly.
func _rev22_23_static() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var avail: Array[StringName] = [&"homing", &"frost", &"repairer", &"thick_gate", &"multishot", &"blaze"]
	var weak: Array[StringName] = [&"homing", &"frost", &"repairer"]
	var st := r.state
	var fixed := Game.guarantee_output(weak, avail, r)
	var ok_offer: Array[StringName] = [&"homing", &"multishot", &"frost"]
	var st2 := r.state
	var same := Game.guarantee_output(ok_offer, avail, r)
	print("INFO guarantee_output: %s -> %s; %s -> %s" % [str(weak), str(fixed), str(ok_offer), str(same)])
	_check("R22 guarantee_output: an offer with no output card gets one in its last slot (the first two kept); an offer that has one is unchanged and draws no rng",
			fixed[0] == &"homing" and fixed[1] == &"frost" and Tuning.OUTPUT_CARDS.has(fixed[2]) and st != r.state
			and same == ok_offer and r.state == st2)
	# Revision 26 (changed spec, Codex for Rui): the 1.3 window is now followed by a ramp from 1.3 at 315 s to 1.0 at 345 s,
	# so 315 s reads 1.3 (was 1.0) and 345 s is the first 1.0; the other values are unchanged.
	_check("R23 endless_interval_scale: 1 before 135 s; 2.0 in 135-150 s; 1.5 while the first boss lives; 1.3 in 270-315 s, 1.3 at 315 s (Revision 26 ramp), 1.0 at 345 s; the largest only, never stacked",
			Tuning.endless_interval_scale(100.0, false) == 1.0 and Tuning.endless_interval_scale(140.0, false) == 2.0
			and Tuning.endless_interval_scale(140.0, true) == 2.0 and Tuning.endless_interval_scale(200.0, true) == 1.5
			and Tuning.endless_interval_scale(290.0, false) == 1.3 and Tuning.endless_interval_scale(290.0, true) == 1.5
			and is_equal_approx(Tuning.endless_interval_scale(315.0, false), 1.3) and Tuning.endless_interval_scale(345.0, false) == 1.0
			and Tuning.endless_interval_scale(150.0, false) == 1.0)
	_check("R23 the 6th card threshold is 50 and the 7th is still 72", Tuning.card_threshold(5) == 50 and Tuning.card_threshold(6) == 72)


## Revision 22 (new check): an iron and a shield scarecrow kill give 2 card XP each, a straw scarecrow 1; kills count 1 each.
func _rev22_23_rules() -> void:
	game.start_mode(Game.Mode.ENDLESS)
	game.spawning_enabled = false
	await _frames(2)
	var k0 := game.kills
	var x0 := game.card_xp
	for t: StringName in [&"iron", &"shield", &"scarecrow"]:
		var e := game.spawn_scarecrow(Vector2(20, 300), t)
		var n := 0
		while is_instance_valid(e) and not e.is_dead() and n < 20:    # a standing shield takes chips first (8 hits)
			e.hit(100000.0, &"none")
			n += 1
		await _frames(1)
	print("INFO card XP: kills %d -> %d, card_xp %d -> %d" % [k0, game.kills, x0, game.card_xp])
	_check("R22 iron and shield kills give 2 card XP, straw 1 (card_xp +5); kills +3", game.kills - k0 == 3 and game.card_xp - x0 == 5)

