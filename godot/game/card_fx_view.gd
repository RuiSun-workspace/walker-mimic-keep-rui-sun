extends Node2D
## Presentation only (A10 run 8, CHANGE-BRIEF.md Revision 14.3, 14.6). World/CardFx: draws what two cards
## add to the field, reading Main's card levels and signals only; writes nothing but its own drawing.
##   Repairer - a small worker on the wall walk beside the gate (x WORKER_X), drawn while the card's level
##              is above 0, swinging a hammer at a brick (faster at higher levels).
##   Storm    - a pale flash over the whole screen for FLASH_TIME s on each discharge, and (Revision 19.11) a
##              lightning bolt from the sky onto every enemy on screen that Storm hurts at that moment, for BOLT_LIFE s.
##   Encounter 2 - (Revision 21) a pulsing warning where each group's iron will appear (Main.pending_irons).
##   Chain    - (Revision 19.11) an arc from the enemy struck last to the next one, for each jump: Scarecrow._chain()
##              calls add_arc() through the "chain_fx" group (presentation only; no rule reads it).
## Timed in _process, so it freezes while paused and after the run ends (World disabled), like the effects.

const WORKER_X := 700.0
const WORKER_FEET_Y := 596.0
const FLASH_TIME := 0.15
const OUTLINE := Color("2b2b2b")

var _game: Game
var _t := 0.0
var flash_left := 0.0                 # s of Storm flash still showing (tests may read it)
const BOLT_LIFE := 0.35
const ARC_LIFE := 0.3
var _bolts: Array = []                # [from, to, age, life] in this node's coordinates
## Revision 23: gold "+2 XP" pops over iron and shield kills: [position, xp, age].
var _xp_pops: Array = []
const XP_POP_LIFE := 0.8


func _ready() -> void:
	_game = owner as Game
	if _game != null:
		_game.storm_discharged.connect(_on_storm)
	add_to_group(&"chain_fx")


func _on_storm() -> void:
	flash_left = FLASH_TIME
	var i := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		var s := e as Scarecrow
		if s == null or s.is_dead() or s.is_queued_for_deletion():
			continue
		var p := s.global_position
		if p.x < 0.0 or p.x > Tuning.VIEW.x or p.y < 0.0 or p.y > Tuning.VIEW.y:
			continue
		if s.conduction_bonus(&"lightning") <= 0.0:    # Storm does nothing to it (no conduction, no shock): no bolt
			continue
		var to := to_local(p)
		_bolts.append([to + Vector2((_hash(i + 1.0) - 0.5) * 120.0, -to.y - 20.0), to, 0.0, BOLT_LIFE])
		i += 1


## Revision 24: a shatter (Brittle Lv 2+) at a frozen enemy's death: icy shards over SHATTER_RADIUS.
var _shatters: Array = []             # [position, age]
const SHATTER_LIFE := 0.35


func add_shatter(at: Vector2) -> void:
	_shatters.append([to_local(at), 0.0])


## Revision 31: a main fire / ice arrow's area damage (Arrow._area(), through the "chain_fx" group; it was Revision 26's
## Blessing pulse): a warm ring growing to the area radius. pulses_started counts calls (tests read it; no rule does).
var _pulses: Array = []               # [position, radius, age]
const PULSE_LIFE := 0.3
var pulses_started := 0


func add_pulse(at: Vector2, radius: float) -> void:
	_pulses.append([to_local(at), radius, 0.0])
	pulses_started += 1


## Revision 23: a "+N XP" pop at a kill worth more than 1 card XP (Main, through the "chain_fx" group).
func add_xp_pop(at: Vector2, xp: int) -> void:
	_xp_pops.append([to_local(at), xp, 0.0])


## Revision 19.11: one Chain Lightning jump, global positions (Scarecrow._chain(), through the "chain_fx" group).
func add_arc(from: Vector2, to: Vector2) -> void:
	_bolts.append([to_local(from), to_local(to), 0.0, ARC_LIFE])


