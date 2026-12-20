extends SceneTree
## A10 Revision 33 captures (Claude): one Pierce arrow of each element before its first hit and after it, flying on as
## a plain arrow. Viewport images only, never a screen grab. Run WITHOUT --headless, with the scratch user:// folder:
##   source scripts/scratch-env.sh && godot --path godot --script res://tools/capture_rev33.gd
## Scripted captures, not play: the arrows are made as the archer makes them and World is disabled to hold each frame.

const OUT := "res://../evidence/a10-rev33/captures/"
const APP := preload("res://front/app.tscn")
const ARROW := preload("res://game/arrow.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(file: String, note: String = "") -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + file))
	print("%s (frame %d) %s" % [file, Engine.get_process_frames(), note])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var app = APP.instantiate()
	root.add_child(app)
	await _frames(8)
	app.start_run(Game.Mode.ENDLESS)
	await _frames(5)
	var g: Game = app.game
	g.spawning_enabled = false
	g.gate_damage_enabled = false
	g.archer.process_mode = Node.PROCESS_MODE_DISABLED
	g.card_offer.assign([&"pierce"])
	g.take_card(&"pierce")
	g.card_offer.assign([&"pierce"])
	g.take_card(&"pierce")
	var xs := {&"fire": 400.0, &"lightning": 640.0, &"ice": 880.0}
	var arrows := {}
	for el: StringName in xs:
		for k in 3:
			var e := g.spawn_scarecrow(Vector2(xs[el], 340.0 - 160.0 * k))   # 160 px apart: the arrow is seen between them
			e.hp_scale = 5.0
		var a := ARROW.instantiate() as Arrow
		a.element = el
		a.pierce = 2
		a.damage = 10.0
		a.launch(Vector2(xs[el], 480.0), Vector2.UP)
		g.arrows.add_child(a)
		arrows[el] = a
	await _frames(4)
	g.get_node("World").process_mode = Node.PROCESS_MODE_DISABLED   # hold the field (no pause menu)
	await _frames(3)
	await _save("01_before_first_hit.png", "hits %s" % str(arrows.values().map(func(a: Arrow) -> int: return a.hit_count())))
	g.get_node("World").process_mode = Node.PROCESS_MODE_INHERIT
	var guard := 0
	while guard < 120:
		guard += 1
		await physics_frame
		var all_one := true
		for a in arrows.values():
			all_one = all_one and is_instance_valid(a) and a.hit_count() >= 1
		if all_one:
			break
	for i in 5:
		await physics_frame                  # about 75 px past the first enemy, clear of its hit effect
	g.get_node("World").process_mode = Node.PROCESS_MODE_DISABLED   # hold the field (no pause menu)
	await _frames(3)
	await _save("02_after_first_hit.png", "spent %s" % str(arrows.values().map(func(a: Variant) -> String: return str((a as Arrow).element_spent) if is_instance_valid(a) else "freed")))
	quit(0)
