extends SceneTree
## A10 run 2, presentation (CHANGE-BRIEF.md Revision 2): the ice and lightning hit effects, the conducting
## variant, straw chips only on straw and the wooden shield (Revision 2.4), the shield's own flames
## stopping with its burning state (§10.5 #2), and the drawn status display. Headless draws nothing:
## this proves which effect nodes exist and what they are told, not how they look (a human check).
## Reads World/Effects' children (by scene file), their emitters, the effect's `conducted`, the
## ShieldEmbers emitters, StatusView.display_state(), and the enemy's public status queries.
## Fixture: archer disabled (no arrows), spawning off; hits by Enemy.hit(10, element).
##   ./scripts/run-test.sh test_element_effects.gd 30   (also 60 and 144)

const MAIN := preload("res://game/main.tscn")
const BURST := "res://effects/impact_burst.tscn"
const ICE := "res://effects/ice_hit.tscn"
const BOLT := "res://effects/lightning_hit.tscn"
const PLAYGROUND_SEED := 1
const PLAYGROUND_SECONDS := 30.0

var passed := 0
var failed := 0
var game: Game
var effects: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = MAIN.instantiate() as Game
	game.spawning_enabled = false
	root.add_child(game)
	effects = game.get_node("World/Effects")
	await process_frame
	for i in 3:
		await physics_frame
	print("INFO fixture: archer disabled (no arrows), spawning off, hits by Enemy.hit(%.0f, element)" % Tuning.ARROW_DAMAGE)
	await _hit_effects()
	await _effects_free_themselves()
	await _shield_flames()
	await _status_view()
	await _looks()
	await _playground()
	print("RESULT test_element_effects: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS %s" % name)
	else:
		failed += 1
		print("FAIL %s  %s" % [name, detail])


func _fresh() -> void:
	paused = false
	game.spawning_enabled = false
	game.reset()
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	await process_frame
	await physics_frame
	# wait until earlier effects have freed themselves
	var cap := 600
	while cap > 0 and _live_effects().size() > 0:
		await process_frame
		cap -= 1


## Returns once the next frame's _process has run (process_frame is emitted just BEFORE _process, so
## the frame after it is the first one whose _process saw the change).
func _drawn() -> void:
	await process_frame
	await process_frame


func _live_effects() -> Array:
	return effects.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())


func _count(list: Array, path: String) -> int:
	return list.filter(func(c: Node) -> bool: return c.scene_file_path == path).size()


func _first(list: Array, path: String) -> Node:
	for c in list:
		if c.scene_file_path == path:
			return c
	return null


# ---- 1. what each hit puts under World/Effects -------------------------------------------------------

func _hit_effects() -> void:
	print("---- one hit of each element on each type; what appears under World/Effects ----")
	# type, element, bursts, straw chips, ice, bolts, conducted
	var rows := [
		[&"scarecrow", &"fire", 1, true, 0, 0, false],
		[&"scarecrow", &"ice", 1, true, 1, 0, false],
		[&"scarecrow", &"lightning", 1, true, 0, 1, false],
		[&"shield", &"fire", 1, true, 0, 0, false],
		[&"shield", &"ice", 1, true, 1, 0, false],
		[&"shield", &"lightning", 1, true, 0, 1, false],
		[&"iron", &"fire", 1, false, 0, 0, false],
		[&"iron", &"ice", 1, false, 1, 0, false],
		[&"iron", &"lightning", 1, false, 0, 1, true],
		[&"slime", &"fire", 1, false, 0, 0, false],
		[&"slime", &"ice", 1, false, 1, 0, false],
		[&"slime", &"lightning", 1, false, 0, 1, true],
	]
	for r in rows:
		await _fresh()
		var s := game.spawn_scarecrow(Vector2(640, 200), r[0])
		await physics_frame
		s.hit(Tuning.ARROW_DAMAGE, r[1])
		var live := _live_effects()
		var bursts := _count(live, BURST)
		var ices := _count(live, ICE)
		var bolts := _count(live, BOLT)
		var b := _first(live, BURST)
		var chips := b != null and (b.get_node("Straw") as GPUParticles2D).emitting
		var flash := b != null and (b.get_node("Flash") as GPUParticles2D).emitting
		var conducted := false
		var fx := _first(live, BOLT)
		if fx != null:
			conducted = fx.get("conducted")
		var at_ok := true
		for c in live:
			at_ok = at_ok and (c as Node2D).global_position.distance_to(s.global_position) < 0.5
		_check("%s hit by %s: %d A6 burst (flash %s, straw chips %s), %d ice effect, %d lightning effect%s, all at the enemy" % [
			r[0], r[1], r[2], flash, r[3], r[4], r[5], " (conducting variant)" if r[6] else ""],
			bursts == r[2] and flash and chips == r[3] and ices == r[4] and bolts == r[5] and conducted == r[6] and at_ok
			and live.size() == r[2] + r[4] + r[5],
			"bursts=%d chips=%s flash=%s ice=%d bolts=%d conducted=%s at_ok=%s total=%d" % [
				bursts, chips, flash, ices, bolts, conducted, at_ok, live.size()])


