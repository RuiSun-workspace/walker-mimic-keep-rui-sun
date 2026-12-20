extends SceneTree
## A10 run 4: the encounter strategy comparison of CHANGE-BRIEF.md §5 with Revision 4.
## A bot (tests/encounter_bot.gd; its header lists every rule and every read) plays each encounter on
## seeds 1-5 with each policy. Seeds are set as game.rng.seed right after start_mode() (the convention of
## tools/balance_sim.gd), so they replace the encounter's built-in seed.
## Pass rule (Revision 4.3), judged on EVERY seed: right loss <= 0.5 x wrong loss, and wrong loss >= 30.
## Revision 21: Encounter 2 also judges its "wrong movement + right elements" cell the same way against the right policy.
## Gate loss = GATE_HP - gate_hp at the end of the run; a fallen gate is a loss of 100.
## Printed, not judged: the 2 x 2 grid's other two cells (right movement + wrong elements, wrong movement +
## right elements) and the "naive" baseline (chase, fire only; for Encounter 1 that IS the wrong policy).
## Also checked: the same seed and policy give the same result twice (§10, Claude's failure case).
## Reads: main's mode, state, elapsed, gate_hp, kills; each enemy's enemy_type(), position, hp,
## is_frozen(), is_shield_standing(), is_dead(); plus whatever tests/encounter_bot.gd reads.
##   ./scripts/run-test.sh test_encounter_bots.gd 60 1800   (30 and 144 once, as evidence)

const MAIN := preload("res://game/main.tscn")
const Bot := preload("res://tests/encounter_bot.gd")
const SEEDS := [1, 2, 3, 4, 5]
const ENCOUNTERS := {
	Game.Mode.ENCOUNTER_1: {
		"name": "E1",
		"cells": [
			["right", &"e1_right", &"e1_right"],
			["wrong", &"chase", &"fire"],
			["rmove+wrongel", &"e1_right", &"fire"],
			["wrongmove+rel", &"chase", &"e1_right"],
		],
	},
	Game.Mode.ENCOUNTER_2: {
		"name": "E2",
		"cells": [
			["right", &"e2_right", &"e2_right"],
			["wrong", &"e2_wrong", &"e2_wrong"],
			["rmove+wrongel", &"e2_right", &"e2_wrong"],
			["wrongmove+rel", &"e2_wrong", &"e2_right"],
			["naive", &"chase", &"fire"],
		],
	},
}

var passed := 0
var failed := 0
var game: Game


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var t0 := Time.get_ticks_usec()
	game = MAIN.instantiate() as Game
	root.add_child(game)
	await process_frame
	print("FIXTURE seeds %s; each run: start_mode(m), rng.seed = seed, then the bot steps once before every physics tick until the run ends" % [SEEDS])
	print("FIXTURE archer starts at x %.0f; gate damage on; spawning on; no other write to the game" % Game.ARCHER_START.x)
	print("FIXTURE cell = movement policy + element policy (see tests/encounter_bot.gd header)")
	print("FIXTURE run 8d (CHANGE-BRIEF.md Revision 19.14): every policy marks its current move target with a real left click at the target's position (the game's own mouse mark), clicks again only when its move target changes or the mark was cleared, and right-clicks when it has none; e2_wrong marks the shield it stays under; the archer aims at the mark while it is on screen and in the 120 degree cone and fires straight up otherwise (Revision 19.1)")
	for m: Game.Mode in ENCOUNTERS:
		await _encounter(m)
	await _determinism()
	print("INFO wall clock %.1f s" % ((Time.get_ticks_usec() - t0) / 1e6))
	print("RESULT test_encounter_bots: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS %s" % name)
	else:
		failed += 1
		print("FAIL %s  %s" % [name, detail])


func _encounter(m: Game.Mode) -> void:
	var spec: Dictionary = ENCOUNTERS[m]
	var name: String = spec["name"]
	if m == Game.Mode.ENCOUNTER_1:
		print("INFO %s naive baseline (chase, fire only) is the wrong policy itself; not run twice" % name)
	var totals := {}
	for seed: int in SEEDS:
		var losses := {}
		for cell: Array in spec["cells"]:
			var r: Dictionary = await _play(m, seed, cell[1], cell[2])
			losses[cell[0]] = r["loss"]
			totals[cell[0]] = float(totals.get(cell[0], 0.0)) + r["loss"]
			print("RUN %s seed %d %-14s move=%-8s el=%-8s %s" % [name, seed, cell[0], cell[1], cell[2], _describe(m, r)])
		var right: float = losses["right"]
		var wrong: float = losses["wrong"]
		_check("%s seed %d: right loss %.2f <= 0.5 x wrong loss %.2f (= %.2f)" % [name, seed, right, wrong, 0.5 * wrong],
				right <= 0.5 * wrong)
		_check("%s seed %d: wrong loss %.2f >= 30" % [name, seed, wrong], wrong >= 30.0)
		# Revision 21 (new check, the A8 comment "targeting a different enemy first protects the wall better"): in
		# Encounter 2, with the right elements, walking under a shield the whole time loses at least 30 and at least
		# twice what the right order loses.
		if m == Game.Mode.ENCOUNTER_2:
			var chase: float = losses["wrongmove+rel"]
			_check("%s seed %d: right elements, who-first matters: right loss %.2f <= 0.5 x wrong-movement loss %.2f, which is >= 30" % [name, seed, right, chase],
					right <= 0.5 * chase and chase >= 30.0)
	var parts: Array[String] = []
	for cell: Array in spec["cells"]:
		parts.append("%s %.2f" % [cell[0], totals[cell[0]]])
	print("TOTAL %s over seeds %s: %s" % [name, SEEDS, ", ".join(parts)])


