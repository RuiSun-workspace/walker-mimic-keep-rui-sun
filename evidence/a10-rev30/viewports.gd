extends SceneTree
const APP=preload("res://front/app.tscn")
var folder=""
func _initialize():
	go.call_deferred()
func frames(n):
	for i in n:await process_frame
func save_screen(tag):
	await frames(6)
	await RenderingServer.frame_post_draw
	var data=root.get_texture().get_image()
	var result=data.save_png(folder+"/"+tag+".png")
	print("CAP ",tag," ",result)
func take(g,id):
	g.card_offer.assign([id])
	g.take_card(id)
func go():
	folder=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	var app=APP.instantiate()
	root.add_child(app)
	app.use_save_file("user://capture.json")
	await frames(12)
	print("MUSIC ",app.get_node("Audio").music.playing)
	await save_screen("title")
	app.use_save_file("user://capture-none.json")
	app.title.settings_btn.pressed.emit()
	await save_screen("settings")
	app.settings.close()
	app.title.endless.pressed.emit()
	await save_screen("guide")
	app.start_run(Game.Mode.ENDLESS)
	await frames(3)
	var g=app.game
	g.spawning_enabled=false
	g.gate_damage_enabled=false
	await save_screen("start")
	g.spawn_boss(&"straw_giant",Vector2(160,180)).hit(1e7,&"none")
	g.pending_boss_offers=0
	for id in [&"multishot",&"multishot",&"homing",&"pierce",&"quick_shot",&"sharp_arrows",&"blaze",&"wildfire",&"frost",&"high_voltage",&"chain_lightning",&"overload"]:
		take(g,id)
	g.elapsed=295.0
	g.gate_hp=65.0
	g.card_offer.clear()
	g.next_card_kills=210
	g.card_xp=157
	g.kills=125
	for f in [[180,240,"scarecrow"],[330,285,"shield"],[514,220,"iron"],[765,260,"slime"],[820,252,"slime"],[874,255,"slime"],[1100,320,"scarecrow"]]:
		g.spawn_scarecrow(Vector2(f[0],f[1]),f[2])
	await frames(15)
	await save_screen("combat")
	g.elapsed=302.0
	g.spawn_boss(&"iron_colossus",Vector2(565,125))
	await save_screen("boss")
	var hud=g.get_node("HUD")
	hud.set_paused(true)
	await save_screen("pause")
	hud.set_paused(false)
	await frames(4)
	g.card_offer.assign([&"wildfire",&"multishot",&"chain_lightning"])
	g.card_offered.emit()
	hud.set_paused(true)
	await frames(66)
	await save_screen("cards")
	g.take_card(&"wildfire")
	hud.set_paused(false)
	await frames(4)
	g.gate_damage_enabled=true
	g._on_attacking_gate(500)
	await save_screen("end")
	app.queue_free()
	await frames(5)
	OS.delay_msec(250)
	await frames(5)
	quit(0)

