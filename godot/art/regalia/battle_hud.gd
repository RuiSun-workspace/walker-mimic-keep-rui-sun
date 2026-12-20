extends Control
## A compact head-up display. Labels carry all text. The original Status label provides
## the complete readable sentence for assistive technology, alongside the formatted values.
const T := preload("res://art/regalia/trim.gd")
const UI := preload("res://front/keep_ui.gd")
var hp: Label
var mode: Label
var clock_value: Label
var count: Label
var gate := 1.0
var _previous := 1.0
var _flash := 0.0

func caption(rect:Rect2,txt:String,px:int,c:Color) -> Label:
	var l := UI.caption(self,rect,txt,px,c)
	return l


func setup() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Tuning.VIEW
	# Items are grouped by what changes together, with the gate health immediately over its bar.
	var g := caption(Rect2(84,19,74,27),"Gate",19,T.GOLD)
	g.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hp = caption(Rect2(155,19,129,27),"",19,T.CREAM)
	hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mode = caption(Rect2(300,16,124,23),"",15,T.GOLD)
	clock_value = caption(Rect2(332,36,86,27),"",17,T.CREAM)
	count = caption(Rect2(461,36,54,27),"",18,T.CREAM)
	caption(Rect2(431,16,80,23),"Kills",15,T.GOLD)
	for field in [[49,45,"A / D"],[182,63,"Space"],[381,65,"Esc / P"]]:
		caption(Rect2(field[0],641,field[1],27),field[2],15,T.INK)
	caption(Rect2(250,640,114,32),"Switch arrow",17,T.CREAM)
	caption(Rect2(450,640,56,32),"Pause",17,T.CREAM)
	caption(Rect2(887,631,124,29),"Mark target",17,T.CREAM)
	caption(Rect2(1072,631,125,29),"Clear mark",17,T.CREAM)
	caption(Rect2(766,656,488,24),"Without a mark, aim follows the nearest enemy.",15,UI.SOFT)


func update_state(game:Game, timer:String, delta:float) -> void:
	gate = clampf(game.gate_hp/Tuning.GATE_HP,0.0,1.0)
	if gate < _previous:
		_flash = .18
	_previous = gate
	_flash = maxf(0.0,_flash-delta)
	hp.text = "%d / %d" % [ceili(game.gate_hp),int(Tuning.GATE_HP)]
	mode.text = game.mode_name()
	clock_value.text = timer
	count.text = str(game.kills)
	queue_redraw()


func _draw() -> void:
	T.plate(self,Rect2(21,13,499,55),13)
	T.crest(self,Vector2(45,40),29)
	for x in [297,425]:
		draw_line(Vector2(x,23),Vector2(x,57),T.RIM,1.5,true)
		T.gem(self,Vector2(x,40),2.6,T.GOLD)
	var tint := T.TEAL if gate > .5 else (T.GOLD if gate > .25 else Color("ff6855"))
	T.meter(self,Rect2(84,48,199,9),gate,tint.lerp(Color.WHITE,_flash*1.0),10)
	T.clock(self,Vector2(322,50))
	T.skull(self,Vector2(451,50))
	for x in [26,765]:
		T.plate(self,Rect2(x,627,489,57),12)
	for slot in [[49,45],[182,63],[381,65]]:
		T.key(self,Rect2(slot[0],642,slot[1],28))
	T.mouse(self,Vector2(882,645),true)
	T.mouse(self,Vector2(1067,645),false)
	T.gem(self,Vector2(1033,646),3.2,T.GOLD)
