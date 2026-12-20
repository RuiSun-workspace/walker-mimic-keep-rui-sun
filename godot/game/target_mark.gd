extends Node2D
## A10 run 8c (CHANGE-BRIEF.md Revision 17.1), presentation only: the ring round the enemy the player marked
## with a left click. Reads World/Archer.marked_target every frame; writes only its own position, visibility
## and drawing. Runs while the tree is paused or World is disabled (PROCESS_MODE_ALWAYS), so it hides at once
## when the run ends and its mark is cleared. Drawn just before World/SteeringDebug (which stays last).

const RING := Color(1.0, 0.86, 0.3, 0.95)
## Revision 21 (Endless review): the ring is solid while the archer can shoot the mark (archer.aim_target() is the
## mark: on screen and inside the 120 degree cone), and dashed and dim, with an arrow showing which way to walk,
## while it cannot (the archer then fires straight up).
const RING_OUT := Color(1.0, 0.86, 0.3, 0.55)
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


## Whether the archer can shoot the mark now (read-only; drawn solid when true).
func in_reach() -> bool:
	return _archer != null and _archer.has_live_mark() and _archer.aim_target() == _archer.marked_target


func _draw() -> void:
	var r := ring_radius()
	if not in_reach():
		for k in 12:
			var a0 := k * TAU / 12.0 + _t * 0.6
			draw_arc(Vector2.ZERO, r, a0, a0 + TAU / 24.0, 6, OUTLINE, 5.0, true)
			draw_arc(Vector2.ZERO, r, a0, a0 + TAU / 24.0, 6, RING_OUT, 2.5, true)
		# an arrow under the ring pointing the way the archer should walk
		var dx := 0.0
		if _archer != null:
			dx = signf(global_position.x - _archer.global_position.x)
		if dx != 0.0:
			var c := Vector2(0.0, r + 14.0)
			var tip := c + Vector2(dx * 12.0, 0.0)
			var pts := PackedVector2Array([tip, c + Vector2(-dx * 4.0, -7.0), c + Vector2(-dx * 4.0, 7.0)])
			draw_line(c - Vector2(dx * 12.0, 0.0), c, OUTLINE, 5.0, true)
			draw_colored_polygon(pts, OUTLINE)
			draw_line(c - Vector2(dx * 11.0, 0.0), c, RING_OUT, 2.5, true)
			draw_colored_polygon(PackedVector2Array([tip - Vector2(dx * 2.0, 0.0), pts[1] * 0.85 + c * 0.15, pts[2] * 0.85 + c * 0.15]), RING)
		return
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, OUTLINE, 5.0, true)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, RING, 2.5, true)
	# four small ticks that turn slowly, so the mark reads as a sight, not a status
	for k in 4:
		var d := Vector2.from_angle(_t * 1.2 + k * TAU / 4.0)
		draw_line(d * (r - 6.0), d * (r + 6.0), OUTLINE, 4.0, true)
		draw_line(d * (r - 5.0), d * (r + 5.0), RING, 2.0, true)
