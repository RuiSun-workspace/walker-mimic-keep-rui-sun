extends Node2D
## A10 run 8d, presentation only (CHANGE-BRIEF.md Revision 19.9; the plan's "minimal visible cue"): draws each boss
## skill on the parent boss. Reads the boss's public queries (skill_state(), is_enraged(), is_bulwark_up()) and its
## public timers every frame; writes nothing but its own drawing. The real look of the bosses comes later
## (Revision 19.11).
##   Straw Giant:   a ring at its feet that closes in during the Stomp wind-up; a red tint over it while enraged.
##   Iron Colossus: an orange glow that grows during the Charge wind-up, streaks above it while it charges; a blue
##                  shield arc below it (towards the wall) while Bulwark is up.
##   Slime Mother:  streaks while it leaps; a splash ring for SPLASH_TIME s after each leap lands.
## cue_state() returns what is drawn, so a test can read it without pixels.

const SPLASH_TIME := 0.3
const RING := Color(0.55, 0.36, 0.16, 0.9)
const RAGE := Color(1.0, 0.15, 0.1, 0.3)
const GLOW := Color(1.0, 0.55, 0.12, 0.4)
const SHIELD := Color(0.55, 0.82, 1.0, 0.9)
const STREAK := Color(1.0, 1.0, 1.0, 0.55)
const SPLASH := Color(0.62, 0.9, 0.95, 0.85)

var _boss: Scarecrow
var _splash := 0.0
var _was_leaping := false


func _ready() -> void:
	_boss = get_parent() as Scarecrow


func _process(delta: float) -> void:
	var leaping := _state() == &"leaping"
	if _was_leaping and not leaping:
		_splash = SPLASH_TIME
	_was_leaping = leaping
	_splash = maxf(_splash - delta, 0.0)
	queue_redraw()


func _state() -> StringName:
	if _boss == null or not _boss.has_method("skill_state"):
		return &"idle"
	return _boss.call("skill_state")


## What is drawn now: the boss's skill state when not idle (&"stomp_windup", &"charge_windup", &"charging",
## &"leaping"), plus &"enraged", &"bulwark" and &"splash" while those show.
func cue_state() -> Array[StringName]:
	var out: Array[StringName] = []
	if _boss == null:
		return out
	var st := _state()
	if st != &"idle":
		out.append(st)
	if _boss.has_method("is_enraged") and bool(_boss.call("is_enraged")):
		out.append(&"enraged")
	if _boss.has_method("is_bulwark_up") and bool(_boss.call("is_bulwark_up")):
		out.append(&"bulwark")
	if _splash > 0.0:
		out.append(&"splash")
	return out


func _draw() -> void:
	var cues := cue_state()
	if cues.has(&"enraged"):
		draw_circle(Vector2(0, -48), 62.0, RAGE)
	if cues.has(&"stomp_windup"):
		var left := float(_boss.get("stomp_windup_left"))
		var r := lerpf(40.0, 110.0, clampf(left / Tuning.GIANT_STOMP_WINDUP, 0.0, 1.0))
		draw_arc(Vector2(0, 24), r, 0.0, TAU, 48, RING, 5.0, true)
	if cues.has(&"charge_windup"):
		var f := 1.0 - clampf(float(_boss.get("charge_windup_left")) / Tuning.COLOSSUS_CHARGE_WINDUP, 0.0, 1.0)
		draw_circle(Vector2(0, -40), 30.0 + 40.0 * f, GLOW)
	if cues.has(&"charging") or cues.has(&"leaping"):
		for x in [-30.0, 0.0, 30.0]:
			draw_line(Vector2(x, -100), Vector2(x, -150), STREAK, 3.0, true)
	if cues.has(&"bulwark"):
		draw_arc(Vector2(0, -30), 72.0, 0.12 * PI, 0.88 * PI, 32, SHIELD, 7.0, true)
	if cues.has(&"splash"):
		draw_arc(Vector2(0, 10), lerpf(80.0, 40.0, _splash / SPLASH_TIME), 0.0, TAU, 40, SPLASH, 4.0, true)
