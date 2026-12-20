extends SceneTree
const APP = preload("res://front/app.tscn")
func _initialize():
	go.call_deferred()
func go():
	var app=APP.instantiate()
	root.add_child(app)
	app.use_save_file("user://layout.json")
	app.start_run(Game.Mode.ENDLESS)
	await process_frame
	var g=app.game
	var m=g.get_node("RunMenus")
	var fails=0
	var count=0
	var min_room=999
	for id in Tuning.CARDS:
		for lv in Tuning.CARDS[id]["max"]:
			g.card_offer.assign([id])
			g.card_offered.emit()
			await process_frame
			await process_frame
			var b=m.card_buttons[0]
			for n in ["Name","Text","Current"]:
				var l=b.get_node_or_null(n)
				if not l or not l.visible:continue
				var limit=b.size.y-12
				if n=="Text" and lv>0 and b.has_node("Current"):
					limit=b.get_node("Current").position.y-6
				var room=limit-l.position.y-max(l.get_minimum_size().y,l.size.y)
				min_room=min(room,min_room)
				if room<0 or l.get_visible_line_count()<l.get_line_count() or l.position.x+l.size.x>b.size.x:
					print("FAIL ",id,lv+1,n,room,l.get_minimum_size(),l.size)
					fails+=1
			count+=1
			g.take_card(id)
			g.get_node("HUD").set_paused(false)
	print("FIT ",count," failed ",fails," minimum bottom clearance ",min_room)
	app.queue_free()
	for k in 10:await process_frame
	OS.delay_msec(250)
	quit(int(fails>0))
