extends Node2D
## Presentation only (A10 run 2): the STAND-IN look of a new enemy type, drawn in code with _draw()
## (flat cartoon colours plus a dark outline, the style of tools/make_sprites.gd). No PNG and no
## generated or downloaded art. Iron's final look is Rui's decision (CHANGE-BRIEF.md §13 T4); these only
## have to tell the four types apart at a glance in a crowd:
##   iron    - a squat, boxy dark-steel figure with rivets and red eyes (the straw Sprite is hidden)
##   slime   - a low, wide, translucent teal-blue blob that squashes (the straw Sprite is hidden)
##   shield  - a round plank shield with an iron rim held over the straw scarecrow's body; drawn only
##             while the parent's is_shield_standing(), so a fallen shield leaves an ordinary scarecrow.
##             Revision 12: only the SHIELD shows its burning. The planks char from the rim inward as the
##             durability lost grows (1 - shield_durability / SHIELD_DURABILITY, Revision 15.1), with a glowing
##             front and cracks and small flames on the rim while it burns; after ice the char stays, the
##             glow and flames go out and a wisp of smoke rises for 1 s. The straw body is never tinted.
## The pose follows the sibling Sprite's `frame` (0..3), which Scarecrow/AnimationPlayer keeps writing
## from the A7 walk/hold clips: this node only reads it. It writes nothing but its own drawing.
## Coordinates are the 64x80 walk cell's, centred like the Sprite (cell (32, 40) is local (0, 0)).

@export var look: StringName = &"iron"

const OUTLINE := Color("2b2b2b")
const STEEL_DARK := Color("4a525a")
const STEEL := Color("7d8790")
const STEEL_LIGHT := Color("b8c0c7")
const EYE_RED := Color("ff4d2e")
const SLIME := Color(0.25, 0.66, 0.78, 0.88)
const SLIME_LIGHT := Color(0.62, 0.9, 0.95, 0.92)
const WHITE := Color("f7f3e8")
const PLANK := Color("9c6b3c")
const PLANK_DARK := Color("6e4626")
const RIM := Color("5b6168")
const CHAR := Color("2a1b12")
const CHAR_EDGE := Color("4a3324")
const EMBER := Color(1.0, 0.45, 0.1)
const EMBER_HOT := Color(1.0, 0.82, 0.35)
const SMOKE := Color(0.82, 0.82, 0.8)
const SHIELD_R := 15.0
const CHAR_SEGS := 28
## Rim flames: angle (deg, 0 = right, -90 = top) and a size factor.
const RIM_FLAMES := [Vector2(-160, 0.8), Vector2(-118, 1.0), Vector2(-62, 0.95), Vector2(-20, 0.75)]
## Cracks in the char: start angle (deg), start radius fraction, end offset (shield px).
const CRACKS := [Vector3(-135, 0.9, 0), Vector3(-40, 0.85, 1), Vector3(70, 0.95, 2), Vector3(160, 0.9, 3)]
const QUENCH_TIME := 1.0

## Iron, per frame: [body dy, stepping leg (-1 right lifted, 1 left lifted, 0 none)].
const IRON_POSES := [[0, 0], [-2, 1], [0, 0], [-2, -1]]
## Slime, per frame: [half width, half height]; the bottom stays on local y 24.
const SLIME_POSES := [[22, 15], [25, 12], [22, 15], [19, 18]]
## Shield, per frame: dy, following the straw walk's bob (make_sprites.gd WALK_POSES).
const SHIELD_DY := [0, -3, 1, -3]

var _enemy: Scarecrow
var _sprite: Sprite2D
var _t := 0.0
var _quench_left := 0.0


func _ready() -> void:
	_enemy = get_parent() as Scarecrow
	_sprite = get_node_or_null("../Sprite") as Sprite2D
	if _enemy != null and _enemy.has_signal(&"shield_extinguished"):
		_enemy.connect(&"shield_extinguished", func() -> void: _quench_left = QUENCH_TIME)


func _process(delta: float) -> void:
	_t += delta
	_quench_left = maxf(_quench_left - delta, 0.0)
	queue_redraw()


func pose() -> int:
	return clampi(_sprite.frame if _sprite != null else 0, 0, 3)


func _draw() -> void:
	match look:
		&"iron":
			_draw_iron(pose())
		&"slime":
			_draw_slime(pose())
		&"shield":
			# A10 run 6: no Scarecrow parent = the enemy card's icon (front/enemy_icon.gd): draw the shield.
			if _enemy == null or _enemy.is_shield_standing():
				_draw_shield(pose())
		&"crown":
			_draw_crown()


