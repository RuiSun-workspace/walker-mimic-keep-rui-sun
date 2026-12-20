extends SceneTree
## External visual fixture for the real front door, card flight, elemental turns, and pause.
## Uses only an empty test-save path beneath the specified capture folder. The only gameplay setup consists of seeded spawns and public hits.
const APP := preload("res://front/app.tscn")
var output: String
var game: Game
var menus
var keep
var frames := 0
var failed := false

func _initialize() -> void:
	output = OS.get_cmdline_user_args()[0]
	run.call_deferred()

func wait_frames(n: int) -> void:
	for i in n:
		await process_frame

func tap(k: Key) -> void:
	for down in [true,false]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = down
		Input.parse_input_event(ev)
		Input.flush_buffered_events()

func check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		print("FAIL ",what)

func snap(id: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	check(img.save_png(output+"/"+id+".png")==OK,id+" write")
	frames += 1
	if game:
		print(id,"  ",menus.screen(),"  Mimi=",keep.is_mimi_open(),"  ",game.archer.current_element,"  fly=",snappedf(menus.card_fly_left,.001),"  paused=",paused)
	else:
		print(id,"  ",img.get_size())

func defeat() -> void:
	var s := game.spawn_scarecrow(Vector2(20,500))
	for i in 4:
		s.hit(Tuning.ARROW_DAMAGE,&"lightning")

func run() -> void:
	var door = APP.instantiate()
	root.add_child(door)
	check(door.screen()==&"title" and door.save_store==null,"Title and no production save store")
	var fixture := output.path_join("menus_fixture_%s.json" % Time.get_ticks_usec())
	door.use_save_file(fixture)
	await wait_frames(16)
	await snap("title")
	door.title.endless.grab_focus()
	tap(KEY_ENTER)
	await wait_frames(5)
	check(door.screen()==&"enemy_card","Endless guide")
	await snap("guide")
	tap(KEY_ENTER)
	await wait_frames(5)
	if door.game == null:
		print("FAIL could not enter run")
		quit(1)
		return
	game = door.game as Game
	game.spawning_enabled = false
	game.rng.seed = 7
	game.card_rng.seed = 1
	game.archer.fire_cooldown = 99.0
	menus = game.get_node("RunMenus")
	keep = game.get_node("Keep")
	for item in [[200,133,"scarecrow"], [389,195,"iron"], [549,132,"shield"], [708,286,"scarecrow"], [965,122,"iron"], [1123,185,"shield"]]:
		game.spawn_scarecrow(Vector2(item[0],item[1]),StringName(item[2]))
	for i in 4: defeat()
	await wait_frames(19)
	check(game.card_offer.is_empty() and game.kills==4, "setup kills")
	await snap("field_fire")
	tap(KEY_SPACE)
	await wait_frames(6)
	await snap("field_turn")
	await wait_frames(11)
	await snap("field_second")
	tap(KEY_SPACE)
	await wait_frames(18)
	await snap("field_third")
	defeat()
	for i in 10:
		await process_frame
		if menus.screen()==&"cards": break
	await snap("card_start")
	check(keep.is_mimi_open() and paused,"open Mimi")
	for i in 28:
		if menus.card_fly_left <= Tuning.CARD_FLY_TIME-.2 + .00001: break
		await process_frame
	await snap("card_fly")
	for i in 56:
		if menus.card_fly_left <= 0: break
		await process_frame
	await wait_frames(12)
	await snap("card_ready")
	for i in 90:
		if not menus.card_input_blocked(): break
		await process_frame
	tap(KEY_D)
	await wait_frames(4)
	await snap("card_focus")
	tap(KEY_ENTER)
	await wait_frames(10)
	check(game.cards_taken.size()==1 and not keep.is_mimi_open() and not paused,"accepted card and chest closed")
	await snap("after_card")
	tap(KEY_P)
	await wait_frames(6)
	check(menus.screen()==&"pause","pause overlay")
	await snap("pause")
	tap(KEY_P)
	await wait_frames(6)
	for i in 180:
		if game.elapsed >= 3.03: break
		await process_frame
	await snap("blink")
	game.gate_hp = Tuning.GATE_HP*.23
	await wait_frames(5)
	await snap("low_gate")
	paused=false
	door.queue_free()
	await wait_frames(55)
	print("DONE ",frames," views")
	quit(1 if failed else 0)
