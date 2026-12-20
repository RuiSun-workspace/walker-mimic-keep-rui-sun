extends SceneTree
## A10 Revision 23 captures (Claude): the title without the unbuilt levels, the boss warning, a "+2 XP" pop, an
## upgrade card with its current effect, the pause menu with the cards taken, and the end summary. Viewport images
## only, never a screen grab. Run WITHOUT --headless, with the scratch user:// folder:
##   source scripts/scratch-env.sh && godot --path godot --script res://tools/capture_rev23.gd
## Scripted captures, not play: the clock is set, cards are taken through the open offer, the loss is forced.

const OUT := "res://../evidence/a10-rev23/captures/"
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


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var app = APP.instantiate()
	root.add_child(app)
	await _frames(8)
	await _save("01_title.png")
	app.start_run(Game.Mode.ENDLESS)
	await _frames(5)
	var g: Game = app.game
	g.spawning_enabled = false
	g.gate_damage_enabled = false
	# a "+2 XP" pop: an iron and a shield killed
	for t: Array in [[Vector2(500, 330), &"iron"], [Vector2(780, 330), &"shield"]]:
		var e := g.spawn_scarecrow(t[0], t[1])
		e.hit(10000.0, &"none")
	await _frames(12)
	await _save("02_xp_pop.png", "card_xp %d kills %d" % [g.card_xp, g.kills])
	# the boss warning: the clock 10 s before the first boss
	g.spawning_enabled = true
	g.elapsed = Tuning.BOSS_EVERY - 10.0
	await _frames(3)
	await _save("03_boss_warning.png", "left %.2f" % g.boss_warning_left())
	g.spawning_enabled = false
	# an upgrade offer: Multishot Lv 1 taken, then an offer holding Multishot (Lv 2) and two others
	g.card_offer.assign([&"multishot"])
	g.take_card(&"multishot")
	g.card_offer.assign([&"multishot", &"blaze", &"frost_nova"])
	g.card_offered.emit()
	g.get_node("HUD").set_paused(true)
	await _frames(70)
	await _save("04_upgrade_card.png", "offer %s" % str(g.card_offer))
	g.take_card(&"multishot")
	g.get_node("HUD").set_paused(false)
	await _frames(3)
	for id: StringName in [&"blaze", &"high_voltage", &"high_voltage"]:
		g.card_offer.assign([id])
		g.take_card(id)
	g.get_node("HUD").set_paused(true)
	await _frames(6)
	await _save("05_pause_cards.png", "cards %s" % str(g.cards_taken))
	g.get_node("HUD").set_paused(false)
	await _frames(2)
	g.gate_damage_enabled = true
	g.gate_hp = 0.0
	g._end(Game.State.LOST)
	await _frames(6)
	await _save("06_end_summary.png", "state %d" % g.state)
	quit(0)
