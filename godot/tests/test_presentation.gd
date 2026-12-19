extends SceneTree
## A10 run 7, presentation (CHANGE-BRIEF.md Revision 9.2, Revision 10): what can be checked without
## drawing. Headless draws nothing, so how anything looks is a human check (tools/capture_run7.gd).
## Reads only: the archer's current_element; the element disk's shown_element, angle, target_angle,
## is_turning(), rim_color() and accessibility_name; each arrow's Trail/Head nodes (element,
## trail_length()); the bow string's self_modulate; World/Effects and World/HitFx children (by scene
## file), their emitters and `age`; the enemy's public signals and status queries; every Label and
## Button's resolved theme font, font size, text and size.
## Player fixtures (printed): the archer stands at x 640 and does not move; key presses as printed;
## hits by Enemy.hit(10, element) with the archer disabled unless stated.
##   ./scripts/run-one.sh test_presentation.gd 30   (also 60 and 144)

const MAIN := preload("res://game/main.tscn")
const APP := preload("res://front/app.tscn")
const BURST := "res://effects/impact_burst.tscn"
const FIRE := "res://effects/fire_hit.tscn"   # removed in run 7b (Revision 11.1); counted to prove 0
const FIZZLE := "res://effects/fizzle_hit.tscn"
const STEAM := "res://effects/steam_hit.tscn"
const ICE := "res://effects/ice_hit.tscn"
const BOLT := "res://effects/lightning_hit.tscn"
const FONT_FILE := "res://assets/fonts/Fredoka-Variable.ttf"
const HEADINGS := [&"GameTitle", &"Heading", &"SettingsTitle", &"CardTitle", &"Banner"]
const NAMES := {&"fire": "Fire", &"lightning": "Lightning", &"ice": "Ice"}
const TURN_TIME := 0.2                 # s, the disk's turn (the run-7 plan, section 2)
## Most particles one hit may add (the plan's caps); the A6 burst is not counted.
const PARTICLE_CAP := {FIZZLE: 20, STEAM: 20, ICE: 26, BOLT: 36}    # fire_hit.tscn removed (Revision 11.1)
const NEW_SCRIPTS := ["res://game/element_disk.gd", "res://game/arrow_look.gd", "res://game/string_tint.gd",
	"res://effects/hit_fx.gd", "res://effects/hit_fx_spawner.gd", "res://effects/element_hit.gd", "res://game/hud.gd",
	"res://game/flame_shape.gd", "res://game/status_view.gd",
	"res://game/card_bar.gd"]    # A10 run 8b: the experience bar also draws no text

var passed := 0
var failed := 0
var game: Game
var disk: Control
var shots: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("INFO Godot %s; fixture: archer at x 640, no movement keys; hits by Enemy.hit(%.0f, element)" % [
		Engine.get_version_info().string, Tuning.ARROW_DAMAGE])
	game = MAIN.instantiate() as Game
	game.spawning_enabled = false
	root.add_child(game)
	await process_frame
	await process_frame
	disk = game.get_node_or_null("HUD/ElementDisk") as Control
	if disk == null:
		_check("HUD/ElementDisk exists", false)
		_finish()
		return
	game.archer.fired.connect(func(a: Arrow) -> void: shots.append(a))
	await _disk_follows()
	await _disk_timing()
	await _layout()
	await _arrow_looks()
	await _string_tint()
	await _hit_fx()
	await _hit_fx_lifetimes()
	_particle_caps()
	game.queue_free()
	await process_frame
	await process_frame
	await _fonts_and_fit()
	_no_draw_string()
	_finish()


func _finish() -> void:
	print("RESULT test_presentation: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS %s" % name)
	else:
		failed += 1
		print("FAIL %s  %s" % [name, detail])


