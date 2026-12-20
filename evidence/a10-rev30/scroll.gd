extends SceneTree
const APP = preload("res://front/app.tscn")
func _initialize():
	go.call_deferred()
func frames(n):
	for i in n:await process_frame
func press(code):
	for state in [true,false]:
		var e = InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = state
		Input.parse_input_event(e)
		Input.flush_buffered_events()
	await frames(4)
func go():
	var app = APP.instantiate()
	root.add_child(app)
	app.use_save_file("user://test_scroll.json")
	app.start_run(Game.Mode.ENDLESS)
	await frames(4)
	var g=app.game
	g.spawning_enabled=false
	for id in Tuning.CARDS:
		for lv in Tuning.CARDS[id]["max"]:
			g.card_offer.assign([id])
			g.take_card(id)
	await press(KEY_ESCAPE)
	var m=g.get_node("RunMenus")
	var area=m.owned_scroll
	var top=area.scroll_vertical
	await press(KEY_PAGEDOWN)
	var down=area.scroll_vertical
	await press(KEY_PAGEUP)
	var back=area.scroll_vertical
	print("LIST ",m.owned_label.get_line_count()," lines, Y ",top," -> ",down," -> ",back,", focus ",root.gui_get_focus_owner().name)
	var ok=top==0 and down>0 and back==0 and root.gui_get_focus_owner().name=="Resume"
	await press(KEY_ESCAPE)
	ok = ok and not paused
	g._on_attacking_gate(9999)
	await frames(4)
	print("END ",m.result_title.text)
	await press(KEY_ENTER)
	print("RETRY cards ",g.cards_taken.size()," hp ",g.gate_hp," blessing ",g.mods.blessing)
	ok=ok and g.state==Game.State.PLAYING and g.cards_taken.is_empty() and g.gate_hp==100 and g.mods.blessing==0
	app.queue_free()
	await frames(10)
	OS.delay_msec(250)
	print("PASS ",ok)
	quit(int(not ok))
