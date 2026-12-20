extends SceneTree
## A10 run 6: the front door by keyboard (CHANGE-BRIEF.md §2.5, §2.7, §7, §10.5 #1 and #3, Revision 7).
## Real InputEventKey events through Input.parse_input_event only, as test_element_input does.
## Reads: the App's screen(), save_store, game; the focus owner (Viewport.gui_get_focus_owner()); each
## control's name, accessibility_name, disabled, focus_mode and Label text; main's mode, state, elapsed,
## gate_hp; the archer's current_element; RunMenus.screen(); an enemy's position, hp, chill_time_left;
## get_tree().paused; AudioServer's Master bus volume; the save store's public getters and files on disk.
## Writes only setup values earlier tests also write (spawning_enabled, the archer's process_mode), calls
## App.use_save_file() (the injected path) and Scarecrow.hit() (a public method, as the damage tests do).
## Player fixtures (printed): key presses as printed; the archer stays at x 640 unless stated.
## Save files go under ../scratch-home/save-tests/test_front_door/, never user:// or the real folder;
## the real user data folder is listed read-only at the start and end and must be unchanged (Revision 6.9).
## Every screen's controls and their accessibility_name are printed as "A11Y" lines, and every focus order
## as "FOCUS" lines: the log is the evidence for §2.7.
##   ./scripts/run-one.sh test_front_door.gd 60 600   (also 30 and 144)

const APP := preload("res://front/app.tscn")
const FACTS := {    # Revision 7.2, typed here from the brief (not read from the game's script)
	&"scarecrow": "Straw. Catches fire.",
	&"shield": "Arrows chip its shield; fire burns it faster.",     # Revision 15.4, typed from the brief (changed spec; was Revision 7.2's "Its shield stops arrows until the shield burns away.")
	&"iron": "Fire and plain arrows barely hurt it. Lightning runs through it.",
	&"slime": "Very fast, comes in threes, does not burn. Lightning runs through it; ice freezes it.",
}
const SOURCES := ["res://front/app.gd", "res://front/title_screen.gd", "res://front/enemy_card_screen.gd",
	"res://front/settings_panel.gd", "res://front/menu_util.gd", "res://front/enemy_icon.gd",
	"res://front/card_icon.gd", "res://game/run_menus.gd", "res://game/hud.gd"]

var passed := 0
var failed := 0
var app                   # front/app.gd (no class_name), untyped
var base := ""
var real_dir := ""
var save_path := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var real_before := _real_listing_start()
	base = ProjectSettings.globalize_path("res://").path_join("../../scratch-home/save-tests/test_front_door").simplify_path()
	_rm_tree(base)
	DirAccess.make_dir_recursive_absolute(base)
	save_path = base.path_join("save.json")
	print("FIXTURE key presses as printed; save files under %s" % base)

	app = APP.instantiate()
	root.add_child(app)
	await _frames(3)
	_check("S0 in a test session the title opens no save file (save_store null)", app.save_store == null)
	app.use_save_file(save_path)
	_check("S0 the injected save path loads (missing file: defaults)",
			app.save_store != null and app.save_store.last_load_status() == SaveStore.LoadStatus.MISSING)
	await _frames(2)

	await _title()
	await _enemy_card_and_space()
	await _pause_menu()
	await _settings_from_pause()
	await _quit_mid_fight()
	await _endless_end_screen()
	await _settings_from_title()
	await _title_records_and_warning()
	_no_draw_string()

	paused = false
	app.queue_free()
	await _frames(2)
	_rm_tree(base)
	_real_listing_end(real_before)
	print("RESULT test_front_door: %d passed, %d failed" % [passed, failed])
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


## One key press and release, then two drawn frames (a screen grabs focus deferred, §2.7).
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


func _focus() -> String:
	var f := root.gui_get_focus_owner()
	return "(none)" if f == null else String(f.name)


## Presses `code` n times and returns the focus owner's name after each press.
func _order(code: Key, n: int) -> Array:
	var seen := []
	for i in n:
		await _press(code)
		seen.append(_focus())
	return seen


func _controls(n: Node, out: Array) -> void:
	if n is Control:
		out.append(n)
	for c in n.get_children():
		_controls(c, out)


