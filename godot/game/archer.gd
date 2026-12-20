class_name Archer
extends Node2D
## The hero on the wall walk: slides along X only and fires on its own (GDD 5.1, 6.2).
## A10 run 8d (CHANGE-BRIEF.md Revision 19.1, 19.13): with no mark that can be shot it draws while any live
## enemy is on screen and fires straight up; a mark inside the screen and the 120 degree cone is aimed at.
## Owns the shot state machine (CHANGE-BRIEF §5, §6): it decides when to draw (travel("shoot")) and
## when to cancel (playback.start("idle")); the AnimationTree only plays the clips and keys
## release_window, which this script reads and never writes.

signal fired(arrow: Arrow)

const ARROW_SCENE := preload("res://game/arrow.tscn")
## s; the draw starts when fire_cooldown is at most this (brief §5.2: 18 ticks from travel("shoot")
## to the first true read of release_window, so back-to-back shots keep the 36-tick cadence).
## Here, not in tuning.gd, because tuning.gd is out of scope for this change.
const DRAW_LEAD := 0.3
## A10 run 8d: arrows leave the bow this far above the archer's position (as before).
const RELEASE_OFFSET := Vector2(0, -24)

var arrows_parent: Node
var fire_cooldown := 0.0
var release_window := false          # written only by Archer/AnimationTree (idle and shoot clips)
var shot_armed := false              # true from travel("shoot") until the arrow, a cancel or a restart
var locked_target: Scarecrow = null  # a mark draw's enemy, taken when the draw starts (brief §5.3); null for a straight draw
## A10 Revision 24: the kind of the draw in progress: &"mark" (the mouse mark), &"auto" (the nearest enemy in the
## cone) or &"" (no draw). Run 8d's &"up" (straight shot) is gone. Written only by this script; tests read it.
var aim_kind: StringName = &""
## A10 (CHANGE-BRIEF.md §2.1): the arrow element. Written only by this script: Space (element_next)
## cycles Tuning.ELEMENTS, reset_element() starts each run on fire. The HUD and tests only read it.
## Input reaches this node only while it processes, so Space does nothing while the tree is paused or
## after the run ends (World disabled).
var current_element: StringName = Tuning.ELEMENTS[0]
## A10 run 8: the run's card levels; Main hands its RunMods over in Game._ready(). Read only. An archer
## outside Main keeps an empty one, so it fires exactly as before run 8.
var mods: RunMods = RunMods.new()
## A10 run 8c (CHANGE-BRIEF.md Revision 17.1, 17.8): the enemy the player marked with a left click, or null.
## Written only by this script (a left click, a right click, the marked enemy's `died`, clear_mark() from
## Main's reset() and _end()). World/TargetMark and tests only read it. Not to be confused with
## locked_target, the enemy one drawn shot is committed to (A7 §5.3).
var marked_target: Scarecrow = null
var _locked_pos := Vector2.ZERO      # locked target's global position, recorded every armed tick

@onready var _playback: AnimationNodeStateMachinePlayback = $AnimationTree.get("parameters/playback")


