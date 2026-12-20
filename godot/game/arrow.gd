class_name Arrow
extends Node2D
## An arrow: flies straight, hits the first scarecrow within ARROW_HIT_RADIUS and calls
## hit(damage, element). The element is set by the archer at release (A10, CHANGE-BRIEF.md §2.1).
## The sprite is untinted for fire; lightning and ice tint it (Tuning.ELEMENT_COLORS). A10 run 7: the
## children Trail and Head (arrow_look.gd) draw each element's own trail and head.
## A10 run 8 (Revision 14): the archer also sets, at release, `damage` (Sharp Arrows), `pierce` (Pierce)
## and `homing` (Homing). With their defaults (ARROW_DAMAGE, 0, false) this script does exactly what
## it did before run 8: the first enemy within the radius is hit and the arrow is freed.
##   Pierce: the arrow keeps flying after a hit and may hit up to 1 + pierce distinct enemies, never the
##           same one twice, at most one per tick. A10 run 8d (Revision 19.2): only the first enemy takes
##           hit(damage, element); every enemy it then passes through takes pierce_hit(), the physical
##           damage only, so no element path (effect, conduction, reaction, Frost Nova, Overload, Chain) runs.
##           Revision 26: the k-th one passed through takes PIERCE_FALLOFF[k - 1] (90 / 80 / 70 %) of it.
##   Revision 31 (Mimi's Blessing removed): `is_main`, `elec_scale`, `area_damage` and `area_radius` are set by the
##           archer at release (main arrow or extra arrow); see _first_hit() and Tuning's "Revision 31" block.
##   Homing: until its first hit, the velocity turns towards homing_target by at most HOMING_TURN_DEG
##           deg/s at the same speed. A10 run 8d (Revision 19.1, plan Q4): homing_target is the mark for a
##           mark shot; whenever it is dead or no longer ahead of the arrow (its y not smaller than the
##           arrow's), the arrow takes the nearest live enemy ahead instead; with none it flies straight.

var velocity := Vector2.ZERO
var element: StringName = &"fire"
var damage: float = Tuning.ARROW_DAMAGE
var pierce := 0
var homing := false
var homing_target: Scarecrow = null
## Revision 27 (set by the archer at release, read-only afterwards; tests read them): &"centre" / &"focus" (turn
## HOMING_TURN_DEG, falls back to the nearest live enemy ahead), &"side" (its own enemy, HOMING_SIDE_TURN_DEG, no
## fallback: straight once that enemy is dead or behind), &"straight" (no target), or &"" without Homing.
var homing_mode: StringName = &""
var homing_turn_deg: float = Tuning.HOMING_TURN_DEG
var homing_fallback := true
## Revision 31 (set by the archer at release, read-only afterwards; tests read them): whether this is the release's main
## arrow (arrow 0), the share of its shock / conduction / chain (1.0 main, SIDE_ELEC_SCALE extra), and the main fire or
## ice arrow's area damage and radius around its first hit (0 = none: extra arrows, lightning, no Wildfire / Frost Nova).
var is_main := true
var elec_scale := 1.0
var area_damage := 0.0
var area_radius := 0.0
## Revision 33 (Rui, presentation only): true once a Pierce arrow has passed its first enemy and flies on carrying only
## physical damage (Revision 19.2); from then on it is drawn as a plain arrow (no element tint, trail or head). No rule
## reads it; tests do. `element` itself is unchanged.
var element_spent := false
var _hits: Array[int] = []             # instance ids of the enemies this arrow has hit


func _ready() -> void:
	if element != &"fire":
		$Sprite.modulate = Tuning.ELEMENT_COLORS[element]


func launch(from: Vector2, direction: Vector2) -> void:
	position = from
	velocity = direction.normalized() * Tuning.ARROW_SPEED
	rotation = velocity.angle() + PI / 2.0     # the sprite points up


## How many distinct enemies this arrow has hit (tests read it).
func hit_count() -> int:
	return _hits.size()