func _key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _tap(code: Key) -> void:
	_key(code, true)
	_key(code, false)


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _fresh(archer_on: bool) -> void:
	paused = false
	game.spawning_enabled = false
	game.reset()
	game.archer.process_mode = Node.PROCESS_MODE_INHERIT if archer_on else Node.PROCESS_MODE_DISABLED
	shots.clear()
	await process_frame
	await physics_frame
	var cap := 600
	while cap > 0 and (_live(game.get_node("World/Effects")).size() + _live(game.get_node("World/HitFx")).size()) > 0:
		await process_frame
		cap -= 1
	await _settle_disk()


func _settle_disk() -> void:
	var cap := 200
	while cap > 0 and disk.is_turning():
		await process_frame
		cap -= 1
	await process_frame


func _live(n: Node) -> Array:
	return n.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())


func _count(list: Array, path: String) -> int:
	return list.filter(func(c: Node) -> bool: return c.scene_file_path == path).size()


func _rest(e: StringName) -> float:
	return -Tuning.ELEMENTS.find(e) * TAU / 3.0


func _disk_ok(e: StringName) -> bool:
	return disk.shown_element == e and disk.rim_color() == Tuning.ELEMENT_COLORS[e] \
		and str(disk.get("accessibility_name")) == "Arrow element: %s" % NAMES[e]


# ---- P1 the disk follows the element --------------------------------------------------------------------

func _disk_follows() -> void:
	print("---- P1 disk: Space tapped three times, then R after a lost run ----")
	await _fresh(true)
	_check("P1 HUD/Element (the run-1 label) is gone; HUD/ElementDisk replaces it",
		game.get_node_or_null("HUD/Element") == null and disk.get_parent() == game.get_node("HUD"))
	_check("P1 a run starts on fire: the disk shows fire at rest, named \"Arrow element: Fire\"",
		_disk_ok(&"fire") and is_equal_approx(disk.angle, 0.0), "%s %f %s" % [disk.shown_element, disk.angle, disk.get("accessibility_name")])
	var ok := true
	var seen := []
	for e: StringName in [&"lightning", &"ice", &"fire"]:
		_tap(KEY_SPACE)
		await process_frame
		await process_frame
		seen.append("%s/%s" % [disk.shown_element, disk.get("accessibility_name")])
		ok = ok and _disk_ok(e) and game.archer.current_element == e
	_check("P1 each press: the disk's element, rim colour and accessibility_name follow current_element", ok, str(seen))
	_tap(KEY_SPACE)                        # lightning
	await _settle_disk()
	game.reset()                           # what R does; the run restarts on fire
	await _frames(2)
	_check("P1 a restart snaps the disk to fire with no turn (angle 0, not turning)",
		_disk_ok(&"fire") and is_equal_approx(disk.angle, 0.0) and not disk.is_turning(),
		"%s angle %f turning %s" % [disk.shown_element, disk.angle, disk.is_turning()])
	var key := disk.get_node_or_null("Key") as Label
	_check("P1 the disk's key hint is a Label with an accessibility_name", key != null and str(key.get("accessibility_name")) != "")


# ---- P2 the turn ----------------------------------------------------------------------------------------

func _disk_timing() -> void:
	print("---- P2 disk turn: one press, then five presses on five consecutive frames ----")
	await _fresh(true)
	_tap(KEY_SPACE)
	await process_frame
	await process_frame
	var t := 0.0
	var started: bool = disk.is_turning()
	var cap := 400
	while disk.is_turning() and cap > 0:
		await process_frame
		t += disk.get_process_delta_time()
		cap -= 1
	var dt := disk.get_process_delta_time()
	print("INFO one press: turning %s, settled after %.4f s of process time (frame %.4f s, TURN_TIME %.2f s)" % [
		started, t, dt, TURN_TIME])
	_check("P2 one press turns the disk and it settles within TURN_TIME + 2 frames, at the resting angle of lightning",
		started and t <= TURN_TIME + 2.0 * dt + 1e-6 and is_equal_approx(disk.angle, _rest(&"lightning"))
		and is_equal_approx(disk.target_angle, disk.angle), "t %f angle %f" % [t, disk.angle])
	await _fresh(true)
	for i in 5:
		_tap(KEY_SPACE)
		await process_frame
	var want: StringName = Tuning.ELEMENTS[5 % 3]
	_check("P2 five fast presses: the element and the disk's name are right at once (%s)" % want,
		game.archer.current_element == want and str(disk.get("accessibility_name")) == "Arrow element: %s" % NAMES[want],
		"%s %s" % [game.archer.current_element, disk.get("accessibility_name")])
	t = 0.0
	cap = 400
	while disk.is_turning() and cap > 0:
		await process_frame
		t += disk.get_process_delta_time()
		cap -= 1
	print("INFO five presses: settled %.4f s after the last press frame" % t)
	_check("P2 five fast presses: the disk settles within TURN_TIME + 2 frames of the last press, at the resting angle of %s" % want,
		_disk_ok(want) and t <= TURN_TIME + 2.0 * disk.get_process_delta_time() + 1e-6
		and is_equal_approx(disk.angle, _rest(want)), "t %f angle %f" % [t, disk.angle])