## A10 run 8c (Revision 17.6): a boss's gold crown, three points with red gems, drawn above the node's origin
## (the scene places it on top of the 2.2x body). It bobs 2 px with the walk frame.
func _draw_crown() -> void:
	var dy := -2.0 if pose() % 2 == 1 else 0.0
	var pts := PackedVector2Array([Vector2(-18, 0), Vector2(-18, -14), Vector2(-9, -6), Vector2(0, -20),
		Vector2(9, -6), Vector2(18, -14), Vector2(18, 0)])
	for i in pts.size():
		pts[i] = pts[i] + Vector2(0, dy)
	var ring := pts.duplicate()
	ring.append(pts[0])
	draw_colored_polygon(pts, Color("f2c23a"))
	draw_polyline(ring, OUTLINE, 2.0, true)
	draw_rect(Rect2(-18, -4 + dy, 36, 4), Color("c98f1e"), true)
	for p in [Vector2(-18, -14), Vector2(0, -20), Vector2(18, -14)]:
		_disc(p + Vector2(0, dy), 2.5, Color("e04848"))


func _box(x: float, y: float, w: float, h: float, c: Color) -> void:
	var r := Rect2(x, y, w, h)
	draw_rect(r.grow(1.0), OUTLINE, true)
	draw_rect(r, c, true)


func _disc(at: Vector2, r: float, c: Color, outline := true) -> void:
	if outline:
		draw_circle(at, r + 1.0, OUTLINE)
	draw_circle(at, r, c)


func _ellipse_points(at: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 32:
		var a := TAU * k / 32.0
		pts.append(at + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _draw_iron(f: int) -> void:
	var dy: float = IRON_POSES[f][0]
	var step: int = IRON_POSES[f][1]
	_box(-14, 20, 10, 14 - (3 if step > 0 else 0), STEEL_DARK)      # legs; the lifted one is shorter
	_box(4, 20, 10, 14 - (3 if step < 0 else 0), STEEL_DARK)
	_box(-26, -2 + dy, 6, 16, STEEL_DARK)                          # arms
	_box(20, -2 + dy, 6, 16, STEEL_DARK)
	_box(-20, -10 + dy, 40, 32, STEEL)                             # torso block
	draw_rect(Rect2(-20, 4 + dy, 40, 3), STEEL_DARK, true)         # plate seam
	_disc(Vector2(-21, -6 + dy), 6, STEEL_DARK)                    # shoulders
	_disc(Vector2(20, -6 + dy), 6, STEEL_DARK)
	_box(-12, -30 + dy, 24, 20, STEEL_DARK)                        # helmet
	draw_rect(Rect2(-10, -22 + dy, 20, 4), OUTLINE, true)          # visor slit
	draw_rect(Rect2(-7, -21 + dy, 4, 2), EYE_RED, true)            # eyes
	draw_rect(Rect2(3, -21 + dy, 4, 2), EYE_RED, true)
	for p in [Vector2(-17, -7), Vector2(15, -7), Vector2(-17, 17), Vector2(15, 17), Vector2(-1, 10)]:
		draw_rect(Rect2(p + Vector2(0, dy), Vector2(2, 2)), STEEL_LIGHT, true)   # rivets


func _draw_slime(f: int) -> void:
	var rx: float = SLIME_POSES[f][0]
	var ry: float = SLIME_POSES[f][1]
	var c := Vector2(0, 24 - ry)          # bottom at local y 24, so the blob sits round the hit centre
	var body := _ellipse_points(c, rx, ry)
	draw_colored_polygon(body, SLIME)
	var ring := body.duplicate()
	ring.append(body[0])
	draw_polyline(ring, OUTLINE, 1.5, true)
	draw_colored_polygon(_ellipse_points(c + Vector2(-7, -ry / 2.0), maxf(rx / 4.0, 3.0), maxf(ry / 4.0, 2.0)), SLIME_LIGHT)
	_disc(c + Vector2(-6, -2), 4, WHITE)                            # eyes
	_disc(c + Vector2(6, -2), 4, WHITE)
	draw_rect(Rect2(c + Vector2(-6, -2), Vector2(2, 3)), OUTLINE, true)
	draw_rect(Rect2(c + Vector2(6, -2), Vector2(2, 3)), OUTLINE, true)


func _draw_shield(f: int) -> void:
	var at := Vector2(0, 9 + SHIELD_DY[f])
	_disc(at, 18, RIM)
	_disc(at, 15, PLANK, false)
	for x in [-9.0, -3.0, 3.0, 9.0]:                               # plank seams
		var h := sqrt(maxf(15.0 * 15.0 - x * x, 0.0))
		draw_line(at + Vector2(x, -h), at + Vector2(x, h), PLANK_DARK, 1.0)
	for y in [-7.0, 7.0]:                                          # iron bands
		var w := sqrt(maxf(15.0 * 15.0 - y * y, 0.0))
		draw_line(at + Vector2(-w, y), at + Vector2(w, y), RIM, 2.0)
	_disc(at, 4, RIM)                                              # boss
	draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 2)), Color("c9ced3"), true)
	var burnt := _shield_burnt()
	var burning := _enemy != null and _enemy.is_shield_burning()
	if burnt > 0.0:
		_draw_char(at, burnt, burning)
	if burning:
		_draw_rim_flames(at, burnt)
	if _quench_left > 0.0:
		_draw_quench_smoke(at)


