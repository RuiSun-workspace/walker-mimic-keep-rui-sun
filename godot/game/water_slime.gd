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
## A10 run 8d: freeze_time_left, freeze_immune_left, frozen_started, thawed, is_frozen(), is_freeze_immune(),
## the frozen speed cap of 0, the frozen gate damage of 0 and the freeze countdown moved to scarecrow.gd (Frost
## Lv 3 freezes ordinary enemies too, Revision 19.5); the slime keeps its own durations and its own ice rule.

func enemy_type() -> StringName:
	return &"slime"


func max_hp() -> float:
	return Tuning.SLIME_HP * hp_scale       # A10 run 8d: Endless HP growth (1.0 elsewhere)


func base_speed() -> float:
	return Tuning.SLIME_SPEED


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


## Tuning.FREEZE_DURATION, or Frost's 4 / 5 / 5 s (the Slime Mother overrides it).
func freeze_duration() -> float:
	return mods.freeze_duration()


## Tuning.FREEZE_IMMUNITY, 2 s (the Slime Mother overrides it).
func freeze_immunity_time() -> float:
	return Tuning.FREEZE_IMMUNITY


func _apply_element(element: StringName) -> void:
	if element != &"ice" or is_frozen():
		return
	if is_freeze_immune():
		chill()
	else:
		chill_time_left = 0.0
		freeze_time_left = freeze_duration()          # Tuning.FREEZE_DURATION without Frost (the Slime Mother scales it)
		frozen_started.emit()
