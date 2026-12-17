extends Node2D
## Presentation only (A10 run 2, CHANGE-BRIEF.md Revision 2): draws the parent enemy's statuses so a
## player can read them in a crowd. Reads the enemy's public queries every frame; writes nothing but
## its own drawing. No text (glyphs and arcs only). Drawn on the render clock; the values it reads are
## physics-timed, so it freezes with them while paused.
##   Chilled        - a pale-blue ring round the body; its bright arc shrinks with chill_time_left / 3 s.
##   Frozen         - a translucent ice block over the body plus a white arc for freeze_time_left / 3 s.
##   Freeze-immune  - a dashed pale ring; the dashes left show freeze_immune_left / 2 s.
##   Shield         - a bar above the head while the shield stands: the used part of its 5 s in orange
##                    while burning, in dull brown while put out (the progress is kept).
## display_state() returns what is drawn, so a test can read it without pixels.

const CHILL_COLOR := Color(0.55, 0.85, 1.0, 0.9)
const CHILL_DIM := Color(0.55, 0.85, 1.0, 0.25)
const ICE_FILL := Color(0.75, 0.95, 1.0, 0.38)
const ICE_EDGE := Color(0.9, 1.0, 1.0, 0.9)
const IMMUNE_COLOR := Color(0.85, 0.95, 1.0, 0.75)
const BAR_BACK := Color(0.17, 0.12, 0.08, 0.85)
const BAR_BURN := Color(1.0, 0.55, 0.12, 1.0)
const BAR_OUT := Color(0.55, 0.4, 0.28, 1.0)
const RING_R := 30.0
const DASHES := 12

var _enemy: Scarecrow


func _ready() -> void:
	_enemy = get_parent() as Scarecrow


func _process(_delta: float) -> void:
	queue_redraw()


## What the view shows now: {"chilled": fraction or -1, "frozen": fraction or -1,
## "immune": fraction or -1, "shield": fraction used or -1, "shield_burning": bool}.
func display_state() -> Dictionary:
	var e := _enemy
	var out := {"chilled": -1.0, "frozen": -1.0, "immune": -1.0, "shield": -1.0, "shield_burning": false}
	if e == null:
		return out
	if e.is_chilled():
		out.chilled = clampf(e.chill_time_left / Tuning.CHILL_DURATION, 0.0, 1.0)
	if e.is_frozen():
		out.frozen = clampf(float(e.get("freeze_time_left")) / Tuning.FREEZE_DURATION, 0.0, 1.0)
	if e.is_freeze_immune():
		out.immune = clampf(float(e.get("freeze_immune_left")) / Tuning.FREEZE_IMMUNITY, 0.0, 1.0)
	if e.is_shield_standing():
		out.shield = clampf(1.0 - float(e.get("shield_burn_left")) / Tuning.SHIELD_BURN_TO_BREAK, 0.0, 1.0)
		out.shield_burning = e.is_shield_burning()
	return out


func _draw() -> void:
	var st := display_state()
	if st.chilled >= 0.0:
		draw_arc(Vector2.ZERO, RING_R, 0.0, TAU, 40, CHILL_DIM, 3.0, true)
		draw_arc(Vector2.ZERO, RING_R, -PI / 2.0, -PI / 2.0 + TAU * st.chilled, 40, CHILL_COLOR, 3.0, true)
	if st.frozen >= 0.0:
		var r := Rect2(-26, -30, 52, 62)
		draw_rect(r, ICE_FILL, true)
		draw_rect(r, ICE_EDGE, false, 2.0)
		draw_line(Vector2(-18, -22), Vector2(-6, -26), ICE_EDGE, 2.0, true)    # glints
		draw_line(Vector2(-20, -12), Vector2(-14, -14), ICE_EDGE, 2.0, true)
		draw_arc(Vector2.ZERO, RING_R + 6.0, -PI / 2.0, -PI / 2.0 + TAU * st.frozen, 40, ICE_EDGE, 3.0, true)
	if st.immune >= 0.0:
		var shown := ceili(st.immune * DASHES)
		for k in shown:
			var a0 := -PI / 2.0 + TAU * k / DASHES
			draw_arc(Vector2.ZERO, RING_R + 6.0, a0, a0 + TAU / DASHES * 0.55, 6, IMMUNE_COLOR, 2.0, true)
	if st.shield >= 0.0:
		var back := Rect2(-22, -50, 44, 7)
		draw_rect(back, BAR_BACK, true)
		draw_rect(Rect2(back.position + Vector2(1, 1), Vector2(42.0 * st.shield, 5)),
			BAR_BURN if st.shield_burning else BAR_OUT, true)
