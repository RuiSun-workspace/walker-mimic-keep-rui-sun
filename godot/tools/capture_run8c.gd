extends SceneTree
## A10 run 8c / Revision 18 captures (Claude): viewport images only (root.get_texture().get_image() after
## RenderingServer.frame_post_draw), never a screen grab. Run WITHOUT --headless, with the scratch user://
## folder:  source scripts/scratch-env.sh && godot --path godot --script res://tools/capture_run8c.gd
## Scripted captures, not play: spawning off, enemies placed by spawn_boss()/spawn_scarecrow(), statuses by hit().

const OUT := "res://../evidence/a10-rev18/captures/"
const APP := preload("res://front/app.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(file: String, note: String = "", crop := Rect2i(), zoom := 1) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + file))
	if crop.size != Vector2i.ZERO:
		var c := img.get_region(crop)
		c.resize(crop.size.x * zoom, crop.size.y * zoom, Image.INTERPOLATE_NEAREST)
		c.save_png(ProjectSettings.globalize_path(OUT + file.get_basename() + "_zoom%dx.png" % zoom))
	print("%s (frame %d) %s" % [file, Engine.get_process_frames(), note])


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
	# The three bosses side by side, with a minion of each kind for scale.
	var giant := g.spawn_boss(&"straw_giant", Vector2(250, 260))
	var colossus := g.spawn_boss(&"iron_colossus", Vector2(640, 260))
	var mother := g.spawn_boss(&"slime_mother", Vector2(1030, 260))
	g.spawn_scarecrow(Vector2(250, 420))
	g.spawn_scarecrow(Vector2(640, 420), &"iron")
	g.spawn_scarecrow(Vector2(1030, 420), &"slime")
	for b in [giant, colossus, mother]:
		b.process_mode = Node.PROCESS_MODE_DISABLED     # hold them still for the picture
	await _frames(6)
	await _save("01_three_bosses.png", "hp %.0f / %.0f / %.0f" % [giant.hp, colossus.hp, mother.hp])
	await _save("02_boss_bar.png", "boss bar", Rect2i(240, 0, 800, 90), 2)
	# Weakness states: the giant burning, the colossus chilled, the mother frozen.
	for b in [giant, colossus, mother]:
		b.process_mode = Node.PROCESS_MODE_INHERIT
	giant.hit(Tuning.ARROW_DAMAGE, &"fire")
	colossus.hit(Tuning.ARROW_DAMAGE, &"ice")
	mother.hit(Tuning.ARROW_DAMAGE, &"ice")
	await _frames(4)
	for b in [giant, colossus, mother]:
		b.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(8)
	await _save("03_boss_weak_states.png", "burning %s chilled %s frozen %s" % [giant.is_burning(), colossus.is_chilled(), mother.is_frozen()])
	# The mouse mark on an ordinary enemy.
	var marked := g.spawn_scarecrow(Vector2(820, 470))
	marked.process_mode = Node.PROCESS_MODE_DISABLED
	g.archer._set_mark(marked)
	await _frames(6)
	await _save("04_target_mark.png", "marked %s" % g.archer.has_live_mark(), Rect2i(740, 390, 160, 160), 3)
	# Frost Nova: take the card, then an ice hit beside two enemies.
	g.card_offer.assign([&"frost_nova"])   # take_card only takes a card from the open offer
	var took := g.take_card(&"frost_nova")
	var a := g.spawn_scarecrow(Vector2(420, 470))
	var b2 := g.spawn_scarecrow(Vector2(490, 470))
	a.process_mode = Node.PROCESS_MODE_DISABLED
	b2.process_mode = Node.PROCESS_MODE_DISABLED
	a.hit(Tuning.ARROW_DAMAGE, &"ice")
	await _frames(5)
	await _save("05_frost_nova.png", "took %s, neighbour chilled %s" % [took, b2.is_chilled()], Rect2i(300, 360, 320, 220), 2)
	quit(0)
