extends Node2D
## Presentation only (A10 Revision 19.11, Claude): the three bosses' own looks, drawn in code with _draw()
## in the game's flat-cartoon style (dark outline, flat fills, one highlight), replacing the 2.2x minion
## sprite and the separate crown. Local (0, 0) is the boss's centre; the feet are at y +40 and the top of
## the crown near y -150, so the body covers about what the 2.2x minion covered. It reads its parent boss
## (walk frame, burning, enraged, Bulwark) and writes nothing but its own drawing.

@export var look: StringName = &"straw_giant"
## Preview only (tools/capture scripts): used when there is no boss parent.
@export var preview_frame := 0
@export var preview_burning := false
@export var preview_enraged := false
@export var preview_bulwark := false
@export var preview_frozen := false

const OUTLINE := Color("2b2b2b")
const GOLD := Color("f2c23a")
const GOLD_DARK := Color("c98f1e")
const GEM := Color("e04848")
# Straw Giant
const BURLAP := Color("c9a46a")
const BURLAP_DARK := Color("9c7a45")
const PATCH := Color("7d9c5a")
const STRAW := Color("ecd27a")
const STRAW_DARK := Color("c7a64a")
const WOOD := Color("7a5230")
const HAT := Color("5a4030")
const HAT_DARK := Color("3e2b20")
const EMBER_EYE := Color("ff9a2e")
const ROPE := Color("a0784a")
const IRON := Color("8a8f96")
# Iron Colossus
const STEEL_DARK := Color("3f464d")
const STEEL := Color("6f7a84")
const STEEL_LIGHT := Color("aeb8c1")
const EYE_RED := Color("ff4d2e")
const CLOTH := Color("8c2f2f")
# Slime Mother
const SLIME_DEEP := Color(0.15, 0.48, 0.62, 0.92)
const SLIME := Color(0.25, 0.66, 0.78, 0.86)
const SLIME_LIGHT := Color(0.62, 0.9, 0.95, 0.9)
const WHITE := Color("f7f3e8")

var _t := 0.0
var _boss: Node = null


func _ready() -> void:
	_boss = get_parent() if get_parent() != null and get_parent().has_method(&"is_boss") else null


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _frame() -> int:
	var s := get_node_or_null("../Sprite") as Sprite2D
	if _boss != null and s != null:
		return clampi(s.frame, 0, 3)
	return preview_frame


func _ask(method: StringName, preview: bool) -> bool:
	if _boss != null:
		return _boss.has_method(method) and bool(_boss.call(method))
	return preview


## Each look is drawn a little larger than its 1:1 layout, scaled about the feet (y +40).
const LOOK_SCALE := {&"straw_giant": 1.15, &"iron_colossus": 1.08, &"slime_mother": 1.1}


func _draw() -> void:
	var k: float = LOOK_SCALE.get(look, 1.0)
	draw_set_transform(Vector2(0, 40.0 - 40.0 * k), 0.0, Vector2(k, k))
	match look:
		&"straw_giant":
			_draw_giant(_frame())
		&"iron_colossus":
			_draw_colossus(_frame())
		&"slime_mother":
			_draw_mother()


# ---- helpers --------------------------------------------------------------------------------------

func _poly(pts: PackedVector2Array, fill: Color, width := 2.5) -> void:
	draw_colored_polygon(pts, fill)
	var ring := pts.duplicate()
	ring.append(pts[0])
	draw_polyline(ring, OUTLINE, width, true)


func _box(r: Rect2, fill: Color, width := 2.5) -> void:
	draw_rect(r.grow(width * 0.5), OUTLINE, true)
	draw_rect(r, fill, true)


func _disc(at: Vector2, r: float, fill: Color, width := 2.5) -> void:
	draw_circle(at, r + width * 0.5, OUTLINE)
	draw_circle(at, r, fill)


