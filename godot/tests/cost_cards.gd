extends SceneTree
## A10 run 8 cost script (a measurement, not a check; not in run-all.sh), in the pattern of cost_effects.gd:
## headless CPU time per frame for a busy Endless field, with no card and with every card at its maximum
## (Multishot Lv 3 x Quick Shot Lv 3 x Pierce Lv 3 x Homing, Chain Lightning Lv 3, Storm, Overload Lv 3,
## Wildfire Lv 3, Repairer ...), CHANGE-BRIEF.md Revision 14.
##   none  - main.tscn started from a title-less Endless run with menus on, no card.
##   max   - the same, after every card has been taken to its maximum through real offers (41 takes).
## Both cases then run identical gameplay: spawning off, gate damage off, the archer shooting from x 640,
## Space pressed every 120 frames (fire -> lightning -> ice), and the field topped up every frame to
## FIELD enemies (straw 4 : shield 2 : iron 1 : slime 1, from this script's own seeded generator) placed in
## the band y 60-420, so the archer always has targets and Storm strikes a full screen.
## Per frame it times one main-loop iteration with Time.get_ticks_usec() between process_frame signals and
## reads Performance.TIME_PHYSICS_PROCESS; it also records the peak number of live arrows, of World/Effects
## and World/HitFx children. Headless = dummy renderer: drawing and GPU particles are not priced (a human
## check in play).
##   ./scripts/run-one.sh cost_cards.gd 60 300

const MAIN := preload("res://game/main.tscn")
const FIELD := 40
const WARMUP := 60
const FRAMES := 600
const TYPES: Array[StringName] = [&"scarecrow", &"scarecrow", &"scarecrow", &"scarecrow", &"shield", &"shield", &"iron", &"slime"]

var results := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("cost_cards: Godot %s, display '%s', physics ticks/s %d, field %d enemies, %d warm-up + %d measured frames" % [
		Engine.get_version_info()["string"], DisplayServer.get_name(), Engine.physics_ticks_per_second, FIELD, WARMUP, FRAMES])
	for c in ["none", "max"]:
		await _measure(c)
	_report()
	quit(0)


func _key(code: Key) -> void:
	for p in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = p
		Input.parse_input_event(ev)
		Input.flush_buffered_events()


func _take_all(g: Game, menus: Node) -> void:
	var guard := 0
	while not g.available_cards().is_empty() and guard < 100:
		guard += 1
		for i in g.next_card_kills - g.kills:
			g.spawn_scarecrow(Vector2(20, 500)).hit(1000.0, &"none")
		for i in 4:
			await physics_frame
		var k := 0
		while menus.card_input_blocked() and k < 1000:     # A10 run 8b: the fly-in, then the guard
			await process_frame
			k += 1
		await process_frame
		_key(KEY_ENTER)
		await process_frame
		await process_frame


func _measure(c: String) -> void:
	var g := MAIN.instantiate() as Game
	g.menus_enabled = true
	g.spawning_enabled = false
	g.gate_damage_enabled = false
	root.add_child(g)
	await process_frame
	g.start_mode(Game.Mode.ENDLESS)
	g.card_rng.seed = 1
	var menus := g.get_node("RunMenus")
	if c == "max":
		await _take_all(g, menus)
	var levels := g.card_levels
	print("case %s: card levels %s" % [c, str(levels)])
	var r := RandomNumberGenerator.new()
	r.seed = 42
	var frame_us: Array[float] = []
	var phys_ms: Array[float] = []
	var peak := {"arrows": 0, "effects": 0, "hitfx": 0, "enemies": 0}
	var t0 := Time.get_ticks_usec()
	for f in WARMUP + FRAMES:
		while g.enemies.get_child_count() < FIELD:
			var type: StringName = TYPES[r.randi_range(0, TYPES.size() - 1)]
			g.spawn_scarecrow(Vector2(r.randf_range(80.0, 1200.0), r.randf_range(60.0, 420.0)), type)
		if f % 120 == 60:
			_key(KEY_SPACE)
		await process_frame
		var t1 := Time.get_ticks_usec()
		if f >= WARMUP:
			frame_us.append(float(t1 - t0))
			phys_ms.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
			peak["arrows"] = maxi(peak["arrows"], g.arrows.get_child_count())
			peak["effects"] = maxi(peak["effects"], g.get_node("World/Effects").get_child_count())
			peak["hitfx"] = maxi(peak["hitfx"], g.get_node("World/HitFx").get_child_count())
			peak["enemies"] = maxi(peak["enemies"], g.enemies.get_child_count())
		t0 = t1
	results[c] = {"frame_us": frame_us, "phys_ms": phys_ms, "peak": peak, "kills": g.kills, "gate": g.gate_hp}
	g.queue_free()
	paused = false
	for i in 5:
		await process_frame


func _stats(a: Array[float]) -> Dictionary:
	var b := a.duplicate()
	b.sort()
	var s := 0.0
	for v in a:
		s += v
	return {"mean": s / maxf(a.size(), 1), "median": b[b.size() / 2], "p95": b[int(b.size() * 0.95)], "max": b[-1]}


func _report() -> void:
	print("")
	print("case  frame us: mean   median      p95      max | TIME_PHYSICS ms mean | peak arrows effects hitfx enemies | kills")
	for c in ["none", "max"]:
		var r: Dictionary = results[c]
		var s := _stats(r["frame_us"])
		var p := _stats(r["phys_ms"])
		var pk: Dictionary = r["peak"]
		print("%-5s %14.1f %8.1f %8.1f %8.0f | %20.4f | %11d %7d %5d %7d | %d" % [c, s.mean, s.median, s.p95, s.max, p.mean,
			pk.arrows, pk.effects, pk.hitfx, pk.enemies, r["kills"]])
	var a := _stats(results["none"]["frame_us"])
	var b := _stats(results["max"]["frame_us"])
	print("compare none -> max: frame mean %+.1f us (x%.2f), p95 %+.1f us; budget at 60 fps is 16667 us per frame" % [
		b.mean - a.mean, b.mean / maxf(a.mean, 1.0), b.p95 - a.p95])
