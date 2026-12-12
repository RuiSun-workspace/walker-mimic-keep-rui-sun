extends SceneTree
## A9 review probe for brief Revision 1 (brake zone). test_steering_rules' R8 crowd spawns at x 40,
## already inside the 44.875 px zone, so no scarecrow ever enters the zone moving outward: R4 passing
## there does not show the braking works. Here crowds spawn OUTSIDE the zone, packed so separation
## drives the outer ones toward the edge at speed. Archer disabled, spawning off, gate refilled each
## tick (probe-only write). Per side: the outermost x reached, the largest per-tick velocity change, the
## largest outward speed on entering the zone, and ticks where the safety clamp must have acted
## (outward v.x that became exactly 0 in one tick by more than the force limit).
##   godot --headless --fixed-fps 60 --path godot --script "$(pwd -W)/evidence/a9-probes/probe_brake_zone.gd"

const MAIN := preload("res://game/main.tscn")
var game: Game


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = MAIN.instantiate() as Game
	root.add_child(game)
	await process_frame
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	print("zone %.3f px, margin %.1f px" % [Tuning.STEER_BRAKE_ZONE, Tuning.STEER_EDGE_MARGIN])
	for cfg in [["left 4x3 at x 50..80", 50.0, 1.0], ["left 6x2 at x 48..98", 48.0, 1.0],
			["right 4x3 at x 1200..1230", 1230.0, -1.0], ["right 6x2 at x 1182..1232", 1232.0, -1.0]]:
		await _crowd(cfg[0], cfg[1], cfg[2])
	quit(0)


func _crowd(label: String, x0: float, dir: float) -> void:
	game.spawning_enabled = false
	game.reset()
	await physics_frame
	var cols := 4 if label.contains("4x3") else 6
	var rows := 12 / cols
	var crows: Array[Scarecrow] = []
	for r in rows:
		for c in cols:
			crows.append(game.spawn_scarecrow(Vector2(x0 + dir * c * 10.0, -10.0 + r * 10.0)))
	var prev := {}
	var outer := x0
	var max_dv := 0.0
	var max_in := 0.0
	var clamp_ticks := 0
	var limit := Tuning.STEER_MAX_FORCE / Engine.physics_ticks_per_second
	for t in 1200:
		game.gate_hp = Tuning.GATE_HP
		await physics_frame
		for s in crows:
			if not is_instance_valid(s):
				continue
			var x := s.position.x
			outer = minf(outer, x) if dir > 0.0 else maxf(outer, x)
			var in_zone := x < Tuning.STEER_BRAKE_ZONE if dir > 0.0 else x > Tuning.VIEW.x - Tuning.STEER_BRAKE_ZONE
			var out_v := -s.velocity.x * dir
			if in_zone:
				max_in = maxf(max_in, out_v)
			var id := s.get_instance_id()
			if prev.has(id) and not s.at_wall:
				var dv: float = (s.velocity - prev[id]).length()
				max_dv = maxf(max_dv, dv)
				var was_out: float = -prev[id].x * dir
				if was_out > limit + 1e-3 and s.velocity.x == 0.0:
					clamp_ticks += 1
			prev[id] = s.velocity
	print("%-26s outermost x %.3f; largest dv %.6f px/s per tick (limit %.3f); largest outward speed inside the zone %.3f px/s; clamp ticks %d" % [
		label, outer, max_dv, limit, max_in, clamp_ticks])
