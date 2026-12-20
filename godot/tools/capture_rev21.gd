extends SceneTree
## A10 Revision 21 captures (Claude): the title screen, the two-line controls hint and "Kills", the mark ring in and
## out of reach, the boss bar notes and split line, and Encounter 2's iron warning. Viewport images only, never a
## screen grab. Encounter 2's warning: add `-- enc2`. Run WITHOUT --headless, with the scratch user:// folder:
##   source scripts/scratch-env.sh && godot --path godot --script res://tools/capture_rev21.gd
## Scripted captures, not play (held frames).

const OUT := "res://../evidence/a10-rev21/captures/"
const APP := preload("res://front/app.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(file: String, note: String = "", crop := Rect2i(), zoom := 1) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if crop.size != Vector2i.ZERO:
		img = img.get_region(crop)
		img.resize(crop.size.x * zoom, crop.size.y * zoom, Image.INTERPOLATE_NEAREST)
	img.save_png(ProjectSettings.globalize_path(OUT + file))
	print("%s (frame %d) %s" % [file, Engine.get_process_frames(), note])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var app = APP.instantiate()
	root.add_child(app)
	await _frames(8)
	if OS.get_cmdline_user_args().has("enc2"):
		await _enc2(app)
		quit(0)
		return
	await _save("01_title.png", "title screen")
	app.start_run(Game.Mode.ENDLESS)
	await _frames(5)
	var g: Game = app.game
	g.spawning_enabled = false
	g.gate_damage_enabled = false
	# mark in reach (ahead of the archer) and out of reach (far to the side, outside the cone)
	var near := g.spawn_scarecrow(Vector2(g.archer.global_position.x + 60.0, 330.0))
	var far := g.spawn_scarecrow(Vector2(80.0, 520.0))
	for s in [near, far]:
		s.process_mode = Node.PROCESS_MODE_DISABLED
	g.archer.process_mode = Node.PROCESS_MODE_DISABLED
	g.archer._set_mark(near)
	await _frames(6)
	await _save("02_hud_mark_in_reach.png", "in reach %s" % g.get_node("World/TargetMark").call("in_reach"))
	g.archer._set_mark(far)
	await _frames(6)
	await _save("03_mark_out_of_reach.png", "in reach %s" % g.get_node("World/TargetMark").call("in_reach"), Rect2i(0, 400, 320, 240), 2)
	g.archer.clear_mark()
	near.queue_free()
	far.queue_free()
	await _frames(2)
	# boss bar notes: giant burning, colossus chilled, mother frozen (split line shown)
	var giant := g.spawn_boss(&"straw_giant", Vector2(250, 330))
	var colossus := g.spawn_boss(&"iron_colossus", Vector2(640, 330))
	var mother := g.spawn_boss(&"slime_mother", Vector2(1030, 330))
	giant.hit(Tuning.ARROW_DAMAGE, &"fire")
	colossus.hit(Tuning.ARROW_DAMAGE, &"ice")
	mother.hit(Tuning.ARROW_DAMAGE, &"ice")
	await _frames(3)
	for b in [giant, colossus, mother]:
		b.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(4)
	await _save("04_boss_notes.png", "notes %s" % str(g.get_node("HUD/BossBar").call("notes")))
	await _save("04_boss_notes_zoom.png", "", Rect2i(380, 85, 520, 115), 2)
	quit(0)


## Run separately (-- enc2) from a fresh title screen, as a player would start it.
func _enc2(app) -> void:
	app.start_run(Game.Mode.ENCOUNTER_2)
	await _frames(3)
	var g: Game = app.game
	var t := 0
	while g.pending_irons.is_empty() and t < 200:
		await process_frame
		t += 1
	await _frames(30)
	await _save("05_enc2_iron_warning.png", "pending %s" % str(g.pending_irons))
