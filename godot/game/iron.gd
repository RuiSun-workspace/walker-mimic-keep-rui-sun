class_name Iron
extends Scarecrow
## Iron (CHANGE-BRIEF.md §2.4, O2, Revision 1.1). 120 HP, 20 px/s, 10 gate damage per second.
## Armour multiplies physical and reaction damage by 0.2 (10 -> 2, reaction 15 -> 3); a lightning hit
## conducts +20, not reduced. Fire never ignites it; ice chills it. Its look is a stand-in (§13 T4).


func enemy_type() -> StringName:
	return &"iron"


func max_hp() -> float:
	return Tuning.IRON_HP


func base_speed() -> float:
	return Tuning.IRON_SPEED


func physical_factor() -> float:
	return Tuning.IRON_PHYSICAL_FACTOR


func conduction_bonus(element: StringName) -> float:
	return Tuning.IRON_CONDUCTION if element == &"lightning" else 0.0


func gate_dps() -> float:
	return Tuning.IRON_GATE_DPS


func steer_radius() -> float:
	return Tuning.IRON_RADIUS


func raises_straw_chips() -> bool:
	return false


func _apply_element(element: StringName) -> void:
	if element == &"ice":
		chill()
