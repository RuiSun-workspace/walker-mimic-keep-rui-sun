extends Node2D
## Presentation only (A10 run 2): the STAND-IN look of a new enemy type, drawn in code with _draw()
## (flat cartoon colours plus a dark outline, the style of tools/make_sprites.gd). No PNG and no
## generated or downloaded art. Iron's final look is Rui's decision (CHANGE-BRIEF.md §13 T4); these only
## have to tell the four types apart at a glance in a crowd:
##   iron    - a squat, boxy dark-steel figure with rivets and red eyes (the straw Sprite is hidden)
##   slime   - a low, wide, translucent teal-blue blob that squashes (the straw Sprite is hidden)
##   shield  - a round plank shield with an iron rim held over the straw scarecrow's body; drawn only
##             while the parent's is_shield_standing(), so a fallen shield leaves an ordinary scarecrow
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

## Iron, per frame: [body dy, stepping leg (-1 right lifted, 1 left lifted, 0 none)].
const IRON_POSES := [[0, 0], [-2, 1], [0, 0], [-2, -1]]
## Slime, per frame: [half width, half height]; the bottom stays on local y 24.
const SLIME_POSES := [[22, 15], [25, 12], [22, 15], [19, 18]]
## Shield, per frame: dy, following the straw walk's bob (make_sprites.gd WALK_POSES).
const SHIELD_DY := [0, -3, 1, -3]

var _enemy: Scarecrow
var _sprite: Sprite2D


func _ready() -> void:
	_enemy = get_parent() as Scarecrow
	_sprite = get_node_or_null("../Sprite") as Sprite2D


func _process(_delta: float) -> void:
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
