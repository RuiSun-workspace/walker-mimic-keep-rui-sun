extends Node2D
## A10 run 7 (Revision 9.2; fire head and trail redrawn in run 7b, Revision 11.2): how an arrow of each element looks in flight, drawn in code. Two instances
## per arrow: "Trail" (before the Sprite, so it is drawn under the shaft) draws the trail and the glow;
## "Head" (after the Sprite) draws the element head over the tip. Presentation only: reads the parent
## arrow's element (once) and position; writes nothing but its own drawing. The arrow's Sprite and its
## modulate are unchanged, so earlier arrow tests see the same arrow.
## No randomness: the flicker of fire and the zigzag of lightning come from fixed tables stepped by this
## node's own frame counter. The trail is a straight streak behind the arrow (arrows fly straight), as
## long as the distance flown so far, at most TRAIL_MAX.
## Local frame: the sprite points up (-y); its tip is at y -15, its fletching at y +15.

enum Part { TRAIL, HEAD }

const TRAIL_MAX := 88.0                     # px, about 0.1 s of flight at 900 px/s
const OUTLINE := Color(0.07, 0.06, 0.12, 0.85)
const ZIG := [0.0, 5.0, -4.0, 5.5, -5.0, 3.5, -2.0, 0.0]
const ZIG_B := [0.0, -4.5, 5.0, -3.0, 5.5, -4.0, 2.5, 0.0]
const FLICKER := [1.0, 0.82, 1.12, 0.9, 1.05, 0.78]
const SWAY := [0.0, 0.35, -0.2, 0.25, -0.35, 0.1]
const FIRE_TRAIL_MAX := 36.0               # px of the fire trail actually drawn (Revision 11.2)

@export var part: Part = Part.TRAIL

## Read-only: the element this arrow was released with (copied from the parent in _ready).
var element: StringName = &"fire"
var _start := Vector2.ZERO
var _frame := 0


func _ready() -> void:
	var a := get_parent() as Node2D
	element = a.get("element")
	_start = a.position                    # launch() runs before add_child, so this is the release point
	queue_redraw()


func _process(_delta: float) -> void:
	_frame += 1
	queue_redraw()


## The trail length drawn now: the distance flown, capped at TRAIL_MAX.
func trail_length() -> float:
	var a := get_parent() as Node2D
	return minf(a.position.distance_to(_start), TRAIL_MAX)


## Revision 33: false once the parent arrow has spent its element (a Pierce arrow past its first enemy); then this node
## draws nothing and the arrow is the plain sprite.
func shows_element() -> bool:
	return not bool(get_parent().get("element_spent"))


func _draw() -> void:
	if not shows_element():
		return
	if part == Part.TRAIL:
		_draw_trail(trail_length())
	else:
		_draw_head()


func _draw_trail(len_px: float) -> void:
	match element:
		&"fire":
			# Revision 11.2: a short, faint trail (at most FIRE_TRAIL_MAX drawn) and a soft glow at the head
			var f: float = FLICKER[(_frame >> 1) % FLICKER.size()]
			draw_circle(Vector2(0, -18), 11.0, Color(1.0, 0.5, 0.12, 0.18))
			var l := minf(len_px, FIRE_TRAIL_MAX)
			if l < 4.0:
				return
			draw_colored_polygon(_ribbon(6.0, l * f, 4.0), Color(1.0, 0.45, 0.1, 0.4))
			draw_colored_polygon(_ribbon(6.0, l * 0.55 * f, 2.0), Color(1.0, 0.85, 0.4, 0.55))
		&"lightning":
			draw_circle(Vector2(0, -14), 12.0, Color(1.0, 0.95, 0.3, 0.25))
			if len_px < 4.0:
				return
			var tab: Array = ZIG if (_frame >> 1) % 2 == 0 else ZIG_B
			var pts := PackedVector2Array()
			for i in tab.size():
				pts.append(Vector2(tab[i], lerpf(4.0, 4.0 + len_px, float(i) / (tab.size() - 1))))
			draw_polyline(pts, OUTLINE, 6.0, true)
			draw_polyline(pts, Color(1.0, 0.88, 0.15, 1.0), 3.5, true)
			draw_polyline(pts, Color(1, 1, 1, 0.95), 1.4, true)
		&"ice":
			draw_circle(Vector2(0, -15), 11.0, Color(0.55, 0.85, 1.0, 0.22))
			if len_px < 4.0:
				return
			for x in [-3.5, 3.5]:
				draw_line(Vector2(x, 8.0), Vector2(x * 0.4, 8.0 + len_px), OUTLINE, 3.5, true)
				draw_line(Vector2(x, 8.0), Vector2(x * 0.4, 8.0 + len_px), Color(0.7, 0.92, 1.0, 0.95), 1.6, true)
			for k in 3:
				var t := 0.3 + 0.3 * k
				var c := Vector2(0, 8.0 + len_px * t)
				var r := 4.5 * (1.0 - t * 0.6)
				var d := _diamond(c, r * 0.75, r)
				draw_colored_polygon(d, Color(0.85, 0.97, 1.0, 1.0 - t * 0.5))
				draw_polyline(_closed(d), Color(OUTLINE, 0.7), 1.0, true)


func _draw_head() -> void:
	match element:
		&"fire":
			# Revision 11.2: a flame (FlameShape), not a teardrop, flickering and swaying from fixed tables
			var k := (_frame >> 1) + 3
			FlameShape.draw(self, Vector2(0, -9), 6.5, 19.0, 1.0, FLICKER[k % FLICKER.size()],
				SWAY[k % SWAY.size()], 1.3)
		&"lightning":
			var pts := PackedVector2Array([Vector2(1.5, -27), Vector2(-5, -17), Vector2(-0.5, -17),
				Vector2(-3, -9), Vector2(5, -20), Vector2(0.5, -20), Vector2(3, -27)])
			draw_colored_polygon(pts, Color(1.0, 0.95, 0.35, 1.0))
			draw_polyline(_closed(pts), OUTLINE, 1.5, true)
		&"ice":
			var d := _diamond(Vector2(0, -18), 5.5, 9.0)
			draw_colored_polygon(d, Color(0.55, 0.88, 1.0, 1.0))
			draw_polyline(_closed(d), OUTLINE, 1.5, true)
			draw_line(Vector2(0, -26), Vector2(-2.5, -18), Color(1, 1, 1, 0.95), 1.5, true)


## A tapered ribbon behind the arrow: width w at y0, 0 at y0 + len.
static func _ribbon(y0: float, len_px: float, w: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-w * 0.5, y0), Vector2(w * 0.5, y0),
		Vector2(w * 0.2, y0 + len_px * 0.6), Vector2(0, y0 + len_px), Vector2(-w * 0.2, y0 + len_px * 0.6)])


static func _diamond(c: Vector2, hw: float, hh: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(0, -hh), c + Vector2(hw, 0), c + Vector2(0, hh), c + Vector2(-hw, 0)])




static func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	out.append(pts[0])
	return out
