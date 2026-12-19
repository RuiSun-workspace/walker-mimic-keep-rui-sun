extends Control
## A10 run 8 (CHANGE-BRIEF.md §2.6 "every card has a drawn icon", Revision 14.3, 14.5): the icon of each
## level-up card, one branch per card id in Tuning.CARDS (replaces the run-6 stand-in icons). Shapes only,
## drawn with _draw() in flat colours plus the game's dark outline; no text, no image file.
## Recorded in godot/assets/sprites/ATTRIBUTION.md.

const OUTLINE := Color("2b2b2b")
const STONE := Color("a39a8c")
const WOOD := Color("8a5a32")
const STEEL := Color("c9d0d8")
const FLETCH := Color("e05a4a")
const BOLT := Color(1.0, 0.92, 0.25)
const ICE := Color(0.6, 0.88, 1.0)
const ICE_LIGHT := Color(0.92, 0.99, 1.0)
const TARGET := Color("e8e2d0")
const CLOUD := Color("8d97a8")
const PLATE := Color("7d8794")
const BRICK := Color("b0644a")

## The card ids this script draws (test_cards checks it covers every card in Tuning.CARDS).
const DRAWN: Array[StringName] = [&"pierce", &"multishot", &"homing", &"quick_shot", &"sharp_arrows",
	&"blaze", &"wildfire", &"frost", &"brittle", &"frost_nova", &"high_voltage", &"chain_lightning", &"storm",
	&"melt", &"overload", &"repairer", &"thick_gate"]

var card_id: StringName = &"":
	set(v):
		card_id = v
		queue_redraw()


