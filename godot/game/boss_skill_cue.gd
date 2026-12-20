extends Node2D
## Reads the actual cooldowns. Signals start impact, summon and split visuals only.
const FX := preload("res://art/siege/impact.gd")
const SPLASH_TIME := .30
const AMBER := Color("ffac3c")
const GOLD := Color("fff4aa")
const CYAN := Color("77eaff")
const DEEP := Color("2787de")
const PEARL := Color("ecfeff")
const CRIMSON := Color("ff5631")
var _boss: Scarecrow
var _splash := 0.0
var _was_leaping := false
var _charging := false
var _stomp := 0.0
var _stop := 0.0
var _split := 0.0
var _call := 0.0
var _clock := 0.0
var _landing := Vector2.ZERO
var _split_pos := Vector2.ZERO
var _stomp_pos := Vector2.ZERO
var _arrival := Vector2.ZERO


func _ready() -> void:
	_boss = get_parent() as Scarecrow
	if _boss == null:
		return
	_boss.summon_requested.connect(_on_summon)
	if _boss is StrawGiant:
		(_boss as StrawGiant).stomped.connect(_on_stomp)
	if _boss is SlimeMother:
		(_boss as SlimeMother).split_requested.connect(_on_split)


func _on_stomp() -> void:
	_stomp = .56
	_stomp_pos = global_position + Vector2(27,39)


func _on_split(_count: int) -> void:
	_split = .54
	_split_pos = global_position


func _on_summon(_kind: StringName, _count: int, _n: int) -> void:
	_call = .5


func _process(delta: float) -> void:
	var st := _state()
	var leaping := st == &"leaping"
	if _was_leaping and not leaping:
		_splash = SPLASH_TIME
		_landing = global_position + Vector2.DOWN*38
	if _charging and st != &"charging":
		_stop = .27
		_arrival = global_position + Vector2.DOWN*38
	_was_leaping = leaping
	_charging = st == &"charging"
	_clock += delta
	_splash = maxf(_splash - delta, 0.0)
	_stop = maxf(_stop - delta,0.0)
	_stomp = maxf(_stomp-delta,0.0)
	_split = maxf(_split-delta,0.0)
	_call = maxf(_call-delta,0.0)
	queue_redraw()


func _state() -> StringName:
	if _boss == null or not _boss.has_method("skill_state"):
		return &"idle"
	return _boss.call("skill_state")


func cue_state() -> Array[StringName]:
	var out: Array[StringName] = []
	if _boss == null:
		return out
	var st := _state()
	if st != &"idle":
		out.append(st)
	if _boss is StrawGiant and (_boss as StrawGiant).is_enraged():
		out.append(&"enraged")
	if _boss is IronColossus and (_boss as IronColossus).is_bulwark_up():
		out.append(&"bulwark")
	if _splash > 0.0:
		out.append(&"splash")
	return out


func _draw() -> void:
	if _boss == null:
		return
	if _boss is StrawGiant:
		_harvest(_boss as StrawGiant)
	elif _boss is IronColossus:
		_forge(_boss as IronColossus)
	elif _boss is SlimeMother:
		_tide(_boss as SlimeMother)
	if _call > 0:
		var tone := GOLD if _boss is StrawGiant else (CYAN if _boss is SlimeMother else AMBER)
		var u := 1.0-_call/.5
		for i in 7:
			var p := Vector2.from_angle(PI + (i+.5)*PI/7.0)
			FX.glint(self,Vector2(0,-58)+p*(83.0+55*u),6,11*sin(u*PI),Color(tone,sin(u*PI)))


func _harvest(g: StrawGiant) -> void:
	if g.stomp_windup_left > 0:
		var t := 1.0-clampf(g.stomp_windup_left/Tuning.GIANT_STOMP_WINDUP,0.0,1.0)
		var center := Vector2(27,39)
		var r := lerpf(113,32,t*t)
		var hue := Color("f3c273") if g.is_burning() else AMBER.lerp(CRIMSON,t)
		FX.ring(self,center,Vector2(r,r*.30),Color("743125a8"),6)
		FX.ring(self,center,Vector2(r,r*.30),hue,3)
		for j in 10:
			var a := TAU*j/10.0+t*1.8
			var d := Vector2(cos(a),.32*sin(a))
			draw_line(center+d*(r+4),center+d*(r+14),GOLD,2.8,true)
		# Falling chevrons identify the raised boot before touchdown.
		var p := center+Vector2.UP*lerpf(19,10,t)
		draw_polyline(PackedVector2Array([p+Vector2(-8,-5),p,p+Vector2(8,-5)]),GOLD,3,true)
	if _stomp > 0:
		var u := 1.0-_stomp/.56
		var p := to_local(_stomp_pos)
		var size := 30.0+132.0*(1.0-pow(1.0-u,2))
		FX.ring(self,p,Vector2(size,.3*size),Color("7c3c2a",.72*(1.0-u)),8.0*(1.0-u))
		FX.ring(self,p,Vector2(size,.30*size),Color(GOLD,1.0-u),4.0*(1.0-u))
		for i in 12:
			var d := Vector2.from_angle(TAU*i/12.0)
			d.y *= .38
			var end := p+d*size*.74
			var joint := p+d*size*.48+Vector2(-6,2)
			draw_polyline(PackedVector2Array([p+d*24,joint,end]),Color("6e3422",.88*(1.0-u)),3.0*(1.0-u),true)
		FX.strike(self,p,u,2.5,false,5)
	if g.is_enraged():
		for i in [-1,1]:
			for j in 2:
				var k := fmod(_clock*1.55+.5*j,1.0)
				var c := Vector2(i*(80.0+10*k),-38.0-65*k)
				var pts := PackedVector2Array([c+Vector2(-7,7),c+Vector2(0,-2),c+Vector2(7,7)])
				draw_polyline(pts,Color(CRIMSON,.95*sin(k*PI)),4.0,true)