func _physics_process(delta: float) -> void:
	var axis := Input.get_axis("move_left", "move_right")
	position.x = clampf(position.x + axis * Tuning.ARCHER_SPEED * delta,
			Tuning.ARCHER_MARGIN, Tuning.VIEW.x - Tuning.ARCHER_MARGIN)
	fire_cooldown = maxf(fire_cooldown - delta, 0.0)
	if shot_armed:
		if release_window:
			# Active frame: the arrow goes even if the target was lost on this same tick (§5.5).
			# Revision 24: aimed at where the target will be when the arrow arrives (lead_point), from its velocity
			# now; if it died this tick, at its last position.
			var from := global_position + RELEASE_OFFSET
			var aim := lead_point(from, locked_target.global_position, locked_target.velocity, Tuning.ARROW_SPEED) \
					if is_instance_valid(locked_target) else _locked_pos
			aim.y = minf(aim.y, Tuning.SCARECROW_STOP_Y)    # never lead past the wall line (enemies stop there)
			_fire_dir(aim - from)
			fire_cooldown = mods.fire_interval()       # Tuning.FIRE_INTERVAL without Quick Shot
			shot_armed = false
			locked_target = null
			aim_kind = &""
		elif not _draw_held():
			cancel_shot()   # startup: the target died or left the cone; no new draw on this tick
		else:
			_locked_pos = locked_target.global_position
		return
	if fire_cooldown > DRAW_LEAD or _playback.get_current_node() != &"idle":
		# A10 run 8 Quick Shot: the A7 shoot clip lasts 0.5 s (30 ticks) and ends 12 ticks after the
		# release, so a cooldown under about 0.52 s would otherwise wait for the clip. One tick before the
		# next draw is due, a clip still playing its follow-through is cut back to idle, so the next draw
		# starts on time. Without Quick Shot (0.6 s) the clip has always ended by then: this never happens.
		if not shot_armed and fire_cooldown <= DRAW_LEAD + delta and _playback.get_current_node() == &"shoot":
			_playback.start(&"idle")
		return
	var target := aim_target()           # Revision 24: the mark if it can be shot, else the nearest enemy in the cone
	if target:
		locked_target = target
		_locked_pos = target.global_position
		aim_kind = &"mark" if target == marked_target else &"auto"
		shot_armed = true
		_playback.travel(&"shoot")


## Input reaches this node only while it processes: never while the tree is paused (menus, card screen) or
## after the run ended (World disabled), so clicks then change nothing (Revision 17.1). A click on a visible
## Button is taken by the GUI before _unhandled_input, so menu buttons work as before.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("element_next"):
		var i := Tuning.ELEMENTS.find(current_element)
		current_element = Tuning.ELEMENTS[(i + 1) % Tuning.ELEMENTS.size()]
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.is_action_pressed("target_pick"):
		var local := make_input_local(event) as InputEventMouseButton
		_set_mark(pick_at(get_global_transform() * local.position))   # empty ground clears the mark
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.is_action_pressed("target_clear"):
		clear_mark()
		get_viewport().set_input_as_handled()


## A10 run 8c: the enemy a left click at world point `p` marks: of the live enemies whose centre is within
## their pick radius of p (inclusive), the nearest; ties go to the lower spawn_index. Null if none.
func pick_at(p: Vector2) -> Scarecrow:
	var best: Scarecrow = null
	var best_d := INF
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var s := enemy as Scarecrow
		if s == null or s.is_dead() or s.is_queued_for_deletion():
			continue
		var d := s.global_position.distance_to(p)
		if d > s.pick_radius():
			continue
		if d < best_d or (d == best_d and s.spawn_index < best.spawn_index):
			best = s
			best_d = d
	return best


## A10 run 8c: clears the mark (right click, Main's reset() and _end()).
func clear_mark() -> void:
	_set_mark(null)


func _set_mark(s: Scarecrow) -> void:
	if is_instance_valid(marked_target) and marked_target.died.is_connected(_on_mark_died):
		marked_target.died.disconnect(_on_mark_died)
	marked_target = null                 # first, so a freed old mark is never read again
	marked_target = s
	if s != null:
		s.died.connect(_on_mark_died)


func _on_mark_died() -> void:
	clear_mark()


## A10 run 8c, 8d (Revision 17.1, 19.1): the mark while it is alive, on screen and inside the 120 degree
## cone (the same cone test as nearest_target()); otherwise null (plan Q1): the archer then shoots straight up.
func aim_target() -> Scarecrow:
	if has_live_mark():
		var p := marked_target.global_position
		var to := p - global_position
		if p.x >= 0.0 and p.x <= Tuning.VIEW.x and p.y >= 0.0 and p.y <= Tuning.VIEW.y \
				and absf(Vector2.UP.angle_to(to)) <= deg_to_rad(Tuning.FIRE_CONE_DEG / 2.0):
			return marked_target
	return auto_target()                # Revision 24: auto-aim is back (Revision 19.1 returned null: straight shots)


