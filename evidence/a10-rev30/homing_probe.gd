extends SceneTree
const STAGE=preload("res://game/main.tscn")
func _initialize():
	go.call_deferred()
func card(g,id):
	g.card_offer.assign([id])
	g.take_card(id)
func go():
	for track in [false,true]:
		for layout in ["auto","mark","solo"]:
			for k in range(1,31):
				var r=RandomNumberGenerator.new()
				r.seed=k
				var g=STAGE.instantiate()
				g.spawning_enabled=false
				root.add_child(g)
				await process_frame
				g.start_mode(Game.Mode.ENDLESS)
				g.spawning_enabled=false
				g.gate_damage_enabled=false
				var hero=g.archer
				var b=g.spawn_boss(&"straw_giant",Vector2(90,110))
				b.hit(1e7,&"none")
				await process_frame
				for j in 3:card(g,&"multishot")
				if track:card(g,&"homing")
				for j in 2:
					var action=InputEventAction.new()
					action.action=&"element_next"
					action.pressed=true
					hero._unhandled_input(action)
				var targets=[]
				targets.append(g._spawn(Vector2(640,r.randf_range(165,280)),&"scarecrow",5.0,false))
				if layout!="solo":
					for side in [-1,1]:
						for i in 2:
							targets.append(g._spawn(Vector2(640+side*(r.randf_range(75,140)+100*i),r.randf_range(40,165)),&"scarecrow",5.0,false))
				if layout=="mark":hero._set_mark(targets[0])
				var volley=[]
				hero.fired.connect(func(a):volley.append(a.element))
				for j in 100:
					await physics_frame
					if not volley.is_empty():break
				hero.process_mode=Node.PROCESS_MODE_DISABLED
				for j in 65:await physics_frame
				var damaged=[]
				var cold=0
				for m in targets:
					damaged.append(m.max_hp()-m.hp)
					if m.is_chilled():cold+=1
				if volley.size()!=5 or not volley.has(&"ice"):push_error("fixture misfire: "+str(volley))
				print("FAN ",JSON.stringify([k,layout,track,damaged,cold]))
				g.queue_free()
				await process_frame
	quit(0)

