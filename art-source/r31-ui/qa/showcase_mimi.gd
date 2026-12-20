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
	var iron: Scarecrow
	for f in 960:
		match f:
			3:
				door.use_save_file(output.path_join("temp_session.json"))
			48: door.title.endless.grab_focus()
			105: tap(KEY_ENTER)
			175:
				tap(KEY_ENTER)
				game = door.game as Game
				game.spawning_enabled = false
				game.rng.seed = 7
				game.card_rng.seed = 1
				menus = game.get_node("RunMenus")
				keep = game.get_node("Keep")
				for item in [[127,96,"scarecrow"],[271,236,"iron"],[408,218,"shield"],[525,111,"scarecrow"],[609,298,"scarecrow"],[791,198,"shield"],[966,120,"iron"],[1092,317,"scarecrow"],[1202,200,"shield"],[180,328,"scarecrow"],[843,20,"slime"],[989,78,"slime"]]:
					game.spawn_scarecrow(Vector2(item[0],item[1]),StringName(item[2]))
				iron=game.spawn_scarecrow(Vector2(685,150),&"iron")
				game.archer._set_mark(iron)
				for i in 4: defeat()
				game.archer.fire_cooldown = .48
			214: Input.action_press("move_left")
			242: tap(KEY_SPACE)
			246: Input.action_release("move_left")
			302: tap(KEY_SPACE)
			328: Input.action_press("move_right")
			352: Input.action_release("move_right")
			362: tap(KEY_SPACE)
			380:
				if game.card_offer.is_empty() and game.kills<5: defeat()
			465:
				if not game.card_offer.is_empty(): tap(KEY_D)
			506:
				if not game.card_offer.is_empty(): tap(KEY_ENTER)
			537:
				game.start_mode(Game.Mode.ENDLESS)
				game.spawning_enabled = false
				game.elapsed=361
				game.kills=148
				game.card_xp=110
				game.offers_made=10
				game.next_card_kills=Tuning.card_threshold(10)
				for id: StringName in [&"multishot",&"quick_shot",&"blaze",&"wildfire",&"high_voltage",&"chain_lightning",&"frost_nova",&"frost",&"sharp_arrows",&"sharp_arrows"]:
					game.card_offer.assign([id])
					game.take_card(id)
				var g := game.spawn_boss(&"straw_giant",Vector2(226,306)) as StrawGiant
				var b := game.spawn_boss(&"iron_colossus",Vector2(642,332)) as IronColossus
				var m := game.spawn_boss(&"slime_mother",Vector2(952,302)) as SlimeMother
				for row in [[84,183,"shield"],[355,145,"scarecrow"],[134,328,"scarecrow"],[392,302,"shield"],[501,175,"iron"],[794,315,"iron"],[505,366,"iron"],[1174,145,"slime"],[883,236,"slime"],[816,148,"slime"],[1067,308,"slime"]]:
					game.spawn_scarecrow(Vector2(row[0],row[1]),StringName(row[2]))
				game.archer._set_mark(b)
				g.stomp_left = 1.32
				b.charge_every_left = 1.15
				b.bulwark_every_left = .64
				m.leap_every_left = 1.98
				game.archer.current_element=&"fire"
			596: Input.action_press("move_left")
			632: Input.action_release("move_left")
			640: tap(KEY_SPACE)
			709:
				game.archer.clear_mark()
				tap(KEY_SPACE)
			750: Input.action_press("move_right")
			815: Input.action_release("move_right")
			821: tap(KEY_SPACE)
			865: tap(KEY_SPACE)
		await process_frame
		if f%60==0 or f in [380,420,509,613,958]:
			if game:
				print("frame ",f," gate ",game.gate_hp," ",game.archer.current_element," cards ",game.card_offer," elapsed ",game.elapsed," paused ",paused)
			else:
				print("frame ",f," front ",door.screen())
		if f in [221,288,400,467,599,650,692,877,945]:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(output+"/shot"+str(f)+".png")
	paused=false
	door.queue_free()
	for i in 60:await process_frame
	print("DONE")
	quit(0)