## Revision 24: the auto-aim target: the nearest live enemy that is on screen (0..VIEW) and inside the 120 degree
## cone; null if none. (nearest_target() stays the A7/A9 helper with no screen test.)
func auto_target() -> Scarecrow:
	var best: Scarecrow = null
	var best_dist := INF
	var half_cone := deg_to_rad(Tuning.FIRE_CONE_DEG / 2.0)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var s := enemy as Scarecrow
		if s == null or s.is_dead() or s.is_queued_for_deletion():
			continue
		var p := s.global_position
		if p.x < 0.0 or p.x > Tuning.VIEW.x or p.y < 0.0 or p.y > Tuning.VIEW.y:
			continue
		var to := p - global_position
		if absf(Vector2.UP.angle_to(to)) > half_cone:
			continue
		if to.length() < best_dist:
			best_dist = to.length()
			best = s
	return best


## A10 run 8c: there is a mark and its enemy is still alive (read-only; World/TargetMark and tests use it).
func has_live_mark() -> bool:
	return is_instance_valid(marked_target) and not marked_target.is_queued_for_deletion() and not marked_target.is_dead()


## A10 run 8d (Revision 19.1): any live enemy inside the screen (0..VIEW, inclusive). Read-only.
func enemy_on_screen() -> bool:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var s := enemy as Scarecrow
		if s == null or s.is_dead() or s.is_queued_for_deletion():
			continue
		var p := s.global_position
		if p.x >= 0.0 and p.x <= Tuning.VIEW.x and p.y >= 0.0 and p.y <= Tuning.VIEW.y:
			return true
	return false


## A10 run 8d: the enemy a straight shot from here would meet first: the live enemy with the largest y whose
## centre is within its hit_radius() of the archer's x. Read-only helper (the bots); no rule uses it.
func column_target() -> Scarecrow:
	var best: Scarecrow = null
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var s := enemy as Scarecrow
		if s == null or s.is_dead() or s.is_queued_for_deletion():
			continue
		if absf(s.global_position.x - global_position.x) > s.hit_radius():
			continue
		if best == null or s.global_position.y > best.global_position.y:
			best = s
	return best


## Every run starts on fire (CHANGE-BRIEF.md §2.1); called by Game.reset().
func reset_element() -> void:
	current_element = Tuning.ELEMENTS[0]


## Ends a shot that has not released: clears the guard and the target, returns the tree to idle at
## once. Never writes release_window (§5.4); a stale true is ignored because shot_armed is false.
func cancel_shot() -> void:
	shot_armed = false
	locked_target = null
	aim_kind = &""
	_playback.start(&"idle")


## The nearest live enemy inside the 120 degree upward cone. A10 run 8d: a read-only helper only (the bots and
## the A9 tests read it); it no longer decides any shot.
func nearest_target() -> Scarecrow:
	var best: Scarecrow = null
	var best_dist := INF
	var half_cone := deg_to_rad(Tuning.FIRE_CONE_DEG / 2.0)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var s := enemy as Scarecrow
		if s == null or s.is_dead():
			continue
		var to := s.global_position - global_position
		if absf(Vector2.UP.angle_to(to)) > half_cone:
			continue
		if to.length() < best_dist:
			best_dist = to.length()
			best = s
	return best


## Revision 24: where to aim so an arrow from `from` at `speed` meets an enemy now at `p` moving at `v` (the first
## positive time of |p + v t - from| = speed t); `p` itself if there is no such time. Static and side-effect free.
static func lead_point(from: Vector2, p: Vector2, v: Vector2, speed: float) -> Vector2:
	var d := p - from
	var a := v.dot(v) - speed * speed
	var b := 2.0 * d.dot(v)
	var c := d.dot(d)
	var t := -1.0
	if absf(a) < 1e-6:
		if absf(b) > 1e-6:
			t = -c / b
	else:
		var disc := b * b - 4.0 * a * c
		if disc >= 0.0:
			var r := sqrt(disc)
			var t1 := (-b - r) / (2.0 * a)
			var t2 := (-b + r) / (2.0 * a)
			t = minf(t1, t2) if minf(t1, t2) > 0.0 else maxf(t1, t2)
	return p + v * t if t > 0.0 else p


