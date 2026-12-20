extends SceneTree
const STAGE = preload("res://game/main.tscn")
var errors := 0
var max_next := 0.0
var max_prev := 0.0
var total := 0

func _initialize() -> void:
	run.call_deferred()

func check(test:bool,why:String) -> void:
	if not test:
		print("FAIL ", why)
		errors += 1

func run() -> void:
	var g := STAGE.instantiate() as Game
	g.spawning_enabled = false
	g.menus_enabled = true
	root.add_child(g)
	g.start_mode(Game.Mode.ENDLESS)
	var menu = g.get_node("RunMenus")
	var ids := Tuning.CARDS.keys()
	for level in [1,2,3]:
		for k in range(0,ids.size(),3):
			g.card_offer.clear()
			for id in ids.slice(k,k+3):
				var limit := int(Tuning.CARDS[id]["max"])
				if level > limit:
					continue
				g.mods.levels[id] = level-1
				g.card_offer.append(id)
			if g.card_offer.is_empty():continue
			menu._on_card_offered()
			menu.card_fly_left=0.0
			menu.cards_row.scale = Vector2.ONE
			menu._stage.flight=1.0
			for j in 4: await process_frame
			for i in g.card_offer.size():
				var id := g.card_offer[i]
				var b:Button=menu.card_buttons[i]
				var label := b.get_node("Text") as Label
				var current := b.get_node("Current") as Label
				var title := b.get_node("Name") as Label
				var btm := label.position.y + label.get_minimum_size().y
				var now_bottom := current.position.y+current.get_minimum_size().y
				var w := title.get_theme_font("font").get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,title.get_theme_font_size("font_size")).x
				check(btm < current.position.y-1.0, "%s level %d description ends at %f panel starts at %f"%[id,level,btm,current.position.y])
				check(now_bottom <= b.size.y-9,"%s lvl %d current ends at %f"%[id,level,now_bottom])
				check(w<=344, "%s %d title width %f"%[id,level,w])
				check(b.get_node("Inlay").level==level and b.get_node("Inlay").cap==Tuning.CARDS[id]["max"],"pips "+str(id))
				max_next = maxf(max_next,btm)
				max_prev = maxf(max_prev,now_bottom)
				total += 1
			if level==3 and k==3:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/upgrades.png")
	paused=false
	g.queue_free()
	for j in 8:await process_frame
	for m in [Game.Mode.ENCOUNTER_1,Game.Mode.ENCOUNTER_2]:
		var scene := STAGE.instantiate() as Game
		scene.spawning_enabled=false
		root.add_child(scene)
		scene.start_mode(m)
		for j in 6:await physics_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/encounter"+str(m)+".png")
		scene.queue_free()
		for j in 6:await process_frame
	print("DONE types=",ids.size()," cards x levels=",total," errors=",errors," max next text bottom=",max_next," max current bottom=",max_prev)
	quit(0 if errors==0 else 1)