# ---- P3 layout ------------------------------------------------------------------------------------------

func _layout() -> void:
	print("---- P3 the disk overlaps nothing on the HUD ----")
	var r := disk.get_global_rect()
	var view := Rect2(Vector2.ZERO, Tuning.VIEW)
	var hits := []
	for n in ["Status", "Controls", "Banner", "SaveNotice"]:
		var c := game.get_node("HUD/" + n) as Control
		if r.intersects(c.get_global_rect()):
			hits.append("%s %s" % [n, c.get_global_rect()])
	var archer_band := Rect2(0, Game.ARCHER_START.y - 40.0, Tuning.VIEW.x, 200.0)
	print("INFO disk rect %s; archer band %s" % [r, archer_band])
	_check("P3 the disk is inside the 1280 x 720 view, overlaps no HUD label, and stays above the archer's band",
		view.encloses(r) and hits.is_empty() and not r.intersects(archer_band), str(hits))


# ---- P4 arrows ------------------------------------------------------------------------------------------

func _arrow_looks() -> void:
	print("---- P4 arrows: scarecrow at (640, 150), archer x 640; one arrow of each element ----")
	await _fresh(true)
	var s := game.spawn_scarecrow(Vector2(640, 150))
	var rows := []
	var ok := true
	for e: StringName in Tuning.ELEMENTS:
		while game.archer.current_element != e:
			_tap(KEY_SPACE)
		var n0 := shots.size()
		var cap := 240
		while shots.size() == n0 and cap > 0:
			await physics_frame
			cap -= 1
		if shots.size() == n0:
			ok = false
			break
		var a: Arrow = shots[-1]
		await _ticks(4)
		if not is_instance_valid(a):
			ok = false
			rows.append("%s arrow gone before it was read" % e)
			continue
		var trail := a.get_node_or_null("Trail")
		var head := a.get_node_or_null("Head")
		var spr := a.get_node("Sprite")
		var len_px: float = trail.trail_length() if trail else -1.0
		rows.append("%s: trail %s head %s, trail %.1f px" % [e, trail.element if trail else "-", head.element if head else "-", len_px])
		ok = ok and trail != null and head != null and trail.element == e and head.element == e \
			and trail.get_index() < spr.get_index() and spr.get_index() < head.get_index() \
			and len_px > 0.0 and len_px <= 88.0
		var ref: WeakRef = weakref(trail)
		cap = 240
		while is_instance_valid(a) and cap > 0:
			await physics_frame
			cap -= 1
		ok = ok and ref.get_ref() == null
	print("INFO " + "; ".join(PackedStringArray(rows.map(func(x): return str(x)))))
	_check("P4 every arrow carries Trail (under the sprite) and Head (over it) with its own element; the trail is 0-88 px and goes with the arrow",
		ok and rows.size() == 3, str(rows))
	if is_instance_valid(s):
		s.hit(1000.0, &"none")


# ---- P5 bow string ----------------------------------------------------------------------------------------

