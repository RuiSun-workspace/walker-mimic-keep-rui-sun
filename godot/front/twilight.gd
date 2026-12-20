extends Node2D
## A static, seeded landscape. No draws from the game's random streams.
const OUTLINE := Color("17172e")
var show_mimi := true

func _shape(points: Array, hex: String) -> void:
	draw_colored_polygon(PackedVector2Array(points),Color(hex))


func _spark(at: Vector2, r: float) -> void:
	draw_circle(at,r*1.4,Color("ffd47120"))
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(at + Vector2.from_angle(i*PI/4.0)*(r if i%2 == 0 else r*0.29))
	draw_colored_polygon(pts,Color("ffe89f"))


func _tower(x: float, y: float, w: float, col: String) -> void:
	draw_rect(Rect2(x-w,y,w*2,570-y),Color(col))
	_shape([Vector2(x-w*1.3,y+1),Vector2(x,y-w*3),Vector2(x+w*1.3,y+1)],col)
	draw_line(Vector2(x,y-w*3),Vector2(x,y-w*4),Color(col),2)
	_shape([Vector2(x,y-w*4),Vector2(x+w*1.7,y-w*3.7),Vector2(x,y-w*3.4)],"ef856c")
	for j in 2:
		draw_rect(Rect2(x-w*0.4+j*w*0.65,y+11,4,9),Color("ffd589"))


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7270
	for y in range(0,720,2):
		var col := Color("101838").lerp(Color("48538d"),minf(y/320.0,1.0))
		col = col.lerp(Color("fb9b80"),clampf((y-260.0)/210.0,0,1))
		draw_rect(Rect2(0,y,1280,2),col)
	for i in 155:
		var p := Vector2(rng.randi_range(5,1275),rng.randi_range(0,325))
		draw_circle(p,rng.randf_range(0.55,1.65),Color("fff7dba9"))
	var moon := Vector2(122,299)
	for i in 6:
		draw_circle(moon,62+i*14,Color("ffcf8810"))
	draw_circle(moon,61,Color("ffdd99"))
	draw_circle(moon+Vector2(3,-3),57,Color("fff2bd"))
	for c in [Vector2(97,333),Vector2(552,310),Vector2(396,374),Vector2(1176,301)]:
		for j in 10:
			draw_rect(Rect2(c.x+rng.randi_range(-95,47),c.y+rng.randi_range(-10,15),rng.randi_range(55,143),rng.randi_range(2,6)),Color("ffbdac55"))
	for i in 3:
		var ridge := [Vector2(0,720)]
		for x in range(0,1410,94):
			ridge.append(Vector2(x,rng.randi_range(338,429)+i*51))
		ridge.append(Vector2(1410,720))
		_shape(ridge,["746290","504e80","353964"][i])
	for t in [[549,432,17],[589,399,26],[632,430,21],[664,412,16],[681,444,11],[198,465,14]]:
		_tower(t[0],t[1],t[2],"30345b")
	for i in 2:
		var color: String = ["253359","172643"][i]
		for x in range(-18,1320,22+i*11):
			var h := rng.randf_range(48,163) + maxf(0,110-x)
			var base := Vector2(x,565+i*45)
			for j in 3:
				var w := h*(0.12+j*0.044)
				var p := base-Vector2(0,h*(1.0-j*0.22))
				_shape([p,p+Vector2(w,h*0.55),p+Vector2(-w,h*0.55)],color)
	draw_rect(Rect2(0,559,1280,161),Color("15213c"))
	for i in 18:
		var x := i*78-16
		draw_rect(Rect2(x,513,52,57),Color("344466"))
		draw_rect(Rect2(x-2,509,56,6),Color("8290ae"))
		draw_rect(Rect2(x+40,515,12,48),Color("243454"))
	for j in 3:
		for i in 14:
			draw_rect(Rect2(i*108-54*(j%2),620+36*j,105,33),Color("263652"))
	draw_rect(Rect2(0,566,1280,48),Color("566482"))
	draw_rect(Rect2(0,566,1280,5),Color("a2acc1"))
	draw_rect(Rect2(0,602,1280,12),Color("354567"))
	for x in [102,596,1170]:
		var b := Vector2(x,615)
		_shape([b,b+Vector2(68,0),b+Vector2(68,72),b+Vector2(34,91),b+Vector2(0,72)],"a5364b")
		draw_rect(Rect2(x,615,68,6),Color("df9670"))
		_spark(b+Vector2(34,40),16)
	if show_mimi:
		for i in 6:
			draw_circle(Vector2(376,449),104+i*16,Color("ffba5a0d"))
		draw_set_transform(Vector2(376,586),0,Vector2(1,0.12))
		draw_circle(Vector2.ZERO,148,Color("101731aa"))
		draw_set_transform(Vector2.ZERO)
		_mimic()
		for i in 35:
			var dx := rng.randi_range(-196,196)
			if abs(dx)>118:
				_spark(Vector2(376+dx,rng.randi_range(342,551)),rng.randf_range(3,11))
		for i in 30:
			var x := rng.randi_range(183,561)
			if abs(x-376)<107:continue
			var y := rng.randi_range(570,593)
			draw_rect(Rect2(x,y,16,7),Color("a35834"))
			draw_rect(Rect2(x,y,16,4),Color("ffd364"))
	for p in [Vector2(83,93),Vector2(331,68),Vector2(376,54),Vector2(421,68),Vector2(689,190),Vector2(1217,91)]:
		_spark(p,13 if p.x==376 else 6)


