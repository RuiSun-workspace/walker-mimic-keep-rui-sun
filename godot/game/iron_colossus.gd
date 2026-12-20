class_name IronColossus
extends Iron
## A10 run 8c boss (CHANGE-BRIEF.md Revision 17.6, 17.8): the Iron Colossus. An iron at 2.2x with a crown:
## fire has no effect, ice chills, Overload's burst is halved (iron's rules). 900 HP x hp_scale, 10 px/s, 40 gate
## damage per second; physical and reaction damage x 0.1. Summons 1 iron every 12 s, alternately left and right.
## Weakness: a lightning hit conducts 40 (x High Voltage's factor), doubled while chilled (also for Chain
## Lightning and Storm), and while chilled the summon timer pauses.
## A10 run 8d skills (CHANGE-BRIEF.md Revision 19.9, Q9, Q10):
##   Bulwark: every COLOSSUS_BULWARK_EVERY s it raises its shield for COLOSSUS_BULWARK_TIME s (is_bulwark_up()):
##            damage_taken_factor() x COLOSSUS_BULWARK_FACTOR (every source; chill still applies).
##   Charge: every COLOSSUS_CHARGE_EVERY s a COLOSSUS_CHARGE_WINDUP s wind-up (skill_state() &"charge_windup"), then
##           COLOSSUS_CHARGE_DIST px straight down over COLOSSUS_CHARGE_TIME s (&"charging"), added to the walk and
##           never past SCARECROW_STOP_Y; at the wall it moves nothing. This script writes its own position.
## Every cooldown and wind-up pauses while it is chilled (its weakness); a raised Bulwark and a charge in motion run
## to their end. Timers are written only by this script; tests read them.

var bulwark_every_left: float = Tuning.COLOSSUS_BULWARK_EVERY
var bulwark_left := 0.0
var charge_every_left: float = Tuning.COLOSSUS_CHARGE_EVERY
var charge_windup_left := 0.0
var charge_left := 0.0


func skill_state() -> StringName:
	if charge_left > 0.0:
		return &"charging"
	if charge_windup_left > 0.0:
		return &"charge_windup"
	return &"idle"


func is_bulwark_up() -> bool:
	return bulwark_left > 0.0


func damage_taken_factor() -> float:
	return super() * Tuning.COLOSSUS_BULWARK_FACTOR if is_bulwark_up() else super()


func _tick_statuses(delta: float) -> void:
	if bulwark_left > 0.0:
		bulwark_left -= delta
		if bulwark_left <= BURN_END_EPSILON:
			bulwark_left = 0.0
	if charge_left > 0.0:
		var step := minf(delta, charge_left)
		if not at_wall:
			position.y = minf(position.y + Tuning.COLOSSUS_CHARGE_DIST / Tuning.COLOSSUS_CHARGE_TIME * step,
					Tuning.SCARECROW_STOP_Y)
			at_wall = position.y >= Tuning.SCARECROW_STOP_Y
		charge_left -= step
		if charge_left <= BURN_END_EPSILON:
			charge_left = 0.0
	if is_chilled():                     # weakness: cooldowns and the wind-up pause
		return
	if charge_windup_left > 0.0:
		charge_windup_left -= delta
		if charge_windup_left <= BURN_END_EPSILON:
			charge_windup_left = 0.0
			charge_left = Tuning.COLOSSUS_CHARGE_TIME
	bulwark_every_left -= delta
	if bulwark_every_left <= BURN_END_EPSILON:
		bulwark_every_left += Tuning.COLOSSUS_BULWARK_EVERY
		bulwark_left = Tuning.COLOSSUS_BULWARK_TIME
	charge_every_left -= delta
	if charge_every_left <= BURN_END_EPSILON:
		charge_every_left += Tuning.COLOSSUS_CHARGE_EVERY
		charge_windup_left = Tuning.COLOSSUS_CHARGE_WINDUP


func enemy_type() -> StringName:
	return &"iron_colossus"


func is_boss() -> bool:
	return true


func boss_name() -> String:
	return "Iron Colossus"


func max_hp() -> float:
	return Tuning.COLOSSUS_HP * hp_scale


func base_speed() -> float:
	return Tuning.COLOSSUS_SPEED


func physical_factor() -> float:
	return Tuning.COLOSSUS_PHYSICAL_FACTOR


func conduction_bonus(element: StringName) -> float:
	if element != &"lightning":
		return 0.0
	var c := Tuning.COLOSSUS_CONDUCTION * mods.conduction_factor()
	return c * Tuning.COLOSSUS_CHILL_CONDUCTION if is_chilled() else c


func gate_dps() -> float:
	return Tuning.COLOSSUS_GATE_DPS


func steer_radius() -> float:
	return Tuning.BOSS_RADIUS


func hit_radius() -> float:
	return Tuning.BOSS_HIT_RADIUS


func pick_radius() -> float:
	return Tuning.BOSS_PICK_RADIUS


func summon_every() -> float:
	return Tuning.COLOSSUS_SUMMON_EVERY


func summon_blocked() -> bool:
	return is_chilled()


func summon_type() -> StringName:
	return &"iron"


func summon_count() -> int:
	return 1