## Prints every control of a screen with its accessibility_name; true if every non-container has one.
func _names(label: String, screen_root: Node) -> bool:
	var all := []
	_controls(screen_root, all)
	var ok := true
	for c: Control in all:
		var an := str(c.get("accessibility_name"))
		var kind := "layout" if c is Container else "control"
		print("A11Y %s %s %s %s \"%s\"" % [label, kind, c.get_class(), c.name, an])
		if not c is Container:
			ok = ok and an != ""
	return ok


func _menus():                   # game/run_menus.gd (no class_name), untyped
	return app.game.get_node("RunMenus") if app.game != null else null


func _element() -> StringName:
	return app.game.archer.current_element


func _bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()


func _reload() -> SaveStore:
	var t := SaveStore.new(save_path)
	t.load_file()
	return t


func _wait_state(s: Game.State, cap: int) -> void:
	var n := 0
	while app.game.state != s and n < cap:
		await physics_frame
		n += 1


func _rm_tree(p: String) -> void:
	if base == "" or not p.begins_with(base):
		push_error("refusing to remove %s" % p)
		return
	if DirAccess.dir_exists_absolute(p):
		var d := DirAccess.open(p)
		for f in d.get_files():
			DirAccess.remove_absolute(p.path_join(f))
		for sub in d.get_directories():
			_rm_tree(p.path_join(sub))
		DirAccess.remove_absolute(p)
	elif FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)


# ---- T1 title ---------------------------------------------------------------------------------------------

func _title() -> void:
	print("---- T1 title: open, names, focus order, Esc ----")
	var t = app.title
	_check("T1 the title is open and Encounter 1 has focus (grab_focus on open)",
			app.screen() == &"title" and _focus() == "Encounter1", "%s / %s" % [app.screen(), _focus()])
	_check("T1 every control on the title has an accessibility_name", _names("title", t.root))
	# Revision 23 (changed spec): the teaching levels are not built, so their rows are hidden (was "shown disabled").
	_check("T1 Level 1 and Level 2 are hidden (not built), disabled and cannot take focus",
			not t.level_1.is_visible_in_tree() and not t.level_2.is_visible_in_tree() and t.level_1.disabled and t.level_2.disabled
			and t.level_1.focus_mode == Control.FOCUS_NONE and t.level_2.focus_mode == Control.FOCUS_NONE)
	var down = await _order(KEY_DOWN, 5)
	print("FOCUS title: Encounter1, Down x5 -> %s" % str(down))
	_check("T1 Down walks Encounter 2, Endless, Settings, Quit and wraps to Encounter 1 (Levels skipped)",
			down == ["Encounter2", "Endless", "Settings", "Quit", "Encounter1"], str(down))
	var up = await _order(KEY_UP, 2)
	print("FOCUS title: Encounter1, Up x2 -> %s" % str(up))
	_check("T1 Up goes the other way (Quit, Settings)", up == ["Quit", "Settings"], str(up))
	await _order(KEY_DOWN, 2)
	_check("T1 empty save: Not cleared yet x2, No best time yet, no warning",
			t.encounter_1_record.text == "Not cleared yet" and t.encounter_2_record.text == "Not cleared yet"
			and t.endless_record.text == "No best time yet" and t.save_warning.text == "",
			"%s / %s / %s / %s" % [t.encounter_1_record.text, t.encounter_2_record.text, t.endless_record.text, t.save_warning.text])
	await _press(KEY_ESCAPE)
	_check("T1 Esc on the title does nothing (Revision 7.3)", app.screen() == &"title" and _focus() == "Encounter1",
			"%s / %s" % [app.screen(), _focus()])


# ---- T2 enemy card, Space routing --------------------------------------------------------------------

func _rows_ok(types: Array) -> bool:
	var card = app.enemy_card
	var rows: Array = card.rows.get_children()
	var ok: bool = card.listed() == types and rows.size() == types.size()
	for i in mini(rows.size(), types.size()):
		var name_l := rows[i].get_node("Text/Name") as Label
		var fact_l := rows[i].get_node("Text/Fact") as Label
		var icon := rows[i].get_node("Icon") as Control
		print("CARD %s: icon %s, \"%s\", \"%s\"" % [types[i], icon.get("look"), name_l.text, fact_l.text])
		ok = ok and fact_l.text == FACTS[types[i]] and icon.get("look") == types[i]
	return ok