func _process(delta: float) -> void:
	_t += delta
	flash_left = maxf(flash_left - delta, 0.0)
	for b: Array in _bolts:
		b[2] += delta
	_bolts = _bolts.filter(func(b: Array) -> bool: return b[2] < b[3])
	for sh: Array in _shatters:
		sh[1] += delta
	_shatters = _shatters.filter(func(sh: Array) -> bool: return sh[1] < SHATTER_LIFE)
	for pu: Array in _pulses:
		pu[2] += delta
	_pulses = _pulses.filter(func(pu: Array) -> bool: return pu[2] < PULSE_LIFE)
	for xp: Array in _xp_pops:
		xp[2] += delta
	_xp_pops = _xp_pops.filter(func(xp: Array) -> bool: return xp[2] < XP_POP_LIFE)
	queue_redraw()


## Whether the Repairer worker is drawn now.
func worker_shown() -> bool:
	return _game != null and _game.card_level(&"repairer") > 0


func _draw() -> void:
	if worker_shown():
		_draw_worker(_game.card_level(&"repairer"))
	if flash_left > 0.0:
		var a := 0.35 * flash_left / FLASH_TIME
		draw_rect(Rect2(Vector2.ZERO, Tuning.VIEW), Color(0.85, 0.92, 1.0, a), true)
	for i in _bolts.size():
		_draw_bolt(_bolts[i], float(i))
	for sh: Array in _shatters:
		var k: float = sh[1] / SHATTER_LIFE
		var c: Vector2 = sh[0]
		var r := Tuning.SHATTER_RADIUS * (1.0 - pow(1.0 - k, 2.0))
		draw_arc(c, r, 0.0, TAU, 40, Color(0.8, 0.95, 1.0, 0.8 * (1.0 - k)), 3.0, true)
		for i in 8:
			var d := Vector2.from_angle(i * TAU / 8.0 + 0.3)
			var tip := c + d * r
			draw_colored_polygon(PackedVector2Array([tip + d * 8.0, tip + d.orthogonal() * 3.0, tip - d * 4.0, tip - d.orthogonal() * 3.0]),
				Color(0.65, 0.9, 1.0, 0.9 * (1.0 - k)))
	for pu: Array in _pulses:
		var kp: float = pu[2] / PULSE_LIFE
		var rp: float = float(pu[1]) * (1.0 - pow(1.0 - kp, 2.0))
		draw_circle(pu[0], rp, Color(1.0, 0.78, 0.35, 0.18 * (1.0 - kp)), true)
		draw_arc(pu[0], rp, 0.0, TAU, 48, Color(1.0, 0.85, 0.45, 0.85 * (1.0 - kp)), 3.0, true)
	var font := ThemeDB.fallback_font
	for xp: Array in _xp_pops:
		var k: float = xp[2] / XP_POP_LIFE
		var at: Vector2 = xp[0] + Vector2(-22, -30.0 - 30.0 * k)
		var txt := "+%d XP" % int(xp[1])
		draw_string_outline(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 5, Color(0.17, 0.17, 0.17, 1.0 - k))
		draw_string(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.84, 0.3, 1.0 - k))
	if _game != null:
		for p: Array in _game.pending_irons:
			_draw_iron_warning(to_local(p[1]), float(p[0]) - _game.elapsed)


## Revision 21: where Encounter 2's iron will appear, until it does: a pulsing iron-grey ring with an "!" inside.
func _draw_iron_warning(at: Vector2, left: float) -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 12.0)
	var r := 26.0 + 4.0 * pulse
	draw_circle(at, r, Color(0.35, 0.38, 0.42, 0.25 + 0.2 * pulse))
	draw_arc(at, r, 0.0, TAU, 40, OUTLINE, 5.0, true)
	draw_arc(at, r, 0.0, TAU * clampf(left / Tuning.ENC2_IRON_WARN, 0.0, 1.0), 40, Color(0.8, 0.85, 0.9), 3.0, true)
	draw_rect(Rect2(at + Vector2(-3, -14), Vector2(6, 17)), OUTLINE, true)
	draw_rect(Rect2(at + Vector2(-2, -13), Vector2(4, 15)), Color(1.0, 0.85, 0.3), true)
	draw_circle(at + Vector2(0, 9), 3.5, OUTLINE)
	draw_circle(at + Vector2(0, 9), 2.5, Color(1.0, 0.85, 0.3))


