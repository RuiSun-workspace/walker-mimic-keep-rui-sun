extends Node2D
## Presentation only (A10 run 2, CHANGE-BRIEF.md Revision 2; redrawn in run 7, Revision 9.2, and run 7b, Revision 11): one ice or
## lightning hit effect. Placed under World/Effects by ElementHitSpawner, one new instance per hit. On
## _ready it starts every GPUParticles2D child (each one_shot; "Ring" only for a conducting hit) and draws:
##   ice (spikes)   - (run 7b, Revision 11.4) a soft glow, a thin hexagonal frost ring, six faceted shards
##                    that fly out and turn, four sparkles;
##   lightning      - (run 7b, Revision 11.5) current jumping over the enemy: a small flash and thin
##                    jagged arcs round the hit; a conducting hit (iron, slime) has more, brighter arcs
##                    over a wider circle for longer, and its spark ring.
## Fixed tables and a fixed hash, no randomness. It frees itself after `life` seconds, counted in _process, so it freezes
## while paused and after game over like the Assignment 6 effects. Never reads or writes game state.

@export var life := 0.5                    # s until queue_free; at least the longest emitter lifetime
@export var bolt := false                  # lightning: draw a bolt
@export var spikes := false                # ice: draw the spikes
@export var bolt_color := Color(1.0, 0.95, 0.45, 1.0)
## Set by the spawner before add_child: a conducting lightning hit (iron, slime) draws a bigger,
## branched bolt and a spark ring, so it reads differently from a plain lightning hit.
var conducted := false
var age := 0.0

# Lightning (Revision 11.5): arcs re-shape every ARC_STEP s; each arc has ARC_SEGS jagged segments.
const ARC_STEP := 0.05
const ARC_SEGS := 5
# Ice (Revision 11.4): shard directions (degrees) and lengths (px); sparkles (x, y, start time s).
const ICE_FILL := Color(0.55, 0.85, 1.0)
const ICE_LIGHT := Color(0.9, 0.98, 1.0)
const SHARD_DIRS := [-90.0, -30.0, 30.0, 90.0, 150.0, 210.0]
const SHARD_LEN := [12.0, 9.0, 10.0, 8.0, 10.0, 9.0]
const SPARKLES := [Vector3(-14, -12, 0.06), Vector3(15, -6, 0.1), Vector3(-6, 14, 0.14), Vector3(11, 13, 0.08)]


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
	# Revision 11.4: frost, not a white disc and outlined spikes. A soft pale glow, a thin hexagonal frost
	# ring that opens out, six faceted ice shards that fly out and turn, and four twinkling sparkles.
	var t := age
	if t < 0.12:
		var k := t / 0.12
		draw_circle(Vector2.ZERO, lerpf(6.0, 16.0, k), Color(0.7, 0.92, 1.0, 0.45 * (1.0 - k)))
	if t < 0.28:
		var k := t / 0.28
		var hexa := PackedVector2Array()
		var r := lerpf(8.0, 32.0, 1.0 - pow(1.0 - k, 2.0))
		for i in 7:
			hexa.append(Vector2.from_angle(PI / 6.0 + i * TAU / 6.0) * r)
		draw_polyline(hexa, Color(0.8, 0.95, 1.0, 0.9 * (1.0 - k)), lerpf(2.5, 1.0, k), true)
	if t < 0.45:
		var out := 1.0 - pow(1.0 - minf(t / 0.2, 1.0), 2.0)
		var fade := clampf(1.0 - (t - 0.15) / 0.3, 0.0, 1.0)
		for i in SHARD_DIRS.size():
			var d := Vector2.from_angle(deg_to_rad(SHARD_DIRS[i] + 40.0 * t * (1.0 if i % 2 == 0 else -1.0)))
			var n := d.orthogonal()
			var c := d * (8.0 + 22.0 * out * float(SHARD_LEN[i]) / 10.0)
			var l := float(SHARD_LEN[i])
			var w := 2.6
			var tip := c + d * l * 0.5
			var tail := c - d * l * 0.5
			draw_colored_polygon(PackedVector2Array([tip, c + n * w, tail, c - n * w]), Color(ICE_FILL, 0.9 * fade))
			draw_colored_polygon(PackedVector2Array([tip, c + n * w, c]), Color(ICE_LIGHT, 0.9 * fade))
			draw_line(tail, tip, Color(1, 1, 1, 0.8 * fade), 1.0, true)
	for i in SPARKLES.size():
		var sp: Vector3 = SPARKLES[i]
		var k := (t - sp.z) / 0.25
		if k <= 0.0 or k >= 1.0:
			continue
		var a := sin(k * PI)
		var p := Vector2(sp.x, sp.y)
		var r := 4.5 * a
		draw_line(p + Vector2(-r, 0), p + Vector2(r, 0), Color(1, 1, 1, a), 1.2, true)
		draw_line(p + Vector2(0, -r), p + Vector2(0, r), Color(1, 1, 1, a), 1.2, true)
		draw_circle(p, 1.4 * a, Color(0.85, 0.97, 1.0, a))


