extends SceneTree
const STAGE = preload("res://game/main.tscn")
var log_file: FileAccess
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	log_file=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	var game := STAGE.instantiate() as Game
	game.spawning_enabled=false
	game.menus_enabled=false
	root.add_child(game)
	game.start_mode(Game.Mode.ENDLESS)
	game.rng.seed=69023
	game.card_rng.seed=69100
	game.archer.fire_cooldown = 999
	game.elapsed=300
	var g := game.spawn_boss(&"straw_giant",Vector2(255,320)) as StrawGiant
	var b := game.spawn_boss(&"iron_colossus",Vector2(638,320)) as IronColossus
	var m := game.spawn_boss(&"slime_mother",Vector2(957,280)) as SlimeMother
	g.stomp_left=.13
	g.summon_left=.85
	b.charge_every_left=.15
	b.bulwark_every_left=.17
	b.summon_left=1.07
	m.leap_every_left=.41
	m.summon_left=1.13
	var guests := [g,b,m]
	var seq := []
	var active := OS.get_cmdline_user_args()[1]=="Polish"
	var checks := 0
	for i in 4:
		var u := game.spawn_scarecrow(Vector2(135+305*i,530),[&"scarecrow",&"shield",&"iron",&"slime"][i])
		guests.append(u)
	for t in 190:
		await physics_frame
		match t:
			20:
				g.hit(1,&"fire")
				b.hit(1,&"ice")
			30:
				m.hit(m.max_hp()*.52,&"physical")
			38:
				guests[6].hit(0.0,&"ice")
				m.hit(1,&"ice")
				g.hit(1,&"ice")
			48:
				var gate_before := game.gate_hp
				var effect_before := []
				if active:
					for actor in guests:
						var body: Node=actor.get_node("BossLook") if actor.is_boss() else actor.get_node("SiegeMotion")
						effect_before.append([body,body.get("pose"),body.get("_clock") if actor.is_boss() else body.get("cycle")])
				paused=true
				for j in 8: await process_frame
				assert(game.gate_hp == gate_before)
				for row in effect_before:
					assert(row[0].get("pose")==row[1] and row[0].get("_clock" if row[0].name=="BossLook" else "cycle")==row[2])
					checks+=1
				paused=false
		if active and t>=45 and t<118:
			var s := guests[6].get_node("SiegeMotion") as Node
			if seq.is_empty():seq.append(s.get("cycle"))
			assert(s.get("cycle")==seq[0])
			checks += 1
		var stream := [t,game.elapsed,game.gate_hp,game.kills,game.rng.state,g.skill_state(),g.stomp_windup_left,b.skill_state(),b.charge_windup_left,b.bulwark_left,m.skill_state(),m.leap_left]
		for actor: Scarecrow in game.enemies.get_children():
			stream.append([actor.spawn_index,actor.enemy_type(),actor.position,actor.hp,actor.at_wall,actor.is_frozen(),actor.is_hasted(),actor.summon_left])
		log_file.store_line(var_to_bytes(stream).hex_encode())
	log_file.close()
	print("DONE ticks 190, gate ",game.gate_hp," checks ",checks)
	game.queue_free()
	for i in 5: await process_frame
	quit(0)
