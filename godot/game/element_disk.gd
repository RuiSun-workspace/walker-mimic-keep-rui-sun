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

const NAMES := {&"fire": "Fire", &"lightning": "Lightning", &"ice": "Ice"}
const TURN_TIME := 0.2                      # s per turn (any number of queued steps)
const STEP := TAU / 3.0
const RADIUS := 54.0                        # disk radius, px
const SLOT_R := 31.0                        # icon centres from the disk centre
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
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_snap(Tuning.ELEMENTS[0])
	var key := get_node_or_null("Key") as Label
	if key != null:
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
	draw_circle(CENTRE + Vector2(0, 3), RADIUS + 2.0, Color(0, 0, 0, 0.35))
	draw_circle(CENTRE, RADIUS, BACK)
	draw_arc(CENTRE, RADIUS - 1.0, 0.0, TAU, 64, RIM_DARK, 4.0, true)
	draw_arc(CENTRE, RADIUS - 2.0, 0.0, TAU, 64, col, 3.0, true)
	draw_arc(CENTRE, SLOT_R, 0.0, TAU, 48, Color(1, 1, 1, 0.1), 1.5, true)
	# the triangle joining the three slots, turning with the disk
	var tri := PackedVector2Array()
	for i in 3:
		tri.append(CENTRE + Vector2.from_angle(-PI / 2.0 + i * STEP + angle) * SLOT_R)
	tri.append(tri[0])
	draw_polyline(tri, Color(1, 1, 1, 0.16), 1.5, true)
	# the top slot: a glow behind whatever icon is there, and a notch on the rim
	var top := CENTRE + Vector2(0, -SLOT_R)
	draw_circle(top, 20.0, Color(col, 0.28))
	draw_arc(top, 20.0, 0.0, TAU, 32, Color(col, 0.75), 2.0, true)
	var n := CENTRE + Vector2(0, -RADIUS - 1.0)
	draw_colored_polygon(PackedVector2Array([n + Vector2(-7, -6), n + Vector2(7, -6), n + Vector2(0, 5)]), col)
	draw_polyline(PackedVector2Array([n + Vector2(-7, -6), n + Vector2(7, -6), n + Vector2(0, 5), n + Vector2(-7, -6)]),
		OUTLINE, 1.5, true)
	for i in Tuning.ELEMENTS.size():
		var a := -PI / 2.0 + i * STEP + angle
		var p := CENTRE + Vector2.from_angle(a) * SLOT_R
		var near := clampf(absf(angle_difference(a, -PI / 2.0)) / STEP, 0.0, 1.0)
		var s := lerpf(1.3, 0.78, near)
		var alpha := lerpf(1.0, 0.5, near)
		draw_icon(self, Tuning.ELEMENTS[i], p, s, alpha)


## One element icon, about 20 px tall at s = 1. Static so other drawn UI can reuse it.
static func draw_icon(ci: CanvasItem, e: StringName, p: Vector2, s: float, alpha: float) -> void:
	match e:
		&"fire":
			var outer := _drop(p + Vector2(0, 2) * s, 8.0 * s, 13.0 * s)
			var inner := _drop(p + Vector2(0, 5) * s, 4.5 * s, 7.5 * s)
			ci.draw_colored_polygon(outer, Color(1.0, 0.42, 0.1, alpha))
			ci.draw_polyline(_closed(outer), Color(OUTLINE, alpha), 1.5, true)
			ci.draw_colored_polygon(inner, Color(1.0, 0.86, 0.3, alpha))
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


## A teardrop pointing up: round bottom of radius w at `base`, tip h above it.
static func _drop(base: Vector2, w: float, h: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.append(base + Vector2(0, -h - w * 0.6))
	for k in 13:
		var t := PI * 0.0 + k * PI / 12.0     # right side round to the left side, through the bottom
		pts.append(base + Vector2(cos(t), sin(t)) * w)
	return pts


static func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	out.append(pts[0])
	return out
