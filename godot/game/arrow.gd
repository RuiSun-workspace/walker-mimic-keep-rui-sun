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
##   Revision 26 (Mimi's Blessing): `volley` is the release's shared Volley, or null (then everything here is as
##           before). See _first_hit() and Tuning's "Revision 26" block.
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
## Revision 26: the release this arrow belongs to (set by the archer at release), or null before Mimi's Blessing.
var volley: Volley = null
## Revision 26: this arrow's share of its physical damage on every hit, decided at its first hit: 1.0 (no volley, or
## the volley's claimant) or Tuning.VOLLEY_OTHER_SCALE (another arrow of a claimed volley). Tests read it.
var physical_scale := 1.0
## Revision 26: whether this arrow claimed its volley (tests read it).
var claimed_volley := false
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
				# passed through takes PIERCE_FALLOFF[k - 1] (90 / 80 / 70 %) of the arrow's physical damage, x this
				# arrow's physical_scale (0.5 for a volley's other arrows: 4.5 / 4 / 3.5 from 10).
				var k := mini(_hits.size() - 2, Tuning.PIERCE_FALLOFF.size() - 1)
				s.pierce_hit(damage * physical_scale * Tuning.PIERCE_FALLOFF[k])
			if _hits.size() > pierce:
				queue_free()
				return
			break                                  # Pierce: at most one enemy per tick
	if position.y < -60.0 or position.x < -60.0 or position.x > Tuning.VIEW.x + 60.0:
		queue_free()


## The arrow's first enemy. Without a volley: hit(damage, element), exactly as before Revision 26. With one, the first
## arrow of the release to get here claims it (full hit + the Blessing's flat magic, then the pulse); every later arrow
## of that release hits with VOLLEY_OTHER_SCALE of its physical damage and of its conduction or shock.
func _first_hit(s: Scarecrow) -> void:
	if volley == null:
		s.hit(damage, element)
		return
	if not volley.claimed:
		volley.claimed = true
		claimed_volley = true
		var at := s.global_position
		s.hit(damage, element, 1.0, volley.magic())
		_pulse(s, at)
		return
	physical_scale = Tuning.VOLLEY_OTHER_SCALE
	# Revision 28: only the claimant starts Chain Lightning; this arrow keeps its half shock / conduction and every other
	# element effect (a volley whose claimant hit a standing shield therefore starts no chain at all).
	s.hit(damage * physical_scale, element, Tuning.VOLLEY_OTHER_SCALE, 0.0, false)


## Revision 26: the claimant's pulse at `at` (once per volley; nothing if its amount is 0): every other live non-boss
## enemy that is not a standing shield, within BLESSING_PULSE_RADIUS (inclusive, anywhere in the arena), takes
## pulse_hit(amount). No status, no reaction, no new primary hit, no further pulse.
func _pulse(primary: Scarecrow, at: Vector2) -> void:
	var amount := volley.pulse_amount()
	if amount <= 0.0:
		return
	get_tree().call_group(&"chain_fx", &"add_pulse", at, Tuning.BLESSING_PULSE_RADIUS)
	for e in get_tree().get_nodes_in_group("enemies"):
		var t := e as Scarecrow
		if t == null or t == primary or t.is_dead() or t.is_queued_for_deletion() or t.is_boss() or t.is_shield_standing():
			continue
		if t.global_position.distance_to(at) <= Tuning.BLESSING_PULSE_RADIUS:
			t.pulse_hit(amount)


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