func _enemy_card_and_space() -> void:
	print("---- T2 enemy card and Space: Space on Encounter 1, Down x2, Esc, Enter, Space on Start, Space in play ----")
	var has_space := false
	var accept: Array[String] = []
	for e in InputMap.action_get_events("ui_accept"):
		accept.append(e.as_text())
		if e is InputEventKey and ((e as InputEventKey).keycode == KEY_SPACE or (e as InputEventKey).physical_keycode == KEY_SPACE):
			has_space = true
	print("INFO ui_accept events: %s" % str(accept))
	_check("T2 Godot's built-in ui_accept includes Space (so a focused button takes it, §2.1)", has_space)
	await _press(KEY_SPACE)
	_check("T2 Space on Encounter 1 opens its enemy card, Start has focus",
			app.screen() == &"enemy_card" and _focus() == "Start" and app.game == null, "%s / %s" % [app.screen(), _focus()])
	_check("T2 Encounter 1's card lists the scarecrow and the slime with Revision 7.2's lines and their icons",
			_rows_ok([&"scarecrow", &"slime"]))
	await _frames(1)
	_check("T2 every control on the enemy card has an accessibility_name", _names("enemy_card_e1", app.enemy_card.root))
	var down = await _order(KEY_DOWN, 2)
	print("FOCUS enemy card: Start, Down x2 -> %s" % str(down))
	_check("T2 enemy card focus order Start, Back (wraps)", down == ["Back", "Start"], str(down))
	await _press(KEY_ESCAPE)
	_check("T2 Esc on the enemy card goes back to the title, focus on the button that opened it",
			app.screen() == &"title" and _focus() == "Encounter1", "%s / %s" % [app.screen(), _focus()])
	await _press(KEY_ENTER)
	_check("T2 Enter on Encounter 1 opens the card again", app.screen() == &"enemy_card" and _focus() == "Start")
	await _press(KEY_SPACE)
	await _frames(1)
	var g: Game = app.game
	_check("T2 Space on Start starts Encounter 1 (PLAYING), nothing has focus, and the element is still fire",
			g != null and g.mode == Game.Mode.ENCOUNTER_1 and g.state == Game.State.PLAYING and g.menus_enabled
			and _focus() == "(none)" and _element() == &"fire" and app.screen() == &"game",
			"game %s focus %s element %s" % [g, _focus(), _element() if g else &""])
	_check("T2 the run uses the session's store (one store per session, §7)", g != null and g.save_store == app.save_store)
	await _press(KEY_SPACE)
	_check("T2 in play, with nothing focused, Space switches the element (lightning)", _element() == &"lightning",
			str(_element()))


# ---- T3 pause menu -------------------------------------------------------------------------------------

func _first_enemy() -> Scarecrow:
	for e in app.game.enemies.get_children():
		var s := e as Scarecrow
		if s != null and not s.is_dead() and not s.is_queued_for_deletion():
			return s
	return null


func _pause_menu() -> void:
	print("---- T3 pause menu: wait for the first scarecrow, ice it (hit), P, Down x4, wait 120 ticks, Space; Esc, Esc ----")
	var g: Game = app.game
	var n := 0
	while _first_enemy() == null and n < 300:
		await physics_frame
		n += 1
	var e := _first_enemy()
	if e == null:
		_check("(setup) a scarecrow is on the field", false)
		return
	e.hit(Tuning.ARROW_DAMAGE, &"ice")
	await _ticks(2)
	await _press(KEY_P)
	var m = _menus()
	_check("T3 P pauses and opens the pause menu with Resume focused",
			paused and m.screen() == &"pause" and _focus() == "Resume", "paused %s screen %s focus %s" % [paused, m.screen(), _focus()])
	_check("T3 every control on the pause menu has an accessibility_name", _names("pause", m.pause_box))
	var down = await _order(KEY_DOWN, 4)
	print("FOCUS pause: Resume, Down x4 -> %s" % str(down))
	_check("T3 pause focus order Resume, Restart, Settings, Quit to title (wraps)",
			down == ["Restart", "Settings", "QuitToTitle", "Resume"], str(down))
	var t0 := g.elapsed
	var p0 := e.position
	var hp0 := e.hp
	var chill0 := e.chill_time_left
	await _ticks(120)
	_check("T3 120 ticks paused: elapsed, the scarecrow's position, HP and chill time do not change (§10.5 #3)",
			g.elapsed == t0 and e.position == p0 and e.hp == hp0 and e.chill_time_left == chill0 and chill0 > 0.0,
			"elapsed %.4f/%.4f pos %s/%s hp %.2f/%.2f chill %.4f/%.4f" % [t0, g.elapsed, p0, e.position, hp0, e.hp, chill0, e.chill_time_left])
	await _press(KEY_SPACE)
	_check("T3 Space on Resume resumes, closes the menu, drops focus, and does not switch the element (still lightning)",
			not paused and m.screen() == &"" and _focus() == "(none)" and _element() == &"lightning",
			"paused %s screen %s focus %s element %s" % [paused, m.screen(), _focus(), _element()])
	await _ticks(2)
	_check("T3 the chill runs again after the resume", is_instance_valid(e) and e.chill_time_left < chill0)
	await _press(KEY_ESCAPE)
	var esc_paused: bool = paused and m.screen() == &"pause"
	await _press(KEY_ESCAPE)
	_check("T3 Esc pauses, and Esc on the pause menu resumes", esc_paused and not paused and m.screen() == &"")


