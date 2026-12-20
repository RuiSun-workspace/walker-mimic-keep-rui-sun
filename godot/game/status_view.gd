extends Node2D
## Presentation only (A10 run 2, CHANGE-BRIEF.md Revision 2): draws the parent enemy's statuses so a
## player can read them in a crowd. Reads the enemy's public queries every frame; writes nothing but
## its own drawing. No text (glyphs and arcs only). Drawn on the render clock; the values it reads are
## physics-timed, so it freezes with them while paused.
##   (Redrawn in run 7b, CHANGE-BRIEF.md Revision 11.4; display_state() unchanged.)
##   Chilled        - a crust of ice crystals at the feet (fewer as chill_time_left / 3 s runs out) and
##                    three snowflakes drifting round the body.
##   Frozen         - a faceted ice chunk over the body that melts down from the top with
##                    freeze_time_left / 3 s.
##   Freeze-immune  - pale sparkles circling the body, fewer as freeze_immune_left / 2 s runs out.
##   Shield         - a bar above the head while the shield stands: the used part of its 5 s in orange
##                    while burning, in dull brown while put out (the progress is kept).
## display_state() returns what is drawn, so a test can read it without pixels.

const CRYSTAL := Color(0.6, 0.88, 1.0, 0.85)
const CRYSTAL_LIGHT := Color(0.9, 0.98, 1.0, 0.9)
const ICE_FILL := Color(0.62, 0.88, 1.0, 0.42)
const ICE_LIT := Color(0.92, 0.99, 1.0, 0.3)
const ICE_EDGE := Color(0.9, 1.0, 1.0, 0.85)
## Chill crust crystals: x, unused, height (px), left to right.
const CRUST := [Vector3(-18, 0, 7), Vector3(-12, 0, 11), Vector3(-6, 0, 8), Vector3(0, 0, 13),
	Vector3(6, 0, 9), Vector3(12, 0, 12), Vector3(18, 0, 7)]
## Frozen chunk outline in unit space (x -1..1 of the half-width, y 0 at the bottom to -1 at the top),
## bottom-left round to the top and back.
const CHUNK := [Vector2(-0.85, 0), Vector2(0.85, 0), Vector2(1.0, -0.45), Vector2(0.7, -0.86),
	Vector2(0.07, -1.0), Vector2(-0.65, -0.88), Vector2(-1.0, -0.48)]
const IMMUNE_COLOR := Color(0.85, 0.95, 1.0, 0.75)
const BAR_BACK := Color(0.17, 0.12, 0.08, 0.85)
const BAR_BURN := Color(1.0, 0.55, 0.12, 1.0)
const BAR_OUT := Color(0.55, 0.4, 0.28, 1.0)

const FX := preload("res://art/siege/impact.gd")
var _enemy: Scarecrow
var _t := 0.0


func _ready() -> void:
	_enemy = get_parent() as Scarecrow


func _process(delta: float) -> void:
	_t += delta                             # drives the snowflakes and sparkles; stops while paused
	queue_redraw()


## What the view shows now: {"chilled": fraction or -1, "frozen": fraction or -1,
## "immune": fraction or -1, "shield": fraction used or -1, "shield_burning": bool}.
func display_state() -> Dictionary:
	var e := _enemy
	var out := {"chilled": -1.0, "frozen": -1.0, "immune": -1.0, "shield": -1.0, "shield_burning": false, "hasted": false}
	if e == null:
		return out
	out.hasted = e.is_hasted()                  # A10 run 8d (Revision 19.9 Stomp): three speed streaks
	if e.is_chilled():
		out.chilled = clampf(e.chill_time_left / e.chill_duration(), 0.0, 1.0)     # A10 run 8: run's duration
	if e.is_frozen():
		out.frozen = clampf(float(e.get("freeze_time_left")) / e.freeze_duration(), 0.0, 1.0)
	if e.is_freeze_immune():
		out.immune = clampf(float(e.get("freeze_immune_left")) / e.freeze_immunity_time(), 0.0, 1.0)   # A10 run 8c: 2 s but the Mother's 4 s
	if e.is_shield_standing():
		out.shield = clampf(1.0 - float(e.get("shield_durability")) / Tuning.SHIELD_DURABILITY, 0.0, 1.0)   # Revision 15.1
		out.shield_burning = e.is_shield_burning()
	return out


