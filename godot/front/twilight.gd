extends Node2D
## A static, seeded landscape. No draws from the game's random streams.
const OUTLINE := Color("17172e")
var show_mimi := true
const MIMI := preload("res://art/regalia/mimi.png")
const WALL := preload("res://assets/sprites/keep/keep_wall.png")
const T := preload("res://art/regalia/trim.gd")
const FX := preload("res://art/siege/impact.gd")

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if show_mimi:
		add_child(preload("res://art/regalia/starlight.gd").new())

func _shape(points: Array, hex: String) -> void:
	draw_colored_polygon(PackedVector2Array(points),Color(hex))


func _spark(at: Vector2, r: float) -> void:
	draw_circle(at,r*1.4,Color("ffd47120"),true,-1,true)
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
	for i in 215:
		var p := Vector2(rng.randi_range(5,1275),rng.randi_range(0,325))
		draw_circle(p,rng.randf_range(0.55,1.65),Color("fff7dba9"))
	var moon := Vector2(122,299)
	for i in 36:
		draw_circle(moon,61+i*2.4,Color("ffcf8803"),true,-1,true)
	draw_circle(moon,61,Color("ffdd99"),true,-1,true)
	draw_circle(moon+Vector2(3,-3),57,Color("fff2bd"),true,-1,true)
	for c in [Vector2(97,333),Vector2(552,310),Vector2(396,374),Vector2(1176,301)]:
		for j in 10:
			draw_rect(Rect2(c.x+rng.randi_range(-95,47),c.y+rng.randi_range(-10,15),rng.randi_range(55,143),rng.randi_range(2,6)),Color("ffbdac55"))
	for i in 3:
		var ridge := [Vector2(0,720)]
		for x in range(0,1410,68):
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

	# Render the very same stonework as the field, lit by the sunset.
	draw_texture_rect(WALL,Rect2(0,501,1280,220),false,Color("cac6e8"))
	draw_rect(Rect2(0,501,1280,219),Color("14244d22"))
	if not show_mimi:
		return
	for i in 25:
		draw_circle(Vector2(376,431),97+i*4.2,Color("ffba5a04"),true,-1,true)
	for i in 29:
		var dx := rng.randi_range(-252,252)
		if abs(dx)>161:
			_spark(Vector2(376+dx,rng.randi_range(342,528)),rng.randf_range(2,9))
	for i in 37:
		var xx := rng.randi_range(112,644)
		if abs(xx-376)>132:
			var yy := rng.randi_range(562,583)
			_coin(Vector2(xx,yy),rng.randf_range(-.22,.22))
	draw_set_transform(Vector2(376,583),0,Vector2(1,.105))
	draw_circle(Vector2.ZERO,165,Color("101731c0"),true,-1,true)
	draw_set_transform(Vector2.ZERO)
	var sc := 3.16
	draw_texture_rect_region(MIMI,Rect2(376-60*sc,581-103*sc,120*sc,110*sc),Rect2(0,440,480,440))
	for x in [198,535,547]:
		for j in (3 if x==535 else 2):
			_coin(Vector2(x,590-j*5),0.0)
	for p in [Vector2(81,93),Vector2(679,108),Vector2(1232,70),Vector2(1223,629)]:
		_spark(p,6.0)
	T.line_gem(self,Vector2(376,61),95,T.GOLD)
	FX.glint(self,Vector2(376,61),12,17,T.PALE)


func _coin(p:Vector2,spin:float) -> void:
	draw_set_transform(p,spin,Vector2.ONE)
	T.box(self,Rect2(-10,-3,20,8),Color("bd632e"),3,Color("482236"),1)
	T.box(self,Rect2(-9,-4,18,5),Color("ffdb62"),2,Color("fbb348"),1)
	draw_line(Vector2(-6,-3),Vector2(0,-3),Color("fff7c0"),1.2,true)
	draw_set_transform(Vector2.ZERO)
