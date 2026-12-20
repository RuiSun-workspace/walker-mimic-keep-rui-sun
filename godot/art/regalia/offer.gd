extends Control
## Render above the menu shade, under the three flying cards. No focus or click handling.
const CHEST := preload("res://art/regalia/mimi.png")
const T := preload("res://art/regalia/trim.gd")
const FX := preload("res://art/siege/impact.gd")
var time := .0
var flight := .0
var mouth := Vector2(640,644)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	size = Tuning.VIEW
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta:float) -> void:
	if is_visible_in_tree():
		time += delta
		queue_redraw()
	else:
		time = 0.0


func _draw() -> void:
	# Cover the old controls and readout under the new input hints.
	for i in 24:
		var f := float(i)/23.0
		draw_rect(Rect2(0,548+4*i,1280,4),Color(.039,.084,.167,smoothstep(0,.83,f)))
		draw_rect(Rect2(0,4*i,1280,4),Color(.039,.084,.167,1.0-smoothstep(.5,1.0,f)))
	draw_rect(Rect2(0,644,1280,76),Color(.039,.084,.167))
	var glow := 1.0-flight
	for i in 17:
		draw_circle(mouth,39.0+i*(3.4+2*glow),Color(1,.65,.21,.018+.014*glow),true,-1,true)
	for i in 13:
		var u := fmod(time*(.55+.08*(i%4))+i*.28,1.0)
		var p := mouth+Vector2((49+12*(i%5))*(1 if i%2 else -1),40.0-u*(75.0+5*i))
		var w := sin(u*PI)
		FX.glint(self,p,4*w,7*w,Color(T.PALE,w))
	draw_texture_rect_region(CHEST,Rect2(mouth.x-60,mouth.y-58,120,110),Rect2(0,440,480,440))
	if glow>0.0:
		for i in 11:
			var dir := Vector2.from_angle(PI*1.5+(i-5.0)*.22)
			var p := mouth+dir*(9+110*flight)
			draw_line(p,p+dir*16.0,Color(T.GOLD,glow*.86),1.8,true)
		FX.glint(self,mouth,26*glow,15*glow,Color(T.PALE,glow))
	for x in [368,912]:
		T.line_gem(self,Vector2(x,64),73)
	# The controls sit on either side of Mimi, away from the flight path.
	for x in [319,961]:
		T.line_gem(self,Vector2(x,684),131,Color("b69362"))