# Enlarged title illustration of the project's small open chest.
func _block(x: int, y: int, w: int, h: int, tint: String, r := 5, width := 3) -> void:
	var box := preload("res://front/keep_ui.gd").style(Color(tint),OUTLINE,r,width)
	draw_style_box(box,Rect2(x,y,w,h))


func _mimic() -> void:
	_block(262,322,228,265,"9b4636",14,6)
	_block(272,346,208,182,"4a2035",12)
	_block(280,361,192,145,"2e1933",9,0)
	for j in 4:
		var p := Vector2(289+48*j,459+absf(1.5-j)*7)
		draw_circle(p,31,Color("8e3548"))
	draw_rect(Rect2(284,461,182,51),Color("8e3548"))
	for j in 7:
		var x := 279+j*28
		var h := 43 if j in [0,6] else (32 if j%2 else 25)
		for side in [1,-1]:
			var y := 353 if side==1 else 511
			var pts := PackedVector2Array([Vector2(x,y),Vector2(x+27,y),Vector2(x+13,y+side*h),Vector2(x,y)])
			draw_colored_polygon(pts,Color("ffefc6"))
			draw_polyline(pts,OUTLINE,3,true)
			_shape([Vector2(x+19,y+side*3),Vector2(x+24,y+side*3),Vector2(x+13,y+side*(h-4))],"e0b3a0")
	for y in [307,507]:
		_block(253,y,246,54 if y==307 else 76,"bb6036",10,5)
		_block(261,y+6,230,9,"ed9950",3,0)
		_block(263,y+31,226,5,"8a3a2f",2,0)
		_block(251,y+41 if y==307 else y+58,250,17,"ffbf51",5,3)
	for x in [258,461]:
		_block(x,303,33,284,"da8642",7,4)
		_block(x+6,311,11,269,"ffcf68",4,0)
		for y in [324,389,476,552]:
			draw_circle(Vector2(x+16,y),6,OUTLINE)
			draw_circle(Vector2(x+16,y-1),4,Color("ffe5a1"))
	_block(351,531,50,45,"ffd16e",8,4)
	draw_circle(Vector2(376,548),7,OUTLINE)
	draw_rect(Rect2(373,549,6,13),OUTLINE)
	_block(320,468,116,58,"ee6475",28,4)
	_block(364,474,5,23,"bf4360",3,0)
	_block(389,478,28,8,"ffa4a1",4,0)
	for x in [329,423]:
		var eye := Vector2(x,307)
		draw_circle(eye,36,OUTLINE)
		draw_circle(eye,31,Color("efd4ae"))
		draw_circle(eye-Vector2(0,4),27,Color("fff8e5"))
		var pupil := eye+Vector2(5,-5)
		draw_circle(pupil,17,OUTLINE)
		draw_circle(pupil+Vector2(4,-6),6,Color.WHITE)
		draw_circle(pupil+Vector2(-7,5),3,Color.WHITE)
	_spark(Vector2(274,343),14)
	_spark(Vector2(475,536),9)
