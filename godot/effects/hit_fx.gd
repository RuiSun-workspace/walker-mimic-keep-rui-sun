extends Node2D
## Presentation only (A10 run 7, Revision 9.2 and 10.2-10.3): one hit effect under World/HitFx, placed
## by HitFxSpawner, one new instance per hit, never reused. Kinds:
##   (FIRE, the run-7 flame tongues on straw and shields, was removed in run 7b, Revision 11.1.)
##   FIZZLE - fire on iron or the slime (it never burns, Revision 10.2): a dull grey puff and a few dark
##            sparks, no flame.
##   STEAM  - fire on a chilled enemy, the +15 reaction (Revision 10.3; look redrawn in Revision 19.11): a hot
##            core, a cold ring snapping out, a round steam cloud rising and water droplets, plus the Wisps emitter.
## Shapes are drawn in code from fixed tables (no rng). Everything is translucent and leaves the body
## quickly, so no effect hides an enemy for more than about 0.2 s. It frees itself after `life` seconds,
## counted in _process, so it freezes while paused and after game over like every other effect.
## Never reads or writes game state.

##   OVERLOAD - (A10 run 8, Revision 14.5; look redrawn in Revision 19.11) a lightning hit on a burning enemy
##            with the Overload card: a fireball with a shock ring to the burst radius, flame petals, sparks
##            and smoke; no emitters.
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


## A10 Revision 19.11 (Claude): the Overload fireball and the steam (melt) looks, ported from the prototype.
const PETALS := 10
const SPARKS := [[-80.0, 1.0], [-30.0, 0.8], [20.0, 0.9], [70.0, 0.7], [120.0, 0.9], [160.0, 0.8],
	[-140.0, 1.0], [-110.0, 0.7], [-55.0, 0.95], [100.0, 0.6], [45.0, 0.85], [-170.0, 0.75]]
const SMOKE := [[-100.0, 1.0], [-70.0, 0.8], [-125.0, 0.85], [-45.0, 0.6], [-150.0, 0.6]]


static func _hash(i: float) -> float:
	return fposmod(sin(i * 12.9898) * 43758.5453, 1.0)


func _flame(at: Vector2, dir: Vector2, h: float, a: float) -> void:
	var side := dir.orthogonal()
	var w := h * 0.45
	var outer := PackedVector2Array([at - side * w, at + dir * h * 0.45 - side * w * 0.7, at + dir * h,
		at + dir * h * 0.45 + side * w * 0.7, at + side * w, at - dir * h * 0.2])
	draw_colored_polygon(outer, Color(1.0, 0.42, 0.08, a))
	var inner := PackedVector2Array([at - side * w * 0.45, at + dir * h * 0.6, at + side * w * 0.45, at - dir * h * 0.1])
	draw_colored_polygon(inner, Color(1.0, 0.86, 0.35, a))


