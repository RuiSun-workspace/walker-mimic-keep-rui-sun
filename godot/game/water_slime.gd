class_name WaterSlime
extends Scarecrow
## Water slime (CHANGE-BRIEF.md §2.3 Frozen, §2.4, O3, O4, Revision 2). 50 HP, 130 px/s, 8 gate damage
## per second. Fire: 10 physical, never ignites. Lightning: conducts +10. Ice:
##   - not frozen, not immune: Frozen for FREEZE_DURATION s (speed cap 0, no movement, no gate damage);
##     freezing ends any chill (O3: a frozen slime is not chilled);
##   - frozen: nothing beyond the 10 physical; the freeze keeps its remaining time (Revision 2.2);
##   - during the FREEZE_IMMUNITY s after a thaw: Chilled instead (O4).
## A chilled slime (only possible during immunity) takes the fire-on-chilled reaction (Revision 2.5).
## World/CrowdSteering sets a frozen slime's velocity to 0 on the next decision (Revision 2.1).
## freeze_time_left and freeze_immune_left are written only by this script.

signal frozen_started
signal thawed

var freeze_time_left: float = 0.0
var freeze_immune_left: float = 0.0


func enemy_type() -> StringName:
	return &"slime"


func max_hp() -> float:
	return Tuning.SLIME_HP


func base_speed() -> float:
	return Tuning.SLIME_SPEED


func speed_cap() -> float:
	return 0.0 if is_frozen() else super()


func is_frozen() -> bool:
	return freeze_time_left > 0.0


func is_freeze_immune() -> bool:
	return freeze_immune_left > 0.0


## A10 run 8: High Voltage Lv 2/3 multiply it by 1.5/2.0 (mods.conduction_factor() is exactly 1.0 below).
func conduction_bonus(element: StringName) -> float:
	return Tuning.SLIME_CONDUCTION * mods.conduction_factor() if element == &"lightning" else 0.0


func can_catch_wildfire() -> bool:
	return false


func gate_dps() -> float:
	return 0.0 if is_frozen() else Tuning.SLIME_GATE_DPS


func steer_radius() -> float:
	return Tuning.SLIME_RADIUS


func raises_straw_chips() -> bool:
	return false


func _apply_element(element: StringName) -> void:
	if element != &"ice" or is_frozen():
		return
	if is_freeze_immune():
		chill()
	else:
		chill_time_left = 0.0
		freeze_time_left = freeze_duration()          # Tuning.FREEZE_DURATION without Frost (the Slime Mother scales it)
		frozen_started.emit()


func _tick_statuses(delta: float) -> void:
	if is_frozen():
		freeze_time_left -= delta
		if freeze_time_left <= BURN_END_EPSILON:
			freeze_time_left = 0.0
			freeze_immune_left = freeze_immunity_time()   # Tuning.FREEZE_IMMUNITY (the Slime Mother: 4 s)
			thawed.emit()
	elif is_freeze_immune():
		freeze_immune_left -= delta
		if freeze_immune_left <= BURN_END_EPSILON:
			freeze_immune_left = 0.0
