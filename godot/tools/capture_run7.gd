extends SceneTree
## A10 run 7 captures (Revision 9.2, 10): viewport images only (root.get_texture().get_image() after
## RenderingServer.frame_post_draw), never a screen grab. Must run WITHOUT --headless, with the scratch
## user:// folder (it never calls use_save_file, so nothing is saved either way):
##   source scripts/scratch-env.sh && godot --path godot --script res://tools/capture_run7.gd
## Writes evidence/a10-run7/captures/*.png and captures.txt (one line per image: frame and state).
## Fixtures: spawning off; archer at x 640; targets placed by spawn_scarecrow; hits by Enemy.hit() where
## the archer is off; real arrows where an arrow in flight is shown. These are scripted captures.

const OUT := "res://../evidence/a10-run7/captures/"
const APP := preload("res://front/app.tscn")
const MAIN := preload("res://game/main.tscn")

var lines := PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_log("Run-7 captures, %s, Godot %s, renderer=%s" % [Time.get_date_string_from_system(),
		Engine.get_version_info().string, RenderingServer.get_current_rendering_method()])
	await _front_door()
	await _arrows()
	await _hits()
	await _disk()
	await _menus()
	var f := FileAccess.open(ProjectSettings.globalize_path(OUT + "captures.txt"), FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	quit(0)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _tap(code: Key) -> void:
	for p in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = p
		Input.parse_input_event(ev)
		Input.flush_buffered_events()


func _save(file: String, note: String = "", crop := Rect2i(), zoom := 1) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + file))
	if crop.size != Vector2i.ZERO:
		var c := img.get_region(crop)
		c.resize(crop.size.x * zoom, crop.size.y * zoom, Image.INTERPOLATE_NEAREST)
		c.save_png(ProjectSettings.globalize_path(OUT + file.get_basename() + "_zoom%dx.png" % zoom))
	_log("%s (frame %d) %s" % [file, Engine.get_process_frames(), note])


func _log(s: String) -> void:
	print(s)
	lines.append(s)


func _game() -> Game:
	var g := MAIN.instantiate() as Game
	g.spawning_enabled = false
	root.add_child(g)
	return g


func _front_door() -> void:
	var app = APP.instantiate()
	root.add_child(app)
	await _frames(10)
	await _save("01_title.png")
	app.enemy_card.open(Game.Mode.ENCOUNTER_2)
	await _frames(6)
	await _save("02_enemy_card_encounter2.png")
	app.queue_free()
	await _frames(3)


func _arrows() -> void:
	var g := _game()
	await _frames(3)
	var s := g.spawn_scarecrow(Vector2(640, 120))
	var names := {&"fire": "03_arrow_fire.png", &"lightning": "04_arrow_lightning.png", &"ice": "05_arrow_ice.png"}
	for e: StringName in Tuning.ELEMENTS:
		# Claude, run-7 gate: the first version replaced a dead target only after each capture, so after
		# the lightning shot (the burning target died) the ice arrow had no target and 05 showed no arrow.
		for n in get_nodes_in_group("enemies"):    # a fresh target for every arrow
			n.remove_from_group("enemies")
			n.queue_free()
		for n in g.arrows.get_children():
			n.queue_free()
		while g.archer.current_element != e:
			_tap(KEY_SPACE)
		await _ticks(40)                         # let any shot in progress finish
		s = g.spawn_scarecrow(Vector2(640, 120))
		var shot: Array = []
		var cb := func(a: Arrow) -> void: shot.append(a)
		g.archer.fired.connect(cb)
		var cap := 600
		while shot.is_empty() and cap > 0:
			await physics_frame
			cap -= 1
		await _ticks(12)                         # about 180 px out, halfway to the target
		var a: Arrow = shot[0] if not shot.is_empty() else null
		var at := Vector2i(a.global_position) if a != null and is_instance_valid(a) else Vector2i(640, 360)
		await _save(names[e], "arrow at %s (shot seen %s, element %s)" % [at, not shot.is_empty(), a.element if a != null and is_instance_valid(a) else &"-"], Rect2i(at - Vector2i(40, 60), Vector2i(80, 160)), 4)
		g.archer.fired.disconnect(cb)
		if not is_instance_valid(s):                # the target died: place a new one
			s = g.spawn_scarecrow(Vector2(640, 120))
		await _ticks(30)
	g.queue_free()
	await _frames(3)


