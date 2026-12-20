extends SceneTree
const STAGE = preload("res://game/main.tscn")
var cap: String
var game: Game
var bosses: Array[Scarecrow] = []
var check := true
func _initialize() -> void:
	cap = OS.get_cmdline_user_args()[0]
	run.call_deferred()
func snap(file: String) -> void:
	await RenderingServer.frame_post_draw
	print("SHOT ",file," gate ",game.gate_hp," states ",get_states())
	root.get_texture().get_image().save_png(cap+"/"+file+".png")
func get_states() -> Array:
	var a := []
	for b in bosses:
		var body = b.get_node("BossLook")
		a.append([b.enemy_type(),body.get("pose"),b.get_node("SkillCue").cue_state()])
	return a
func run() -> void:
	game = STAGE.instantiate() as Game
	game.spawning_enabled = false
	game.menus_enabled = true
	root.add_child(game)
	game.start_mode(Game.Mode.ENDLESS)
	game.elapsed = 275.0
	game.kills = 112
	game.card_xp = 110
	game.offers_made = 10
	game.next_card_kills = Tuning.card_threshold(10)
	for id: StringName in [&"multishot",&"quick_shot",&"blaze",&"wildfire",&"high_voltage",&"chain_lightning",&"frost_nova",&"frost",&"sharp_arrows",&"sharp_arrows"]:
		game.card_offer.assign([id])
		game.take_card(id)
	game.archer.current_element = &"lightning"
	game.rng.seed = 383
	game.card_rng.seed = 42
	var g := game.spawn_boss(&"straw_giant",Vector2(226,306)) as StrawGiant
	var b := game.spawn_boss(&"iron_colossus",Vector2(642,332)) as IronColossus
	var m := game.spawn_boss(&"slime_mother",Vector2(965,302)) as SlimeMother
	bosses.assign([g,b,m])
	var units: Array[Scarecrow] = []
	for row in [[84,183,"shield"],[355,145,"scarecrow"],[134,380,"scarecrow"],[392,327,"shield"],[510,213,"iron"],[781,338,"iron"],[523,394,"iron"],[1194,167,"slime"],[900,382,"slime"],[813,182,"slime"],[1097,399,"slime"]]:
		units.append(game.spawn_scarecrow(Vector2(row[0],row[1]),StringName(row[2])))
	game.archer._set_mark(units[6])
	for i in 128:
		match i:
			12: await snap("host")
			13:
				g.stomp_left = .08
				b.charge_every_left = .02
				b.bulwark_every_left = .08
				m.leap_every_left = .73
			44: await snap("wind")
			62: await snap("skills")
			75: await snap("impact")
			80:
				m.hit(1.0,&"ice")
				g.hit(1.0,&"fire")
				b.hit(1.0,&"ice")
			85: await snap("ice")
			107:
				for a in bosses:
					a.position.y = Tuning.SCARECROW_STOP_Y
					a.at_wall = true
		await physics_frame
	game.queue_free()
	for i in 48: await process_frame
	print("DONE")
	quit(0)