func _effects_free_themselves() -> void:
	await _fresh()
	var a := game.spawn_scarecrow(Vector2(300, 200), &"iron")
	var b := game.spawn_scarecrow(Vector2(640, 200), &"slime")
	var c := game.spawn_scarecrow(Vector2(900, 200))
	await physics_frame
	a.hit(Tuning.ARROW_DAMAGE, &"lightning")
	a.hit(Tuning.ARROW_DAMAGE, &"fire")
	b.hit(Tuning.ARROW_DAMAGE, &"ice")
	c.hit(Tuning.ARROW_DAMAGE, &"lightning")
	var start := _live_effects().size()
	var frames := 0
	var t := 0.0
	while _live_effects().size() > 0 and frames < 2000:
		await process_frame
		frames += 1
	print("INFO %d effects (3 flash-only bursts: iron x2, slime; 1 straw burst; 2 bolts; 1 ice) all freed after %d process frames" % [start, frames])
	_check("every new effect and every flash-only burst frees itself (World/Effects empty again, %d frames)" % frames,
		start == 7 and _live_effects().is_empty(), "start=%d left=%d" % [start, _live_effects().size()])


# ---- 2. the shield's flames (§10.5 #2) ---------------------------------------------------------------

func _shield_flames() -> void:
	print("---- shield flames stop with the burning state and the progress ----")
	await _fresh()
	var s := game.spawn_scarecrow(Vector2(640, 100), &"shield")
	await physics_frame
	var fl := s.get_node("ShieldEmbers")
	var body := s.get_node("BurningEmbers")
	await process_frame
	_check("an unlit shield: its flames are off", not fl.is_emitting())
	s.hit(Tuning.ARROW_DAMAGE, &"fire")
	await _drawn()
	var body_on := (body.get_node("Embers") as GPUParticles2D).emitting
	_check("fire on the shield: shield flames on, the body's A6 embers stay off (the body cannot burn)",
		fl.is_emitting() and not body_on and s.is_shield_burning())
	for i in 60:
		await physics_frame
	s.hit(Tuning.ARROW_DAMAGE, &"ice")
	var left: float = s.get("shield_durability")      # A10 run 8b: Revision 15.1 durability (was shield_burn_left)
	await _drawn()
	_check("ice: on the next drawn frame the flames are off and is_shield_burning() is false",
		not fl.is_emitting() and not s.is_shield_burning(), "emitting=%s" % fl.is_emitting())
	for i in 60:
		await physics_frame
	_check("1 s later: flames still off, progress unchanged (durability %.4f)" % left,
		not fl.is_emitting() and float(s.get("shield_durability")) == left)
	while s.is_chilled():                          # fire on a chilled shield would be the O2 trap
		await physics_frame
	s.hit(Tuning.ARROW_DAMAGE, &"fire")            # unchilled now: relights
	await _drawn()
	_check("fire again after the chill: flames back on", fl.is_emitting() and s.is_shield_burning())
	while s.is_shield_standing():
		await physics_frame
	await _drawn()
	_check("when the shield falls: its flames go off with it", not fl.is_emitting())


# ---- 3. status display ------------------------------------------------------------------------------------