func _hit_pair(g: Game, type: StringName, first: StringName, element: StringName, file: String) -> void:
	g.reset()
	g.archer.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(40)                            # earlier effects run out
	var s := g.spawn_scarecrow(Vector2(640, 300), type)
	await _ticks(2)
	if first != &"":
		s.hit(Tuning.ARROW_DAMAGE, first)
		await _ticks(45)                         # the first hit's effect is gone; the status stays
	s.hit(Tuning.ARROW_DAMAGE, element)
	var crop := Rect2i(Vector2i(s.global_position) - Vector2i(90, 110), Vector2i(180, 180))
	await _frames(2)
	await _save(file % 2, "%s %s%s" % [type, ("after %s, " % first) if first != &"" else "", element], crop, 2)
	await _frames(4)
	await _save(file % 6, "", crop, 2)


func _hits() -> void:
	var g := _game()
	await _frames(3)
	await _hit_pair(g, &"scarecrow", &"", &"fire", "06_hit_fire_f%d.png")
	await _hit_pair(g, &"scarecrow", &"", &"ice", "07_hit_ice_f%d.png")
	await _hit_pair(g, &"scarecrow", &"", &"lightning", "08_hit_lightning_f%d.png")
	await _hit_pair(g, &"iron", &"", &"lightning", "09_hit_conduct_iron_f%d.png")
	await _hit_pair(g, &"iron", &"", &"fire", "10_hit_fire_on_iron_f%d.png")
	await _hit_pair(g, &"scarecrow", &"ice", &"fire", "15_steam_chilled_fire_f%d.png")
	await _hit_pair(g, &"shield", &"ice", &"fire", "16_steam_chilled_shield_f%d.png")
	g.queue_free()
	await _frames(3)


func _disk() -> void:
	var g := _game()
	g.archer.process_mode = Node.PROCESS_MODE_INHERIT
	await _frames(10)
	var crop := Rect2i(1120, 0, 160, 170)
	for e: StringName in Tuning.ELEMENTS:
		while g.archer.current_element != e:
			_tap(KEY_SPACE)
		await _frames(30)
		await _save("11_disk_%s.png" % e, "", crop, 3)
	_tap(KEY_SPACE)
	await _frames(2)                             # Claude, run-7 gate: 4 frames showed the turn 84 % done, 1 frame not yet started
	var d := g.get_node("HUD/ElementDisk")
	await _save("12_disk_mid_rotation.png", "angle %.3f target %.3f" % [d.angle, d.target_angle], crop, 3)
	g.queue_free()
	await _frames(3)


func _menus() -> void:
	var app = APP.instantiate()
	root.add_child(app)
	await _frames(5)
	app.start_run(Game.Mode.ENCOUNTER_1)
	await _frames(20)
	_tap(KEY_P)
	await _frames(6)
	await _save("13_pause_menu.png")
	_tap(KEY_P)
	await _frames(3)
	app.game.quit_to_title()
	await _frames(5)
	app.start_run(Game.Mode.ENDLESS)
	await _frames(5)
	var g: Game = app.game
	g.archer.process_mode = Node.PROCESS_MODE_DISABLED
	for i in Tuning.card_threshold(0):            # A10 run 8: was the run-6 stand-in CARD_STANDIN_EVERY (10)
		var s := g.spawn_scarecrow(Vector2(200 + 80 * i, 200))
		s.hit(1000.0, &"none")
	await _ticks(3)
	var menus_n := g.get_node("RunMenus")        # A10 run 8b: wait out the 0.6 s fly-in, then the 0.5 s guard
	var k := 0
	while menus_n.card_input_blocked() and k < 1000:
		await process_frame
		k += 1
	await _save("14_card_screen.png", "card_offer %s" % str(g.card_offer))
	app.queue_free()
	await _frames(3)
