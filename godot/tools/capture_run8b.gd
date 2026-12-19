extends SceneTree
## A10 run 8b captures (Revision 15): viewport images only (root.get_texture().get_image() after
## RenderingServer.frame_post_draw), never a screen grab. Run WITHOUT --headless, with the scratch user://
## folder:  source scripts/scratch-env.sh && godot --path godot --script res://tools/capture_run8b.gd
## Scripted captures (Claude): the archer is off, kills are made by Enemy.hit(), shield chips by real hit().

const OUT := "res://../evidence/a10-run8b/captures/"
const APP := preload("res://front/app.tscn")

var lines := PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _save(file: String, note: String = "", crop := Rect2i(), zoom := 1) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + file))
	if crop.size != Vector2i.ZERO:
		var c := img.get_region(crop)
		c.resize(crop.size.x * zoom, crop.size.y * zoom, Image.INTERPOLATE_NEAREST)
		c.save_png(ProjectSettings.globalize_path(OUT + file.get_basename() + "_zoom%dx.png" % zoom))
	var l := "%s (frame %d) %s" % [file, Engine.get_process_frames(), note]
	print(l)
	lines.append(l)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var app = APP.instantiate()
	root.add_child(app)
	await _frames(5)
	app.start_run(Game.Mode.ENDLESS)
	await _frames(5)
	var g: Game = app.game
	g.spawning_enabled = false
	g.archer.process_mode = Node.PROCESS_MODE_DISABLED
	# A standing shield chipped by two lightning arrows (durability 30).
	var s1 := g.spawn_scarecrow(Vector2(470, 330), &"shield") as ShieldScarecrow
	for i in 4:
		var s := g.spawn_scarecrow(Vector2(200 + 60 * i, 120))
		s.hit(1000.0, &"none")
	await _ticks(3)
	if s1 != null:
		s1.hit(Tuning.ARROW_DAMAGE, &"lightning")
		s1.hit(Tuning.ARROW_DAMAGE, &"lightning")
	await _frames(10)
	await _save("01_bar_4_of_10.png", "kills %d bar %s; shield durability %s" % [g.kills,
		g.get_node("HUD/CardBar").get("accessibility_name"), str(s1.shield_durability) if s1 else "n/a"],
		Rect2i(0, 600, 1280, 120), 2)
	if s1 != null:
		await _save("02_shield_chipped.png", "durability %.1f" % s1.shield_durability, Rect2i(410, 250, 120, 130), 4)
	for i in 6:
		var s := g.spawn_scarecrow(Vector2(200 + 60 * i, 120))
		s.hit(1000.0, &"none")
	await _ticks(2)
	var menus = g.get_node("RunMenus")
	await _frames(1)
	await _save("03_fly_start.png", "fly_left %.3f mimi_open %s" % [menus.card_fly_left, g.get_node("Keep").is_mimi_open()])
	for k in 9:
		await process_frame
	await _save("04_fly_mid.png", "fly_left %.3f" % menus.card_fly_left)
	var n := 0
	while menus.card_input_blocked() and n < 1000:
		await process_frame
		n += 1
	await _save("05_cards_landed.png", "card_offer %s, mimi_open %s" % [str(g.card_offer), g.get_node("Keep").is_mimi_open()],
		Rect2i(520, 560, 240, 160), 3)
	g.take_card(g.card_offer[0])
	await _frames(10)
	await _save("06_after_take.png", "cards_taken %s bar %s mimi_open %s" % [str(g.cards_taken),
		g.get_node("HUD/CardBar").get("accessibility_name"), g.get_node("Keep").is_mimi_open()], Rect2i(0, 600, 1280, 120), 2)
	var f := FileAccess.open(ProjectSettings.globalize_path(OUT + "captures.txt"), FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	quit(0)
