extends SceneTree
## A10 Revision 24 captures (Claude): the taller card (320 px) with metre text, the scrolling card list on pause, and a
## shatter. Viewport images only, never a screen grab. Run WITHOUT --headless, with the scratch user:// folder:
##   source scripts/scratch-env.sh && godot --path godot --script res://tools/capture_rev24.gd
## Scripted captures, not play (cards taken through the open offer; held frames).

const OUT := "res://../evidence/a10-rev24/captures/"
const APP := preload("res://front/app.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(file: String, note: String = "") -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + file))
	print("%s (frame %d) %s" % [file, Engine.get_process_frames(), note])


func _take(g: Game, id: StringName) -> void:
	g.card_offer.assign([id])
	g.take_card(id)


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
	_take(g, &"wildfire")
	_take(g, &"brittle")
	g.card_offer.assign([&"wildfire", &"brittle", &"chain_lightning"])
	g.card_offered.emit()
	g.get_node("HUD").set_paused(true)
	await _frames(70)
	await _save("01_cards_320.png", "offer %s" % str(g.card_offer))
	g.take_card(&"brittle")
	g.get_node("HUD").set_paused(false)
	await _frames(2)
	for id: StringName in [&"multishot", &"multishot", &"homing", &"pierce", &"quick_shot", &"sharp_arrows", &"blaze",
			&"frost", &"frost_nova", &"high_voltage", &"chain_lightning", &"overload", &"melt", &"repairer", &"thick_gate"]:
		_take(g, id)
	g.get_node("HUD").set_paused(true)
	await _frames(6)
	await _save("02_pause_scroll.png", "cards %d" % g.cards_taken.size())
	g.get_node("HUD").set_paused(false)
	await _frames(2)
	# a shatter: a frozen slime dies next to two straw scarecrows (Brittle Lv 2 taken above)
	var sl := g.spawn_scarecrow(Vector2(640, 330), &"slime")
	var a := g.spawn_scarecrow(Vector2(700, 340))
	var b := g.spawn_scarecrow(Vector2(590, 320))
	for e in [sl, a, b]:
		e.process_mode = Node.PROCESS_MODE_DISABLED
	sl.hit(0.0, &"ice")
	await _frames(2)
	var h := [a.hp, b.hp]
	sl.hit(100000.0, &"none")
	await _frames(5)
	await _save("03_shatter.png", "neighbours lost %.1f / %.1f" % [h[0] - a.hp, h[1] - b.hp])
	quit(0)
