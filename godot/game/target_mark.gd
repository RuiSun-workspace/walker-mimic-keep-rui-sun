extends Node2D
## A10 run 8c (CHANGE-BRIEF.md Revision 17.1), presentation only: the ring round the enemy the player marked
## with a left click. Reads World/Archer.marked_target every frame; writes only its own position, visibility
## and drawing. Runs while the tree is paused or World is disabled (PROCESS_MODE_ALWAYS), so it hides at once
## when the run ends and its mark is cleared. Drawn just before World/SteeringDebug (which stays last).

const RING := Color(1.0, 0.86, 0.3, 0.95)
const OUTLINE := Color("2b2b2b")

@export var archer_path: NodePath = ^"../Archer"

var _archer: Archer
var _t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_archer = get_node(archer_path) as Archer
	visible = false


func _process(delta: float) -> void:
	_t += delta
	var on := _archer != null and _archer.has_live_mark()
	visible = on
	if on:
		global_position = _archer.marked_target.global_position
		queue_redraw()


## The ring's radius follows the marked enemy's pick radius (bigger for bigger enemies).
func ring_radius() -> float:
	if _archer != null and _archer.has_live_mark():
		return _archer.marked_target.pick_radius() + 4.0
	return Tuning.MARK_PICK_RADIUS + 4.0


func _draw() -> void:
	var r := ring_radius()
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, OUTLINE, 5.0, true)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, RING, 2.5, true)
	# four small ticks that turn slowly, so the mark reads as a sight, not a status
	for k in 4:
		var d := Vector2.from_angle(_t * 1.2 + k * TAU / 4.0)
		draw_line(d * (r - 6.0), d * (r + 6.0), OUTLINE, 4.0, true)
		draw_line(d * (r - 5.0), d * (r + 5.0), RING, 2.0, true)
