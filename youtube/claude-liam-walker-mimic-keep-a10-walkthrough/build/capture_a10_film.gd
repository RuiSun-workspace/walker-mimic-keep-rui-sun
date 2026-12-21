extends SceneTree
## A10 film captures (Claude, 2026-12-20): SCRIPTED-INPUT captures of the frozen game source d356dd0, for both A10
## films. Copied into an isolated capture copy (F:/7270/capture-build-a10, `git archive d356dd0 godot`) at
## res://tools/capture_a10_film.gd; never part of the submitted game. Run windowed with Movie Maker and a capture-only
## user-data folder (APPDATA=F:/7270/a10-captures/appdata), never the player's own:
##   Godot_v4.7.2-stable_win64_console.exe --path godot --fixed-fps 30 --write-movie F:/7270/a10-captures/<t>/f.png
##       --script res://tools/capture_a10_film.gd -- <t>
## Every action is a real input event (keys through Input.parse_input_event, the mouse mark and movement through
## tests/encounter_bot.gd, which acts only through input). The save file is the game's own store, injected with
## App.use_save_file("user://save.json") because a --script session saves nothing by itself.
##   front   title -> Encounter 1 (enemy card) -> right play to the win -> Title (the record shows)
##   relaunch a new process: the title alone, reading the save file the "front" take wrote
##   enc2    title -> Encounter 2 -> right play (shields with fire, the iron with lightning) to the win
##   endless title -> Endless -> the strong stand-in player, cards chosen with the keyboard, pause and resume,
##           F3 steering view for 8 s, the first boss, to 190 s
##   fail    title -> Encounter 1 -> fire only, chasing: the gate falls -> Retry with the keyboard
##   crowd   title -> Endless -> a weak player (fire only, chasing), cards with the keyboard, F3 on from 45 s and left on,
##           until the gate falls (or 260 s): a dense field for the steering view, a boss on screen
const APP := preload("res://front/app.tscn")
const Bot := preload("res://tests/encounter_bot.gd")
const BAL := preload("res://tools/balance_endless.gd")
const PICK: Array[StringName] = [&"multishot", &"quick_shot", &"chain_lightning", &"high_voltage", &"pierce",
	&"sharp_arrows", &"storm", &"overload", &"repairer", &"thick_gate", &"blaze", &"wildfire", &"frost", &"melt",
	&"homing", &"brittle", &"frost_nova"]
var app
var log_lines: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _note(s: String) -> void:
	var line := "%6d %s" % [Engine.get_process_frames(), s]
	log_lines.append(line)
	print(line)


func _key(k: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = down
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await process_frame


func _wait(seconds: float) -> void:
	for i in int(seconds * 30.0):
		await process_frame


func _start(mode_downs: int) -> Game:
	for i in mode_downs:
		await _key(KEY_DOWN)
		await _wait(0.3)
	await _wait(0.6)
	await _key(KEY_ENTER)                 # the mode -> its enemy card
	_note("enemy card")
	await _wait(3.5)
	await _key(KEY_ENTER)                 # Start
	await _wait(0.3)
	return app.game


func _play(g: Game, bot, until_s: float, endless: bool = false, crowd: bool = false) -> void:
	var paused_once := crowd
	var f3_on := false
	while g.state == Game.State.PLAYING and g.elapsed < until_s:
		if endless and not g.card_offer.is_empty():
			await _wait(Tuning.CARD_FLY_TIME + Tuning.CARD_INPUT_GUARD + 0.6)
			var i := 0
			for id in PICK:
				if g.card_offer.has(id):
					i = g.card_offer.find(id)
					break
			for k in i:
				await _key(KEY_D)
				await _wait(0.25)
			_note("card %s" % str(g.card_offer[i]))
			await _key(KEY_ENTER)
			await _wait(0.3)
			continue
		if endless and not paused_once and g.elapsed > 60.0:
			paused_once = true
			bot.release()
			_note("pause")
			await _key(KEY_ESCAPE)
			await _wait(2.5)
			await _key(KEY_ESCAPE)
			_note("resume")
		if crowd and not f3_on and g.elapsed > 45.0:
			f3_on = true
			_note("F3 on (left on)")
			await _key(KEY_F3)
		if endless and not crowd and not f3_on and g.elapsed > 100.0:
			f3_on = true
			_note("F3 on")
			await _key(KEY_F3)
		if endless and not crowd and f3_on and g.elapsed > 108.0 and g.elapsed < 108.1:
			_note("F3 off")
			await _key(KEY_F3)
		bot.step()
		await physics_frame
	bot.release()


func _run() -> void:
	var take: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "front"
	app = APP.instantiate()
	root.add_child(app)
	await process_frame
	app.use_save_file("user://save.json")
	_note("take %s, title" % take)
	await _wait(2.0 if take != "relaunch" else 17.0)
	match take:
		"front":
			var g := await _start(0)
			await _play(g, Bot.new(g, self, &"e1_right", &"e1_right"), 1e9)
			_note("end state %d gate %.1f" % [g.state, g.gate_hp])
			await _wait(3.0)
			await _key(KEY_DOWN)
			await _wait(0.4)
			await _key(KEY_ENTER)          # Title
			_note("title with the record")
			await _wait(4.0)
		"enc2":
			var g := await _start(1)
			await _play(g, Bot.new(g, self, &"e2_right", &"e2_right"), 1e9)
			_note("end state %d gate %.1f" % [g.state, g.gate_hp])
			await _wait(3.0)
		"endless":
			var g := await _start(2)
			await _play(g, BAL.StrongBot.new(g, self, &"e2_right", &"e2_right"), 190.0, true)
			_note("stop at %.1f s, gate %.1f, cards %d, bosses %d" % [g.elapsed, g.gate_hp, g.cards_taken.size(), g.bosses_killed])
		"crowd":
			var g := await _start(2)
			await _play(g, Bot.new(g, self, &"chase", &"fire"), 260.0, true, true)
			_note("end state %d gate %.1f at %.2f s, bosses %d" % [g.state, g.gate_hp, g.elapsed, g.bosses_spawned])
			await _wait(3.0)
		"fail":
			var g := await _start(0)
			await _play(g, Bot.new(g, self, &"chase", &"fire"), 1e9)
			_note("end state %d gate %.1f at %.2f s" % [g.state, g.gate_hp, g.elapsed])
			await _wait(3.0)
			await _key(KEY_ENTER)          # Retry (focused first)
			_note("retry")
			var g2: Game = app.game
			await _play(g2, Bot.new(g2, self, &"e1_right", &"e1_right"), 12.0)
	var f := FileAccess.open("res://../capture-%s.log" % take, FileAccess.WRITE)
	if f:
		f.store_string("\n".join(log_lines) + "\n")
	quit(0)
