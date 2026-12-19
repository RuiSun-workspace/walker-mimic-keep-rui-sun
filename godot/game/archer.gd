class_name Archer
extends Node2D
## The hero on the wall walk: slides along X only and fires on its own (GDD 5.1, 6.2).
## Aims at the nearest scarecrow inside the upward cone; holds fire when there is none.
## Owns the shot state machine (CHANGE-BRIEF §5, §6): it decides when to draw (travel("shoot")) and
## when to cancel (playback.start("idle")); the AnimationTree only plays the clips and keys
## release_window, which this script reads and never writes.

signal fired(arrow: Arrow)

const ARROW_SCENE := preload("res://game/arrow.tscn")
## s; the draw starts when fire_cooldown is at most this (brief §5.2: 18 ticks from travel("shoot")
## to the first true read of release_window, so back-to-back shots keep the 36-tick cadence).
## Here, not in tuning.gd, because tuning.gd is out of scope for this change.
const DRAW_LEAD := 0.3

var arrows_parent: Node
var fire_cooldown := 0.0
var release_window := false          # written only by Archer/AnimationTree (idle and shoot clips)
var shot_armed := false              # true from travel("shoot") until the arrow, a cancel or a restart
var locked_target: Scarecrow = null  # taken when the draw starts (brief §5.3)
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
			var aim := locked_target.global_position if is_instance_valid(locked_target) else _locked_pos
			_fire_at(aim)
			fire_cooldown = mods.fire_interval()       # Tuning.FIRE_INTERVAL without Quick Shot
			shot_armed = false
			locked_target = null
		elif not _target_held():
			cancel_shot()   # startup: target died or left the cone; no new draw on this tick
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
	var target := aim_target()           # A10 run 8c: the mark if it can be shot, else nearest_target()
	if target:
		locked_target = target
		_locked_pos = target.global_position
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


## A10 run 8c (Revision 17.1): whom the next draw takes. The mark while it is alive, on screen and inside the
## 120 degree cone (the same cone test as nearest_target()); otherwise nearest_target(). With no mark it is
## exactly nearest_target(), so keyboard-only play is unchanged.
func aim_target() -> Scarecrow:
	if has_live_mark():
		var p := marked_target.global_position
		var to := p - global_position
		if p.x >= 0.0 and p.x <= Tuning.VIEW.x and p.y >= 0.0 and p.y <= Tuning.VIEW.y \
				and absf(Vector2.UP.angle_to(to)) <= deg_to_rad(Tuning.FIRE_CONE_DEG / 2.0):
			return marked_target
	return nearest_target()


## A10 run 8c: there is a mark and its enemy is still alive (read-only; World/TargetMark and tests use it).
func has_live_mark() -> bool:
	return is_instance_valid(marked_target) and not marked_target.is_queued_for_deletion() and not marked_target.is_dead()


## Every run starts on fire (CHANGE-BRIEF.md §2.1); called by Game.reset().
func reset_element() -> void:
	current_element = Tuning.ELEMENTS[0]


## Ends a shot that has not released: clears the guard and the target, returns the tree to idle at
## once. Never writes release_window (§5.4); a stale true is ignored because shot_armed is false.
func cancel_shot() -> void:
	shot_armed = false
	locked_target = null
	_playback.start(&"idle")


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


## The locked target is alive and still inside the cone (same test as nearest_target()).
func _target_held() -> bool:
	if not is_instance_valid(locked_target) or locked_target.is_queued_for_deletion() or locked_target.is_dead():
		return false
	var to := locked_target.global_position - global_position
	return absf(Vector2.UP.angle_to(to)) <= deg_to_rad(Tuning.FIRE_CONE_DEG / 2.0)


## A10 run 8 Multishot (Revision 14.6): 1 arrow without the card (exactly the run-7 shot); Lv 1 two
## parallel arrows MULTISHOT_GAP px apart; Lv 2 a fan at 0 and +-8 deg; Lv 3 at 0, +-8 and +-16 deg. Every
## arrow has the full damage, the release-time element, Pierce and Homing; fired is emitted per arrow.
func _fire_at(target_pos: Vector2) -> void:
	var from := global_position + Vector2(0, -24)
	var dir := target_pos - from
	var n := mods.multishot()
	if n == 1:
		_release(from, dir)
	elif n == 2:
		var side := dir.normalized().orthogonal() * (Tuning.MULTISHOT_GAP / 2.0)
		_release(from - side, dir)
		_release(from + side, dir)
	else:
		_release(from, dir)
		for k in range(1, (n - 1) / 2 + 1):
			var a := deg_to_rad(Tuning.MULTISHOT_FAN_DEG * k)
			_release(from, dir.rotated(-a))
			_release(from, dir.rotated(a))


func _release(from: Vector2, dir: Vector2) -> void:
	var arrow := ARROW_SCENE.instantiate() as Arrow
	arrow.element = current_element      # the element selected at release, including a switch mid-draw (§2.1)
	arrow.damage = mods.arrow_damage()   # Tuning.ARROW_DAMAGE without Sharp Arrows
	arrow.pierce = mods.pierce()
	if mods.homing():
		arrow.set_homing(locked_target if is_instance_valid(locked_target) else null)
	arrow.launch(from, dir)
	(arrows_parent if arrows_parent else get_parent()).add_child(arrow)
	fired.emit(arrow)
