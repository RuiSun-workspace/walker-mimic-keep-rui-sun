class_name Arrow
extends Node2D
## An arrow: flies straight, hits the first scarecrow within ARROW_HIT_RADIUS and calls
## hit(damage, element). The element is set by the archer at release (A10, CHANGE-BRIEF.md §2.1).
## The sprite is untinted for fire; lightning and ice tint it (Tuning.ELEMENT_COLORS). A10 run 7: the
## children Trail and Head (arrow_look.gd) draw each element's own trail and head.
## A10 run 8 (Revision 14): the archer also sets, at release, `damage` (Sharp Arrows), `pierce` (Pierce)
## and `homing_target` (Homing). With their defaults (ARROW_DAMAGE, 0, null) this script does exactly what
## it did before run 8: the first enemy within the radius is hit and the arrow is freed.
##   Pierce: the arrow keeps flying after a hit and may hit up to 1 + pierce distinct enemies, never the
##           same one twice, at most one per tick.
##   Homing: until its first hit, the velocity turns towards homing_target by at most HOMING_TURN_DEG
##           deg/s at the same speed; if that target dies first, it homes on the live enemy nearest to the
##           target's last position (Revision 14.6); with none left it flies straight.

var velocity := Vector2.ZERO
var element: StringName = &"fire"
var damage: float = Tuning.ARROW_DAMAGE
var pierce := 0
var homing := false
var homing_target: Scarecrow = null
var _hits: Array[int] = []             # instance ids of the enemies this arrow has hit
var _home_pos := Vector2.ZERO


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
			_hits.append(s.get_instance_id())
			s.hit(damage, element)
			if _hits.size() > pierce:
				queue_free()
				return
			break                                  # Pierce: at most one enemy per tick
	if position.y < -60.0 or position.x < -60.0 or position.x > Tuning.VIEW.x + 60.0:
		queue_free()


func _steer(delta: float) -> void:
	if not _alive(homing_target):
		homing_target = _nearest_to(_home_pos) if _home_pos != Vector2.ZERO else null
		_home_pos = Vector2.ZERO if homing_target == null else _home_pos
		if homing_target == null:
			return
	_home_pos = homing_target.global_position
	var want := (_home_pos - global_position).angle()
	var turn := clampf(angle_difference(velocity.angle(), want), -deg_to_rad(Tuning.HOMING_TURN_DEG) * delta,
			deg_to_rad(Tuning.HOMING_TURN_DEG) * delta)
	velocity = velocity.rotated(turn)
	rotation = velocity.angle() + PI / 2.0


## Called by the archer at release when Homing is taken.
func set_homing(target: Scarecrow) -> void:
	homing = true
	homing_target = target
	if _alive(target):
		_home_pos = target.global_position


static func _alive(s: Variant) -> bool:
	return is_instance_valid(s) and not (s as Scarecrow).is_dead() and not (s as Scarecrow).is_queued_for_deletion()


func _nearest_to(p: Vector2) -> Scarecrow:
	var best: Scarecrow = null
	var best_d := INF
	for e in get_tree().get_nodes_in_group("enemies"):
		var s := e as Scarecrow
		if s == null or not _alive(s):
			continue
		var d := s.global_position.distance_to(p)
		if d < best_d:
			best = s
			best_d = d
	return best
