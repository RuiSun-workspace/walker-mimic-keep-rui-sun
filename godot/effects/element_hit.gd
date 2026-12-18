extends Node2D
## Presentation only (A10 run 2, CHANGE-BRIEF.md Revision 2; redrawn in run 7, Revision 9.2): one ice or
## lightning hit effect. Placed under World/Effects by ElementHitSpawner, one new instance per hit. On
## _ready it starts every GPUParticles2D child (each one_shot; "Ring" only for a conducting hit) and draws:
##   ice (spikes)   - a white flash and a ring, then six ice spikes that shoot out from the hit and fade;
##   lightning      - a bolt from above that flickers through three fixed zigzags, a glow under it and a
##                    four-point star at the impact; a conducting hit (iron, slime) is bigger, branched,
##                    and adds small arcs that crawl round the enemy.
## Fixed tables, no randomness. It frees itself after `life` seconds, counted in _process, so it freezes
## while paused and after game over like the Assignment 6 effects. Never reads or writes game state.

@export var life := 0.5                    # s until queue_free; at least the longest emitter lifetime
@export var bolt := false                  # lightning: draw a bolt
@export var spikes := false                # ice: draw the spikes
@export var bolt_color := Color(1.0, 0.95, 0.45, 1.0)
@export var bolt_time := 0.18              # s the bolt stays visible
## Set by the spawner before add_child: a conducting lightning hit (iron, slime) draws a bigger,
## branched bolt and a spark ring, so it reads differently from a plain lightning hit.
var conducted := false
var age := 0.0

# Three fixed zigzags (x offsets per step, top to bottom); the bolt shows each for FLICKER s.
const ZIGS := [[0.0, 7.0, -6.0, 9.0, -8.0, 5.0, -3.0, 0.0],
	[0.0, -6.0, 8.0, -4.0, 9.0, -7.0, 4.0, 0.0],
	[0.0, 9.0, -3.0, 6.0, -9.0, 2.0, -5.0, 0.0]]
const FLICKER := 0.04
const BRANCH := [0.0, 9.0, 4.0, 14.0]
const OUTLINE := Color(0.08, 0.07, 0.12, 0.85)
const ICE_EDGE := Color(0.9, 1.0, 1.0, 1.0)
const ICE_FILL := Color(0.5, 0.85, 1.0, 0.92)
const SPIKE_DIRS := [-90.0, -30.0, 30.0, 90.0, 150.0, 210.0]
const SPIKE_LEN := [24.0, 18.0, 20.0, 14.0, 20.0, 18.0]


func _ready() -> void:
	for c in get_children():
		var p := c as GPUParticles2D
		if p == null:
			continue
		if p.name == &"Ring":
			p.emitting = conducted
		else:
			p.emitting = true
	queue_redraw()


func _process(delta: float) -> void:
	age += delta
	if age >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if spikes:
		_draw_ice()
	if bolt:
		_draw_bolt()


func _draw_ice() -> void:
	var t := age
	if t < 0.14:
		var k := t / 0.14
		draw_circle(Vector2.ZERO, lerpf(10.0, 18.0, k), Color(1, 1, 1, 0.8 * (1.0 - k)))
		draw_arc(Vector2.ZERO, lerpf(10.0, 36.0, k), 0.0, TAU, 36, Color(0.6, 0.9, 1.0, 1.0 - k), lerpf(5.0, 1.5, k), true)
	if t >= 0.45:
		return
	var grow := minf(t / 0.08, 1.0)
	var fade := clampf(1.0 - (t - 0.2) / 0.25, 0.0, 1.0)
	for i in SPIKE_DIRS.size():
		var d := Vector2.from_angle(deg_to_rad(SPIKE_DIRS[i]))
		var n := d.orthogonal()
		var base := d * 10.0
		var tip := base + d * float(SPIKE_LEN[i]) * grow
		var w := 4.5
		var poly := PackedVector2Array([base + n * w, tip, base - n * w])
		draw_colored_polygon(poly, Color(ICE_FILL, ICE_FILL.a * fade))
		poly.append(poly[0])
		draw_polyline(poly, Color(OUTLINE, 0.7 * fade), 1.4, true)
		draw_line(base, tip, Color(ICE_EDGE, fade), 1.2, true)


func _draw_bolt() -> void:
	var k := 1.6 if conducted else 1.0
	var col := bolt_color
	# star flash at the impact (0 - 0.12 s)
	if age < 0.12:
		var f := 1.0 - age / 0.12
		var r := (16.0 + 10.0 * (1.0 - f)) * k
		var star := PackedVector2Array()
		for i in 8:
			var a := i * TAU / 8.0
			star.append(Vector2.from_angle(a) * (r if i % 2 == 0 else r * 0.3))
		draw_colored_polygon(star, Color(1, 1, 0.8, f))
		draw_circle(Vector2.ZERO, 7.0 * k, Color(1, 1, 1, f))
	if age > bolt_time:
		if conducted:
			_draw_crawl(k)
		return
	var fade := clampf(1.0 - age / bolt_time, 0.0, 1.0)
	var zig: Array = ZIGS[mini(int(age / FLICKER), ZIGS.size() - 1)]
	var pts := PackedVector2Array()
	var top := -70.0 * k
	for i in zig.size():
		pts.append(Vector2(float(zig[i]) * k, lerpf(top, 0.0, float(i) / (zig.size() - 1))))
	var width := 4.0 if conducted else 2.8
	draw_polyline(pts, Color(col, 0.3 * fade), width + 8.0, true)       # glow
	draw_polyline(pts, Color(OUTLINE, fade), width + 3.0, true)
	draw_polyline(pts, Color(col, fade), width, true)
	draw_polyline(pts, Color(1, 1, 1, fade), maxf(width - 2.0, 1.0), true)
	if conducted:
		var start: Vector2 = pts[3]
		for sgn in [1.0, -1.0]:
			var b := PackedVector2Array()
			for i in BRANCH.size():
				b.append(start + Vector2(float(BRANCH[i]) * sgn, 8.0 * i))
			draw_polyline(b, Color(OUTLINE, fade), width * 0.6 + 2.0, true)
			draw_polyline(b, Color(col, fade), width * 0.6, true)
		_draw_crawl(k)


## Conducting hit: three short arcs crawl round the enemy and the spark ring opens (until 0.3 s).
func _draw_crawl(k: float) -> void:
	if age > 0.3:
		return
	var f := 1.0 - age / 0.3
	for i in 3:
		var a0 := age * 9.0 + i * TAU / 3.0
		var r := 26.0 + 4.0 * sin(age * 40.0 + i)
		draw_arc(Vector2.ZERO, r, a0, a0 + 0.9, 8, Color(OUTLINE, f), 4.0, true)
		draw_arc(Vector2.ZERO, r, a0, a0 + 0.9, 8, Color(bolt_color, f), 2.2, true)
	draw_arc(Vector2.ZERO, 24.0 * k * (1.0 - f * 0.5), 0.0, TAU, 32, Color(bolt_color, f * 0.7), 2.0, true)
