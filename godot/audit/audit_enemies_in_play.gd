extends SceneTree
## A10 audit (CHANGE-BRIEF.md §6), written by Claude outside the build agent's runs, in the style of
## Module 14's audit/ scripts: it MEASURES and prints, it does not pass or fail. Every line that
## starts with FINDING is a case the run-2 tests did not look at; the audit report
## (evidence/a10-audit/AUDIT.md) says what each one means and what was done about it.
##
## Rui's predicted gap (§10.1) was the single speed cap. Run 2 made the cap per type, and its tests
## check each limit in scripted scenes (lone enemies, one pack, one crowd of 7, no arrows). This audit
## looks where those tests do not: the real game loop, with real spawning from the playground table,
## real arrows and real element hits, for minutes at a time, and a restart in the middle of a fight.
##
## Reads only public state: each enemy's position, velocity, at_wall, enemy_type(), base_speed(),
## steer_radius(), is_frozen(), is_chilled(), is_burning(), is_shield_burning(); the archer's
## current_element and locked_target (at the moment `fired` is emitted); Main's spawn counters,
## elapsed, kills and children of World/Enemies, World/Arrows, World/Effects.
##
## Fixture (printed): spawn table [scarecrow, scarecrow, shield, iron, slime] (the playground's), seeds
## 1 to 8; the archer stands still at Main.ARCHER_START (x 640) and auto-fires; the element is set by
## real Space key events and held for the whole run; gate damage OFF so a run lasts its full length
## (enemies that reach the wall stay there, which makes the crowd denser than real play).
##   ./scripts/run-test.sh ../audit/audit_enemies_in_play.gd 60 600   (also 30 and 144)

const MAIN := preload("res://game/main.tscn")
const TABLE: Array[StringName] = [&"scarecrow", &"scarecrow", &"shield", &"iron", &"slime"]
const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
const SECONDS := 60.0
const EPS := 1e-3
const STACKED := 28.0     # px: two walking enemies closer than half a sprite width read as one

var game: Game
var tick := 0.0
var limit := 0.0          # STEER_MAX_FORCE x tick
var findings: Array[String] = []
var totals := {}          # element -> slimes spawned / reached the wall, shots, shots on a frozen slime with a runner in the cone


class TickProbe extends Node:
	var delta := 0.0
	func _physics_process(d: float) -> void:
		delta = d


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = MAIN.instantiate() as Game
	game.spawning_enabled = false
	root.add_child(game)
	var probe := TickProbe.new()
	root.add_child(probe)
	await process_frame
	for i in 3:
		await physics_frame
	tick = probe.delta
	limit = Tuning.STEER_MAX_FORCE * tick
	print("INFO tick %.6f s; force limit %.4f px/s per tick; %d s per run; seeds %s; table %s" % [
		tick, limit, SECONDS, SEEDS, TABLE])

	for element in Tuning.ELEMENTS:
		totals[element] = {"slimes": 0, "at_wall": 0, "shots": 0, "wasted": 0}
		for s in SEEDS:
			await _play(element, s)
	await _restart_mid_fight()

	print("---- summary ----")
	for element in Tuning.ELEMENTS:
		var t: Dictionary = totals[element]
		print("TOTAL %s held for every run, %d seeds: slimes %d spawned, %d reached the wall; shots %d, %d on a frozen slime while an unfrozen one walked in the cone" % [
			element, SEEDS.size(), t["slimes"], t["at_wall"], t["shots"], t["wasted"]])
	if findings.is_empty():
		print("AUDIT no findings")
	for f in findings:
		print("FINDING %s" % f)
	print("AUDIT done: %d findings (measurements, not failures)" % findings.size())
	quit(0)


# ---- helpers -----------------------------------------------------------------------------------

func _tap_space() -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_SPACE
		ev.physical_keycode = KEY_SPACE
		ev.pressed = pressed
		Input.parse_input_event(ev)
		Input.flush_buffered_events()


func _in_cone(s: Scarecrow) -> bool:
	var to := s.global_position - game.archer.global_position
	return absf(Vector2.UP.angle_to(to)) <= deg_to_rad(Tuning.FIRE_CONE_DEG / 2.0)


func _enemies() -> Array[Scarecrow]:
	var out: Array[Scarecrow] = []
	for n in get_nodes_in_group("enemies"):
		var s := n as Scarecrow
		if s != null and not s.is_dead() and not s.is_queued_for_deletion():
			out.append(s)
	return out


func _pair_key(a: StringName, b: StringName) -> String:
	return "%s|%s" % ([a, b] if String(a) <= String(b) else [b, a])


# ---- 1. real play: steering limits, crowding, frozen drift, aim -----------------------------------