func _string_tint() -> void:
	print("---- P5 bow string: Space tapped three times ----")
	await _fresh(true)
	var string := game.archer.get_node("Rig/BowPivot/String") as CanvasItem
	var tint = load("res://game/string_tint.gd")
	var ok := true
	var seen := {}
	for e: StringName in [&"fire", &"lightning", &"ice"]:
		while game.archer.current_element != e:
			_tap(KEY_SPACE)
		await _frames(2)
		seen[e] = string.self_modulate
		ok = ok and string.self_modulate == tint.tint_for(e)
	_check("P5 the bow string's self_modulate follows the element, three different colours",
		ok and seen[&"fire"] != seen[&"lightning"] and seen[&"lightning"] != seen[&"ice"], str(seen))
	_check("P5 the string's modulate (the AnimationTree's side) is untouched (1, 1, 1, 1)", string.modulate == Color.WHITE)


# ---- P6 hit effects ---------------------------------------------------------------------------------------

func _hit_fx() -> void:
	print("---- P6 what one hit adds under World/Effects and World/HitFx ----")
	var effects := game.get_node("World/Effects")
	var hitfx := game.get_node("World/HitFx")
	_check("P6 World/HitFx is a Node2D in group \"hitfx\", after World/Effects; SteeringDebug stays World's last child",
		hitfx is Node2D and hitfx.is_in_group("hitfx") and hitfx.get_index() > effects.get_index()
		and game.world.get_child(game.world.get_child_count() - 1).name == &"SteeringDebug")
	# type, first element (or none), element, bursts, fire, fizzle, steam
	var rows := [
		[&"scarecrow", &"", &"fire", 1, 0, 0, 0],    # Revision 11.1: no run-7 flames on straw or shields
		[&"shield", &"", &"fire", 1, 0, 0, 0],
		[&"iron", &"", &"fire", 1, 0, 1, 0],
		[&"slime", &"", &"fire", 1, 0, 1, 0],
		[&"scarecrow", &"", &"ice", 1, 0, 0, 0],
		[&"iron", &"", &"lightning", 1, 0, 0, 0],
		[&"scarecrow", &"ice", &"fire", 1, 0, 0, 1],
		[&"shield", &"ice", &"fire", 1, 0, 0, 1],
		[&"iron", &"ice", &"fire", 1, 0, 0, 1],
	]
	for r in rows:
		await _fresh(false)
		var s := game.spawn_scarecrow(Vector2(640, 200), r[0])
		await physics_frame
		if r[1] != &"":
			s.hit(Tuning.ARROW_DAMAGE, r[1])
		var order: Array[String] = []
		s.reacted.connect(func(_p: Vector2) -> void: order.append("reacted"))
		s.hit_taken.connect(func(_p: Vector2) -> void: order.append("hit_taken"))
		s.struck.connect(func(_p: Vector2, _e: StringName, _c: bool) -> void: order.append("struck"))
		var chilled_before := s.is_chilled()
		var fx0 := _live(effects)
		s.hit(Tuning.ARROW_DAMAGE, r[2])
		var fx := _live(effects).filter(func(c: Node) -> bool: return not fx0.has(c))
		var hx := _live(hitfx)
		var bursts := _count(fx, BURST)
		var at_ok := true
		for c in hx:
			at_ok = at_ok and (c as Node2D).global_position.distance_to(s.global_position) < 0.5
		var want_order := ["reacted", "hit_taken", "struck"] if r[6] == 1 else ["hit_taken", "struck"]
		var label := "%s%s hit by %s" % [r[0], " (chilled)" if chilled_before else "", r[2]]
		_check("P6 %s: %d new A6 burst in Effects; HitFx: %d fire, %d fizzle, %d steam, at the enemy; signals %s" % [
			label, r[3], r[4], r[5], r[6], ", ".join(PackedStringArray(want_order))],
			bursts == r[3] and _count(hx, FIRE) == r[4] and _count(hx, FIZZLE) == r[5] and _count(hx, STEAM) == r[6]
			and hx.size() == r[4] + r[5] + r[6] and at_ok and order == want_order,
			"bursts %d hitfx %s order %s" % [bursts, hx.map(func(c: Node) -> String: return c.scene_file_path.get_file()), order])


