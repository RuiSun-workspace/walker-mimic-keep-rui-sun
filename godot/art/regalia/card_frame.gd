extends Control
## The gem count represents the card's actual next level and maximum.
const T := preload("res://art/regalia/trim.gd")
var tone := T.GOLD
var level := 1
var cap := 1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(364,430)

func dress(id:StringName,next:int) -> void:
	level=next
	cap=int(Tuning.CARDS[id]["max"])
	match id:
		&"blaze",&"wildfire",&"overload": tone=Color("ff9364")
		&"frost",&"frost_nova",&"brittle",&"melt": tone=Color("76d9ff")
		&"storm",&"chain_lightning",&"high_voltage": tone=Color("ffde5c")
		&"repairer",&"thick_gate": tone=T.TEAL
		_: tone=T.GOLD
	queue_redraw()

func _draw() -> void:
	var c := Vector2(182,66)
	var hot := (get_parent() as Button).has_focus()
	T.box(self,Rect2(7,7,350,size.y-14),Color.TRANSPARENT,11,Color(tone,.45),1)
	for x in [20,344]:
		for y in [20,size.y-20]:
			T.gem(self,Vector2(x,y),4.5,tone)
	for j in 7:
		draw_circle(c,46+j*3,Color(tone,.028),true,-1,true)
	draw_circle(c,44,T.INK,true,-1,true)
	draw_circle(c,42,Color("13243e").lerp(tone,.115),true,-1,true)
	draw_arc(c,42,0,TAU,64,Color(tone,.83),2,true)
	for side in [-1,1]:
		draw_line(c+Vector2(46*side,0),c+Vector2(99*side,0),Color(tone,.4),1.3,true)
		T.gem(self,c+Vector2(101*side,0),3.3,tone)
	for j in cap:
		var x := 182+(j-(cap-1)*.5)*17
		T.gem(self,Vector2(x,163),5.6,tone if j<level else Color("4a6078"))
	if hot:
		draw_line(Vector2(92,6),Vector2(272,6),T.TEAL,2,true)