func _draw() -> void:
	var st := display_state()
	if _enemy != null and _enemy.summoned and _t < .48:
		var u := _t/.48
		var w := 12.0+25.0*sqrt(u)
		var feet := Vector2(0,body_rect().end.y)
		var kind := _enemy.enemy_type()
		var hue := Color("75e6ff") if kind == &"slime" else (Color("ffad43") if kind == &"iron" else Color("fff19b"))
		FX.ring(self,feet,Vector2(w,w*.31),Color(hue,1.0-u),2.4)
		for side in [-1,1]:
			var p := feet + Vector2((w-5.0)*side,-u*55)
			FX.glint(self,p,4.0*(1.0-u),9*(1.0-u),Color(hue,1.0-u))
	if st.chilled >= 0.0:
		_draw_chill(st.chilled)
	if st.frozen >= 0.0:
		_draw_frozen(st.frozen)
	if st.immune >= 0.0:
		_draw_immune(st.immune)
	if st.hasted:
		var b := body_rect()
		for k in 3:                             # three short streaks above the body (it is rushing down)
			var x := b.position.x + b.size.x * (0.25 + 0.25 * k)
			draw_line(Vector2(x, b.position.y - 4.0), Vector2(x, b.position.y - 14.0), Color(1.0, 0.95, 0.7, 0.85), 2.0, true)
	if st.shield >= 0.0:
		# Wood remaining is gold. A growing layer of char retains the original used fraction.
		var x := -17.0
		var end := x+36.0
		var used := float(st.shield)
		var tone := Color("ff8337") if st.shield_burning else Color("e8ae60")
		var center := Vector2(x-3,-46)
		draw_line(Vector2(x,-46),Vector2(end,-46),Color("17182e"),7,true)
		draw_circle(Vector2(end,-46),3.5,Color("17182e"),true,-1,true)
		draw_line(Vector2(x,-46),Vector2(end,-46),Color("74412c"),4,true)
		draw_line(Vector2(x+36*used,-46),Vector2(end,-46),tone,4,true)
		draw_line(Vector2(x+36*used,-47),Vector2(end,-47),Color("ffe6a6"),1,true)
		var ring := PackedVector2Array()
		for point: Vector2 in [Vector2(-5,-3),Vector2(0,-5),Vector2(5,-3),Vector2(4,2),Vector2(0,6),Vector2(-4,2)]:
			ring.append(center+point)
		draw_colored_polygon(ring,tone)
		ring.append(ring[0])
		draw_polyline(ring,Color("17182e"),1.6,true)
		draw_line(center-Vector2(0,3),center+Vector2(0,3),Color("ffedb8"),1.4,true)


## The drawn extent of the parent enemy (local px), by type, so frost and ice fit each body.
func body_rect() -> Rect2:
	match _enemy.enemy_type() if _enemy != null else &"scarecrow":
		# Boss views have a 2.2x local transform. Fit the new arms, eyes and foot baseline.
		&"straw_giant":
			return Rect2(-40,-46,80,86)
		&"iron_colossus":
			return Rect2(-43,-47,86,83)
		&"slime_mother":
			return Rect2(-46,-44,92,74)
		&"iron":
			return Rect2(-28, -32, 56, 66)
		&"slime":
			return Rect2(-25, -10, 50, 35)
		_:
			return Rect2(-26, -32, 52, 60)


