extends SceneTree
## A10 Revision 19.11 captures (Claude): the redrawn bosses and reaction looks. Viewport images only
## (root.get_texture().get_image() after RenderingServer.frame_post_draw), never a screen grab. Run WITHOUT
## --headless, with the scratch user:// folder:
##   source scripts/scratch-env.sh && godot --path godot --script res://tools/capture_rev19.gd
## Scripted captures, not play: spawning off, enemies placed by spawn_boss()/spawn_scarecrow(), statuses by hit(),
## card levels set through the open offer. The Storm picture emits storm_discharged directly (a held frame of the
## look only; no damage is dealt by it).

const OUT := "res://../evidence/a10-rev19/captures/"
const APP := preload("res://front/app.tscn")

var g: Game


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(file: String, note: String = "", crop := Rect2i(), zoom := 1) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + file))
	if crop.size != Vector2i.ZERO:
		var c := img.get_region(crop)
		c.resize(crop.size.x * zoom, crop.size.y * zoom, Image.INTERPOLATE_NEAREST)
		c.save_png(ProjectSettings.globalize_path(OUT + file.get_basename() + "_zoom%dx.png" % zoom))
	print("%s (frame %d) %s" % [file, Engine.get_process_frames(), note])


func _hold(nodes: Array, on: bool) -> void:
	for n in nodes:
		if is_instance_valid(n):
			(n as Node).process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


func _card(id: StringName, lv: int) -> void:
	for i in lv:
		g.card_offer.assign([id])
		g.take_card(id)


func _clear() -> void:
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	await _frames(2)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var app = APP.instantiate()
	root.add_child(app)
	await _frames(5)
	app.start_run(Game.Mode.ENDLESS)
	await _frames(5)
	g = app.game
	g.spawning_enabled = false
	g.gate_damage_enabled = false
	g.archer.process_mode = Node.PROCESS_MODE_DISABLED
	var fx := g.get_node("World/HitFx")
	var cardfx := g.get_node("World/CardFx")
	# 1. the three bosses, with a minion of each kind for scale
	var giant := g.spawn_boss(&"straw_giant", Vector2(250, 280))
	var colossus := g.spawn_boss(&"iron_colossus", Vector2(640, 280))
	var mother := g.spawn_boss(&"slime_mother", Vector2(1030, 280))
	g.spawn_scarecrow(Vector2(330, 470))
	g.spawn_scarecrow(Vector2(720, 470), &"iron")
	g.spawn_scarecrow(Vector2(1110, 470), &"slime")
	await _frames(3)
	_hold([giant, colossus, mother], true)
	await _frames(6)
	await _save("01_bosses.png", "hp %.0f / %.0f / %.0f" % [giant.hp, colossus.hp, mother.hp])
	await _save("01_bosses_zoom.png", "", Rect2i(100, 120, 1080, 280), 1)
	# 2. their states: the giant enraged and burning, the colossus with Bulwark up, the mother frozen
	_hold([giant, colossus, mother], false)
	giant.hp = giant.max_hp() * 0.4
	giant.hit(Tuning.ARROW_DAMAGE, &"fire")
	colossus.bulwark_left = Tuning.COLOSSUS_BULWARK_TIME
	mother.hit(Tuning.ARROW_DAMAGE, &"ice")
	await _frames(4)
	_hold([giant, colossus, mother], true)
	await _frames(8)
	await _save("02_boss_states.png", "enraged %s burning %s bulwark %s frozen %s" % [giant.is_enraged(),
		giant.is_burning(), colossus.is_bulwark_up(), mother.is_frozen()])
	await _clear()
	# 3. Overload: a burning straw scarecrow struck by lightning, held 0.12 s in
	_card(&"overload", 2)
	var a := g.spawn_scarecrow(Vector2(400, 420))
	var n1 := g.spawn_scarecrow(Vector2(470, 440))
	var n2 := g.spawn_scarecrow(Vector2(340, 450), &"iron")
	_hold([a, n1, n2], true)
	a.hit(0.0, &"fire")
	await _frames(2)
	a.hit(0.0, &"lightning")
	await _frames(7)
	_hold([fx], true)
	await _frames(2)
	await _save("03_overload.png", "", Rect2i(220, 270, 360, 300), 2)
	_hold([fx], false)
	await _clear()
	# 4. the +15 reaction: ice, then fire (the steam look)
	var s1 := g.spawn_scarecrow(Vector2(640, 430))
	_hold([s1], true)
	s1.hit(0.0, &"ice")
	await _frames(2)
	s1.hit(0.0, &"fire")
	await _frames(8)
	_hold([fx], true)
	await _frames(2)
	await _save("04_steam.png", "", Rect2i(520, 320, 240, 220), 2)
	_hold([fx], false)
	await _clear()
	# 5. Chain Lightning Lv 3 across four iron enemies
	_card(&"chain_lightning", 3)
	var irons: Array = []
	for p: Vector2 in [Vector2(300, 420), Vector2(450, 380), Vector2(600, 440), Vector2(760, 400)]:
		irons.append(g.spawn_scarecrow(p, &"iron"))
	_hold(irons, true)
	(irons[0] as Scarecrow).hit(0.0, &"lightning")
	await _frames(4)
	_hold([cardfx], true)
	await _frames(2)
	await _save("05_chain.png", "", Rect2i(220, 300, 640, 200), 2)
	_hold([cardfx], false)
	await _clear()
	# 6. Storm's look: bolts on every enemy on screen (signal emitted directly, held frame)
	var many: Array = []
	for i in 7:
		many.append(g.spawn_scarecrow(Vector2(180 + i * 150, 300 + (i % 3) * 70), [&"scarecrow", &"iron", &"slime"][i % 3]))
	_hold(many, true)
	await _frames(2)
	g.storm_discharged.emit()
	await _frames(5)
	_hold([cardfx], true)
	await _frames(2)
	await _save("06_storm_look.png", "held frame, signal emitted directly")
	quit(0)