func _draw_bolt() -> void:
	# Revision 11.5: current jumping over the enemy, not a bolt from above. A small flash at the hit, then
	# thin jagged arcs between points on a circle round the hit, re-shaped every ARC_STEP s from a fixed
	# hash (no rng). A conducting hit (iron, slime) has more, brighter arcs, a wider circle, lasts longer,
	# and its spark ring (the Ring emitter) opens.
	var n_arcs := 5 if conducted else 3
	var radius := 24.0 if conducted else 20.0
	var dur := 0.4 if conducted else 0.24
	var col := bolt_color
	if age < 0.09:
		var f := 1.0 - age / 0.09
		draw_circle(Vector2.ZERO, (18.0 if conducted else 13.0), Color(col, 0.25 * f))
		draw_circle(Vector2.ZERO, lerpf(4.0, 9.0, 1.0 - f), Color(1, 1, 0.9, 0.85 * f))
	if age >= dur:
		return
	var fade := 1.0 if age < dur * 0.6 else clampf((dur - age) / (dur * 0.4), 0.0, 1.0)
	var step := int(age / ARC_STEP)
	for a in n_arcs:
		var sd := step * 7 + a * 31 + (100 if conducted else 0)
		if _hash(sd + 5) < 0.18:            # an arc sometimes skips a step: the current flickers
			continue
		var a0 := _hash(sd) * TAU
		var a1 := a0 + lerpf(1.6, 3.2, _hash(sd + 1))
		var p0 := Vector2.from_angle(a0) * radius * lerpf(0.55, 1.0, _hash(sd + 2))
		var p1 := Vector2.from_angle(a1) * radius * lerpf(0.55, 1.0, _hash(sd + 3))
		var pts := PackedVector2Array()
		var nrm := (p1 - p0).orthogonal().normalized()
		for i in ARC_SEGS + 1:
			var u := float(i) / ARC_SEGS
			var jag := 0.0 if i == 0 or i == ARC_SEGS else (_hash(sd * 13 + i) - 0.5) * 12.0
			pts.append(p0.lerp(p1, u) + nrm * jag)
		var w := 2.4 if conducted else 1.8
		draw_polyline(pts, Color(col, 0.28 * fade), w + 5.0, true)     # glow
		draw_polyline(pts, Color(col, fade), w, true)
		draw_polyline(pts, Color(1, 1, 1, 0.9 * fade), maxf(w - 1.2, 0.8), true)
		# a bright node where the current lands
		draw_circle(p1, w * 0.9, Color(1, 1, 0.85, fade))


## A fixed pseudo-random number in [0, 1) for an integer (the same on every run and machine).
static func _hash(i: int) -> float:
	var x := sin(float(i) * 12.9898 + 4.1414) * 43758.5453
	return x - floorf(x)