func _determinism() -> void:
	for m: Game.Mode in ENCOUNTERS:
		var spec: Dictionary = ENCOUNTERS[m]
		var cell: Array = spec["cells"][0]
		var a: Dictionary = await _play(m, 1, cell[1], cell[2])
		var b: Dictionary = await _play(m, 1, cell[1], cell[2])
		_check("%s seed 1 right policy twice gives the same run (loss %.4f/%.4f, kills %d/%d, end %.4f/%.4f s)" % [
				spec["name"], a["loss"], b["loss"], a["kills"], b["kills"], a["end"], b["end"]],
				a["loss"] == b["loss"] and a["kills"] == b["kills"] and a["end"] == b["end"] and a["log"] == b["log"])


func _describe(m: Game.Mode, r: Dictionary) -> String:
	var s := "loss %6.2f kills %3d %s space %4d" % [r["loss"], r["kills"],
			("gate fell %5.2f s" % r["end"]) if r["fell"] else "survived        ", r["space"]]
	if m == Game.Mode.ENCOUNTER_1:
		s += " | slimes reached wall %d/%d | hits on frozen slime %d (10 dmg %d, 20 dmg %d)" % [
			r["slime_wall"], r["slimes"], r["frozen_hits"], r["frozen_hits10"], r["frozen_hits20"]]
	else:
		s += " | shields fell %s | irons died %s" % [r["shield_fell"], r["iron_died"]]
	return s


## One run. Observation happens at the start of each physics tick (after `await physics_frame`, before
## the nodes process it), so it sees the state the previous tick left; the same at every rate.
func _play(m: Game.Mode, seed: int, move: StringName, element: StringName) -> Dictionary:
	game.start_mode(m)
	game.rng.seed = seed
	var bot = Bot.new(game, self, move, element)
	var seen := {}        # instance id -> {node, type, spawn, hp, frozen, standing, dead, wall}
	var r := {"slimes": 0, "slime_wall": 0, "frozen_hits": 0, "frozen_hits10": 0, "frozen_hits20": 0,
		"shield_fell": [], "iron_died": [], "log": []}
	while game.state == Game.State.PLAYING:
		bot.step()
		await physics_frame
		_observe(seen, r)
	bot.release()
	_observe(seen, r)
	for id in seen:
		var e: Dictionary = seen[id]
		if e["type"] == &"iron" and not e["dead"]:
			r["iron_died"].append("alive(%.0f)" % e["spawn"])
	r["loss"] = Tuning.GATE_HP - game.gate_hp
	r["kills"] = game.kills
	r["end"] = game.elapsed
	r["fell"] = game.state == Game.State.LOST
	r["space"] = bot.space_presses
	await process_frame
	return r


## Records each enemy when first seen and, each tick: deaths (gone or is_dead), a slime reaching the wall
## line (position.y >= SCARECROW_STOP_Y), an HP drop on a slime that was frozen at the previous look and
## is still alive (a hit on a frozen slime; the killing hit is not counted, so the count is the same
## whether the dead node is already freed), and a standing shield that no longer stands.
func _observe(seen: Dictionary, r: Dictionary) -> void:
	for n in get_nodes_in_group("enemies"):
		var s := n as Scarecrow
		if s and not seen.has(s.get_instance_id()):
			seen[s.get_instance_id()] = {"node": s, "type": s.enemy_type(), "spawn": game.elapsed, "hp": s.hp,
				"frozen": s.is_frozen(), "standing": s.is_shield_standing(), "dead": false, "wall": false}
			if s.enemy_type() == &"slime":
				r["slimes"] += 1
	for id in seen:
		var e: Dictionary = seen[id]
		if e["dead"]:
			continue
		var s = e["node"]
		if not is_instance_valid(s) or (s as Scarecrow).is_dead():
			e["dead"] = true
			r["log"].append("%s died %.4f" % [e["type"], game.elapsed])
			if e["type"] == &"iron":
				r["iron_died"].append("%.1f(%.0f)" % [game.elapsed, e["spawn"]])
			continue
		var sc := s as Scarecrow
		if e["type"] == &"slime":
			var drop: float = e["hp"] - sc.hp
			if e["frozen"] and drop > 0.0:
				r["frozen_hits"] += 1
				if is_equal_approx(drop, 10.0):
					r["frozen_hits10"] += 1
				elif is_equal_approx(drop, 20.0):
					r["frozen_hits20"] += 1
			if not e["wall"] and sc.position.y >= Tuning.SCARECROW_STOP_Y:
				e["wall"] = true
				r["slime_wall"] += 1
		if e["type"] == &"shield" and e["standing"] and not sc.is_shield_standing():
			r["shield_fell"].append("%.1f(%.0f)" % [game.elapsed, e["spawn"]])
			r["log"].append("shield fell %.4f" % game.elapsed)
		e["hp"] = sc.hp
		e["frozen"] = sc.is_frozen()
		e["standing"] = sc.is_shield_standing()
