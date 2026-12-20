class_name Iron
extends Scarecrow
## Iron (CHANGE-BRIEF.md §2.4, O2, Revision 1.1). 120 HP, 20 px/s, 10 gate damage per second.
## Armour multiplies physical and reaction damage by 0.2 (10 -> 2, reaction 15 -> 3); a lightning hit
## conducts +20, not reduced. Fire never ignites it; ice chills it. Its look is a stand-in (§13 T4).


func enemy_type() -> StringName:
	return &"iron"


func max_hp() -> float:
	return Tuning.IRON_HP * hp_scale        # A10 run 8d: Endless HP growth (1.0 elsewhere)


func base_speed() -> float:
	return Tuning.IRON_SPEED


func physical_factor() -> float:
	return Tuning.IRON_PHYSICAL_FACTOR


## A10 run 8: High Voltage Lv 2/3 multiply it by 1.5/2.0 (mods.conduction_factor() is exactly 1.0 below).
func conduction_bonus(element: StringName) -> float:
	return Tuning.IRON_CONDUCTION * mods.conduction_factor() if element == &"lightning" else 0.0


## A10 run 8: iron takes 50 % of an Overload burst (Revision 14.7), not the 0.2 physical factor.
func overload_factor() -> float:
	return Tuning.OVERLOAD_IRON_FACTOR


func can_catch_wildfire() -> bool:
	return false


func gate_dps() -> float:
	return Tuning.IRON_GATE_DPS


func steer_radius() -> float:
	return Tuning.IRON_RADIUS


func raises_straw_chips() -> bool:
	return false


## Ice chills it; with Frost Lv 3 an ice hit on a chilled iron freezes it (Revision 19.5; the Colossus, a boss,
## only chills).
func _apply_element(element: StringName) -> void:
	if element == &"ice":
		_chill_or_freeze()
