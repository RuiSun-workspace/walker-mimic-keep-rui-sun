extends Node2D
## Presentation only (A10 run 7, Revision 9.2 and 10.2-10.3): one hit effect under World/HitFx, placed
## by HitFxSpawner, one new instance per hit, never reused. Kinds:
##   (FIRE, the run-7 flame tongues on straw and shields, was removed in run 7b, Revision 11.1.)
##   FIZZLE - fire on iron or the slime (it never burns, Revision 10.2): a dull grey puff and a few dark
##            sparks, no flame.
##   STEAM  - fire on a chilled enemy, the +15 reaction (Revision 10.3): a white "pop" ring and steam
##            clouds that billow out and rise off the enemy, plus the Wisps emitter.
## Shapes are drawn in code from fixed tables (no rng). Everything is translucent and leaves the body
## quickly, so no effect hides an enemy for more than about 0.2 s. It frees itself after `life` seconds,
## counted in _process, so it freezes while paused and after game over like every other effect.
## Never reads or writes game state.

##   OVERLOAD - (A10 run 8, Revision 14.5) a lightning hit on a burning enemy with the Overload card: an
##            orange-yellow ring opening to the burst radius and a few short sparks; no emitters.
##   FROST_NOVA - (A10 run 8c, Revision 17.2, 17.8) an ice hit with the Frost Nova card: a pale ring that
##            expands to the nova radius in Tuning.FROST_NOVA_FX_TIME s, with a few frost shards on it.
enum Kind { FIZZLE, STEAM, OVERLOAD, FROST_NOVA }

@export var kind: Kind = Kind.FIZZLE
@export var life := 0.55                    # s until queue_free; at least the longest emitter lifetime
var radius := 60.0                          # OVERLOAD only: the burst radius (px)

var age := 0.0

## Fixed directions (degrees, 0 = right, -90 = up) and sizes for the drawn pieces.
const STEAM_PUFFS := [[-90.0, 1.0], [-50.0, 0.85], [-130.0, 0.85], [-15.0, 0.7], [-165.0, 0.7],
	[-75.0, 0.6], [-105.0, 0.6], [30.0, 0.5]]
const FIZZLE_PUFFS := [[-90.0, 1.0], [-40.0, 0.7], [-140.0, 0.7], [-70.0, 0.55]]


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
		Kind.FIZZLE:
			_draw_fizzle()
		Kind.STEAM:
			_draw_steam()
		Kind.OVERLOAD:
			_draw_overload()
		Kind.FROST_NOVA:
			_draw_frost_nova()


func _draw_frost_nova() -> void:
	var k := clampf(age / life, 0.0, 1.0)
	var out := 1.0 - pow(1.0 - k, 2.0)
	var r := radius * out
	draw_circle(Vector2.ZERO, r, Color(0.75, 0.92, 1.0, 0.18 * (1.0 - k)))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(0.9, 0.98, 1.0, 0.9 * (1.0 - k)), lerpf(4.0, 1.5, k), true)
	for i in 6:
		var d := Vector2.from_angle(i * TAU / 6.0 + 0.5)
		var p := d * r
		var side := d.orthogonal() * 3.0
		draw_colored_polygon(PackedVector2Array([p + d * 6.0, p + side, p - d * 3.0, p - side]),
			Color(0.6, 0.88, 1.0, 0.85 * (1.0 - k)))


func _draw_overload() -> void:
	var k := clampf(age / life, 0.0, 1.0)
	var out := 1.0 - pow(1.0 - minf(age / 0.18, 1.0), 2.0)
	if age < 0.1:
		draw_circle(Vector2.ZERO, lerpf(10.0, 22.0, age / 0.1), Color(1.0, 0.95, 0.6, 0.8 * (1.0 - age / 0.1)))
	draw_circle(Vector2.ZERO, radius * out, Color(1.0, 0.55, 0.15, 0.22 * (1.0 - k)))
	draw_arc(Vector2.ZERO, radius * out, 0.0, TAU, 48, Color(1.0, 0.7, 0.2, 0.9 * (1.0 - k)), lerpf(5.0, 1.5, k), true)
	for i in 8:
		var d := Vector2.from_angle(i * TAU / 8.0 + 0.2)
		var p := d * radius * out
		draw_line(p, p - d * 8.0 * (1.0 - k), Color(1.0, 0.92, 0.4, 1.0 - k), 2.0, true)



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