## Chilled (Revision 11.4): a crust of ice crystals round the feet, fewer as the chill runs out (shown
## from the middle out), and three small snowflakes drifting round the body.
func _draw_chill(frac: float) -> void:
	var b := body_rect()
	var feet := b.end.y - 2.0
	var sx := b.size.x / 52.0
	var shown := ceili(frac * CRUST.size())
	var first := (CRUST.size() - shown) / 2
	for i in range(first, first + shown):
		var c: Vector3 = CRUST[i]
		var base := Vector2(c.x * sx, feet)
		var tri := PackedVector2Array([base + Vector2(-4.5, 0), base + Vector2(c.z * 0.25, -c.z), base + Vector2(4.5, 0)])
		draw_colored_polygon(tri, CRYSTAL)
		draw_colored_polygon(PackedVector2Array([tri[0], tri[1], base]), CRYSTAL_LIGHT)
	draw_line(Vector2(CRUST[first].x * sx - 5.0, feet), Vector2(CRUST[first + shown - 1].x * sx + 5.0, feet),
		CRYSTAL_LIGHT, 2.0, true)
	var mid := b.get_center()
	for k in 3:
		var a := _t * 0.9 + k * TAU / 3.0
		_flake(mid + Vector2(cos(a) * (b.size.x * 0.5 - 4.0), sin(a) * 9.0), 3.5, Color(0.92, 0.98, 1.0, 0.9))


## Frozen (Revision 11.4): a faceted ice chunk over the body that melts down from the top as the freeze
## runs out (full height at 1, 45 % at 0), with a lit facet, an edge and two glints.
func _draw_frozen(frac: float) -> void:
	var b := body_rect()
	var bottom := b.end.y + 3.0
	if _enemy is SlimeMother:
		var body := _enemy.get_node_or_null("BossLook")
		if body != null:
			bottom -= float(body.get("lift")) / scale.y
	var full_h := b.size.y + 8.0
	var h := full_h * (0.45 + 0.55 * frac)
	var hw := b.size.x * 0.5 + 3.0
	var poly := PackedVector2Array()
	for v: Vector2 in CHUNK:
		poly.append(Vector2(v.x * hw, bottom + v.y * h))
	draw_colored_polygon(poly, Color(ICE_FILL, .28) if _enemy.is_boss() else ICE_FILL)
	draw_colored_polygon(PackedVector2Array([poly[6], poly[5], poly[4], Vector2(-0.15 * hw, bottom - 0.5 * h)]), ICE_LIT)
	var edge := poly.duplicate()
	edge.append(poly[0])
	draw_polyline(edge, ICE_EDGE, 1.6, true)
	var top := bottom - h
	draw_line(Vector2(-0.6 * hw, top + 10.0), Vector2(-0.3 * hw, top + 4.0), Color(1, 1, 1, 0.9), 2.0, true)
	draw_line(Vector2(-0.75 * hw, top + 19.0), Vector2(-0.6 * hw, top + 15.0), Color(1, 1, 1, 0.8), 2.0, true)


## Freeze-immune (Revision 11.4): pale sparkles circling the body, one fewer as each half second passes.
func _draw_immune(frac: float) -> void:
	var b := body_rect()
	var mid := b.get_center()
	var shown := ceili(frac * 4.0)
	for k in shown:
		var a := -_t * 1.6 + k * TAU / 4.0
		var p := mid + Vector2(cos(a) * (b.size.x * 0.5 + 2.0), sin(a) * 12.0)
		draw_line(p + Vector2(-3.5, 0), p + Vector2(3.5, 0), IMMUNE_COLOR, 1.3, true)
		draw_line(p + Vector2(0, -3.5), p + Vector2(0, 3.5), IMMUNE_COLOR, 1.3, true)


## A small six-armed snowflake.
func _flake(p: Vector2, r: float, col: Color) -> void:
	for k in 3:
		var d := Vector2.from_angle(k * PI / 3.0) * r
		draw_line(p - d, p + d, col, 1.2, true)
	draw_circle(p, 1.0, col)