func _hit_fx_lifetimes() -> void:
	print("---- P6 every new effect frees itself; paused and after game over it freezes ----")
	var hitfx := game.get_node("World/HitFx")
	var effects := game.get_node("World/Effects")
	await _fresh(false)
	var a := game.spawn_scarecrow(Vector2(300, 200))
	var b := game.spawn_scarecrow(Vector2(640, 200), &"iron")
	var c := game.spawn_scarecrow(Vector2(950, 200))
	var d := game.spawn_scarecrow(Vector2(640, 60), &"slime")
	await physics_frame
	c.hit(Tuning.ARROW_DAMAGE, &"ice")
	a.hit(Tuning.ARROW_DAMAGE, &"fire")         # A6 burst only (Revision 11.1)
	b.hit(Tuning.ARROW_DAMAGE, &"fire")         # FIZZLE
	c.hit(Tuning.ARROW_DAMAGE, &"fire")         # STEAM
	b.hit(Tuning.ARROW_DAMAGE, &"lightning")    # conducting bolt (Effects)
	d.hit(Tuning.ARROW_DAMAGE, &"ice")          # ice (Effects)
	var in_hitfx := _live(hitfx).size()
	var refs := _live(hitfx) + _live(effects)
	var start := refs.size()
	var t := 0.0
	var cap := 2000
	while (_live(hitfx).size() + _live(effects).size()) > 0 and cap > 0:
		await process_frame
		t += game.get_process_delta_time()
		cap -= 1
	var gone := refs.filter(func(n) -> bool: return is_instance_valid(n)).is_empty()
	print("INFO %d effects (%d in HitFx: fizzle, steam; %d in Effects: A6 bursts, ice, bolts) all freed after %.3f s of process time" % [
		start, in_hitfx, start - in_hitfx, t])
	_check("P6 fizzle and steam (HitFx) and every Effects child all free themselves within 1.2 s",
		in_hitfx == 2 and gone and t <= 1.2, "hitfx %d start %d t %.3f" % [in_hitfx, start, t])
	# paused
	await _fresh(false)
	var s := game.spawn_scarecrow(Vector2(640, 200), &"iron")   # Revision 11.1: fire on straw adds no HitFx now,
	await physics_frame                                           # so the fixture is a fizzle on iron
	s.hit(Tuning.ARROW_DAMAGE, &"fire")
	await _frames(3)
	var fx := _live(hitfx)
	if fx.is_empty():
		_check("P6 (setup) a fizzle effect exists", false)
		return
	paused = true
	await process_frame
	var age0: float = fx[0].age
	await _frames(120)
	var age1: float = fx[0].age if is_instance_valid(fx[0]) else -1.0
	paused = false
	_check("P6 120 paused frames: the fizzle effect is still there and its age did not move (%.4f s)" % age0,
		is_instance_valid(fx[0]) and age1 == age0, "age %f -> %f" % [age0, age1])
	# game over: World disabled by main.gd at the loss
	await _fresh(false)
	for i in 12:
		game.spawn_scarecrow(Vector2(80 + i * 100, Tuning.SCARECROW_STOP_Y))
	cap = 900
	while game.state == Game.State.PLAYING and cap > 0:
		await physics_frame
		cap -= 1
	var w: Scarecrow = null
	for e in get_nodes_in_group("enemies"):
		w = e as Scarecrow
		break
	if game.state != Game.State.LOST or w == null:
		_check("P6 (setup) the run is lost with an enemy left", false, "state %d" % game.state)
		return
	w.hit(Tuning.ARROW_DAMAGE, &"ice")          # Revision 11.1: ice then fire gives the steam effect in HitFx
	w.hit(Tuning.ARROW_DAMAGE, &"fire")
	await _frames(2)
	var g := _live(hitfx)
	var g_age: float = g[0].age if not g.is_empty() else -1.0
	await _frames(60)
	_check("P6 after the loss (World disabled) a new effect does not age (60 frames)",
		g.size() == 1 and is_instance_valid(g[0]) and g[0].age == g_age, "n %d age %f" % [g.size(), g_age])
	_tap(KEY_R)
	t = 0.0
	cap = 600
	while _live(hitfx).size() > 0 and cap > 0:
		await process_frame
		t += game.get_process_delta_time()
		cap -= 1
	_check("P6 after R the frozen effect runs out and World/HitFx is empty within 1.2 s (%.3f s)" % t,
		_live(hitfx).is_empty() and t <= 1.2)


