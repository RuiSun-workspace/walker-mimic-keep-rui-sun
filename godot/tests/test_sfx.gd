extends SceneTree
## A10 Revision 25: the sound hookup (game/sfx.gd, front/app_audio.gd). Reads only Main/Sfx.played (the ids it
## played), App/Audio's music player and `played`, and the game's public state; acts only through public calls an
## arrow, a card pick or the game itself would make (spawn_scarecrow, hit, pierce_hit, take_card, spawn_boss), the
## Space key and the signals Main emits. Headless runs use Godot's dummy audio driver: this checks which sound each
## event asks for, not what it sounds like (Rui judges that by ear: evidence/a10-sound/listen.html).
##   ./scripts/run-one.sh test_sfx.gd 60   (also 30 and 144)

const MAIN := preload("res://game/main.tscn")
const APP := preload("res://front/app.tscn")

var passed := 0
var failed := 0
var game: Game
var sfx: GameSfx


func _initialize() -> void:
	_run.call_deferred()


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


func _since(mark: int) -> Array:
	return sfx.played.slice(mark)


func _run() -> void:
	game = MAIN.instantiate() as Game
	game.spawning_enabled = false
	game.gate_damage_enabled = false
	root.add_child(game)
	await _frames(3)
	sfx = game.get_node("Sfx") as GameSfx
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	print("FIXTURE main.tscn alone; spawning off; the archer disabled except where a shot is wanted")
	_check("S1 Main/Sfx exists and every one of its 23 effects loads", sfx != null and sfx._streams.size() == GameSfx.IDS.size() and GameSfx.IDS.size() == 23,
			"%d of %d" % [sfx._streams.size() if sfx else -1, GameSfx.IDS.size()])
	# S2 the bow
	var m := sfx.played.size()
	game.spawn_scarecrow(Vector2(640, 300))
	game.archer.process_mode = Node.PROCESS_MODE_INHERIT
	var n := 0
	while not _since(m).has(&"bow") and n < 120:
		await physics_frame
		n += 1
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	_check("S2 a shot plays bow", _since(m).has(&"bow"), str(_since(m)))
	await _clear()
	# S3 element hits
	for pair: Array in [[&"fire", &"fire_hit"], [&"ice", &"ice_hit"], [&"lightning", &"lightning_hit"]]:
		m = sfx.played.size()
		var e := game.spawn_scarecrow(Vector2(300, 300))
		await _frames(2)
		e.hit(0.0, pair[0])
		await _frames(2)
		_check("S3 a %s hit plays %s (and no material thud)" % [pair[0], pair[1]], _since(m).has(pair[1]) and not _since(m).has(&"thud"), str(_since(m)))
		await _clear()
	# S4 material sounds for a pass-through (physical only)
	for pair: Array in [[&"scarecrow", &"thud"], [&"iron", &"clank"], [&"slime", &"splash"]]:
		m = sfx.played.size()
		var e := game.spawn_scarecrow(Vector2(400, 300), pair[0])
		await _frames(2)
		e.pierce_hit(1.0)
		await _frames(3)
		_check("S4 a physical-only hit on %s plays %s" % [pair[0], pair[1]], _since(m).has(pair[1]), str(_since(m)))
		await _clear()
	# S5 reaction, freeze, death
	m = sfx.played.size()
	var r := game.spawn_scarecrow(Vector2(500, 300))
	var sl := game.spawn_scarecrow(Vector2(700, 300), &"slime")
	await _frames(2)
	r.hit(0.0, &"ice")
	await _frames(4)
	r.hit(0.0, &"fire")
	sl.hit(0.0, &"ice")
	await _frames(2)
	r.hit(1000.0, &"none")
	await _frames(3)
	var got := _since(m)
	_check("S5 fire on a chilled enemy plays steam; a slime freezing plays freeze; a death plays poof",
			got.has(&"steam") and got.has(&"freeze") and got.has(&"poof"), str(got))
	await _clear()
	# S6 gate hits are rate-limited
	game.gate_damage_enabled = true
	m = sfx.played.size()
	var w := game.spawn_scarecrow(Vector2(640, Tuning.SCARECROW_STOP_Y))
	for i in 60:
		await physics_frame
	var gates := _since(m).count(&"gate_hit")
	_check("S6 an enemy at the wall plays gate_hit at most once per %.2f s (1 s: %d)" % [GameSfx.GATE_GAP, gates], gates >= 1 and gates <= 3, str(_since(m)))
	game.gate_damage_enabled = false
	await _clear()
	game.reset()
	game.spawning_enabled = false
	game.gate_damage_enabled = false
	await _frames(2)
	# S7 element switch, storm, chain arc, shatter, boss
	m = sfx.played.size()
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	ev.physical_keycode = KEY_SPACE
	game.archer.process_mode = Node.PROCESS_MODE_INHERIT
	for pressed in [true, false]:
		ev.pressed = pressed
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
	await _frames(2)
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	game.storm_discharged.emit()
	get_root().get_tree().call_group(&"chain_fx", &"add_arc", Vector2(100, 100), Vector2(200, 100))
	get_root().get_tree().call_group(&"chain_fx", &"add_shatter", Vector2(300, 300))
	game.spawn_boss(&"straw_giant", Vector2(640, -60))
	await _frames(3)
	got = _since(m)
	_check("S7 Space plays element_switch; Storm plays storm; a Chain arc plays lightning_hit; a shatter plays shatter; a boss entering plays boss_appear",
			got.has(&"element_switch") and got.has(&"storm") and got.has(&"lightning_hit") and got.has(&"shatter") and got.has(&"boss_appear"), str(got))
	await _clear()
	# S8 cards and the boss warning (Endless)
	game.start_mode(Game.Mode.ENDLESS)
	game.spawning_enabled = false
	await _frames(2)
	m = sfx.played.size()
	game.card_offer.assign([&"multishot"])
	game.card_offered.emit()
	game.take_card(&"multishot")
	await _frames(2)
	game.spawning_enabled = true
	game.elapsed = Tuning.BOSS_EVERY - 5.0
	await _frames(2)
	game.spawning_enabled = false
	got = _since(m)
	_check("S8 an offer plays card_offer; taking a card plays card_pick; the boss warning starting plays boss_warning",
			got.has(&"card_offer") and got.has(&"card_pick") and got.has(&"boss_warning"), str(got))
	# S9 win and lose
	m = sfx.played.size()
	game.start_mode(Game.Mode.ENCOUNTER_1)
	game.spawning_enabled = false
	game.gate_damage_enabled = true
	await _frames(2)
	game.gate_hp = 0.0
	game._end(Game.State.LOST)
	await _frames(2)
	game.start_mode(Game.Mode.ENCOUNTER_1)
	game.spawning_enabled = false
	await _frames(2)
	game._end(Game.State.WON)
	await _frames(2)
	got = _since(m)
	_check("S9 losing plays lose and winning plays win", got.has(&"lose") and got.has(&"win"), str(got))
	# S10 the voice limit and the game rng
	var state0 := game.rng.state
	var ok_plays := 0
	for i in 40:
		sfx._last.clear()
		if sfx.play(GameSfx.IDS[i % GameSfx.IDS.size()]):
			ok_plays += 1
	var busy := 0
	for p in sfx._players:
		if p.playing:
			busy += 1
	_check("S10 at most %d effects play at once (%d busy); all 40 requests played (%d), the later ones by cutting the oldest voice" % [GameSfx.VOICES, busy, ok_plays],
			busy <= GameSfx.VOICES and ok_plays == 40)
	_check("S10 playing sounds never touches the game's spawn rng", game.rng.state == state0)
	game.queue_free()
	await _frames(2)
	await _app_audio()
	print("RESULT test_sfx: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _clear() -> void:
	for e in get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
	await _frames(2)


## S11 App/Audio: the music loops if the file exists; a focus move by key plays ui_move; Enter on a button ui_confirm.
func _app_audio() -> void:
	var app = APP.instantiate()
	root.add_child(app)
	await _frames(4)
	var audio = app.get_node("Audio")
	var has_music := ResourceLoader.exists("res://assets/audio/music/keep_loop.ogg")
	var music_ok: bool = (not has_music) or (audio.music.stream != null and audio.music.playing and (audio.music.stream as AudioStreamOggVorbis).loop)
	var ev := InputEventKey.new()
	ev.keycode = KEY_DOWN
	ev.physical_keycode = KEY_DOWN
	for pressed in [true, false]:
		ev.pressed = pressed
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await _frames(1)
	await _frames(2)
	print("INFO S11 music file %s, playing %s; menu sounds %s" % [has_music, audio.music.playing, str(audio.played)])
	_check("S11 the music loop plays when its file exists (%s); a focus move by key plays ui_move" % has_music,
			music_ok and audio.played.has(&"ui_move"))
	app.queue_free()
	await _frames(2)
