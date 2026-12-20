extends Control
## A10 run 7 (CHANGE-BRIEF.md §2.7, Revision 9.2, Revision 10.1): the element disk, replacing the run-1
## HUD/Element label. The three element icons sit at the corners of a triangle on a round disk; the
## current element is at the top, and the disk turns 120° per Space press (a 0.2 s Tween).
## Presentation only: reads game.archer.current_element and game.elapsed; writes nothing but its own
## drawing state (shown_element, angle, target_angle) and its accessibility_name. It draws shapes only,
## never text; the key hint is the child Label "Key".
## Fast presses: the shown element and the accessibility name change on the frame the element changes;
## a running turn is replaced by one from the current angle to the new target, so the picture is never
## more than TURN_TIME behind the last press. A restart (elapsed goes back) snaps to fire with no turn.

const TRIM := preload("res://art/regalia/trim.gd")
const COMPASS := preload("res://art/regalia/dial.png")
const COINS := preload("res://art/regalia/tokens.png")
const NAMES := {&"fire": "Fire", &"lightning": "Lightning", &"ice": "Ice"}
const TURN_TIME := 0.2                      # s per turn (any number of queued steps)
const STEP := TAU / 3.0
const RADIUS := 58.5                        # disk radius, px
const SLOT_R := 29.0                        # icon centres from the disk centre
const CENTRE := Vector2(66, 62)             # in this control's 132 x 150 box
const BACK := Color(0.11, 0.13, 0.2, 0.86)
const RIM_DARK := Color(0.05, 0.05, 0.08, 0.9)
const OUTLINE := Color(0.08, 0.07, 0.1, 1.0)

@export var game_path: NodePath = ^"../.."

## Read-only for everyone else.
var shown_element: StringName = &"fire"
var angle := 0.0                            # current disk rotation, radians
var target_angle := 0.0
var _tween: Tween = null
var _last_elapsed := 0.0

@onready var game: Game = get_node(game_path)


## Main's @onready `archer` is set after this child's _ready, so the archer is first read in _process;
## until then the disk shows fire, where every run starts.
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_snap(Tuning.ELEMENTS[0])
	var key := get_node_or_null("Key") as Label
	if key != null:
		key.position = Vector2(31,118)
		key.size = Vector2(70,25)
		key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key.add_theme_color_override("font_color",TRIM.INK)
		key.add_theme_constant_override("outline_size",0)
		key.set("accessibility_name", "Space switches the arrow element")
	queue_redraw()


func _process(_delta: float) -> void:
	if game.archer == null:
		return
	var e: StringName = game.archer.current_element
	var restarted := game.elapsed < _last_elapsed
	_last_elapsed = game.elapsed
	if e != shown_element:
		if restarted:
			_snap(e)
		else:
			var from := Tuning.ELEMENTS.find(shown_element)
			var to := Tuning.ELEMENTS.find(e)
			var steps := posmod(to - from, Tuning.ELEMENTS.size())
			shown_element = e
			_name_it()
			_turn(steps)
	queue_redraw()


## The colour the rim (and the top slot's glow) is drawn in: the shown element's colour.
func rim_color() -> Color:
	return Tuning.ELEMENT_COLORS[shown_element]


func is_turning() -> bool:
	return _tween != null and _tween.is_valid() and _tween.is_running()


func _name_it() -> void:
	set("accessibility_name", "Arrow element: %s" % NAMES[shown_element])


func _snap(e: StringName) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	shown_element = e
	angle = -Tuning.ELEMENTS.find(e) * STEP
	target_angle = angle
	_name_it()


func _turn(steps: int) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	target_angle -= steps * STEP
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "angle", target_angle, TURN_TIME)
	_tween.finished.connect(_settle)


## After a turn: the angle is reduced to the exact resting angle of the shown element.
func _settle() -> void:
	angle = -Tuning.ELEMENTS.find(shown_element) * STEP
	target_angle = angle
	_tween = null


# ---- drawing --------------------------------------------------------------------------------------