func _ellipse(at: Vector2, rx: float, ry: float, n := 40) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n:
		var a := TAU * k / float(n)
		pts.append(at + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _crown(at: Vector2, w: float, tilt := 0.0) -> void:
	var h := w * 0.55
	var base := [Vector2(-w / 2, 0), Vector2(-w / 2, -h * 0.7), Vector2(-w / 4, -h * 0.3), Vector2(0, -h),
		Vector2(w / 4, -h * 0.3), Vector2(w / 2, -h * 0.7), Vector2(w / 2, 0)]
	var pts := PackedVector2Array()
	for p: Vector2 in base:
		pts.append(at + p.rotated(tilt))
	_poly(pts, GOLD)
	var band := PackedVector2Array([at + Vector2(-w / 2, -h * 0.18).rotated(tilt), at + Vector2(w / 2, -h * 0.18).rotated(tilt),
		at + Vector2(w / 2, 0).rotated(tilt), at + Vector2(-w / 2, 0).rotated(tilt)])
	draw_colored_polygon(band, GOLD_DARK)
	for p: Vector2 in [Vector2(-w / 2, -h * 0.7), Vector2(0, -h), Vector2(w / 2, -h * 0.7)]:
		_disc(at + p.rotated(tilt), w * 0.07, GEM, 1.5)
	_disc(at + Vector2(0, -h * 0.09).rotated(tilt), w * 0.06, Color("4ac0e0"), 1.5)


# ---- Straw Giant ---------------------------------------------------------------------------------
# A towering king of scarecrows: a burlap sack head with glowing stitched eyes and a jagged grin under a
# ragged hat, a patched burlap coat stuffed with straw, a rope belt, straw bursting from the cuffs, a
# pitchfork in its right hand. Frames sway the body and swing the fork.

const GIANT_SWAY := [0.0, -3.0, 0.0, 3.0]
const GIANT_BOB := [0.0, -4.0, 0.0, -4.0]


func _draw_giant(f: int) -> void:
	var sx: float = GIANT_SWAY[f]
	var by: float = GIANT_BOB[f]
	var enraged := _ask(&"is_enraged", preview_enraged)
	var burning := _ask(&"is_burning", preview_burning)
	var coat := BURLAP if not enraged else BURLAP.lerp(Color("d0583a"), 0.35)
	var coat_dark := BURLAP_DARK if not enraged else BURLAP_DARK.lerp(Color("8a2a1a"), 0.35)
	# legs: a wooden pole and a straw-stuffed trouser leg
	_box(Rect2(-6 + sx * 0.3, 10, 12, 32), WOOD)
	_poly(PackedVector2Array([Vector2(-26, 8), Vector2(-8, 8), Vector2(-12, 40), Vector2(-30, 40)]), coat_dark)
	_poly(PackedVector2Array([Vector2(8, 8), Vector2(26, 8), Vector2(30, 40), Vector2(12, 40)]), coat_dark)
	for x: float in [-30.0, -24.0, -18.0, 12.0, 18.0, 24.0]:
		draw_line(Vector2(x, 40), Vector2(x + 2, 46), STRAW_DARK, 2.0, true)
	# arms: the cross-beam, with straw bursting from the cuffs
	var arm_y := -48 + by
	_box(Rect2(-74 + sx, arm_y - 6, 148, 12), WOOD)
	_poly(PackedVector2Array([Vector2(-66 + sx, arm_y - 12), Vector2(-30 + sx, arm_y - 14), Vector2(-30 + sx, arm_y + 12), Vector2(-66 + sx, arm_y + 10)]), coat)
	_poly(PackedVector2Array([Vector2(30 + sx, arm_y - 14), Vector2(66 + sx, arm_y - 12), Vector2(66 + sx, arm_y + 10), Vector2(30 + sx, arm_y + 12)]), coat)
	for k in 5:
		var a := deg_to_rad(-50.0 + 25.0 * k)
		draw_line(Vector2(-66 + sx, arm_y), Vector2(-66 + sx, arm_y) + Vector2(-14, 0).rotated(a), STRAW, 3.0, true)
		draw_line(Vector2(66 + sx, arm_y), Vector2(66 + sx, arm_y) + Vector2(14, 0).rotated(-a), STRAW, 3.0, true)
	# pitchfork in the right hand, swinging with the walk
	var fork_a := deg_to_rad(-8.0 + 4.0 * GIANT_SWAY[f] / 3.0)
	var hand := Vector2(72 + sx, arm_y)
	var tip := hand + Vector2(0, -78).rotated(fork_a)
	var butt := hand + Vector2(0, 40).rotated(fork_a)
	draw_line(butt, tip, OUTLINE, 7.0, true)
	draw_line(butt, tip, WOOD, 4.0, true)
	var head := tip
	var across := Vector2(1, 0).rotated(fork_a)
	var up := Vector2(0, -1).rotated(fork_a)
	draw_line(head - across * 14, head + across * 14, OUTLINE, 6.0, true)
	draw_line(head - across * 14, head + across * 14, IRON, 3.0, true)
	for k: float in [-1.0, 0.0, 1.0]:
		var b := head + across * 14.0 * k
		draw_line(b, b + up * 18, OUTLINE, 5.0, true)
		draw_line(b, b + up * 18, IRON, 2.5, true)
	# coat: a wide patched burlap body
	var body := PackedVector2Array([Vector2(-40 + sx, -60 + by), Vector2(40 + sx, -60 + by), Vector2(48, 4), Vector2(36, 14),
		Vector2(-36, 14), Vector2(-48, 4)])
	_poly(body, coat)
	draw_line(Vector2(sx * 0.5, -58 + by), Vector2(0, 12), coat_dark, 2.0, true)          # front seam
	_box(Rect2(-32 + sx * 0.6, -40 + by, 16, 14), PATCH, 2.0)                             # patches
	_box(Rect2(14 + sx * 0.6, -16 + by * 0.5, 14, 12), Color("b8584a"), 2.0)
	for p: Vector2 in [Vector2(-30, -38), Vector2(-20, -28), Vector2(16, -14), Vector2(26, -6)]:
		draw_line(p + Vector2(sx * 0.6, by * 0.5), p + Vector2(sx * 0.6 + 4, by * 0.5 + 4), OUTLINE, 1.5, true)
	# rope belt with a knot
	draw_line(Vector2(-46, -6 + by * 0.3), Vector2(46, -6 + by * 0.3), OUTLINE, 7.0, true)
	draw_line(Vector2(-46, -6 + by * 0.3), Vector2(46, -6 + by * 0.3), ROPE, 4.0, true)
	_disc(Vector2(6, -6 + by * 0.3), 5, ROPE, 2.0)
	draw_line(Vector2(6, -2 + by * 0.3), Vector2(2, 10), ROPE, 3.0, true)
	draw_line(Vector2(6, -2 + by * 0.3), Vector2(11, 10), ROPE, 3.0, true)
	# straw collar
	for k in 9:
		var x := -28.0 + 7.0 * k + sx
		draw_line(Vector2(x, -60 + by), Vector2(x + (k - 4) * 1.5, -70 + by), STRAW, 3.5, true)
	# head: a burlap sack, tied at the neck
	var hc := Vector2(sx * 1.2, -96 + by)
	for k in 7:
		var a := deg_to_rad(200.0 + 20.0 * k)
		draw_line(hc + Vector2.from_angle(a) * 28, hc + Vector2.from_angle(a) * 40, STRAW, 3.5, true)
	_poly(_ellipse(hc, 34, 31), BURLAP)
	draw_line(hc + Vector2(-16, 24), hc + Vector2(16, 24), ROPE, 4.0, true)
	# glowing stitched eyes (X stitches) and a jagged grin
	var eye := EMBER_EYE if not enraged else Color("ff3b1e")
	var glow := 0.6 + 0.4 * sin(_t * 6.0)
	for ex: float in [-11.0, 11.0]:
		var c := hc + Vector2(ex, -4)
		draw_circle(c, 8.0, Color(eye.r, eye.g, eye.b, 0.25 * glow))
		draw_line(c + Vector2(-5, -5), c + Vector2(5, 5), OUTLINE, 3.5, true)
		draw_line(c + Vector2(5, -5), c + Vector2(-5, 5), OUTLINE, 3.5, true)
		draw_circle(c, 2.5, eye)
	var mouth := PackedVector2Array()
	for k in 9:
		mouth.append(hc + Vector2(-16 + 4 * k, 12 + (3 if k % 2 == 1 else 0)))
	draw_polyline(mouth, OUTLINE, 3.0, true)
	for k in 4:
		draw_line(hc + Vector2(-12 + 8 * k, 8), hc + Vector2(-12 + 8 * k, 17), OUTLINE, 1.5, true)
	# ragged hat with a crown on top
	var hat := PackedVector2Array([hc + Vector2(-46, -16), hc + Vector2(46, -16), hc + Vector2(40, -10), hc + Vector2(30, -12),
		hc + Vector2(20, -8), hc + Vector2(-22, -8), hc + Vector2(-34, -12), hc + Vector2(-42, -9)])
	_poly(hat, HAT_DARK)
	_poly(PackedVector2Array([hc + Vector2(-24, -16), hc + Vector2(22, -16), hc + Vector2(18, -42), hc + Vector2(-20, -40)]), HAT)
	draw_line(hc + Vector2(-23, -22), hc + Vector2(21, -22), Color("8a3a2a"), 4.0, true)
	_crown(hc + Vector2(0, -42), 34.0, deg_to_rad(-6.0))
	if burning:
		# flames licking off the hat brim and shoulders (the burning tint is elsewhere; this is the shape)
		for p: Vector2 in [hc + Vector2(-40, -16), hc + Vector2(36, -14), Vector2(-40 + sx, -58 + by), Vector2(38 + sx, -58 + by)]:
			_flame(p, 12.0 + 3.0 * sin(_t * 10.0 + p.x))


func _flame(at: Vector2, h: float) -> void:
	var w := h * 0.55
	var outer := PackedVector2Array([at + Vector2(-w, 0), at + Vector2(-w * 0.6, -h * 0.55), at + Vector2(0, -h),
		at + Vector2(w * 0.6, -h * 0.55), at + Vector2(w, 0), at + Vector2(0, h * 0.25)])
	draw_colored_polygon(outer, Color(1.0, 0.45, 0.1, 0.9))
	var inner := PackedVector2Array([at + Vector2(-w * 0.5, 0), at + Vector2(0, -h * 0.6), at + Vector2(w * 0.5, 0), at + Vector2(0, h * 0.15)])
	draw_colored_polygon(inner, Color(1.0, 0.85, 0.35, 0.95))


# ---- Iron Colossus -------------------------------------------------------------------------------
# A hulking armoured knight: a horned great helm with a crown-shaped crest and a glowing T-visor, huge
# riveted pauldrons, a breastplate with a red tabard, gauntlets, greaves, and a tower shield on its left
# arm that it raises for Bulwark. Frames step the legs and bob the body.

const COL_BOB := [0.0, -3.0, 0.0, -3.0]
const COL_STEP := [0, 1, 0, -1]


func _draw_colossus(f: int) -> void:
	var by: float = COL_BOB[f]
	var step: int = COL_STEP[f]
	var bulwark := _ask(&"is_bulwark_up", preview_bulwark)
	# legs and boots
	var lh := 6.0 if step > 0 else 0.0
	var rh := 6.0 if step < 0 else 0.0
	_box(Rect2(-34, 4, 24, 30 - lh), STEEL_DARK)
	_box(Rect2(10, 4, 24, 30 - rh), STEEL_DARK)
	_box(Rect2(-38, 32 - lh, 30, 10), STEEL)
	_box(Rect2(8, 32 - rh, 30, 10), STEEL)
	_box(Rect2(-30, 12, 16, 8), STEEL_LIGHT, 1.5)             # knee plates
	_box(Rect2(14, 12, 16, 8), STEEL_LIGHT, 1.5)
	# right arm with a gauntlet and a mace
	_box(Rect2(46, -54 + by, 20, 44), STEEL_DARK)
	_box(Rect2(44, -14 + by, 24, 18), STEEL)
	draw_line(Vector2(56, 4 + by), Vector2(56, 34 + by), OUTLINE, 7.0, true)
	draw_line(Vector2(56, 4 + by), Vector2(56, 34 + by), WOOD, 4.0, true)
	_disc(Vector2(56, 40 + by), 11, STEEL_DARK)
	for k in 6:
		var d := Vector2.from_angle(TAU * k / 6.0)
		_poly(PackedVector2Array([Vector2(56, 40 + by) + d * 10 + d.orthogonal() * 3, Vector2(56, 40 + by) + d * 17,
			Vector2(56, 40 + by) + d * 10 - d.orthogonal() * 3]), STEEL_LIGHT, 1.5)
	# torso: a broad breastplate and a red tabard
	var torso := PackedVector2Array([Vector2(-46, -66 + by), Vector2(46, -66 + by), Vector2(40, 6 + by), Vector2(-40, 6 + by)])
	_poly(torso, STEEL)
	_poly(PackedVector2Array([Vector2(-16, -30 + by), Vector2(16, -30 + by), Vector2(14, 22 + by), Vector2(0, 30 + by), Vector2(-14, 22 + by)]), CLOTH)
	draw_line(Vector2(-40, -36 + by), Vector2(40, -36 + by), STEEL_DARK, 3.0, true)
	draw_line(Vector2(0, -64 + by), Vector2(0, -36 + by), STEEL_LIGHT, 2.0, true)
	for p: Vector2 in [Vector2(-38, -58), Vector2(38, -58), Vector2(-36, -2), Vector2(36, -2), Vector2(-26, -44), Vector2(26, -44)]:
		_disc(p + Vector2(0, by), 2.2, STEEL_LIGHT, 1.2)
	_box(Rect2(-42, -4 + by, 84, 9), STEEL_DARK)              # belt
	_box(Rect2(-7, -5 + by, 14, 11), GOLD, 2.0)
	# pauldrons with spikes
	for sgn: float in [-1.0, 1.0]:
		var c := Vector2(46 * sgn, -62 + by)
		_poly(_ellipse(c, 22, 15, 24), STEEL_DARK)
		draw_arc(c, 15, PI * 1.1, PI * 1.9, 12, STEEL_LIGHT, 2.0, true)
		_poly(PackedVector2Array([c + Vector2(-5, -12), c + Vector2(sgn * 8, -30), c + Vector2(5, -12)]), STEEL_LIGHT, 2.0)
	# great helm: horns, crest crown, T-visor
	var hc := Vector2(0, -96 + by)
	for sgn: float in [-1.0, 1.0]:
		var horn := PackedVector2Array([hc + Vector2(18 * sgn, -8), hc + Vector2(40 * sgn, -20), hc + Vector2(46 * sgn, -42),
			hc + Vector2(32 * sgn, -24), hc + Vector2(18 * sgn, -18)])
		_poly(horn, Color("e8dcc0"), 2.0)
	_box(Rect2(hc.x - 22, hc.y - 26, 44, 50), STEEL_DARK)
	draw_rect(Rect2(hc.x - 22, hc.y - 26, 44, 8), STEEL, true)
	var visor := 0.6 + 0.4 * sin(_t * 5.0)
	draw_rect(Rect2(hc.x - 16, hc.y - 6, 32, 6), OUTLINE, true)
	draw_rect(Rect2(hc.x - 3, hc.y - 6, 6, 20), OUTLINE, true)
	draw_rect(Rect2(hc.x - 14, hc.y - 5, 28, 3), Color(EYE_RED.r, EYE_RED.g, EYE_RED.b, visor), true)
	draw_circle(hc + Vector2(-8, -3.5), 6, Color(1, 0.3, 0.15, 0.25 * visor))
	draw_circle(hc + Vector2(8, -3.5), 6, Color(1, 0.3, 0.15, 0.25 * visor))
	for k in 3:
		draw_rect(Rect2(hc.x + 8, hc.y + 4 + 5 * k, 8, 2), STEEL, true)
	_crown(hc + Vector2(0, -26), 30.0)
	# tower shield on the left arm: lowered at its side, raised in front for Bulwark
	var shield_c := Vector2(-58, -18 + by) if not bulwark else Vector2(-14, -30 + by)
	var sw := 40.0
	var sh := 70.0
	var shield := PackedVector2Array([shield_c + Vector2(-sw / 2, -sh / 2), shield_c + Vector2(sw / 2, -sh / 2),
		shield_c + Vector2(sw / 2, sh * 0.25), shield_c + Vector2(0, sh / 2), shield_c + Vector2(-sw / 2, sh * 0.25)])
	_poly(shield, STEEL_DARK, 3.0)
	var inner := PackedVector2Array()
	for p in shield:
		inner.append(shield_c + (p - shield_c) * 0.78)
	_poly(inner, CLOTH, 1.5)
	draw_line(shield_c + Vector2(0, -sh * 0.36), shield_c + Vector2(0, sh * 0.36), GOLD, 4.0, true)
	draw_line(shield_c + Vector2(-sw * 0.32, -sh * 0.08), shield_c + Vector2(sw * 0.32, -sh * 0.08), GOLD, 4.0, true)
	for p in shield:
		_disc(shield_c + (p - shield_c) * 0.9, 2.0, STEEL_LIGHT, 1.0)
	if bulwark:
		draw_arc(shield_c, 52, -PI * 0.95, -PI * 0.05, 24, Color(0.7, 0.85, 1.0, 0.5 + 0.3 * sin(_t * 8.0)), 4.0, true)


# ---- Slime Mother --------------------------------------------------------------------------------
# A great translucent dome with a darker core, three baby slimes drifting inside, rising bubbles, a glossy
# highlight, big eyes with lashes, a small tilted crown and drips round the base. It wobbles over time.

func _draw_mother() -> void:
	var frozen := _ask(&"is_frozen", preview_frozen)
	var wob := 0.0 if frozen else sin(_t * 4.0)
	var rx := 66.0 + 4.0 * wob
	var ry := 54.0 - 4.0 * wob
	var c := Vector2(0, 40 - ry)
	# shadow and drips
	draw_colored_polygon(_ellipse(Vector2(0, 41), rx * 0.95, 8), Color(0, 0, 0, 0.18))
	var body := PackedVector2Array()
	for k in 48:
		var a := TAU * k / 48.0
		var p := c + Vector2(cos(a) * rx, sin(a) * ry)
		if sin(a) > 0.0:
			p.y = minf(p.y, 40.0)
		body.append(p)
	_poly(body, SLIME, 3.0)
	draw_colored_polygon(_ellipse(c + Vector2(4, 8), rx * 0.62, ry * 0.55), SLIME_DEEP)
	for k in 5:
		var x := -48.0 + 24.0 * k
		var dl := 6.0 + 4.0 * sin(_t * 2.0 + k)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 5, 38), Vector2(x + 5, 38), Vector2(x, 38 + dl)]), SLIME)
	# three babies drifting inside
	for k in 3:
		var bp := c + Vector2(-30 + 30 * k, ry * 0.58 + 3 * sin(_t * 1.5 + k * 2.0))
		_poly(_ellipse(bp, 8, 6, 20), SLIME_LIGHT, 1.5)
		draw_circle(bp + Vector2(-2.5, -1), 1.4, OUTLINE)
		draw_circle(bp + Vector2(2.5, -1), 1.4, OUTLINE)
	# bubbles rising
	for k in 6:
		var ph := fmod(_t * 0.4 + k / 6.0, 1.0)
		var bp := c + Vector2(-40 + 16 * k, ry * 0.6 - ph * ry * 1.2)
		draw_arc(bp, 2.5 + k % 3, 0, TAU, 12, Color(1, 1, 1, 0.55 * (1.0 - ph)), 1.2, true)
	# gloss
	draw_colored_polygon(_ellipse(c + Vector2(-30, -ry * 0.5), 16, 9), Color(1, 1, 1, 0.55))
	draw_colored_polygon(_ellipse(c + Vector2(-12, -ry * 0.72), 6, 4), Color(1, 1, 1, 0.7))
	# eyes with lashes and a little smile
	for ex: float in [-20.0, 20.0]:
		var e := c + Vector2(ex, -8)
		_disc(e, 11, WHITE, 2.5)
		var look_dx := 2.0 * sin(_t * 0.7)
		draw_circle(e + Vector2(look_dx, 2), 5.5, OUTLINE)
		draw_circle(e + Vector2(look_dx - 2, 0), 1.8, WHITE)
		for k in 3:
			var a := deg_to_rad(-120.0 + 30.0 * k) if ex < 0 else deg_to_rad(-60.0 - 30.0 * k)
			draw_line(e + Vector2.from_angle(a) * 11, e + Vector2.from_angle(a) * 17, OUTLINE, 2.5, true)
	draw_arc(c + Vector2(0, 6), 9, deg_to_rad(20), deg_to_rad(160), 12, OUTLINE, 2.5, true)
	_crown(c + Vector2(14, -ry + 4), 32.0, deg_to_rad(14.0))
