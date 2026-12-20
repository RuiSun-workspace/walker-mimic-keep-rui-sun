extends RefCounted
## Shared enamel, brass fittings and symbols. Screen-space pixels at 1280 x 720.
const UI := preload("res://front/keep_ui.gd")
const INK := Color("0c1428")
const NIGHT := Color("13233b")
const RIM := Color("46617b")
const EDGE := Color("bd8242")
const GOLD := Color("ffd37e")
const PALE := Color("fff0bb")
const TEAL := Color("56efdb")
const CREAM := Color("fff6df")

static func box(n: CanvasItem, rect: Rect2, fill: Color, radius: int, edge := Color.TRANSPARENT, line := 0) -> void:
	if rect.size.x < .6 or rect.size.y < .6:
		return
	n.draw_style_box(UI.style(fill,edge,radius,line),rect)


static func plate(n: CanvasItem, rect: Rect2, radius := 13) -> void:
	box(n, Rect2(rect.position+Vector2(0,4),rect.size).grow(2),Color("08112068"), radius+1)
	box(n,rect.grow(1),INK,radius+1)
	box(n,rect,Color("162740f5"),radius,Color("b88649"),2)
	box(n,rect.grow(-3),Color.TRANSPARENT,radius-3,Color("425b70"),1)
	n.draw_line(rect.position+Vector2(radius,1),Vector2(rect.end.x-radius,rect.position.y+1),Color("ffe59b"),1,true)


static func gem(n: CanvasItem,p: Vector2,w: float,c: Color) -> void:
	var x := Vector2(w,0)
	var y := Vector2(0,w*1.15)
	n.draw_colored_polygon(PackedVector2Array([p-y,p+x,p+y,p-x]),c.darkened(.18))
	n.draw_colored_polygon(PackedVector2Array([p-y,p+x,p,p-x]),c.lightened(.23))
	n.draw_line(p-x,p-y,c.lightened(.55),1,true)


static func line_gem(n: CanvasItem,center: Vector2,length: float, tone := GOLD) -> void:
	for dir in [-1,1]:
		n.draw_line(center+Vector2(7*dir,0),center+Vector2(length*dir,0),Color(tone,.47),1,true)
		n.draw_circle(center+Vector2(length*dir,0),1.8,tone,true,-1,true)
	gem(n,center,3.8,tone)


static func meter(n: CanvasItem, r: Rect2, fraction: float, hue: Color, cuts := 0) -> void:
	box(n,r.grow(2),INK,5,Color("3b5368"),1)
	box(n,r.grow(1),Color("0a1728"),4)
	var w := r.size.x*clampf(fraction,0,1)
	if w>.45:
		box(n,Rect2(r.position,Vector2(w,r.size.y)),hue.darkened(.30),4)
		box(n,Rect2(r.position,Vector2(w,r.size.y-2)),hue,3)
		if w > 5:
			n.draw_line(r.position+Vector2(2,1),r.position+Vector2(w-2,1),hue.lightened(.52),1.25,true)
	if cuts>1:
		for j in range(1,cuts):
			var p := r.position+Vector2(roundf(r.size.x*float(j)/cuts),0)
			n.draw_line(p,p+Vector2.DOWN*r.size.y,Color("09132666"),1.6)


static func crest(n: CanvasItem, p: Vector2, sz: float) -> void:
	for i in 4:
		var s := sz * float([1.0,.93,.82,.76][i])
		var a := PackedVector2Array()
		for pt:Vector2 in [Vector2(-.94,-.59),Vector2(0,-.98),Vector2(.94,-.59),Vector2(.84,.27),Vector2(.53,.69),Vector2(0,1.05),Vector2(-.53,.69),Vector2(-.84,.27)]:
			a.append(p+pt*s)
		n.draw_colored_polygon(a,[INK,GOLD,Color("9c532a"),Color("157687")][i])
	n.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*sz*.738,p+Vector2(sz*.67,-sz*.43),p+Vector2(sz*.59,sz*.21),p+Vector2(sz*.36,sz*.47),p+Vector2.DOWN*.78*sz]),Color("15516d"))
	n.draw_rect(Rect2(p+Vector2(-10,-6),Vector2(20,14)),CREAM)
	for x in [-10,-2,6]:
		n.draw_rect(Rect2(p+Vector2(x,-10),Vector2(4,6)),PALE)
	n.draw_circle(p+Vector2(0,2),3.5,NIGHT,true,-1,true)
	n.draw_rect(Rect2(p+Vector2(-3.5,2),Vector2(7,7)),NIGHT)
	for x in [-8,6]:
		n.draw_rect(Rect2(p+Vector2(x,-3),Vector2(2,4)),Color("bb7b44"))


static func clock(n: CanvasItem,p: Vector2) -> void:
	n.draw_circle(p,9,Color("fbd584"),false,2,true)
	n.draw_polyline(PackedVector2Array([p+Vector2(0,-5.3),p,p+Vector2(4,2.8)]),CREAM,1.8,true)
	n.draw_circle(p,1.55,CREAM,true,-1,true)


static func skull(n: CanvasItem,p: Vector2) -> void:
	n.draw_circle(p-Vector2(0,2),9.0,CREAM,true,-1,true)
	box(n,Rect2(p+Vector2(-5,3),Vector2(10,6)),CREAM,2)
	for side in [-1,1]:
		n.draw_circle(p+Vector2(side*3.8,-1.1),2.5,NIGHT,true,-1,true)
		n.draw_line(p+Vector2(side*1.8,6),p+Vector2(side*1.8,10),NIGHT,1.3,true)
	n.draw_circle(p+Vector2(0,3),1.3,NIGHT,true,-1,true)


static func key(n:CanvasItem,r:Rect2) -> void:
	box(n,r.grow(1),INK,6)
	box(n,r,Color("a96436"),6)
	box(n,Rect2(r.position,r.size-Vector2(0,3)),Color("ffd688"),6,Color("fff0b2"),1)


static func mouse(n: CanvasItem,p: Vector2,left: bool) -> void:
	box(n,Rect2(p-Vector2(9,12),Vector2(18,24)),Color("364d69"),9,Color("e5eff8"),2)
	var cut := UI.style(GOLD,INK,0,0)
	cut.corner_radius_top_left = 7 if left else 0
	cut.corner_radius_top_right = 0 if left else 7
	n.draw_style_box(cut,Rect2(p+Vector2(-7.5 if left else .75,-10),Vector2(6.75,9)))
	n.draw_line(p+Vector2(0,-12),p,INK,1.6)
	n.draw_line(p+Vector2(-8,0),p+Vector2(8,0),INK,1.6)