# ---- T4 settings from the pause menu, restart -------------------------------------------------------

func _settings_from_pause() -> void:
	print("---- T4 settings from pause: P, Down x2, Enter, Down x2, Left x2, Esc; Enter, P; Enter, Down, Enter; Up, Enter ----")
	var g: Game = app.game
	var st: SaveStore = app.save_store
	var s = app.settings
	await _press(KEY_P)
	await _order(KEY_DOWN, 2)
	await _press(KEY_ENTER)
	_check("T4 Settings from the pause menu opens the panel over the paused run, slider focused",
			app.screen() == &"settings" and paused and _focus() == "MasterVolume", "%s / %s" % [app.screen(), _focus()])
	_check("T4 every control on Settings has an accessibility_name", _names("settings", s.root))
	var down = await _order(KEY_DOWN, 2)
	print("FOCUS settings: MasterVolume, Down x2 -> %s" % str(down))
	_check("T4 settings focus order MasterVolume, Back (wraps)", down == ["Back", "MasterVolume"], str(down))
	var writes0 := st.write_count()
	await _press(KEY_LEFT)
	await _press(KEY_LEFT)
	var db := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master"))
	print("INFO volume after Left x2: store %.17f, slider %.17f, Master bus %.6f dB (linear_to_db(0.9) = %.6f), writes %d -> %d" % [
		st.master_volume(), s.slider.value, db, linear_to_db(0.9), writes0, st.write_count()])
	_check("T4 Left x2 sets the volume to 0.9: two slider steps, two writes (Revision 7.3), file reloads equal",
			absf(st.master_volume() - 0.9) < 1e-9 and st.write_count() == writes0 + 2 and _reload().master_volume() == st.master_volume(),
			"vol %.17f writes %d" % [st.master_volume(), st.write_count()])
	_check("T4 the Master bus volume follows: linear_to_db(0.9) within 0.001 dB, not muted",
			absf(db - linear_to_db(0.9)) < 0.001 and not AudioServer.is_bus_mute(0), "%.6f" % db)
	await _press(KEY_ESCAPE)
	_check("T4 Esc closes Settings only: still paused, pause menu open, focus back on its Settings button",
			app.screen() == &"game" and paused and _menus().screen() == &"pause" and _focus() == "Settings",
			"%s paused %s focus %s" % [app.screen(), paused, _focus()])
	await _press(KEY_ENTER)
	await _press(KEY_P)
	_check("T4 P on Settings closes it and does not resume the run", not s.is_open() and paused and _focus() == "Settings")
	var bytes := _bytes(save_path)
	var writes1 := st.write_count()
	await _press(KEY_ENTER)
	await _press(KEY_DOWN)
	await _press(KEY_ENTER)
	_check("T4 Back with no change closes Settings and writes nothing", not s.is_open() and st.write_count() == writes1
			and _bytes(save_path) == bytes and _focus() == "Settings")
	var t_before := g.elapsed
	await _press(KEY_UP)
	await _press(KEY_ENTER)
	_check("T4 Restart from the pause menu: a fresh Encounter 1, unpaused, nothing saved (§7)",
			not paused and g.state == Game.State.PLAYING and g.mode == Game.Mode.ENCOUNTER_1 and g.elapsed < t_before
			and g.gate_hp == Tuning.GATE_HP and _element() == &"fire" and st.write_count() == writes1 and _bytes(save_path) == bytes,
			"paused %s elapsed %.4f (was %.4f) writes %d" % [paused, g.elapsed, t_before, st.write_count()])


