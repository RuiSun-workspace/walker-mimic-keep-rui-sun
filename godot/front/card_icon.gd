extends Control
## A10 run 6: the STAND-IN icon of a stand-in level-up card (CHANGE-BRIEF.md §2.6 "every card has a drawn
## icon"; Revision 7.3). Shapes only, drawn with _draw() in flat colours plus a dark outline; no text, no
## PNG. Rui designs the real cards and icons (§13 T2). Recorded in godot/assets/sprites/ATTRIBUTION.md.

const OUTLINE := Color("2b2b2b")
const GREEN := Color("5cc463")
const STONE := Color("a39a8c")
const STONE_DARK := Color("6f675c")
const SAND := Color("e8c872")
const GLASS := Color("cfe6f0")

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
		&"mend":
			_cross(c, 1.0)
		&"mend_2":
			_cross(c + Vector2(-9, 0), 0.8)
			_cross(c + Vector2(11, 0), 0.8)
		&"breather":
			_hourglass(c)
		&"thick_gate":
			_wall(c)


func _rect(r: Rect2, col: Color) -> void:
	draw_rect(r.grow(2.0), OUTLINE, true)
	draw_rect(r, col, true)


func _cross(c: Vector2, s: float) -> void:
	_rect(Rect2(c + Vector2(-8, -22) * s, Vector2(16, 44) * s), GREEN)
	_rect(Rect2(c + Vector2(-22, -8) * s, Vector2(44, 16) * s), GREEN)
	draw_rect(Rect2(c + Vector2(-8, -8) * s, Vector2(16, 16) * s), GREEN, true)


func _hourglass(c: Vector2) -> void:
	_rect(Rect2(c + Vector2(-18, -26), Vector2(36, 6)), STONE_DARK)
	_rect(Rect2(c + Vector2(-18, 20), Vector2(36, 6)), STONE_DARK)
	var top := PackedVector2Array([c + Vector2(-14, -20), c + Vector2(14, -20), c])
	var bottom := PackedVector2Array([c, c + Vector2(14, 20), c + Vector2(-14, 20)])
	for tri in [top, bottom]:
		var ring: PackedVector2Array = tri.duplicate()
		ring.append(tri[0])
		draw_colored_polygon(tri, GLASS)
		draw_polyline(ring, OUTLINE, 2.0)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 20), c + Vector2(8, 20), c + Vector2(0, 10)]), SAND)


func _wall(c: Vector2) -> void:
	for row in 3:
		var shift := 0.0 if row % 2 == 0 else 9.0
		for k in 3:
			var x := -27.0 + shift + k * 18.0
			if x + 16.0 > 28.0:
				continue
			_rect(Rect2(c + Vector2(x, -22 + row * 15), Vector2(16, 12)), STONE)