## Whether the draw in progress may go on: a mark draw while its enemy is alive and inside the cone (A7
## §5.5); a straight draw while any live enemy is on screen (plan Q2).
func _draw_held() -> bool:
	return _target_held()               # Revision 24: a mark or auto draw goes on while its target is alive in the cone


## The locked target is alive and still inside the cone (same test as nearest_target()).
func _target_held() -> bool:
	if not is_instance_valid(locked_target) or locked_target.is_queued_for_deletion() or locked_target.is_dead():
		return false
	var to := locked_target.global_position - global_position
	return absf(Vector2.UP.angle_to(to)) <= deg_to_rad(Tuning.FIRE_CONE_DEG / 2.0)


## A10 run 8 Multishot (Revision 14.6), centred on the shot direction `dir` (Revision 19.1): 1 arrow without
## the card; Lv 1 two parallel arrows MULTISHOT_GAP px apart; Lv 2 a fan at 0 and +-8 deg; Lv 3 at 0, +-8 and
## +-16 deg. Every arrow has the release-time element, Pierce and Homing; fired is emitted per arrow.
## Revision 31: arrow 0 (the lone arrow, Lv 1's first, the fan's centre) is the main arrow; the others are extra arrows
## (Tuning's "Revision 31" block). Decided here, at release, and never changed afterwards.
## Revision 27: the arrows are listed first (centre, then -8, +8, -16, +16 deg; Lv 1's pair left then right), so the
## Homing plan can be made for the whole release before any arrow leaves.
func _fire_dir(dir: Vector2) -> void:
	var from := global_position + RELEASE_OFFSET
	var n := mods.multishot()
	var shots: Array = []                     # [from, direction] in release order
	if n == 1:
		shots.append([from, dir])
	elif n == 2:
		var side := dir.normalized().orthogonal() * (Tuning.MULTISHOT_GAP / 2.0)
		shots.append([from - side, dir])
		shots.append([from + side, dir])
	else:
		shots.append([from, dir])
		for k in range(1, (n - 1) / 2 + 1):
			var a := deg_to_rad(Tuning.MULTISHOT_FAN_DEG * k)
			shots.append([from, dir.rotated(-a)])
			shots.append([from, dir.rotated(a)])
	var plan: Array = homing_plan(shots) if mods.homing() else []
	for i in shots.size():
		_release(shots[i][0], shots[i][1], i == 0, plan[i] if not plan.is_empty() else [])


