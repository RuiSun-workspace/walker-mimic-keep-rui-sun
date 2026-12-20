extends SceneTree
## A10 Revision 31 (Claude): the Endless re-measurement the R31 instruction asks for (its §8 "无尽模式复测"). Not a test
## and not a human: a printed fixture. Adapted from Codex's evidence/a10-rev30/endless_probe.gd so the numbers compare.
##   - the StrongBot of tools/balance_endless.gd, stepped every STEP (12) physics ticks; it marks and switches elements;
##   - card picks: the first card of the route's order (tools/balance_endless.gd PICKS) that is on offer, taken the tick
##     it opens (no card screen: menus_enabled is set after _ready, so no RunMenus and no pause; choosing takes no time);
##   - each run ends when the gate falls or at CAP s (25 min);
##   - seeds: lines "env spawn card boss" of evidence/a10-rev31/seeds.txt (Python random.Random(73310000 + env)
##     .sample(range(1, 2**31), 3)); spawn -> Game.rng, card -> Game.card_rng, boss -> Game.boss_rng.
## Routes: fire, ice, lightning (the R31 main sample); "msfirst_<route>" / "mslast_<route>" move Multishot to the front /
## back of that route's order (comparison 1); "firemix" is the brief's fire order with Chain Lightning and High Voltage
## early (comparison 2).
##   godot --headless --fixed-fps 60 --path godot --script res://tools/balance_r31.gd -- <seeds file> <route> <first env> <last env>
## Prints one "ROW {json}" per run. A --script session saves nothing.

const BASE := preload("res://tools/balance_endless.gd")
const STAGE := preload("res://game/main.tscn")
const STEP := 12
const CAP := 1500.0
const FIREMIX: Array[StringName] = [&"blaze", &"wildfire", &"multishot", &"quick_shot", &"sharp_arrows", &"pierce",
	&"chain_lightning", &"high_voltage", &"storm", &"repairer", &"thick_gate", &"frost_nova", &"frost", &"homing",
	&"brittle", &"overload", &"melt"]


func _initialize() -> void:
	_go.call_deferred()


func _order(route: String) -> Array:
	if route == "firemix":
		return FIREMIX.duplicate()
	var base := route
	for p in ["msfirst_", "mslast_"]:
		if route.begins_with(p):
			base = route.substr(p.length())
	var order: Array = (BASE.PICKS[StringName(base)] as Array).duplicate()
	if route.begins_with("msfirst_"):
		order.erase(&"multishot")
		order.push_front(&"multishot")
	elif route.begins_with("mslast_"):
		order.erase(&"multishot")
		order.push_back(&"multishot")
	return order


func _element_policy(route: String) -> StringName:
	var base := route
	for p in ["msfirst_", "mslast_"]:
		if route.begins_with(p):
			base = route.substr(p.length())
	if route == "firemix":
		base = "fire"
	return BASE.ELEMENT_POLICY[StringName(base)]


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds_path: String = args[0]
	var route: String = args[1]
	var first := int(args[2])
	var last := int(args[3])
	var lines := FileAccess.get_file_as_string(seeds_path).split("\n", false)
	var order := _order(route)
	for line in lines:
		if line.begins_with("#"):
			continue
		var f := line.split(" ", false)
		var env := int(f[0])
		if env < first or env > last:
			continue
		var g := STAGE.instantiate() as Game
		root.add_child(g)
		await process_frame
		g.menus_enabled = true
		g.start_mode(Game.Mode.ENDLESS)
		g.gate_damage_enabled = true
		g.rng.seed = int(f[1])
		g.card_rng.seed = int(f[2])
		g.boss_rng.seed = int(f[3])
		var b = BASE.StrongBot.new(g, self, &"e2_right", _element_policy(route))
		var rec := {"route": route, "env": env, "bosses": [], "picks": [], "full": -1.0, "volley_chain": {}}
		var boss_nodes: Array = []
		g.enemies.child_entered_tree.connect(func(e: Node) -> void:
			var s := e as Scarecrow
			if s == null or not s.is_boss():
				return
			var data := {"kind": str(s.enemy_type()), "at": snappedf(g.elapsed, 0.01), "max": snappedf(s.max_hp(), 0.1), "killed": -1.0,
				"gate": snappedf(g.gate_hp, 0.1), "cards": g.cards_taken.size()}
			rec["bosses"].append(data)
			s.died.connect(func() -> void: data["killed"] = snappedf(g.elapsed, 0.01)))
		# Comparison 1 asks for the jump hits of each extra arrow of a release: count chained signals per arrow slot.
		var chain_ct := {"n": 0}
		g.enemies.child_entered_tree.connect(func(e: Node) -> void:
			var s := e as Scarecrow
			if s != null:
				s.chained.connect(func(_p: Vector2) -> void: chain_ct["n"] += 1))
		g.archer.fired.connect(func(a: Arrow) -> void:
			var k := "main" if a.is_main else "extra"
			if not rec["volley_chain"].has(k):
				rec["volley_chain"][k] = 0
			rec["volley_chain"][k] += 1)
		var tick := 0
		while g.state == Game.State.PLAYING and g.elapsed < CAP:
			if not g.card_offer.is_empty():
				var id: StringName = g.card_offer[0]
				for cid in order:
					if g.card_offer.has(cid):
						id = cid
						break
				rec["picks"].append([snappedf(g.elapsed, 0.01), str(id), g.offer_is_bonus])
				g.take_card(id)
				if g.cards_taken.size() == 47 and rec["full"] < 0.0:
					rec["full"] = snappedf(g.elapsed, 0.01)
			if tick % STEP == 0:
				b.step()
			tick += 1
			await physics_frame
		rec["end"] = snappedf(g.elapsed, 0.01)
		rec["capped"] = g.state == Game.State.PLAYING
		rec["cards"] = g.cards_taken.size()
		rec["kills"] = g.kills
		rec["chain_hits"] = chain_ct["n"]
		print("ROW ", JSON.stringify(rec))
		b.release()
		g.queue_free()
		await process_frame
	quit(0)
