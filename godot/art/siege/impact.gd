extends RefCounted
## Drawn in local coordinates. No gameplay objects, randomness, or shared time source.
static func ring(n: CanvasItem, origin: Vector2, radii: Vector2, color: Color, width: float, a := 0.0, b := TAU, steps := 32) -> void:
	var pts := PackedVector2Array()
	for i in steps + 1:
		var t := lerpf(a, b, float(i) / steps)
		pts.append(origin + Vector2(cos(t), sin(t)) * radii)
	n.draw_polyline(pts, color, width, true)


static func glint(n: CanvasItem, p: Vector2, w: float, h: float, c: Color) -> void:
	# Vanishing sparkles can become degenerate polygons in subpixel space.
	if w < .45 or h < .45 or c.a < .01:
		return
	n.draw_colored_polygon(PackedVector2Array([p + Vector2.UP * h, p + Vector2(w*.20,-h*.2),
		p + Vector2.RIGHT * w, p + Vector2(w*.20,h*.2), p + Vector2.DOWN * h,
		p + Vector2(-w*.20,h*.2), p + Vector2.LEFT * w, p + Vector2(-w*.20,-h*.2)]), c)


static func strike(n: CanvasItem, p: Vector2, u: float, strength: float, wet: bool, salt: int) -> void:
	if u < 0.0 or u >= 1.0:
		return
	var a := 1.0 - u
	var tone := Color("79ebff") if wet else Color("ffc26c")
	var light := Color("dbffff") if wet else Color("fff7cf")
	var r := (5.0 + 20.0 * (1.0 - a*a)) * strength
	ring(n, p, Vector2(r, r*.26), Color(tone, .88*a), (1.0 + 2.0*a)*strength, 0.0, PI, 16)
	if u < .42:
		var flash := strength * (1.0 - u / .42)
		glint(n, p, 18.0*flash, 14.0*flash, Color(light,.95))
	for i in (8 if strength > 1.5 else 5):
		var angle := -.27 - 2.58 * fmod(.11 + .29*i + salt*.043, 1.0)
		var dir := Vector2.from_angle(angle)
		var move := (dir * (3.0 + (26 + 9*(i%3))*u) + Vector2.DOWN * (26.0*u*u)) * strength
		var tip := p + move
		if wet:
			n.draw_circle(tip, (1.15+i%3)*strength*a, Color(tone,a), true,-1,true)
			n.draw_circle(tip-Vector2(.45,.6), .9*strength*a, Color(light,a),true,-1,true)
		else:
			n.draw_line(tip-dir*(3.0+4*(i%2))*strength*a, tip, Color(tone,a), 2.8*a*strength, true)
			n.draw_line(tip-dir*3*strength*a, tip, Color(light,a), 1.35*a*strength, true)