func _particle_caps() -> void:
	var rows := []
	var ok := true
	for path: String in PARTICLE_CAP:
		var n := (load(path) as PackedScene).instantiate()
		var total := 0
		for c in n.get_children():
			if c is GPUParticles2D:
				total += (c as GPUParticles2D).amount
		rows.append("%s %d (cap %d)" % [path.get_file(), total, PARTICLE_CAP[path]])
		ok = ok and total <= PARTICLE_CAP[path]
		n.free()
	print("INFO particles allocated per effect: " + ", ".join(PackedStringArray(rows)))
	_check("P6 no new hit effect allocates more particles than its cap", ok, str(rows))


# ---- P7 / P8 fonts and fit ----------------------------------------------------------------------------------

func _texts(n: Node, out: Array) -> void:
	if n is Label or n is Button:
		out.append(n)
	for c in n.get_children():
		_texts(c, out)


func _font_ok(c: Control, rows: Array) -> bool:
	var f := c.get_theme_font(&"font")
	var fv := f as FontVariation
	var want := 600 if HEADINGS.has(c.name) else 500
	var tag: int = TextServerManager.get_primary_interface().name_to_tag("wght")
	var w: int = int(fv.variation_opentype.get(tag, -1)) if fv else -1
	var base_ok := fv != null and fv.base_font != null and fv.base_font.resource_path == FONT_FILE
	if not (base_ok and w == want):
		rows.append("%s: %s weight %d (want %d)" % [c.get_path(), f.resource_path if f else "null", w, want])
	return base_ok and w == want


