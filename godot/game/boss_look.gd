extends Node2D
## Eight original Blender poses per boss. The actor supplies states and timers.
## All offsets are local to the drawing. Gameplay positions, radii and clips stay untouched.
@export var look: StringName = &"straw_giant"
@export var preview_frame := 0
@export var preview_burning := false
@export var preview_enraged := false
@export var preview_bulwark := false
@export var preview_frozen := false
const FX := preload("res://art/siege/impact.gd")
const SHADOW := preload("res://art/contact.svg")
const STRAW := preload("res://art/siege/straw.png")
const IRON := preload("res://art/siege/iron.png")
const SLIME := preload("res://art/siege/slime.png")
const GROUND := Vector2(0,40)
var _boss: Scarecrow
var _sheet: Texture2D
var _phase := 0.0
var _clock := 0.0
var _wall := 0.0
var _slam := 0.0
var _land := 0.0
var _prev: StringName = &"idle"
var pose := 0
var lift := 0.0
var _tilt := 0.0
var _force := 0.0
var _attacking := false
var _wet := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_boss = get_parent() as Scarecrow
	_wet = look == &"slime_mother"
	_sheet = SLIME if _wet else (IRON if look == &"iron_colossus" else STRAW)
	if _boss != null:
		if _boss is StrawGiant:
			(_boss as StrawGiant).stomped.connect(_on_stomp)
		_boss.attacking_gate.connect(_gate_tick)
	else:
		pose = clampi(preview_frame,0,7)


func _on_stomp() -> void:
	_slam = .32


func _gate_tick(_amount: float) -> void:
	var period := .94 if _wet else (1.29 if _boss is IronColossus else 1.12)
	_wall = fmod(_wall + get_physics_process_delta_time()/period, 1.0)


func _process(delta: float) -> void:
	_clock += delta
	if _boss == null:
		pose = clampi(preview_frame,0,7)
		queue_redraw()
		return
	var state: StringName = _boss.call("skill_state")
	_slam = maxf(0.0,_slam-delta)
	_land = maxf(0.0,_land-delta)
	if _prev == &"leaping" and state != _prev:
		_land = .29
	if _prev == &"charging" and state != _prev:
		_land = .18
	_prev = state
	_attacking = false
	_force = 0.0
	_tilt = 0.0
	lift = 0.0
	if state == &"stomp_windup":
		var g := _boss as StrawGiant
		_force = 1.0-clampf(g.stomp_windup_left/Tuning.GIANT_STOMP_WINDUP,0,1)
		pose = 4
		_tilt = -.055 * sin(_force*PI)
		lift = 3.0*sin(PI*_force)
	elif _slam > .0:
		pose = 5
		lift = -3.5*pow(_slam/.32,2)
	elif state == &"charge_windup":
		var b := _boss as IronColossus
		_force = 1.0-clampf(b.charge_windup_left/Tuning.COLOSSUS_CHARGE_WINDUP,0,1)
		pose = 4
		_tilt = sin(_force*39.0)*.012*_force
		lift = 2.5*_force
	elif state == &"charging":
		pose = 5
		_force = 1.0
		lift = -2.0
	elif state == &"leaping":
		var m := _boss as SlimeMother
		var t := clampf(1.0-m.leap_left/Tuning.MOTHER_LEAP_TIME,0,1)
		lift = 37.0*4.0*t*(1.0-t)
		_tilt = .095 * m.leap_dir * sin(PI*t)
		pose = 5
	elif _land > 0:
		pose = (4 if _land>.13 else 1) if _wet else 4
		lift = -2.0 * _land/.29
	elif _boss is SlimeMother and not _boss.is_frozen() and (_boss as SlimeMother).leap_every_left <= .17:
		pose = 4
	elif _boss.is_frozen():
		pose = 0
	elif _boss.at_wall:
		_attacking = true
		var u := _wall
		pose = 0 if u < .16 else (6 if u < .55 else (7 if u < .78 else 0))
		_tilt = -.042*sin(TAU*u) if _boss is IronColossus else .0
		lift = 5.0*smoothstep(.15,.40,u) - 10.0*smoothstep(.48,.56,u) + 5.0*smoothstep(.63,.81,u)
	else:
		# Heavy gait. The walk clip's four reference poses are sampled more slowly on the bosses.
		var pace := 1.48 if _wet else (1.00 if _boss is IronColossus else 1.21)
		if _boss.is_chilled():
			pace *= Tuning.CHILL_SPEED_FACTOR
		if _boss is StrawGiant and (_boss as StrawGiant).is_enraged():
			pace *= Tuning.GIANT_ENRAGE_SPEED
		_phase = fmod(_phase+delta*pace,1.0)
		pose = int(_phase*4)
		_tilt = .021 * cos(TAU*_phase)
		lift = (1.0 - cos(TAU*2.0*_phase)) * (2.6 if _wet else 1.2)
	queue_redraw()


func _draw() -> void:
	var frozen := _boss.is_frozen() if _boss != null else preview_frozen
	var burning := _boss.is_burning() if _boss != null else preview_burning
	var angry := (_boss as StrawGiant).is_enraged() if _boss is StrawGiant else preview_enraged
	var tint := Color.WHITE
	if angry:
		tint = Color(1.25,.72+.055*sin(_clock*8.0),.63)
	if burning:
		tint *= Color(1.16,.83,.61)
	if frozen:
		tint = Color(.73,1.08,1.24)
	if preview_bulwark and _boss == null:
		tint = Color(.75,.95,1.2)
	var width := (195.0 if _wet else 169.0)-maxf(0,lift)*.8
	draw_texture_rect(SHADOW,Rect2(-width*.5,23,width,30),false,Color(1,1,1,1.0-lift*.011))
	if angry or burning:
		for i in 8:
			var u := fmod(_clock*(.97+.07*(i%3)) + .137*i,1.0)
			var side := 1.0 if i%2==0 else -1.0
			var p := Vector2((65.0+10.0*sin(i*7.2+u*4))*side,25.0-145.0*u)
			draw_line(p,p+Vector2(side*3,-11),Color(1,.39,.11,sin(PI*u)*.85),3,true)
	# Keep each 3D render rigid, rotate about the feet, and separate the real shadow from the jump.
	draw_set_transform(GROUND+Vector2.UP*lift,_tilt)
	var cell := Vector2(pose%4, floori(pose/4.0)) * 512.0
	draw_texture_rect_region(_sheet,Rect2(-128,-224,256,256),Rect2(cell,Vector2(512,512)),tint)
	draw_set_transform(Vector2.ZERO)
	if _attacking:
		var hit := (_wall-.55)/.34
		if _boss is IronColossus:
			FX.strike(self,Vector2(49,40),hit,2.35,false,1)
		else:
			for side in [-1,1]:
				FX.strike(self,Vector2(side*(80 if _wet else 56),39),hit,1.75,_wet,3+side)
	if burning:
		for i in 3:
			var f := .9 + .19*sin(_clock*17.0+i*2.4)
			FlameShape.draw(self,Vector2(-53+i*53,-30-17*(i%2)),11,29*f,.92,f,sin(5*_clock+i)*.35,1.0)
