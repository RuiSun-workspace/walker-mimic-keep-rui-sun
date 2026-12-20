extends SceneTree
const STAGE = preload("res://game/main.tscn")
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var game := STAGE.instantiate() as Game
	game.spawning_enabled = false
	game.menus_enabled = false
	root.add_child(game)
	game.start_mode(Game.Mode.ENDLESS)
	game.elapsed = 103
	var units : Array[Scarecrow] = []
	for x in 8:
		var u := game.spawn_scarecrow(Vector2(150+x*136,530), [&"iron",&"scarecrow",&"shield",&"slime"][x%4])
		units.append(u)
	var pose_sets := [{},{},{},{}]
	for i in 80:
		await physics_frame
		if i == 2:
			units[7].hit(0.0,&"ice")
		if i in [2,14,24,30,52]:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/siege"+str(i)+".png")
		for j in 4:
			var motion := units[j].get_node_or_null("SiegeMotion")
			if motion != null:
				pose_sets[j][motion.get("pose")] = true
	print("POSES ", pose_sets)
	print("FROZEN ",units[7].is_frozen()," gate ",game.gate_hp)
	game.queue_free()
	# Allow the audio mixer to release the last bow voice before the renderer quits.
	for j in 48: await process_frame
	print("DONE")
	quit(0)