func _draw_overload() -> void:
	var t := age
	var k := clampf(t / life, 0.0, 1.0)
	var R := radius
	# 1. core flash (0 - 0.08 s)
	if t < 0.08:
		var f := t / 0.08
		draw_circle(Vector2.ZERO, lerpf(12.0, 34.0, f), Color(1, 1, 0.9, 1.0 - f * 0.5))
	# 2. fireball: layered discs that swell to about half the radius, then dim
	var swell := 1.0 - pow(1.0 - minf(t / 0.16, 1.0), 3.0)
	var fade := 1.0 - smoothstep(0.15, 0.45, t)
	if fade > 0.0:
		# a lumpy fire cloud: overlapping blobs on fixed offsets, drawn in three colour passes
		var layers := [[1.0, Color(0.85, 0.22, 0.04, 0.6 * fade)], [0.78, Color(1.0, 0.5, 0.08, 0.8 * fade)],
			[0.5, Color(1.0, 0.82, 0.3, 0.9 * fade)]]
		for L: Array in layers:
			var sc: float = L[0]
			var col: Color = L[1]
			draw_circle(Vector2.ZERO, R * 0.3 * swell * sc, col)
			for i in 8:
				var d := Vector2.from_angle(TAU * i / 8.0 + 0.4 * _hash(i))
				var off := d * R * 0.24 * swell * (0.7 + 0.5 * _hash(i + 2.0)) + Vector2(0, -R * 0.12 * k)
				draw_circle(off, R * 0.2 * swell * sc * (0.8 + 0.4 * _hash(i + 5.0)), col)
		draw_circle(Vector2.ZERO, R * 0.1 * swell, Color(1.0, 1.0, 0.85, fade))
	# 3. shock ring out to the full radius
	var ring := 1.0 - pow(1.0 - minf(t / 0.22, 1.0), 2.0)
	var ra := 1.0 - smoothstep(0.1, 0.4, t)
	if ra > 0.0:
		draw_arc(Vector2.ZERO, R * ring, 0.0, TAU, 64, Color(1.0, 0.75, 0.3, 0.9 * ra), lerpf(9.0, 2.0, ring), true)
		draw_arc(Vector2.ZERO, R * ring * 0.93, 0.0, TAU, 64, Color(1.0, 0.95, 0.7, 0.6 * ra), 2.0, true)
	# 4. flame petals thrown outward
	var pa := 1.0 - smoothstep(0.12, 0.42, t)
	if pa > 0.0:
		for i in PETALS:
			var d := Vector2.from_angle(TAU * i / PETALS + 0.3)
			var dist := R * (0.2 + 0.6 * swell) * (0.85 + 0.3 * _hash(i))
			_flame(d * dist, d, 22.0 * (0.8 + 0.4 * _hash(i + 7.0)) * (1.0 - 0.5 * k), pa)
	# 5. sparks that fly and fall
	if t < 0.45:
		var sk := t / 0.45
		for s: Array in SPARKS:
			var d := Vector2.from_angle(deg_to_rad(s[0]))
			var sp: float = s[1]
			var p := d * R * 0.95 * sp * (1.0 - pow(1.0 - sk, 2.0)) + Vector2(0, 90.0 * sk * sk)
			draw_line(p, p - d * 9.0 * (1.0 - sk) - Vector2(0, 4.0 * sk), Color(1.0, 0.9, 0.4, 1.0 - sk), 2.5, true)
	# 6. smoke rising after the fire
	if t > 0.12:
		var sm := clampf((t - 0.12) / (life - 0.12), 0.0, 1.0)
		for s: Array in SMOKE:
			var d := Vector2.from_angle(deg_to_rad(s[0]))
			var sf: float = s[1]
			var c := d * R * 0.3 * sf + Vector2(0, -50.0 * sm)
			var r := (10.0 + 14.0 * sm) * sf
			draw_circle(c, r, Color(0.35, 0.33, 0.32, 0.45 * (1.0 - sm)))


func _draw_steam() -> void:
	var t := age
	var k := clampf(t / life, 0.0, 1.0)
	# hot core turning white (0 - 0.12 s)
	if t < 0.12:
		var f := t / 0.12
		draw_circle(Vector2.ZERO, lerpf(10.0, 26.0, f), Color(1.0, 0.55, 0.15, 0.9 * (1.0 - f)))
		draw_circle(Vector2.ZERO, lerpf(6.0, 18.0, f), Color(1.0, 0.95, 0.85, 1.0 - f * 0.4))
	# a cold blue ring snapping outward
	if t < 0.25:
		var f := t / 0.25
		draw_arc(Vector2.ZERO, lerpf(14.0, 52.0, f), 0.0, TAU, 40, Color(0.6, 0.88, 1.0, 1.0 - f), lerpf(6.0, 1.5, f), true)
	# steam: a round billowing cloud that swells and rises off the enemy
	var out := 1.0 - pow(1.0 - minf(t / 0.25, 1.0), 2.0)
	var al := 0.88 * (1.0 - k) * minf(t / 0.03, 1.0)
	var lift := Vector2(0, -50.0 * k * k - 10.0 * k)
	for ps in 2:
		for i in 11:
			var d := Vector2.from_angle(TAU * i / 11.0 + 0.3)
			var s := 0.7 + 0.5 * _hash(i + 3.0)
			var c := d * (6.0 + 22.0 * out * s) * Vector2(1.0, 0.75) + lift
			var r := (8.0 + 11.0 * out) * s * (1.0 + 0.35 * k)
			if ps == 0:
				draw_circle(c + Vector2(1.5, 3.0), r, Color(0.55, 0.65, 0.75, al * 0.5))
			else:
				draw_circle(c, r, Color(0.97, 0.99, 1.0, al))
		if ps == 1:
			draw_circle(lift, 14.0 + 12.0 * out, Color(1, 1, 1, al))
			for i in 4:
				var h := Vector2.from_angle(TAU * i / 4.0 - 1.9) * 14.0 * out + lift + Vector2(-4, -4)
				draw_circle(h, 5.0 + 4.0 * out, Color(1, 1, 1, al))
	# droplets flung out and falling
	if t < 0.4:
		var f := t / 0.4
		for i in 8:
			var d := Vector2.from_angle(deg_to_rad(-160.0 + i * 20.0))
			var p := d * 40.0 * (0.7 + 0.5 * _hash(i + 9.0)) * f + Vector2(0, 70.0 * f * f)
			draw_circle(p, 2.5 * (1.0 - f * 0.5), Color(0.55, 0.85, 1.0, 1.0 - f))