func _physics_process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	if homing and _hits.is_empty():
		_steer(delta)
	position += velocity * delta
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var s := enemy as Scarecrow
		# Revision 26: a dead or queued enemy is never hit (it can neither take a hit nor claim a volley).
		if s == null or s.is_dead() or s.is_queued_for_deletion():
			continue
		# A10 run 8c: hit_radius() is Tuning.ARROW_HIT_RADIUS for every enemy but a boss (Revision 17.8).
		if not _hits.has(s.get_instance_id()) and s.global_position.distance_to(global_position) <= s.hit_radius():
			var first := _hits.is_empty()
			_hits.append(s.get_instance_id())
			if first:
				_first_hit(s)
			else:
				# Revision 19.2: physical only. Revision 26 (replaces Revision 24's +6 on the second): the k-th enemy
				# passed through takes PIERCE_FALLOFF[k - 1] (90 / 80 / 70 %) of this arrow's own physical damage
				# (Revision 31: an extra arrow's 4 -> 3.6 / 3.2 / 2.8).
				var k := mini(_hits.size() - 2, Tuning.PIERCE_FALLOFF.size() - 1)
				s.pierce_hit(damage * Tuning.PIERCE_FALLOFF[k])
			if _hits.size() > pierce:
				queue_free()
				return
			if first:
				_spend_element()
			break                                  # Pierce: at most one enemy per tick
	if position.y < -60.0 or position.x < -60.0 or position.x > Tuning.VIEW.x + 60.0:
		queue_free()


## The arrow's first enemy (Revision 31): hit(damage, element, elec_scale), every arrow on its own (a main arrow that
## misses passes nothing to the extra arrows); then the main arrow's area damage, once.
func _first_hit(s: Scarecrow) -> void:
	var at := s.global_position
	s.hit(damage, element, elec_scale)
	if is_main and area_damage > 0.0:
		_area(s, at)


## Revision 31: the main fire (Wildfire) or ice (Frost Nova) arrow's area damage at its first hit `at`: every other live
## non-boss enemy that is not a standing shield, within area_radius (inclusive, anywhere in the arena), takes
## pulse_hit(area_damage) (iron half, flat: no Brittle). No status, no reaction, no new primary hit, no recursion.
func _area(primary: Scarecrow, at: Vector2) -> void:
	get_tree().call_group(&"chain_fx", &"add_pulse", at, area_radius)
	for e in get_tree().get_nodes_in_group("enemies"):
		var t := e as Scarecrow
		if t == null or t == primary or t.is_dead() or t.is_queued_for_deletion() or t.is_boss() or t.is_shield_standing():
			continue
		if t.global_position.distance_to(at) <= area_radius:
			t.pulse_hit(area_damage)


## Revision 33: the look of an arrow that has spent its element: the plain sprite (no tint); Trail and Head draw nothing.
func _spend_element() -> void:
	element_spent = true
	$Sprite.modulate = Color.WHITE
	for n in [$Trail, $Head]:
		(n as CanvasItem).queue_redraw()


func _steer(delta: float) -> void:
	if not (_alive(homing_target) and _ahead(homing_target)):
		if not homing_fallback:
			homing_target = null           # Revision 27: a side arrow flies straight from here; it never converges
			return
		homing_target = _nearest_ahead()
		if homing_target == null:
			return
	var want := (homing_target.global_position - global_position).angle()
	var turn := clampf(angle_difference(velocity.angle(), want), -deg_to_rad(homing_turn_deg) * delta,
			deg_to_rad(homing_turn_deg) * delta)
	velocity = velocity.rotated(turn)
	rotation = velocity.angle() + PI / 2.0


## Called by the archer at release when Homing is taken: `target` is the mark of a mark shot, null otherwise.
## Revision 27: also the turn rate, whether it falls back to the nearest enemy ahead, and the mode (Archer.homing_plan()).
## The defaults are exactly the pre-Revision 27 Homing.
func set_homing(target: Scarecrow, turn_deg: float = Tuning.HOMING_TURN_DEG, fallback: bool = true,
		mode: StringName = &"centre") -> void:
	homing = true
	homing_target = target
	homing_turn_deg = turn_deg
	homing_fallback = fallback
	homing_mode = mode


static func _alive(s: Variant) -> bool:
	return is_instance_valid(s) and not (s as Scarecrow).is_dead() and not (s as Scarecrow).is_queued_for_deletion()


func _ahead(s: Scarecrow) -> bool:
	return s.global_position.y < global_position.y


## The nearest live enemy ahead of the arrow (smaller y), or null.
func _nearest_ahead() -> Scarecrow:
	var best: Scarecrow = null
	var best_d := INF
	for e in get_tree().get_nodes_in_group("enemies"):
		var s := e as Scarecrow
		if s == null or not _alive(s) or not _ahead(s):
			continue
		var d := s.global_position.distance_to(global_position)
		if d < best_d:
			best = s
			best_d = d
	return best