func _forge(b: IronColossus) -> void:
	if b.charge_windup_left > 0.0:
		var t := 1.0-clampf(b.charge_windup_left/Tuning.COLOSSUS_CHARGE_WINDUP,0,1)
		var core := Vector2(-3.5,-26-2.5*t)
		var current := CYAN if b.is_chilled() else AMBER
		for j in 5:
			draw_circle(core, 12.0+(4-j)*6*t,Color(current,.08+t*.045),true,-1,true)
		FX.glint(self,core,11+t*34,9+18*t,Color(GOLD,.5+.48*t))
		for i in 12:
			var unit := Vector2.from_angle(TAU*i/12.0+2.5*t)
			var d := 16.0+43.0*fmod(3.0*(1.0-t)+i*.43,1.0)
			draw_line(core+unit*d,core+unit*(d+6.0),Color(current,.8),2.0,true)
		if not b.at_wall:
			for j in 3:
				var y := 49 + 15*j + 7*t
				draw_polyline(PackedVector2Array([Vector2(-20,y-7),Vector2(0,y),Vector2(20,y-7)]),Color(current,.42+t*.52),4,true)
	if b.charge_left > 0:
		var t := 1.0-clampf(b.charge_left/Tuning.COLOSSUS_CHARGE_TIME,0,1)
		FX.glint(self,Vector2(5,-30),26,19,GOLD)
		for side in [-1,1]:
			for j in 4:
				var v := fmod(t*2.7+j*.27,1.0)
				var p := Vector2(side*(90+5*j),20-164*v)
				draw_line(p,p+Vector2(0,-18-24*v),Color(AMBER,.84*(1-v)),4.5,true)
				draw_line(p,p+Vector2(0,-16-20*v),Color(GOLD,1-v),2,true)
		if b.at_wall:
			FX.strike(self,Vector2(0,41),fmod(t*1.4,1.0),2.15,false,2)
	if _stop>0:
		var t := 1.0-_stop/.27
		for side in [-1,1]:
			FX.strike(self,to_local(_arrival)+Vector2(side*38,0),t,1.5,false,side+1)
	if b.is_bulwark_up():
		_barrier(b.bulwark_left)


func _barrier(left: float) -> void:
	var progress := minf(smoothstep(0,.20,Tuning.COLOSSUS_BULWARK_TIME-left),smoothstep(0,.18,left))
	var y := 31.0 + sin(_clock*5.0)*2.0
	for j in 7:
		var x := (j-3)*30.0*progress
		var at := Vector2(x,y-.0035*x*x)
		var span := 14.6*progress
		var points := PackedVector2Array([at+Vector2(0,-28),at+Vector2(span,-21),at+Vector2(span,0),at+Vector2(0,10),at+Vector2(-span,0),at+Vector2(-span,-21)])
		if progress>.01:
			draw_colored_polygon(points,Color(DEEP,.38*progress))
			points.append(points[0])
			draw_polyline(points,Color(CYAN,.85*progress),2,true)
			draw_line(points[2],points[3],Color(PEARL,progress),2.5,true)
			draw_line(points[3],points[4],Color(PEARL,progress),2.5,true)
	FX.glint(self,Vector2(0,y-9),10*progress,16*progress,PEARL)


func _tide(m: SlimeMother) -> void:
	if m.leap_left > 0:
		var t := 1.0-clampf(m.leap_left/Tuning.MOTHER_LEAP_TIME,0,1)
		for i in 6:
			var u := fmod(t*2.2+i*.37,1.0)
			var p := Vector2(-m.leap_dir*(66+50*u),-24.0-i*13-29*sin(PI*t))
			draw_line(p,p-Vector2(m.leap_dir*(29.0-18*u),0),Color(CYAN,1-u),4,true)
			draw_circle(p,3.6*(1-u),PEARL,true,-1,true)
	if _splash>0:
		var u := 1.0-_splash/SPLASH_TIME
		var p := to_local(_landing)
		var size := 81.0+70*u
		FX.ring(self,p,Vector2(size,.23*size),Color(CYAN,1-u),6*(1-u))
		FX.ring(self,p,Vector2(size,.23*size),Color(PEARL,1-u),2*(1-u))
		for side in [-1,1]:
			FX.strike(self,p+Vector2(side*84,0),u,1.96,true,side+2)
	if _split > 0:
		var u := 1.0-_split/.54
		var alpha := 1.0-u
		for side in [-1,1]:
			var start := to_local(_split_pos)+Vector2(29*side,9)
			var tip := start+Vector2(68*side*sqrt(u),-53.0*sin(PI*u))
			for i in 5:
				var end := tip + Vector2(15*side*i*u, (i-2)*30*u)
				var radius := (8.0-i)*alpha
				draw_circle(end,radius,Color(CYAN,alpha),true,-1,true)
				draw_circle(end-Vector2.ONE*radius*.3,radius*.35,Color(PEARL,alpha),true,-1,true)
			FX.glint(self,tip,8.0*alpha,19.0*alpha,PEARL)
