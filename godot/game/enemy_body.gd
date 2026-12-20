extends Node2D
## Presentation only. Read the sibling Sprite frame so hold, walk and pause stay in sync.
## The wooden shield keeps its existing durability, char mask, flames and smoke.
const ART := preload("res://art/field_art.gd")

@export var look: StringName = &"iron"

const OUTLINE := Color("182039")
const PLANK := Color("bb6b2e")
const PLANK_DARK := Color("793e29")
const RIM := Color("465875")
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

## Shield, per frame: dy, following the straw walk's bob (make_sprites.gd WALK_POSES).
const SHIELD_DY := [0, -3, 1, -3]

var _last_frame := -1
var _enemy: Scarecrow
var _sprite: Sprite2D
var _t := 0.0
var _quench_left := 0.0


func _ready() -> void:
	_enemy = get_parent() as Scarecrow
	_sprite = get_node_or_null("../Sprite") as Sprite2D
	if look == &"iron" or look == &"slime":
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if _enemy != null and not _enemy.is_boss():
			ART.shadow(self, 33.0 if look == &"iron" else 24.0, 54.0)
	if _enemy != null and _enemy.has_signal(&"shield_extinguished"):
		_enemy.connect(&"shield_extinguished", func() -> void: _quench_left = QUENCH_TIME)


func _process(delta: float) -> void:
	if look == &"iron" or look == &"slime":
		var f := pose()
		if f == _last_frame:
			return
		_last_frame = f
	_t += delta
	_quench_left = maxf(_quench_left - delta, 0.0)
	queue_redraw()


func pose() -> int:
	return clampi(_sprite.frame if _sprite != null else 0, 0, 3)


func _draw() -> void:
	match look:
		&"iron":
			_draw_unit(pose(), ART.IRON)
		&"slime":
			_draw_unit(pose(), ART.SLIME)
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


func _disc(at: Vector2, r: float, c: Color, outline := true) -> void:
	if outline:
		draw_circle(at, r + 1.0, OUTLINE)
	draw_circle(at, r, c)


func _draw_unit(f: int, row: int) -> void:
	if _enemy != null and _enemy.at_wall and _sprite != null and _sprite.get("siege") != null:
		return
	draw_texture_rect_region(ART.SHEET, Rect2(-32, -40, 64, 80),
		Rect2(ART.CELL * Vector2(f, row), ART.CELL))


func _draw_shield(f: int) -> void:
	var at := Vector2(0, 9 + SHIELD_DY[f])
	if _enemy != null and _enemy.at_wall and _sprite != null:
		var motion := _sprite.get("siege") as Node2D
		if motion != null:
			at += Vector2(motion.call("shield_shift"))
	_disc(at, 18, RIM)
	draw_arc(at, 17.0, -2.84, -0.36, 24, Color("bcd9e9"), 1.6, true)
	_disc(at, 15, PLANK, false)
	for i in 8:
		var a := (i + 0.5) * PI / 4.0
		draw_circle(at + Vector2(cos(a), sin(a)) * 16.6, 0.92, Color("ffd175"), true, -1, true)
	for x in [-9.0, -3.0, 3.0, 9.0]:                               # plank seams
		var h := sqrt(maxf(15.0 * 15.0 - x * x, 0.0))
		draw_line(at + Vector2(x, -h), at + Vector2(x, h), PLANK_DARK, 1.2)
		draw_line(at + Vector2(x + 1.0, -h + 1.0), at + Vector2(x + 1.0, h - 1.0), Color("eb9f4e"), 0.75)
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