## Width the text needs on one line vs the width it has. Autowrapped labels and labels inside a container
## (which grows to fit them) are printed but not judged; a Button's text needs its stylebox margins too.
func _fit(c: Control, text: String, rows: Array) -> bool:
	if text == "":
		return true
	var f := c.get_theme_font(&"font")
	var fs := c.get_theme_font_size(&"font_size")
	var need := 0.0
	for line in text.split("\n"):
		need = maxf(need, f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var have := c.size.x
	if c is Button:
		var sb := c.get_theme_stylebox(&"normal")
		need += sb.get_margin(SIDE_LEFT) + sb.get_margin(SIDE_RIGHT)
	var judged := not (c is Label and (c as Label).autowrap_mode != TextServer.AUTOWRAP_OFF) \
		and not (c is Label and c.get_parent() is Container)
	var ok := not judged or need <= have + 0.5
	rows.append("FIT %s %s size %d: needs %.1f px, has %.1f px%s%s" % [
		"ok  " if ok else "OVER", c.get_path(), fs, need, have, "" if judged else " (not judged)",
		"" if ok else " <-"])
	return ok


func _fonts_and_fit() -> void:
	print("---- P7/P8 fonts and text fit: the title (front/app.tscn), the enemy card (Endless), Settings, a title-started Endless run (HUD, pause menu, card row) ----")
	var app = APP.instantiate()
	root.add_child(app)
	await _frames(3)
	var bad := []
	var fit := []
	var all := []
	var fit_ok := true
	_texts(app, all)
	app.enemy_card.open(Game.Mode.ENDLESS)          # fixture: builds the four enemy rows
	await _frames(3)
	all.clear()
	_texts(app, all)
	for c: Control in all:
		_font_ok(c, bad)
		fit_ok = _fit(c, c.text, fit) and fit_ok
	app.enemy_card.close()
	app.start_run(Game.Mode.ENDLESS)
	await _frames(3)
	var g: Game = app.game
	var menus: Node = g.get_node("RunMenus")
	for n in ["Pause", "End", "Cards"]:
		(menus.get_node(n) as Control).show()
	# A10 run 8 (changed fixture, Revision 14): the run-6 stand-in text is gone; each card shows the widest
	# real "<Name>  Lv n" and the longest real line of the pool (Tuning.CARDS), measured in its own font.
	var name0 := menus.get_node("Cards/Row/Card0/Name") as Label
	var widest := ""
	var longest := ""
	for id: StringName in Tuning.CARDS:
		for lv in range(1, int(Tuning.CARDS[id]["max"]) + 1):
			var t: String = menus.card_title(id, lv)
			var f := name0.get_theme_font(&"font")
			var fs := name0.get_theme_font_size(&"font_size")
			if widest == "" or f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > f.get_string_size(widest, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x:
				widest = t
			var line: String = menus.card_text(id, lv)
			if line.length() > longest.length():
				longest = line
	print("INFO card fixture: widest name \"%s\", longest line \"%s\"" % [widest, longest])
	for i in 3:
		(menus.get_node("Cards/Row/Card%d/Name" % i) as Label).text = widest
		(menus.get_node("Cards/Row/Card%d/Text" % i) as Label).text = longest
	await _frames(3)
	var run_texts := []
	_texts(g, run_texts)
	for c: Control in run_texts:
		_font_ok(c, bad)
		if c.name != &"Status" and c.name != &"Banner":
			fit_ok = _fit(c, c.text, fit) and fit_ok
	for n in ["Pause", "End", "Cards"]:
		(menus.get_node(n) as Control).hide()
	# The HUD lines at their widest (Encounter 1 status, Endless status, both banners).
	var status := g.get_node("HUD/Status") as Label
	var banner := g.get_node("HUD/Banner") as Label
	# A10 run 8b (Revision 15.2): the run-8 "... Next card in 99" status line no longer exists (HUD/CardBar
	# replaces it); the card-count badge is fit-checked at two digits instead.
	for txt in ["Encounter 1     Gate 100 / 100     Time 1:30 / 1:30     Burned down 999",
			"Endless     Gate 100 / 100     Survived 59:59     Burned down 999",
			"Gate 100 / 100     Time 1:30 / 1:30     Burned down 999"]:
		fit_ok = _fit(status, txt, fit) and fit_ok
	fit_ok = _fit(g.get_node("HUD/CardBar/Badge") as Label, "41", fit) and fit_ok    # 41 = every card level taken
	for txt in ["Encounter 2 cleared, gate 100 / 100\nR / Enter to play again",
			"The gate fell after 59:59\nR / Enter to try again"]:
		fit_ok = _fit(banner, txt, fit) and fit_ok
	all.append_array(run_texts)
	for line in fit:
		print(line)
	print("INFO %d Labels and Buttons read" % all.size())
	_check("P7 every Label and Button (title, enemy card, Settings, HUD, pause, end, card row) uses Fredoka: weight 600 for %s, 500 for the rest" % str(HEADINGS),
		bad.is_empty() and all.size() > 30, str(bad))
	_check("P8 every judged text fits its box on one line (widths printed as FIT lines)", fit_ok)
	g.quit_to_title()
	await _frames(3)
	app.queue_free()
	await _frames(2)


func _no_draw_string() -> void:
	var hits := []
	for p: String in NEW_SCRIPTS:
		if FileAccess.get_file_as_string(p).contains("draw_" + "string"):
			hits.append(p)
	_check("P9 no new run-7 script (nor hud.gd) calls draw_string (%d files read)" % NEW_SCRIPTS.size(), hits.is_empty(), str(hits))
