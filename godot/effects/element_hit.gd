extends Node2D
## Presentation only (A10 run 2, CHANGE-BRIEF.md Revision 2): one ice or lightning hit effect. Placed
## under World/Effects by ElementHitSpawner, one new instance per hit. On _ready it starts every
## GPUParticles2D child (each one_shot) and, for lightning, draws a zigzag bolt that fades out. It frees
## itself after `life` seconds, counted in _process, so it freezes while paused and after game over like
## the Assignment 6 effects. Never reads or writes game state.

@export var life := 0.5                    # s until queue_free; at least the longest emitter lifetime
@export var bolt := false                  # lightning: draw a bolt
@export var bolt_color := Color(1.0, 0.95, 0.45, 1.0)
@export var bolt_time := 0.18              # s the bolt stays visible
## Set by the spawner before add_child: a conducting lightning hit (iron, slime) draws a bigger,
## branched bolt and a spark ring, so it reads differently from a plain lightning hit.
var conducted := false
var age := 0.0

# A fixed zigzag (no randomness, so nothing touches an rng): x offsets per step, top to bottom.
const ZIG := [0.0, 7.0, -6.0, 9.0, -8.0, 5.0, -3.0, 0.0]
const BRANCH := [0.0, 9.0, 4.0, 14.0]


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
	if bolt and age <= bolt_time + delta:
		queue_redraw()


func _draw() -> void:
	if not bolt or age > bolt_time:
		return
	var fade := clampf(1.0 - age / bolt_time, 0.0, 1.0)
	var scale_k := 1.6 if conducted else 1.0
	var col := Color(bolt_color, bolt_color.a * fade)
	var width := (4.0 if conducted else 2.5)
	var pts := PackedVector2Array()
	var top := -70.0 * scale_k
	for i in ZIG.size():
		pts.append(Vector2(ZIG[i] * scale_k, lerpf(top, 0.0, float(i) / (ZIG.size() - 1))))
	draw_polyline(pts, Color(1, 1, 1, fade), width + 2.0, true)
	draw_polyline(pts, col, width, true)
	if conducted:
		var b := PackedVector2Array()
		var start: Vector2 = pts[3]
		for i in BRANCH.size():
			b.append(start + Vector2(BRANCH[i], 8.0 * i))
		draw_polyline(b, col, width * 0.6, true)
		var b2 := PackedVector2Array()
		for i in BRANCH.size():
			b2.append(start + Vector2(-BRANCH[i], 7.0 * i))
		draw_polyline(b2, col, width * 0.6, true)
		draw_arc(Vector2.ZERO, 24.0 * (1.0 - fade * 0.5), 0.0, TAU, 32, col, 2.0, true)
