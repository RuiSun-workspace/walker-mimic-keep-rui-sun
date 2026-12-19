class_name IronColossus
extends Iron
## A10 run 8c boss (CHANGE-BRIEF.md Revision 17.6, 17.8): the Iron Colossus. An iron at 2.2x with a crown:
## fire has no effect, ice chills, Overload's burst is halved (iron's rules). 900 HP x hp_scale, 10 px/s, 40 gate
## damage per second; physical and reaction damage x 0.1. Summons 1 iron every 12 s, alternately left and right.
## Weakness: a lightning hit conducts 40 (x High Voltage's factor), doubled while chilled (also for Chain
## Lightning and Storm), and while chilled the summon timer pauses.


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
