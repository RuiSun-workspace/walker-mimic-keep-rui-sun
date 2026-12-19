extends SceneTree
## A10 Revision 16 (Claude): Endless balance measurement. Not a test and not a human: a printed fixture.
## Plays Endless with gate damage on, cards on (menus_enabled set after _ready, so no card screen and no
## pause: the bot takes a card the tick it is offered), the encounter bot "e2_right" for movement and
## elements (tests/encounter_bot.gd), and one of three card-pick policies. Prints, per run: how long the
## gate lasted, kills, the number of cards taken and when each came.
##   source scripts/scratch-env.sh && godot --headless --fixed-fps 60 --path godot --script res://tools/balance_endless.gd -- [cap_s] [seeds]
## A --script session saves nothing (Main.use_save_file is never called for a scripted tree).

const MAIN := preload("res://game/main.tscn")
const Bot := preload("res://tests/encounter_bot.gd")

const PICKS := {
	&"lightning": [&"multishot", &"quick_shot", &"chain_lightning", &"high_voltage", &"pierce", &"sharp_arrows",
		&"storm", &"overload", &"repairer", &"thick_gate", &"blaze", &"wildfire", &"frost", &"melt", &"homing",
		&"brittle", &"frost_nova"],
	&"fire": [&"blaze", &"wildfire", &"multishot", &"quick_shot", &"sharp_arrows", &"pierce", &"overload",
		&"repairer", &"thick_gate", &"melt", &"frost", &"high_voltage", &"chain_lightning", &"homing", &"storm",
		&"brittle", &"frost_nova"],
	# A10 run 8c (Revision 17.4): the ice build; its arrows follow the bot's "ice_build" element policy.
	&"ice": [&"frost_nova", &"brittle", &"frost", &"multishot", &"quick_shot", &"melt", &"pierce", &"sharp_arrows",
		&"repairer", &"thick_gate", &"high_voltage", &"chain_lightning", &"blaze", &"wildfire", &"overload", &"homing", &"storm"],
	&"random": [],
}
## The element policy of tests/encounter_bot.gd each card policy plays with (movement is always e2_right).
const ELEMENT_POLICY := {&"lightning": &"e2_right", &"fire": &"e2_right", &"ice": &"ice_build", &"random": &"e2_right"}

var pick_rng := RandomNumberGenerator.new()


func _initialize() -> void:
	_run.call_deferred()


func _pick(policy: StringName, offer: Array) -> StringName:
	if policy == &"random":
		return offer[pick_rng.randi_range(0, offer.size() - 1)]
	for id in PICKS[policy]:
		if offer.has(id):
			return id
	return offer[0]


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var cap := float(args[0]) if args.size() > 0 else 900.0
	var seeds := int(args[1]) if args.size() > 1 else 3
	print("Endless balance, Godot %s, cap %.0f s, card thresholds %s" % [Engine.get_version_info().string, cap,
		str(range(10).map(func(i: int) -> int: return Tuning.card_threshold(i)))])
	for policy: StringName in [&"lightning", &"fire", &"ice", &"random"]:
		var times: Array[float] = []
		var cards: Array[int] = []
		for seed in range(1, seeds + 1):
			var g := MAIN.instantiate() as Game
			root.add_child(g)
			await process_frame
			g.menus_enabled = true
			g.start_mode(Game.Mode.ENDLESS)
			g.gate_damage_enabled = true
			g.rng.seed = seed
			g.card_rng.seed = seed
			g.boss_rng.seed = seed            # run 8c: the boss draw is seeded too, so a run repeats exactly
			pick_rng.seed = seed
			var bot = Bot.new(g, self, &"e2_right", ELEMENT_POLICY[policy])
			var got: Array[String] = []
			while g.state == Game.State.PLAYING and g.elapsed < cap:
				if not g.card_offer.is_empty():
					var id := _pick(policy, g.card_offer)
					g.take_card(id)
					got.append("%s@%.0f" % [id, g.elapsed])
				bot.step()
				await physics_frame
			bot.release()
			var alive := {}
			for e in get_nodes_in_group("enemies"):
				var sc := e as Scarecrow
				if sc and not sc.is_dead():
					var key := "%s%s" % [sc.enemy_type(), "@wall" if sc.position.y >= Tuning.SCARECROW_STOP_Y - 1.0 else ""]
					alive[key] = int(alive.get(key, 0)) + 1
			print("    alive at the end: %s" % str(alive))
			times.append(g.elapsed)
			cards.append(g.cards_taken.size())
			print("RUN %-9s seed %d: %s at %6.1f s, kills %4d, cards %2d, bosses %d | %s" % [policy, seed,
				"LOST" if g.state == Game.State.LOST else "CAP ", g.elapsed, g.kills, g.cards_taken.size(),
				g.bosses_spawned, ", ".join(got)])
			g.queue_free()
			await process_frame
		times.sort()
		cards.sort()
		print("SUM %-9s median time %.1f s (min %.1f, max %.1f), median cards %d" % [policy,
			times[times.size() / 2], times[0], times[-1], cards[cards.size() / 2]])
	quit(0)