# ---- T5 quit to title in the middle of a fight -----------------------------------------------------

func _quit_mid_fight() -> void:
	print("---- T5 quit to title mid-fight: wait for a scarecrow and an arrow, ice it, P, Down x3, Enter ----")
	var g: Game = app.game
	var st: SaveStore = app.save_store
	var n := 0
	while (_first_enemy() == null or g.arrows.get_child_count() == 0) and n < 600:
		await physics_frame
		n += 1
	var e := _first_enemy()
	if e != null:
		e.hit(Tuning.ARROW_DAMAGE, &"ice")
	var refs: Array = g.enemies.get_children() + g.arrows.get_children() + g.get_node("World/Effects").get_children()
	refs.append(g)
	print("INFO before quitting: %d enemies, %d arrows, elapsed %.3f s, chilled %s" % [
		g.enemies.get_child_count(), g.arrows.get_child_count(), g.elapsed, e != null and e.is_chilled()])
	var bytes := _bytes(save_path)
	var writes := st.write_count()
	await _press(KEY_P)
	await _order(KEY_DOWN, 3)
	_check("(setup) Quit to title is focused", _focus() == "QuitToTitle", _focus())
	await _press(KEY_ENTER)
	await _frames(1)
	var alive := refs.filter(func(r) -> bool: return is_instance_valid(r))
	_check("T5 Quit to title shows the title (Encounter 1 focused), unpaused, no game",
			app.screen() == &"title" and app.game == null and not paused and _focus() == "Encounter1",
			"%s game %s paused %s focus %s" % [app.screen(), app.game, paused, _focus()])
	_check("T5 the run is gone: Main, every enemy, arrow and effect freed, the enemies group empty, statuses gone with them",
			alive.is_empty() and root.get_tree().get_nodes_in_group("enemies").is_empty(), "%d still valid" % alive.size())
	_check("T5 an abandoned run records nothing (no write, file unchanged)", st.write_count() == writes and _bytes(save_path) == bytes)


# ---- T6 Endless, loss, end screen ----------------------------------------------------------------------

func _lose_now() -> void:
	var g: Game = app.game
	g.spawning_enabled = false
	g.archer.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 12:
		g.spawn_scarecrow(Vector2(80 + i * 100, Tuning.SCARECROW_STOP_Y))
	await _wait_state(Game.State.LOST, 600)