static func _hash(i: float) -> float:
	return fposmod(sin(i * 12.9898) * 43758.5453, 1.0)


func _bolt_points(a: Vector2, b: Vector2, segs: int, jag: float, seed: float) -> PackedVector2Array:
	var pts := PackedVector2Array([a])
	var n := (b - a).orthogonal().normalized()
	for i in range(1, segs):
		var f := float(i) / segs
		var off := (_hash(seed + i * 3.1) - 0.5) * 2.0 * jag * sin(PI * f)
		pts.append(a.lerp(b, f) + n * off)
	pts.append(b)
	return pts


## A jagged glowing bolt from b[0] to b[1], re-shaped every 0.05 s, with an impact flash at the end.
func _draw_bolt(b: Array, idx: float) -> void:
	var from: Vector2 = b[0]
	var to: Vector2 = b[1]
	var t: float = b[2]
	var a := 1.0 - t / float(b[3])
	var length := from.distance_to(to)
	var segs := clampi(int(length / 22.0), 3, 18)
	var step := floorf(t / 0.05)
	var pts := _bolt_points(from, to, segs, minf(24.0, length * 0.15), step * 17.0 + idx * 7.0)
	draw_polyline(pts, Color(0.45, 0.7, 1.0, 0.35 * a), 12.0, true)
	draw_polyline(pts, Color(0.7, 0.88, 1.0, 0.7 * a), 5.0, true)
	draw_polyline(pts, Color(1, 1, 1, a), 2.0, true)
	if t < 0.15:
		var f := t / 0.15
		draw_circle(to, lerpf(8.0, 18.0, f), Color(1, 1, 0.85, 0.85 * (1.0 - f)))
		draw_arc(to, lerpf(8.0, 28.0, f), 0.0, TAU, 28, Color(0.7, 0.9, 1.0, 1.0 - f), 2.5, true)


func _draw_worker(level: int) -> void:
	var f := Vector2(WORKER_X, WORKER_FEET_Y)
	# a brick he is fixing
	draw_rect(Rect2(f + Vector2(12, -10), Vector2(16, 10)).grow(1.5), OUTLINE, true)
	draw_rect(Rect2(f + Vector2(12, -10), Vector2(16, 10)), Color("b0644a"), true)
	# legs, body (overalls), head with a cap
	draw_line(f + Vector2(-4, 0), f + Vector2(-3, -10), OUTLINE, 3.0, true)
	draw_line(f + Vector2(4, 0), f + Vector2(3, -10), OUTLINE, 3.0, true)
	draw_rect(Rect2(f + Vector2(-7, -24), Vector2(14, 15)).grow(1.5), OUTLINE, true)
	draw_rect(Rect2(f + Vector2(-7, -24), Vector2(14, 15)), Color("4f7fc4"), true)
	draw_circle(f + Vector2(0, -30), 6.5, OUTLINE)
	draw_circle(f + Vector2(0, -30), 5.0, Color("f0c9a0"))
	draw_rect(Rect2(f + Vector2(-6, -37), Vector2(12, 4)), Color("e8c040"), true)
	# the hammer arm swings down onto the brick
	var speed := 5.0 + 2.0 * level
	var a := deg_to_rad(-80.0 + 70.0 * absf(sin(_t * speed)))
	var shoulder := f + Vector2(5, -20)
	var hand := shoulder + Vector2.from_angle(a) * 11.0
	draw_line(shoulder, hand, OUTLINE, 3.0, true)
	var head_dir := Vector2.from_angle(a)
	var hammer := hand + head_dir * 7.0
	draw_line(hand, hammer, Color("6b4a2a"), 2.5, true)
	var side := head_dir.orthogonal() * 4.0
	draw_line(hammer - side, hammer + side, OUTLINE, 5.0, true)
	draw_line(hammer - side, hammer + side, Color("9aa0a8"), 3.0, true)
