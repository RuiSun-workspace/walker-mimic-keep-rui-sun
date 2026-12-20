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
##           hit(damage, element); every enemy it then passes through takes pierce_hit(damage), the physical
##           damage only, so no element path (effect, conduction, reaction, Frost Nova, Overload, Chain) runs.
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
		# A10 run 8c: hit_radius() is Tuning.ARROW_HIT_RADIUS for every enemy but a boss (Revision 17.8).
		if s and not _hits.has(s.get_instance_id()) and s.global_position.distance_to(global_position) <= s.hit_radius():
			var first := _hits.is_empty()
			_hits.append(s.get_instance_id())
			if first:
				s.hit(damage, element)
			else:
				# Revision 19.2: physical only; Revision 24: the second enemy hit takes PIERCE_SECOND_BONUS more.
				s.pierce_hit(damage + (Tuning.PIERCE_SECOND_BONUS if _hits.size() == 2 else 0.0))
			if _hits.size() > pierce:
				queue_free()
				return
			break                                  # Pierce: at most one enemy per tick
	if position.y < -60.0 or position.x < -60.0 or position.x > Tuning.VIEW.x + 60.0:
		queue_free()


func _steer(delta: float) -> void:
	if not (_alive(homing_target) and _ahead(homing_target)):
		homing_target = _nearest_ahead()
		if homing_target == null:
			return
	var want := (homing_target.global_position - global_position).angle()
	var turn := clampf(angle_difference(velocity.angle(), want), -deg_to_rad(Tuning.HOMING_TURN_DEG) * delta,
			deg_to_rad(Tuning.HOMING_TURN_DEG) * delta)
	velocity = velocity.rotated(turn)
	rotation = velocity.angle() + PI / 2.0


## Called by the archer at release when Homing is taken: `target` is the mark of a mark shot, null otherwise.
func set_homing(target: Scarecrow) -> void:
	homing = true
	homing_target = target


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