func _draw() -> void:
	var col := rim_color()
	var top := CENTRE-Vector2(0,SLOT_R)
	draw_circle(CENTRE+Vector2(0,4),RADIUS+2,Color("06132970"),true,-1,true)
	draw_texture_rect(COMPASS,Rect2(CENTRE-Vector2(64,64),Vector2(128,128)),false)
	# Keep the top aperture and colour index fixed as the three coins travel under it.
	draw_arc(CENTRE,48.5,-2.33,-.81,40,col,2,true)
	for side in [-1,1]:
		var pts := PackedVector2Array()
		for j in 3:
			var a: float = -PI/2 + side*(.97+.14*j)
			pts.append(CENTRE+Vector2.from_angle(a)*45)
		draw_polyline(pts,Color(col,.78),1.8,true)
	var idx := Tuning.ELEMENTS.find(shown_element)
	for k in 3:
		# Draw the selected element last and leave the pictograms upright.
		var i := (idx+k+1)%3
		var a := -PI/2 + i*STEP + angle
		var focus := 1.0-clampf(absf(angle_difference(a,-PI/2))/STEP,0,1)
		var p := CENTRE+Vector2.from_angle(a)*SLOT_R
		var d := lerpf(35.5,50.0,focus)
		draw_circle(p+Vector2(0,1),d*.5+1.2,TRIM.INK,true,-1,true)
		if i==idx:
			draw_arc(p,d*.5+.7,0,TAU,52,Color(TRIM.PALE,.98),2,true)
			draw_arc(p,d*.5+2,0,TAU,52,col,1.7,true)
		var brightness := lerpf(.80,1.0,focus)
		draw_texture_rect_region(COINS,Rect2(p-Vector2.ONE*d*.5,Vector2.ONE*d),Rect2(i*256,0,256,256),Color(brightness,brightness,brightness,1))
	var tip := top-Vector2(0,23.5)
	var marker := PackedVector2Array([tip+Vector2(-10,-11),tip+Vector2(10,-11),tip])
	draw_colored_polygon(marker,TRIM.GOLD)
	marker.append(marker[0])
	draw_polyline(marker,TRIM.INK,2,true)
	draw_line(tip+Vector2(-7,-9),tip+Vector2(7,-9),TRIM.PALE,1.5,true)
	TRIM.key(self,Rect2(31,118,70,27))


## One element icon, about 20 px tall at s = 1. Static so other drawn UI can reuse it.
static func draw_icon(ci: CanvasItem, e: StringName, p: Vector2, s: float, alpha: float) -> void:
	match e:
		&"fire":                            # Revision 11.2: the shared flame shape, not a teardrop
			FlameShape.draw(ci, p + Vector2(0, 11) * s, 9.0 * s, 22.0 * s, alpha, 1.0, 0.0, 1.5)
		&"lightning":
			var pts := PackedVector2Array()
			for v: Vector2 in [Vector2(2, -11), Vector2(-6, 1), Vector2(-0.5, 1), Vector2(-3, 11),
					Vector2(6, -2), Vector2(0.5, -2), Vector2(3, -11)]:
				pts.append(p + v * s)
			ci.draw_colored_polygon(pts, Color(1.0, 0.9, 0.2, alpha))
			ci.draw_polyline(_closed(pts), Color(OUTLINE, alpha), 1.5, true)
		&"ice":
			var c := Color(0.55, 0.88, 1.0, alpha)
			for k in 3:
				var d := Vector2.from_angle(PI / 2.0 + k * PI / 3.0) * 10.0 * s
				ci.draw_line(p - d, p + d, Color(OUTLINE, alpha), 4.5 * s, true)
			for k in 3:
				var d := Vector2.from_angle(PI / 2.0 + k * PI / 3.0) * 10.0 * s
				ci.draw_line(p - d, p + d, c, 2.5 * s, true)
				for sgn in [-1.0, 1.0]:
					var tip: Vector2 = p + d * 0.62 * sgn
					var side := d.normalized().orthogonal() * 3.0 * s
					ci.draw_line(tip, tip + d * 0.22 * sgn + side, c, 1.5 * s, true)
					ci.draw_line(tip, tip + d * 0.22 * sgn - side, c, 1.5 * s, true)
			ci.draw_circle(p, 2.5 * s, Color(1, 1, 1, alpha))




static func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	out.append(pts[0])
	return out