func _play(element: StringName, s: int) -> void:
	paused = false
	game.spawning_enabled = false
	game.reset()
	await process_frame
	game.spawn_table = TABLE.duplicate()
	game.gate_damage_enabled = false
	game.rng.seed = s
	game.archer.process_mode = Node.PROCESS_MODE_INHERIT
	for k in Tuning.ELEMENTS.find(element):
		_tap_space()
	await physics_frame
	game.spawning_enabled = true
	var label := "%s seed %d" % [element, s]
	if game.archer.current_element != element:
		findings.append("%s: element setup failed (archer says %s)" % [label, game.archer.current_element])

	var prev_v := {}            # instance id -> velocity at the previous sample
	var prev_frozen := {}       # instance id -> was frozen at the previous sample
	var freeze_at := {}         # instance id -> position when its freeze was first seen
	var over_top := {}          # type -> largest |v| - base_speed()
	var max_dv := {}            # type -> largest |dv| on a tick with no freeze involved
	var spikes := {}            # type -> ticks with |dv| > limit (no freeze involved)
	var spike_x: Array[String] = []
	var edge_min := {}          # type -> smallest distance from x to the nearer screen edge
	var pair_min := {}          # "a|b" -> smallest distance between two walking enemies
	var stacked_ticks := 0      # ticks with at least one walking pair closer than STACKED
	var stacked_seen := 0       # ... of which both enemies were on screen (y >= 0)
	var stacked_pairs := {}     # "a|b" -> ticks that pair type was the stacked one
	var frozen_drift := 0.0     # largest distance a slime moved while frozen
	var slimes_seen := {}
	var slimes_at_wall := {}
	var shots := {"all": 0, "on_frozen": 0, "on_frozen_runner_in_cone": 0}
	var on_fired := func(_arrow: Arrow) -> void:
		shots["all"] += 1
		var t := game.archer.locked_target
		if t == null or not is_instance_valid(t) or not t.is_frozen():
			return
		shots["on_frozen"] += 1
		for e in _enemies():
			if e.enemy_type() == &"slime" and not e.is_frozen() and not e.at_wall and _in_cone(e):
				shots["on_frozen_runner_in_cone"] += 1
				return
	game.archer.fired.connect(on_fired)

	var max_alive := 0
	for t in roundi(SECONDS / tick):
		await physics_frame
		var crows := _enemies()
		max_alive = maxi(max_alive, crows.size())
		var walking: Array[Scarecrow] = []
		for e in crows:
			var id := e.get_instance_id()
			var type := e.enemy_type()
			var v := e.velocity
			over_top[type] = maxf(over_top.get(type, -INF), v.length() - e.base_speed())
			var frozen := e.is_frozen()
			if type == &"slime":
				slimes_seen[id] = true
				if e.at_wall:
					slimes_at_wall[id] = true
			if frozen:
				if not freeze_at.has(id):
					freeze_at[id] = e.position
				frozen_drift = maxf(frozen_drift, e.position.distance_to(freeze_at[id]))
			else:
				freeze_at.erase(id)
			if prev_v.has(id) and not frozen and not prev_frozen.get(id, false):
				var dv := (v - (prev_v[id] as Vector2)).length()
				max_dv[type] = maxf(max_dv.get(type, 0.0), dv)
				if dv > limit + EPS:
					spikes[type] = spikes.get(type, 0) + 1
					if spike_x.size() < 6:
						spike_x.append("%s x %.1f |dv| %.2f" % [type, e.position.x, dv])
			prev_v[id] = v
			prev_frozen[id] = frozen
			if not e.at_wall:
				walking.append(e)
				edge_min[type] = minf(edge_min.get(type, INF), minf(e.position.x, Tuning.VIEW.x - e.position.x))
		var any_stacked := false
		var any_seen := false
		for i in walking.size():
			for j in range(i + 1, walking.size()):
				var d := walking[i].position.distance_to(walking[j].position)
				var key := _pair_key(walking[i].enemy_type(), walking[j].enemy_type())
				pair_min[key] = minf(pair_min.get(key, INF), d)
				if d < STACKED:
					any_stacked = true
					stacked_pairs[key] = stacked_pairs.get(key, 0) + 1
					if walking[i].position.y >= 0.0 and walking[j].position.y >= 0.0:
						any_seen = true
		if any_stacked:
			stacked_ticks += 1
		if any_seen:
			stacked_seen += 1
	game.archer.fired.disconnect(on_fired)
	game.spawning_enabled = false
	var ticks := roundi(SECONDS / tick)

	print("---- %s: %d s, most enemies alive at once %d, kills %d ----" % [label, SECONDS, max_alive, game.kills])
	for type in [&"scarecrow", &"shield", &"iron", &"slime"]:
		if not over_top.has(type):
			print("MEASURED %s %s: none spawned" % [label, type])
			continue
		print("MEASURED %s %s: max |v| - top %+.4f px/s; max |dv| %.4f; |dv| spikes %d; closest to an edge %.1f px" % [
			label, type, over_top[type], max_dv.get(type, 0.0), spikes.get(type, 0), edge_min.get(type, INF)])
		if over_top[type] > EPS:
			findings.append("%s: %s went %.3f px/s over its top speed" % [label, type, over_top[type]])
		if spikes.get(type, 0) > 0:
			findings.append("%s: %s had %d ticks with |dv| over the force limit (the edge safety net?): %s" % [
				label, type, spikes[type], spike_x])
	var keys := pair_min.keys()
	keys.sort()
	for key in keys:
		print("MEASURED %s closest walking pair %s: %.2f px" % [label, key, pair_min[key]])
	print("MEASURED %s ticks with a walking pair closer than %.0f px: %d of %d (%.1f %%); with both on screen %d; by pair %s" % [
		label, STACKED, stacked_ticks, ticks, 100.0 * stacked_ticks / ticks, stacked_seen, stacked_pairs])
	print("MEASURED %s slimes: %d spawned, %d reached the wall; largest move while frozen %.3f px" % [
		label, slimes_seen.size(), slimes_at_wall.size(), frozen_drift])
	print("MEASURED %s shots %d; on a frozen slime %d; of those, with an unfrozen slime walking in the cone %d" % [
		label, shots["all"], shots["on_frozen"], shots["on_frozen_runner_in_cone"]])
	if frozen_drift > EPS:
		findings.append("%s: a frozen slime moved %.3f px while frozen" % [label, frozen_drift])
	if shots["on_frozen_runner_in_cone"] > 0:
		findings.append("%s: %d of %d shots went to a frozen slime while an unfrozen slime walked in the cone" % [
			label, shots["on_frozen_runner_in_cone"], shots["all"]])
	if stacked_ticks > 0:
		findings.append("%s: two walking enemies were closer than %.0f px on %.1f %% of ticks, %d of them on screen (closest %s)" % [
			label, STACKED, 100.0 * stacked_ticks / ticks, stacked_seen, _closest(pair_min)])
	totals[element]["slimes"] += slimes_seen.size()
	totals[element]["at_wall"] += slimes_at_wall.size()
	totals[element]["shots"] += shots["all"]
	totals[element]["wasted"] += shots["on_frozen_runner_in_cone"]