func _ready() -> void:
	custom_minimum_size = Vector2(64, 64)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c := size / 2.0
	match card_id:
		&"pierce":
			_disc(c + Vector2(-6, 0), 10.0, TARGET)
			_disc(c + Vector2(14, 0), 10.0, TARGET)
			_arrow(c + Vector2(-28, 0), c + Vector2(28, 0))
		&"multishot":
			for a in [-18.0, 0.0, 18.0]:
				var d := Vector2.from_angle(deg_to_rad(-90.0 + a))
				_arrow(c + Vector2(0, 26) , c + Vector2(0, 26) + d * 50.0)
		&"homing":
			_ring(c + Vector2(14, -14), 12.0)
			var pts := PackedVector2Array()
			for i in 9:
				var t := i / 8.0
				pts.append(c + Vector2(-26 + 30 * t, 22 - 30 * t * t))
			for i in range(0, 8, 2):
				draw_line(pts[i], pts[i + 1], OUTLINE, 2.5, true)
			_arrow(c + Vector2(-2, 2), c + Vector2(12, -12))
		&"quick_shot":
			for i in 3:
				var y := -10.0 + 10.0 * i
				draw_line(c + Vector2(-28, y), c + Vector2(-12, y), OUTLINE, 2.5, true)
			_arrow(c + Vector2(-10, 0), c + Vector2(28, 0))
		&"sharp_arrows":
			var tip := PackedVector2Array([c + Vector2(0, -26), c + Vector2(16, 10), c + Vector2(0, 2), c + Vector2(-16, 10)])
			_poly(tip, STEEL)
			draw_line(c + Vector2(0, 2), c + Vector2(0, 26), OUTLINE, 5.0, true)
			draw_line(c + Vector2(0, 2), c + Vector2(0, 26), WOOD, 3.0, true)
			draw_line(c + Vector2(-5, -12), c + Vector2(-1, -20), Color(1, 1, 1, 0.9), 2.0, true)
		&"blaze":
			FlameShape.draw(self, c + Vector2(0, 24), 20.0, 48.0)
		&"wildfire":
			_straw(c + Vector2(-18, 16))
			_straw(c + Vector2(18, 16))
			FlameShape.draw(self, c + Vector2(-18, 8), 10.0, 24.0)
			FlameShape.draw(self, c + Vector2(18, 8), 8.0, 18.0)
			draw_line(c + Vector2(-6, -6), c + Vector2(6, -6), OUTLINE, 2.5, true)
			_head(c + Vector2(6, -6), Vector2.RIGHT, 6.0)
		&"frost":
			_flake(c, 24.0, ICE)
		&"brittle":
			# A10 run 8c: a cracked ice shard with a chip breaking off
			var shard := PackedVector2Array([c + Vector2(0, -28), c + Vector2(15, -6), c + Vector2(9, 24),
				c + Vector2(-10, 24), c + Vector2(-15, -4)])
			_poly(shard, ICE)
			_poly(PackedVector2Array([c + Vector2(-2, -24), c + Vector2(7, -8), c + Vector2(-6, -2)]), ICE_LIGHT)
			draw_polyline(PackedVector2Array([c + Vector2(-3, -14), c + Vector2(3, -2), c + Vector2(-4, 8),
				c + Vector2(2, 20)]), OUTLINE, 2.5, true)
			draw_line(c + Vector2(3, -2), c + Vector2(12, 4), OUTLINE, 2.0, true)
			_poly(PackedVector2Array([c + Vector2(19, 10), c + Vector2(26, 14), c + Vector2(21, 21)]), ICE)
		&"frost_nova":
			# A10 run 8c: a small snowflake inside a ring of shards pointing outward
			draw_arc(c, 22.0, 0.0, TAU, 40, OUTLINE, 4.0, true)
			draw_arc(c, 22.0, 0.0, TAU, 40, ICE_LIGHT, 2.0, true)
			for k in 8:
				var d := Vector2.from_angle(k * TAU / 8.0)
				var side := d.orthogonal() * 4.0
				_poly(PackedVector2Array([c + d * 32.0, c + d * 22.0 + side, c + d * 22.0 - side]), ICE)
			_flake(c, 12.0, ICE)
		&"high_voltage":
			_ring(c, 26.0)
			_bolt(c, 1.0)
		&"chain_lightning":
			var a := c + Vector2(-22, 12)
			var b := c + Vector2(0, -14)
			var d := c + Vector2(22, 12)
			_zig(a, b)
			_zig(b, d)
			for p in [a, b, d]:
				_disc(p, 7.0, PLATE)
		&"storm":
			_bolt(c + Vector2(-14, 14), 0.5)
			_bolt(c + Vector2(0, 16), 0.55)
			_bolt(c + Vector2(14, 14), 0.5)
			for p in [Vector2(-14, -10), Vector2(0, -16), Vector2(14, -10), Vector2(0, -4)]:
				draw_circle(c + p, 13.0, OUTLINE)
			for p in [Vector2(-14, -10), Vector2(0, -16), Vector2(14, -10), Vector2(0, -4)]:
				draw_circle(c + p, 11.0, CLOUD)
		&"melt":
			_flake(c + Vector2(-12, -6), 15.0, ICE)
			FlameShape.draw(self, c + Vector2(12, 26), 12.0, 32.0)
		&"overload":
			FlameShape.draw(self, c + Vector2(-8, 26), 15.0, 42.0)
			_bolt(c + Vector2(10, -2), 0.7)
		&"repairer":
			_rect(Rect2(c + Vector2(-24, 8), Vector2(30, 16)), BRICK)
			# hammer: handle and head, tilted
			draw_line(c + Vector2(-4, 4), c + Vector2(18, -18), OUTLINE, 6.0, true)
			draw_line(c + Vector2(-4, 4), c + Vector2(18, -18), WOOD, 4.0, true)
			var hd := PackedVector2Array([c + Vector2(6, -26), c + Vector2(14, -34), c + Vector2(30, -18), c + Vector2(22, -10)])
			_poly(hd, STEEL)
		&"thick_gate":
			_wall(c)
			_rect(Rect2(c + Vector2(-10, -12), Vector2(20, 24)), PLATE)
			for p in [Vector2(-6, -8), Vector2(6, -8), Vector2(-6, 8), Vector2(6, 8)]:
				draw_circle(c + p, 1.8, OUTLINE)


