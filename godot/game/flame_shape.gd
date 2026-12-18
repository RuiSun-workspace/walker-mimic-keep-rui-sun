class_name FlameShape
extends RefCounted
## A10 run 7b (CHANGE-BRIEF.md Revision 11.2): the one flame (火苗) silhouette used by the fire arrow's
## head and the element disk's fire icon: a round base, a tall centre tongue and two shorter side
## tongues, with an orange middle and a single-tongue yellow core. Drawn in code, no textures.
## Unit space: x across (-1..1), y up from the base (0) to the centre tip (-1). The third value of each
## point is how much it moves when the flame flickers (0 at the base, 1 at a tongue tip).

const OUTER := [
	Vector3(0.0, 0.0, 0.0), Vector3(0.34, -0.02, 0.0), Vector3(0.64, -0.1, 0.0), Vector3(0.86, -0.25, 0.05),
	Vector3(0.97, -0.43, 0.15), Vector3(0.93, -0.6, 0.4), Vector3(0.8, -0.8, 1.0),        # right tongue
	Vector3(0.62, -0.63, 0.3), Vector3(0.47, -0.55, 0.2),
	Vector3(0.42, -0.71, 0.5), Vector3(0.27, -0.87, 0.8), Vector3(0.06, -1.0, 1.0),       # centre tongue
	Vector3(-0.17, -0.86, 0.7), Vector3(-0.33, -0.7, 0.4), Vector3(-0.43, -0.56, 0.2),
	Vector3(-0.6, -0.64, 0.4), Vector3(-0.76, -0.84, 1.0),                                # left tongue
	Vector3(-0.93, -0.62, 0.4), Vector3(-0.98, -0.42, 0.15), Vector3(-0.87, -0.23, 0.05),
	Vector3(-0.64, -0.09, 0.0), Vector3(-0.34, -0.02, 0.0)]
const CORE := [
	Vector3(0.0, 0.0, 0.0), Vector3(0.45, -0.06, 0.0), Vector3(0.78, -0.27, 0.1), Vector3(0.78, -0.52, 0.3),
	Vector3(0.52, -0.76, 0.6), Vector3(0.12, -1.0, 1.0), Vector3(-0.08, -0.8, 0.8), Vector3(-0.42, -0.66, 0.5),
	Vector3(-0.75, -0.46, 0.25), Vector3(-0.8, -0.24, 0.1), Vector3(-0.45, -0.06, 0.0)]

const RED := Color(1.0, 0.38, 0.08)
const ORANGE := Color(1.0, 0.63, 0.12)
const YELLOW := Color(1.0, 0.93, 0.55)
const OUTLINE := Color(0.08, 0.06, 0.12, 0.85)


## The outline points of `unit` with its base at `base`, half-width w and height h. `flick` stretches the
## tongues (1 = rest), `sway` leans them sideways (-1..1).
static func points(unit: Array, base: Vector2, w: float, h: float, flick := 1.0, sway := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector3 in unit:
		out.append(base + Vector2(p.x * w + sway * w * p.z * 0.3, p.y * h * (1.0 + (flick - 1.0) * p.z)))
	return out


## Draws the whole flame on `ci`: outlined red outer flame, orange middle, yellow core.
static func draw(ci: CanvasItem, base: Vector2, w: float, h: float, alpha := 1.0, flick := 1.0,
		sway := 0.0, outline_px := 1.5) -> void:
	var outer := points(OUTER, base, w, h, flick, sway)
	ci.draw_colored_polygon(outer, Color(RED, alpha))
	if outline_px > 0.0:
		var closed := outer.duplicate()
		closed.append(outer[0])
		ci.draw_polyline(closed, Color(OUTLINE, OUTLINE.a * alpha), outline_px, true)
	ci.draw_colored_polygon(points(OUTER, base + Vector2(0, -h * 0.03), w * 0.7, h * 0.7, flick, sway),
		Color(ORANGE, alpha))
	ci.draw_colored_polygon(points(CORE, base + Vector2(0, -h * 0.055), w * 0.38, h * 0.42, flick, sway),
		Color(YELLOW, alpha))