func _closest(pair_min: Dictionary) -> String:
	var best := ""
	var d := INF
	for key in pair_min:
		if pair_min[key] < d:
			d = pair_min[key]
			best = key
	return "%s %.2f px" % [best, d]


# ---- 2. restart in the middle of a fight (§6 bullet 3; the title screen does not exist yet) ------

func _restart_mid_fight() -> void:
	print("---- restart in the middle of a fight ----")
	paused = false
	game.spawning_enabled = false
	game.spawn_table = TABLE.duplicate()
	game.gate_damage_enabled = true
	game.reset()
	await process_frame
	_tap_space()                 # fire -> lightning -> ice, while the archer still takes input
	_tap_space()
	await physics_frame
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED   # no arrows during the setup
	var straw := game.spawn_scarecrow(Vector2(300, 200))
	var shield := game.spawn_scarecrow(Vector2(480, 200), &"shield")
	var iron := game.spawn_scarecrow(Vector2(640, 200), &"iron")
	var slimes: Array[Scarecrow] = []
	for k in 3:
		slimes.append(game.spawn_scarecrow(Vector2(860 + k * Tuning.PACK_GAP, 100), &"slime"))
	game.spawn_events = 3        # as if three spawn events had happened (public counter, printed)
	straw.hit(10.0, &"fire")
	shield.hit(10.0, &"fire")
	iron.hit(10.0, &"ice")
	slimes[0].hit(10.0, &"ice")
	for i in 30:
		await physics_frame
	var effects := game.get_node("World/Effects")
	print("MEASURED before restart: straw burning %s, shield burning %s, iron chilled %s, slime frozen %s; element %s; enemies %d; spawn_events %d; next_spawn_index %d; effects children %d" % [
		straw.is_burning(), shield.is_shield_burning(), iron.is_chilled(), slimes[0].is_frozen(),
		game.archer.current_element, _enemies().size(), game.spawn_events, game.next_spawn_index, effects.get_child_count()])

	game.reset()
	await process_frame
	await physics_frame
	var left_emitting := 0
	print("MEASURED one tick after restart: enemies %d; arrows %d; spawn_events %d; next_spawn_index %d; elapsed %.4f s; kills %d; element %s; effects children %d" % [
		_enemies().size(), game.arrows.get_child_count(), game.spawn_events, game.next_spawn_index,
		game.elapsed, game.kills, game.archer.current_element, effects.get_child_count()])
	for i in roundi(2.0 / tick):
		await physics_frame
	for n in effects.get_children():
		for p in n.find_children("*", "GPUParticles2D", true, false):
			if (p as GPUParticles2D).emitting:
				left_emitting += 1
	print("MEASURED 2 s after restart: effects children %d; emitters still emitting %d" % [
		effects.get_child_count(), left_emitting])
	if _enemies().size() != 0 or game.spawn_events != 0 or game.next_spawn_index != 0 \
			or game.archer.current_element != &"fire":
		findings.append("restart left state behind (see the MEASURED lines above)")
	if left_emitting > 0:
		findings.append("restart: %d effect emitters still emitting 2 s later" % left_emitting)
	print("NOT TESTED return to the title in the middle of a fight: the title screen arrives in run 6; rerun this audit then")