## 0 = fresh planks, 1 = burnt through (read from the parent; never written here).
func _shield_burnt() -> float:
	if _enemy == null or not ("shield_durability" in _enemy):
		return 0.0
	return clampf(1.0 - float(_enemy.get("shield_durability")) / Tuning.SHIELD_DURABILITY, 0.0, 1.0)   # Revision 15.1


static func _hash(i: float) -> float:
	return fposmod(sin(i * 12.9898 + 78.233) * 43758.5453, 1.0)


## Inner edge of the char at angle a: ragged, the same shape every frame.
func _char_radius(a: float, burnt: float) -> float:
	var n := 0.55 * sin(3.0 * a + 0.7) + 0.3 * sin(7.0 * a + 2.1) + 0.15 * sin(11.0 * a)
	var depth := burnt * (1.0 + 0.35 * n)
	return clampf(SHIELD_R * (1.0 - depth), 0.0, SHIELD_R)


func _draw_char(at: Vector2, burnt: float, burning: bool) -> void:
	var inner := PackedVector2Array()
	for k in CHAR_SEGS + 1:
		var a := TAU * k / CHAR_SEGS
		inner.append(at + Vector2(cos(a), sin(a)) * _char_radius(a, burnt))
	for k in CHAR_SEGS:
		var a0 := TAU * k / CHAR_SEGS
		var a1 := TAU * (k + 1) / CHAR_SEGS
		var quad := PackedVector2Array([at + Vector2(cos(a0), sin(a0)) * SHIELD_R,
			at + Vector2(cos(a1), sin(a1)) * SHIELD_R, inner[k + 1], inner[k]])
		draw_colored_polygon(quad, CHAR)
	var pulse := 0.65 + 0.35 * sin(_t * 9.0)
	for cv in CRACKS:                                              # cracks across the charred planks
		var c: Vector3 = cv
		var a := deg_to_rad(c.x)
		var r0 := SHIELD_R * c.y
		var r1 := _char_radius(a, burnt) + 1.5
		if r1 >= r0:
			continue
		var mid: Vector2 = at + Vector2(cos(a), sin(a)) * (r0 + r1) * 0.5 + Vector2(-sin(a), cos(a)) * (_hash(c.z) - 0.5) * 4.0
		var col := Color(EMBER, 0.9 * pulse) if burning else CHAR_EDGE
		draw_polyline(PackedVector2Array([at + Vector2(cos(a), sin(a)) * r0, mid,
			at + Vector2(cos(a), sin(a)) * r1]), col, 1.0)
	if burnt < 0.999:                                              # the front between char and wood
		if burning:
			draw_polyline(inner, Color(EMBER, 0.75 * pulse), 2.0)
			draw_polyline(inner, Color(EMBER_HOT, 0.8 * pulse), 1.0)
		else:
			draw_polyline(inner, CHAR_EDGE, 1.0)


func _draw_rim_flames(at: Vector2, burnt: float) -> void:
	var step := int(_t * 12.0)
	for i in RIM_FLAMES.size():
		var f: Vector2 = RIM_FLAMES[i]
		var a := deg_to_rad(f.x)
		var base := at + Vector2(cos(a), sin(a)) * (SHIELD_R + 1.0)
		var flick := 0.85 + 0.3 * _hash(float(step * 7 + i))
		var sway := (_hash(float(step * 13 + i * 3)) - 0.5) * 0.8
		var h := (7.0 + 7.0 * burnt) * f.y
		FlameShape.draw(self, base, h * 0.38, h, 0.95, flick, sway, 1.0)


func _draw_quench_smoke(at: Vector2) -> void:
	var k := 1.0 - _quench_left / QUENCH_TIME                      # 0 -> 1 over the wisp's life
	for i in 3:
		var rise := k * 22.0 + i * 6.0
		var p := at + Vector2(sin(k * 5.0 + i * 2.0) * 4.0 + (i - 1) * 5.0, -SHIELD_R - rise)
		draw_circle(p, 3.0 + k * 4.0 + i, Color(SMOKE, 0.45 * (1.0 - k)))