func _endless_end_screen() -> void:
	print("---- T6 Endless: Down x2, Enter, Space on Start; FIXTURE spawning off, archer disabled, 12 scarecrows at the wall ----")
	var st: SaveStore = app.save_store
	await _order(KEY_DOWN, 2)
	await _press(KEY_ENTER)
	_check("T6 Endless's card lists all four enemies with Revision 7.2's lines",
			app.screen() == &"enemy_card" and _rows_ok([&"scarecrow", &"shield", &"iron", &"slime"]))
	await _frames(1)
	_check("T6 every control on the Endless enemy card has an accessibility_name", _names("enemy_card_endless", app.enemy_card.root))
	await _press(KEY_SPACE)
	var g: Game = app.game
	_check("T6 Space on Start starts Endless", g != null and g.mode == Game.Mode.ENDLESS and g.state == Game.State.PLAYING)
	await _lose_now()
	await _frames(2)
	var first := g.elapsed
	var m = _menus()
	_check("T6 the loss opens the end-of-run menu with Retry focused",
			g.state == Game.State.LOST and m.screen() == &"end" and _focus() == "Retry", "%s / %s" % [m.screen(), _focus()])
	_check("T6 every control on the end menu has an accessibility_name", _names("end", m.end_box))
	var down = await _order(KEY_DOWN, 2)
	print("FOCUS end: Retry, Down x2 -> %s" % str(down))
	_check("T6 end focus order Retry, Title (wraps)", down == ["Title", "Retry"], str(down))
	await _press(KEY_ESCAPE)
	_check("T6 Esc on the end screen does nothing (Revision 7.3)", g.state == Game.State.LOST and m.screen() == &"end" and _focus() == "Retry")
	# Revision 8: the file holds the full-precision decimal of game.elapsed at the loss; the store's value
	# is what that text reads back as (equal to the reloaded file, exactly).
	var first_text := "\"best_time\": %s" % JSON.stringify(first, "", false, true)
	print("INFO first loss: game.elapsed %.17f, written as %s; store %.17f, reloaded file %.17f" % [
		first, first_text, st.endless_best_time(), _reload().endless_best_time()])
	_check("T6 the Endless loss saved its time (%.4f s): the file holds its full-precision decimal, the store equals the reloaded file" % first,
			first > 0.0 and FileAccess.get_file_as_string(save_path).contains(first_text)
			and st.endless_best_time() == _reload().endless_best_time(),
			"store %.17f reload %.17f" % [st.endless_best_time(), _reload().endless_best_time()])
	await _press(KEY_SPACE)
	_check("T6 Space on Retry restarts Endless on fire, menu closed, nothing focused",
			g.state == Game.State.PLAYING and g.mode == Game.Mode.ENDLESS and g.elapsed < 0.1 and g.elapsed < first
			and _element() == &"fire"
			and m.screen() == &"" and _focus() == "(none)", "state %d elapsed %.4f screen %s focus %s" % [g.state, g.elapsed, m.screen(), _focus()])
	await _lose_now()
	await _frames(2)
	var second := g.elapsed
	var best := maxf(first, second)
	print("INFO second loss: state %d, screen %s, focus %s" % [g.state, m.screen(), _focus()])
	await _press(KEY_DOWN)
	print("INFO after Down: focus %s" % _focus())
	await _press(KEY_ENTER)
	var t = app.title
	print("INFO Endless runs: %.4f s, %.4f s; title says \"%s\"" % [first, second, t.endless_record.text])
	_check("T6 Enter on Title from the end menu shows the title with the session's Endless best (%s)" % t.clock(best),
			app.screen() == &"title" and app.game == null and t.endless_record.text == "Best %s" % t.clock(st.endless_best_time())
			and t.clock(st.endless_best_time()) == t.clock(best), "%s screen %s store %.17f best run %.17f" % [
			t.endless_record.text, app.screen(), st.endless_best_time(), best])
	# Revision 8 (restating 6.1): the file holds the full-precision decimal of a run's game.elapsed, and the
	# store equals the reloaded file exactly.
	var file_text := FileAccess.get_file_as_string(save_path)
	var json_best := file_text.substr(file_text.find("\"best_time\""), 40).get_slice("\n", 0).strip_edges()
	print("INFO Endless best: runs %.17f / %.17f; written as %s; store %.17f; reloads as %.17f" % [first, second,
			json_best, st.endless_best_time(), _reload().endless_best_time()])
	_check("T6 the store's Endless best equals the reloaded save file exactly, and the file holds a run's full-precision decimal (Revision 8)",
			st.endless_best_time() == _reload().endless_best_time()
			and (json_best == "\"best_time\": %s" % JSON.stringify(first, "", false, true)
				or json_best == "\"best_time\": %s" % JSON.stringify(second, "", false, true)),
			"store %.17f reload %.17f text %s" % [st.endless_best_time(), _reload().endless_best_time(), json_best])


# ---- T7 settings from the title -------------------------------------------------------------------------

func _settings_from_title() -> void:
	print("---- T7 settings from the title: Down x3, Enter, Right, Esc ----")
	var st: SaveStore = app.save_store
	await _order(KEY_DOWN, 3)
	await _press(KEY_ENTER)
	_check("T7 Settings from the title opens the panel, slider focused, showing the saved 0.9",
			app.screen() == &"settings" and _focus() == "MasterVolume" and absf(app.settings.slider.value - 0.9) < 1e-9)
	var writes := st.write_count()
	await _press(KEY_RIGHT)
	await _press(KEY_ESCAPE)
	var db := AudioServer.get_bus_volume_db(0)
	_check("T7 Right saves 0.95 (one write), Esc returns to the title with Settings focused",
			absf(_reload().master_volume() - 0.95) < 1e-9 and st.write_count() == writes + 1 and app.screen() == &"title"
			and _focus() == "Settings" and absf(db - linear_to_db(0.95)) < 0.001,
			"saved %.17f writes %d screen %s focus %s db %.6f" % [_reload().master_volume(), st.write_count(), app.screen(), _focus(), db])
	await _order(KEY_UP, 3)


# ---- T8 title records and warning -----------------------------------------------------------------------

