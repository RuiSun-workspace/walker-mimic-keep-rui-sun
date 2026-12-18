extends Node2D
## Presentation only (A10 run 7, Revision 9.2 and 10.2-10.3): one hit effect under World/HitFx, placed
## by HitFxSpawner, one new instance per hit, never reused. Kinds:
##   FIRE   - a fire hit that sets something burning (straw, a shield): a bright flash ring and six flame
##            tongues that burst out and curl up, plus the Embers emitter.
##   FIZZLE - fire on iron or the slime (it never burns, Revision 10.2): a dull grey puff and a few dark
##            sparks, no flame.
##   STEAM  - fire on a chilled enemy, the +15 reaction (Revision 10.3): a white "pop" ring and steam
##            clouds that billow out and rise off the enemy, plus the Wisps emitter.
## Shapes are drawn in code from fixed tables (no rng). Everything is translucent and leaves the body
## quickly, so no effect hides an enemy for more than about 0.2 s. It frees itself after `life` seconds,
## counted in _process, so it freezes while paused and after game over like every other effect.
## Never reads or writes game state.

enum Kind { FIRE, FIZZLE, STEAM }

@export var kind: Kind = Kind.FIRE
@export var life := 0.55                    # s until queue_free; at least the longest emitter lifetime

var age := 0.0

## Fixed directions (degrees, 0 = right, -90 = up) and sizes for the drawn pieces.
const FIRE_TONGUES := [[-90.0, 1.0], [-35.0, 0.8], [-145.0, 0.8], [15.0, 0.6], [165.0, 0.6], [-62.0, 0.9]]
const STEAM_PUFFS := [[-90.0, 1.0], [-50.0, 0.85], [-130.0, 0.85], [-15.0, 0.7], [-165.0, 0.7],
	[-75.0, 0.6], [-105.0, 0.6], [30.0, 0.5]]
const FIZZLE_PUFFS := [[-90.0, 1.0], [-40.0, 0.7], [-140.0, 0.7], [-70.0, 0.55]]
const OUTLINE := Color(0.08, 0.07, 0.1, 0.8)


func _ready() -> void:
	for c in get_children():
		var p := c as GPUParticles2D
		if p != null:
			p.emitting = true
	queue_redraw()


func _process(delta: float) -> void:
	age += delta
	if age >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	match kind:
		Kind.FIRE:
			_draw_fire()
		Kind.FIZZLE:
			_draw_fizzle()
		Kind.STEAM:
			_draw_steam()


func _draw_fire() -> void:
	var t := age
	# flash: a filled disc that pops then a ring that opens out (0 - 0.16 s)
	if t < 0.16:
		var k := t / 0.16
		draw_circle(Vector2.ZERO, lerpf(10.0, 20.0, k), Color(1.0, 0.95, 0.6, 0.75 * (1.0 - k)))
		draw_arc(Vector2.ZERO, lerpf(8.0, 34.0, k), 0.0, TAU, 32, Color(1.0, 0.62, 0.15, 1.0 - k), lerpf(6.0, 1.5, k), true)
	# flame tongues: shoot out 0 - 0.12 s, then curl upward and shrink until 0.45 s
	if t < 0.45:
		for tg: Array in FIRE_TONGUES:
			var dir := Vector2.from_angle(deg_to_rad(tg[0]))
			var s: float = tg[1]
			var out := minf(t / 0.12, 1.0)
			var fade := clampf(1.0 - (t - 0.12) / 0.33, 0.0, 1.0)
			var base := dir * (6.0 + 20.0 * out * s) + Vector2(0, -30.0 * maxf(t - 0.1, 0.0))
			var h := 16.0 * s * (0.6 + 0.4 * out) * fade
			var w := 6.0 * s * fade
			if w < 0.6:
				continue
			var outer := _drop(base, w, h)
			draw_colored_polygon(outer, Color(1.0, 0.38, 0.06, 0.95 * fade))
			draw_polyline(_closed(outer), Color(OUTLINE, 0.6 * fade), 1.2, true)
			draw_colored_polygon(_drop(base + Vector2(0, 1), w * 0.5, h * 0.55), Color(1.0, 0.9, 0.4, fade))


func _draw_fizzle() -> void:
	var t := age
	if t < 0.12:
		var k := t / 0.12
		draw_circle(Vector2.ZERO, lerpf(8.0, 14.0, k), Color(1.0, 0.7, 0.4, 0.45 * (1.0 - k)))
	for pf: Array in FIZZLE_PUFFS:
		var dir := Vector2.from_angle(deg_to_rad(pf[0]))
		var s: float = pf[1]
		var k := clampf(t / life, 0.0, 1.0)
		var c := dir * (8.0 + 18.0 * k * s) + Vector2(0, -22.0 * k)
		var r := (6.0 + 8.0 * k) * s
		draw_circle(c, r, Color(0.45, 0.45, 0.47, 0.6 * (1.0 - k)))
		draw_arc(c, r, 0.0, TAU, 20, Color(0.25, 0.25, 0.27, 0.5 * (1.0 - k)), 1.2, true)
	# three short dark sparks that drop
	if t < 0.25:
		var k := t / 0.25
		for i in 3:
			var d := Vector2.from_angle(deg_to_rad(-60.0 - 30.0 * i))
			var p := d * 26.0 * k + Vector2(0, 40.0 * k * k)
			draw_line(p, p - d * 5.0, Color(1.0, 0.55, 0.2, 1.0 - k), 2.0, true)


func _draw_steam() -> void:
	var t := age
	# the pop: a white disc and a pale-blue ring that opens wide (0 - 0.2 s)
	if t < 0.2:
		var k := t / 0.2
		draw_circle(Vector2.ZERO, lerpf(14.0, 24.0, k), Color(1, 1, 1, 0.7 * (1.0 - k)))
		draw_arc(Vector2.ZERO, lerpf(12.0, 46.0, k), 0.0, TAU, 40, Color(0.75, 0.92, 1.0, 1.0 - k), lerpf(7.0, 2.0, k), true)
		draw_arc(Vector2.ZERO, lerpf(10.0, 38.0, k), 0.0, TAU, 40, Color(1.0, 0.6, 0.2, 0.8 * (1.0 - k)), 2.0, true)
	# clouds: billow out fast, then rise and thin out; the cluster leaves the body by about 0.25 s
	for pf: Array in STEAM_PUFFS:
		var dir := Vector2.from_angle(deg_to_rad(pf[0]))
		var s: float = pf[1]
		var out := 1.0 - pow(1.0 - minf(t / 0.25, 1.0), 2.0)
		var k := clampf(t / life, 0.0, 1.0)
		var c := dir * (6.0 + 26.0 * out * s) + Vector2(0, -60.0 * k * k - 10.0 * k)
		var r := (5.0 + 11.0 * out) * s * (1.0 + 0.4 * k)
		var a := 0.85 * (1.0 - k) * minf(t / 0.03, 1.0)
		draw_circle(c + Vector2(1, 2), r, Color(0.55, 0.62, 0.7, a * 0.6))
		draw_circle(c, r, Color(0.96, 0.98, 1.0, a))
		draw_circle(c + Vector2(-r * 0.3, -r * 0.3), r * 0.45, Color(1, 1, 1, a))


## A teardrop pointing up: round bottom of radius w centred at `base`, tip h above it.
static func _drop(base: Vector2, w: float, h: float) -> PackedVector2Array:
	var pts := PackedVector2Array([base + Vector2(0, -w - h)])
	for k in 13:
		var t := k * PI / 12.0
		pts.append(base + Vector2(cos(t), sin(t)) * w)
	return pts


static func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	out.append(pts[0])
	return out