func _status_view() -> void:
	print("---- StatusView.display_state() ----")
	await _fresh()
	var straw := game.spawn_scarecrow(Vector2(300, 100))
	var slime := game.spawn_scarecrow(Vector2(640, -700), &"slime")
	var shield := game.spawn_scarecrow(Vector2(1000, 100), &"shield")
	await physics_frame
	var vs: Node = straw.get_node("StatusView")
	var vl: Node = slime.get_node("StatusView")
	var vh: Node = shield.get_node("StatusView")
	var plain: Dictionary = vs.display_state()
	_check("an untouched straw scarecrow shows nothing", plain.chilled < 0.0 and plain.frozen < 0.0
		and plain.immune < 0.0 and plain.shield < 0.0, str(plain))
	var sh0: Dictionary = vh.display_state()
	_check("an unlit standing shield shows its bar with 0 used, not burning", sh0.shield == 0.0 and not sh0.shield_burning, str(sh0))
	straw.hit(Tuning.ARROW_DAMAGE, &"ice")
	slime.hit(Tuning.ARROW_DAMAGE, &"ice")
	shield.hit(Tuning.ARROW_DAMAGE, &"fire")
	_check("right after the hits: chilled ring full (1.0), frozen block full (1.0), shield burning",
		vs.display_state().chilled == 1.0 and vl.display_state().frozen == 1.0 and vh.display_state().shield_burning,
		"%s %s %s" % [vs.display_state(), vl.display_state(), vh.display_state()])
	for i in 90:
		await physics_frame
	var a: Dictionary = vs.display_state()
	var b: Dictionary = vl.display_state()
	var c: Dictionary = vh.display_state()
	# A10 run 8b (changed spec, Revision 15.1): the fire arrow chips 5 and 1.5 s of burning removes 12, so
	# 17 of 40 = 0.425 is used (was 1.5 of 5 s = 0.3); the ice arrow then chips 5 more: 22 of 40 = 0.55.
	_check("1.5 s later: chill 0.5 left, freeze 0.5 left, shield 0.425 used (chip 5 + 12 burnt of 40) (+-0.01)",
		absf(a.chilled - 0.5) < 0.01 and absf(b.frozen - 0.5) < 0.01 and absf(c.shield - 0.425) < 0.01, "%s %s %s" % [a, b, c])
	shield.hit(Tuning.ARROW_DAMAGE, &"ice")
	_check("the put-out shield keeps its used part, plus the ice arrow's chip (0.55), and shows it not burning",
		absf(vh.display_state().shield - 0.55) < 0.01 and not vh.display_state().shield_burning, str(vh.display_state()))
	while slime.is_frozen():
		await physics_frame
	var d: Dictionary = vl.display_state()
	_check("after the thaw: no ice block, the immunity ring full (1.0)", d.frozen < 0.0 and d.immune == 1.0, str(d))


# ---- 4. stand-in looks: which node draws what ---------------------------------------------------------

func _looks() -> void:
	await _fresh()
	var rows := [[&"scarecrow", true, ""], [&"shield", true, "shield"], [&"iron", false, "iron"], [&"slime", false, "slime"]]
	var ok := true
	var info := PackedStringArray()
	for r in rows:
		var s := game.spawn_scarecrow(Vector2(200 + 250 * info.size(), 100), r[0])
		var spr := s.get_node("Sprite") as Sprite2D
		var body := s.get_node_or_null("Body")
		var look := String(body.get("look")) if body != null else ""
		info.append("%s: straw sprite %s, drawn look '%s'" % [r[0], "shown" if spr.visible else "hidden", look])
		ok = ok and spr.visible == r[1] and look == r[2]
	_check("stand-in looks: " + "; ".join(info), ok)


# ---- 5. the temporary preview scene ---------------------------------------------------------------------

func _playground() -> void:
	game.queue_free()                       # one Main at a time (groups "enemies" and "effects")
	await process_frame
	await process_frame
	var pg: Node = load("res://previews/enemy_playground.tscn").instantiate()
	root.add_child(pg)
	var g := pg.get_node("Main") as Game
	# Fixture: fixed seed after reset() (CLAUDE.md). Seed 7 was tried first: its first 24 interleaved
	# randi_range(0, 4) / randf_range draws never give 4 (slime), so it was replaced (HANDOFF run 2).
	g.rng.seed = PLAYGROUND_SEED
	g.gate_damage_enabled = false           # fixture: with no archer the gate would fall early
	(g.get_node("World/Archer") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var seen := {}
	var ids := {}
	var order := PackedStringArray()
	for i in roundi(PLAYGROUND_SECONDS * 60.0):
		await physics_frame
		for e in get_nodes_in_group("enemies"):
			var s := e as Scarecrow
			seen[s.enemy_type()] = true
			if not ids.has(s.get_instance_id()):
				ids[s.get_instance_id()] = true
				order.append(String(s.enemy_type()))
	var types := seen.keys()
	types.sort()
	print("INFO spawn order: %s (spawn events %d)" % [", ".join(order), g.spawn_events])
	print("INFO enemy_playground (seed %d, archer disabled, gate damage off, %.0f s): types seen %s; game state %s" % [
		PLAYGROUND_SEED, PLAYGROUND_SECONDS, types, Game.State.keys()[g.state]])
	_check("previews/enemy_playground.tscn sets Main.spawn_table and spawns all four types (seed %d, %.0f s)" % [
		PLAYGROUND_SEED, PLAYGROUND_SECONDS],
		g.spawn_table.size() == 5 and seen.has(&"scarecrow") and seen.has(&"shield") and seen.has(&"iron") and seen.has(&"slime"),
		str(types))
	pg.queue_free()
	await process_frame