## Revision 27 (Codex-directed under Rui's delegation): the Homing of each arrow of a release, as
## [mode, target, turn deg/s, fallback]. Read-only on the field; no rng.
##   - one arrow, a mark shot, or at most one eligible enemy: every arrow homes on the shot's target at
##     HOMING_TURN_DEG with the nearest-ahead fallback (&"centre" for a lone arrow, &"focus" otherwise); exactly the
##     pre-Revision 27 Homing. With one eligible enemy and no live shot target, that enemy is the target.
##   - an auto shot with several eligible enemies: the first arrow is &"centre" (as above, its lead kept); each side
##     arrow, in release order, takes the eligible enemy not yet taken whose bearing from its start is within
##     HOMING_SIDE_CONE_DEG of its direction (smallest angle, then nearest, then lower spawn_index): &"side", at
##     HOMING_SIDE_TURN_DEG, no fallback; with none, &"straight" (no target, flies straight).
## Eligible: live, not queued, inside the viewport (0..VIEW) and ahead of the bow (smaller y than the release point).
func homing_plan(shots: Array) -> Array:
	var t0: Scarecrow = locked_target if is_instance_valid(locked_target) and not locked_target.is_dead() \
			and not locked_target.is_queued_for_deletion() else null
	var release_y: float = (shots[0][0] as Vector2).y
	var eligible: Array[Scarecrow] = []
	for e in get_tree().get_nodes_in_group("enemies"):
		var s := e as Scarecrow
		if s == null or s.is_dead() or s.is_queued_for_deletion():
			continue
		var p := s.global_position
		if p.x < 0.0 or p.x > Tuning.VIEW.x or p.y < 0.0 or p.y > Tuning.VIEW.y or p.y >= release_y:
			continue
		eligible.append(s)
	var out: Array = []
	if shots.size() == 1 or aim_kind == &"mark" or eligible.size() <= 1:
		var focus: Scarecrow = t0
		if focus == null and eligible.size() == 1:
			focus = eligible[0]
		var mode: StringName = &"centre" if shots.size() == 1 else &"focus"
		for i in shots.size():
			out.append([mode, focus, Tuning.HOMING_TURN_DEG, true])
		return out
	out.append([&"centre", t0, Tuning.HOMING_TURN_DEG, true])
	var used: Array[Scarecrow] = []
	if t0 != null:
		used.append(t0)
	var cone := deg_to_rad(Tuning.HOMING_SIDE_CONE_DEG)
	for i in range(1, shots.size()):
		var at: Vector2 = shots[i][0]
		var dir_angle: float = (shots[i][1] as Vector2).angle()
		var best: Scarecrow = null
		var best_err := INF
		var best_d := INF
		for s in eligible:
			if used.has(s):
				continue
			var to := s.global_position - at
			var err := absf(angle_difference(dir_angle, to.angle()))
			if err > cone:
				continue
			var d := to.length()
			if err < best_err or (err == best_err and (d < best_d or (d == best_d and s.spawn_index < best.spawn_index))):
				best = s
				best_err = err
				best_d = d
		if best == null:
			out.append([&"straight", null, Tuning.HOMING_SIDE_TURN_DEG, false])
		else:
			used.append(best)
			out.append([&"side", best, Tuning.HOMING_SIDE_TURN_DEG, false])
	return out


func _release(from: Vector2, dir: Vector2, main: bool = true, homing_entry: Array = []) -> void:
	var arrow := ARROW_SCENE.instantiate() as Arrow
	arrow.element = current_element      # the element selected at release, including a switch mid-draw (§2.1)
	arrow.pierce = mods.pierce()
	# Revision 31: the main arrow takes Sharp Arrows (ARROW_DAMAGE without it), the full shock / conduction / chain and
	# the area damage of its element's card; an extra arrow deals SIDE_ARROW_DAMAGE and SIDE_ELEC_SCALE of the rest.
	arrow.is_main = main
	arrow.damage = mods.arrow_damage() if main else Tuning.SIDE_ARROW_DAMAGE
	arrow.elec_scale = 1.0 if main else Tuning.SIDE_ELEC_SCALE
	if main and current_element == &"fire":
		arrow.area_damage = mods.wildfire_area()
		arrow.area_radius = mods.wildfire_radius()
	elif main and current_element == &"ice":
		arrow.area_damage = mods.frost_nova_area()
		arrow.area_radius = Tuning.FROST_NOVA_AREA_RADIUS
	if not homing_entry.is_empty():
		# Revision 24: a shot homes on its target first (the mark or the auto target), then on the nearest enemy ahead.
		# Revision 27: the release's plan (homing_plan()) gives each arrow its target, turn rate and fallback.
		arrow.set_homing(homing_entry[1], float(homing_entry[2]), bool(homing_entry[3]), homing_entry[0])
	arrow.launch(from, dir)
	(arrows_parent if arrows_parent else get_parent()).add_child(arrow)
	fired.emit(arrow)