func _title_records_and_warning() -> void:
	print("---- T8 title records from an injected file, then a damaged file's warning ----")
	var dir := base.path_join("records")
	DirAccess.make_dir_recursive_absolute(dir)
	var p := dir.path_join("save.json")
	var d := SaveStore.defaults()
	d["records"]["encounter_1"] = {"cleared": true, "best_gate_hp": 61.5}
	d["endless"]["best_time"] = 83.4
	d["settings"]["master_volume"] = 0.5
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(JSON.stringify(d, "\t", false, true))
	f.close()
	app.use_save_file(p)
	var t = app.title
	print("INFO title records: \"%s\" / \"%s\" / \"%s\", warning \"%s\"" % [
		t.encounter_1_record.text, t.encounter_2_record.text, t.endless_record.text, t.save_warning.text])
	_check("T8 the title shows each record: Encounter 1 cleared with best gate 62 / 100, Encounter 2 not cleared, Endless best 1:23",
			t.encounter_1_record.text == "Cleared, best gate 62 / 100" and t.encounter_2_record.text == "Not cleared yet"
			and t.endless_record.text == "Best 1:23" and t.save_warning.text == "")
	_check("T8 loading a file applies its saved volume to the Master bus (0.5)",
			absf(AudioServer.get_bus_volume_db(0) - linear_to_db(0.5)) < 0.001)
	var bad_dir := base.path_join("damaged")
	DirAccess.make_dir_recursive_absolute(bad_dir)
	var bp := bad_dir.path_join("save.json")
	f = FileAccess.open(bp, FileAccess.WRITE)
	f.store_string("this is not json")
	f.close()
	app.use_save_file(bp)
	print("INFO title warning: \"%s\"" % t.save_warning.text)
	_check("T8 a damaged save file's warning is shown on the title (and the records fall back to defaults)",
			t.save_warning.text == SaveStore.WARN_CORRUPT and t.encounter_1_record.text == "Not cleared yet"
			and FileAccess.file_exists(bp + ".bad"))


func _no_draw_string() -> void:
	var hits: Array[String] = []
	for p: String in SOURCES:
		if FileAccess.get_file_as_string(p).contains("draw_string"):
			hits.append(p)
	_check("T9 no menu or HUD script calls draw_string (%d files read)" % SOURCES.size(), hits.is_empty(), str(hits))


# ---- the player's real folder, read-only (Revision 6.9) --------------------------------------------------

func _real_listing_start() -> Dictionary:
	var appdata := OS.get_environment("REAL_APPDATA").replace("\\", "/")
	if appdata == "":
		print("REAL_APPDATA is empty: this run was not started through scripts/scratch-env.sh")
		_check("REAL_APPDATA is set (scripts/scratch-env.sh)", false)
		return {}
	real_dir = appdata.path_join("Godot/app_userdata/Mimic Keep")
	print("INFO user:// is %s; the real folder is %s" % [OS.get_user_data_dir(), real_dir])
	_check("user:// is not the player's real folder (the scratch backstop is active)",
			not OS.get_user_data_dir().replace("\\", "/").to_lower().begins_with(real_dir.to_lower()))
	var listing := _listing(real_dir)
	print("INFO real folder at start: %d files" % listing.size())
	return listing


func _real_listing_end(before: Dictionary) -> void:
	if real_dir == "":
		return
	var after := _listing(real_dir)
	var diff: Array[String] = []
	for k: String in before:
		if not after.has(k):
			diff.append("gone %s" % k)
		elif after[k] != before[k]:
			diff.append("changed %s" % k)
	for k: String in after:
		if not before.has(k):
			diff.append("new %s" % k)
	_check("the player's real folder is unchanged from start to end (%d files: path, size, SHA-256)" % after.size(),
			diff.is_empty(), ", ".join(diff))


func _listing(dir: String, rel: String = "") -> Dictionary:
	var out := {}
	var here := dir.path_join(rel) if rel != "" else dir
	if not DirAccess.dir_exists_absolute(here):
		return out
	for f in DirAccess.get_files_at(here):
		var r := rel.path_join(f) if rel != "" else f
		var full := dir.path_join(r)
		var size := -1
		var fa := FileAccess.open(full, FileAccess.READ)
		if fa:
			size = fa.get_length()
			fa.close()
		out[r] = "%d %s" % [size, FileAccess.get_sha256(full)]
	for sub in DirAccess.get_directories_at(here):
		out.merge(_listing(dir, rel.path_join(sub) if rel != "" else sub))
	return out