# ---- shapes ------------------------------------------------------------------------------------------

func _rect(r: Rect2, col: Color) -> void:
	draw_rect(r.grow(2.0), OUTLINE, true)
	draw_rect(r, col, true)


func _poly(p: PackedVector2Array, col: Color) -> void:
	draw_colored_polygon(p, col)
	var ring := p.duplicate()
	ring.append(p[0])
	draw_polyline(ring, OUTLINE, 2.0, true)


func _disc(p: Vector2, r: float, col: Color) -> void:
	draw_circle(p, r + 2.0, OUTLINE)
	draw_circle(p, r, col)


func _ring(p: Vector2, r: float) -> void:
	draw_arc(p, r, 0.0, TAU, 32, OUTLINE, 3.0, true)
	draw_circle(p, r * 0.35, FLETCH)


func _head(tip: Vector2, d: Vector2, s: float) -> void:
	var side := d.orthogonal() * s * 0.7
	_poly(PackedVector2Array([tip + d * s, tip - side, tip + side]), STEEL)


## An arrow from `from` to `to`: shaft, steel head at `to`, red fletching at `from`.
func _arrow(from: Vector2, to: Vector2) -> void:
	var d := (to - from).normalized()
	draw_line(from, to - d * 4.0, OUTLINE, 5.0, true)
	draw_line(from, to - d * 4.0, WOOD, 3.0, true)
	_head(to - d * 6.0, d, 8.0)
	var side := d.orthogonal() * 5.0
	_poly(PackedVector2Array([from, from + d * 8.0 + side, from + d * 12.0, from + d * 8.0 - side]), FLETCH)


func _bolt(c: Vector2, s: float) -> void:
	var p := PackedVector2Array([Vector2(4, -26), Vector2(-12, 2), Vector2(-1, 2), Vector2(-6, 26),
		Vector2(12, -4), Vector2(1, -4), Vector2(8, -26)])
	for i in p.size():
		p[i] = c + p[i] * s
	_poly(p, BOLT)


func _zig(a: Vector2, b: Vector2) -> void:
	var pts := PackedVector2Array([a])
	var n := 4
	var side := (b - a).normalized().orthogonal() * 5.0
	for i in range(1, n):
		pts.append(a.lerp(b, float(i) / n) + side * (1.0 if i % 2 == 1 else -1.0))
	pts.append(b)
	draw_polyline(pts, OUTLINE, 5.0, true)
	draw_polyline(pts, BOLT, 3.0, true)


func _flake(c: Vector2, r: float, col: Color) -> void:
	for k in 3:
		var d := Vector2.from_angle(k * PI / 3.0 + PI / 2.0) * r
		draw_line(c - d, c + d, OUTLINE, 6.0, true)
	for k in 3:
		var d := Vector2.from_angle(k * PI / 3.0 + PI / 2.0) * r
		draw_line(c - d, c + d, col, 3.5, true)
		for sgn in [-1.0, 1.0]:
			var tip: Vector2 = c + d * sgn * 0.6
			var u: Vector2 = d.normalized() * sgn
			draw_line(tip, tip + (u.rotated(0.8)) * r * 0.3, col, 2.5, true)
			draw_line(tip, tip + (u.rotated(-0.8)) * r * 0.3, col, 2.5, true)
	draw_circle(c, r * 0.18, ICE_LIGHT)


func _straw(base: Vector2) -> void:
	_poly(PackedVector2Array([base + Vector2(-9, 8), base + Vector2(9, 8), base + Vector2(5, -10), base + Vector2(-5, -10)]),
		Color("e8c872"))


func _wall(c: Vector2) -> void:
	for row in 3:
		var shift := 0.0 if row % 2 == 0 else 9.0
		for k in 3:
			var x := -27.0 + shift + k * 18.0
			if x + 16.0 > 28.0:
				continue
			_rect(Rect2(c + Vector2(x, -22 + row * 15), Vector2(16, 12)), STONE)
